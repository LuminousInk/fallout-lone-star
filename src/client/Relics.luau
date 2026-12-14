--!nonstrict
-- Only the local camera needs a high-detail casting. Load it in short slices
-- and retain just the current and previous slot. The base rig works on its own.
local Asset=game:GetService("AssetService")
local Encoding=game:GetService("EncodingService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Run=game:GetService("RunService")
local Relics={}
local current,previous,request,latest,loading
local failed={}
local generation=0
local finish
local function patina()
	if finish~=nil then return finish end
	finish=false
	local raw=Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(require(Shared.Patina))),Enum.CompressionAlgorithm.Zstd)
	local pixels=buffer.create(256*256*4)
	assert(buffer.len(raw)==256*256)
	for k=0,256*256-1 do
		local l=buffer.readu8(raw,k)
		buffer.writeu32(pixels,k*4,0xff000000+l*65793)
	end
	local texture=Asset:CreateEditableImage({Size=Vector2.new(256,256)})
	if texture then
		texture:WritePixelsBuffer(Vector2.zero,texture.Size,pixels)
		finish=texture
	end
	return finish
end

local function release(record)
	if record then
		record.base:Destroy()
		record.mesh:Destroy()
	end
end

local function load(id)
	local source=Shared:FindFirstChild("Relic"..id)
	if not source then return nil end
	local bytes=Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(require(source))),Enum.CompressionAlgorithm.Zstd)
	local at=0
	local function byte() at+=1 return buffer.readu8(bytes,at-1) end
	local function short() at+=2 return buffer.readu16(bytes,at-2) end
	local function coord() at+=2 return buffer.readi16(bytes,at-2)/8192 end
	local n,t,c=short(),short(),byte()
	assert(n>0 and t<=19000 and 5+c*3+(n+t)*7==buffer.len(bytes))
	local palette={}
	for i=0,c-1 do palette[i]=Color3.fromRGB(byte(),byte(),byte()) end
	local mesh=Asset:CreateEditableMesh()
	if not mesh then return nil end
	local base
	local ok,result=pcall(function()
		local budget=os.clock()
		local function checkpoint(k)
			if k%256==0 and os.clock()-budget>.003 then
				Run.Heartbeat:Wait()
				budget=os.clock()
			end
		end
		local v,norm,shading,colors,uv={},{},{},{},{}
		local canPaint,texture=pcall(patina)
		if not canPaint then texture=nil end
		local function shade(k,paint)
			local level=shading[k]
			local key=paint*16+level
			if not colors[key] then colors[key]=mesh:AddColor(palette[paint]:Lerp(Color3.new(),1-level/15),1) end
			return colors[key]
		end
		for i=0,n-1 do
			local pos=Vector3.new(coord(),coord(),coord())
			v[i]=mesh:AddVertex(pos)
			if texture then
				uv[i]=mesh:AddUV(Vector2.new(1.43*pos.Z+.82*pos.X,.93*pos.X-1.52*pos.Y))
			end
			shading[i]=byte()
			norm[i]=mesh:AddNormal()
			checkpoint(i)
		end
		local center=mesh:GetCenter()
		for i=0,n-1 do
			mesh:SetPosition(v[i],mesh:GetPosition(v[i])-center)
			checkpoint(i)
		end
		for i=1,t do
			local a,b,d,col=short(),short(),short(),byte()
			local face=mesh:AddTriangle(v[a],v[b],v[d])
			mesh:SetFaceNormals(face,{norm[a],norm[b],norm[d]})
			if texture then mesh:SetFaceUVs(face,{uv[a],uv[b],uv[d]}) end
			mesh:SetFaceColors(face,{shade(a,col),shade(b,col),shade(d,col)})
			checkpoint(i)
		end
		local compact=Asset:CreateEditableMeshAsync(Content.fromObject(mesh),{FixedSize=true})
		if compact then mesh:Destroy() mesh=compact end
		base=Asset:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
		base.Name="Relic"
		base.Anchored=true
		base.CanCollide=false
		base.CanQuery=false
		base.CanTouch=false
		base.CastShadow=false
		base.Color=Color3.new(1,1,1)
		base.Material=Enum.Material.SmoothPlastic
		base:SetAttribute("Triangles",t)
		base:SetAttribute("Slot",id)
		if texture then
			local applied=pcall(function() base.TextureContent=Content.fromObject(texture) end)
			base:SetAttribute("Patina",applied)
		end
		return {base=base,mesh=mesh,center=center,id=id}
	end)
	if not ok then
		if base then base:Destroy() end
		mesh:Destroy()
		error(result)
	end
	return result
end

local function work()
	while request do
		local job=request
		request=nil
		local id=job.id
		if not job.core.Parent or (failed[id] or 0)>os.clock() then continue end
		if previous and previous.id==id then current,previous=previous,current end
		if not current or current.id~=id then
			release(previous)
			previous=nil
			local ok,record=pcall(load,id)
			if job.generation~=generation then
				if ok then release(record) end
				continue
			end
			if not ok or not record then
				failed[id]=os.clock()+5
				if Run:IsStudio() then warn("Casting unavailable",id,record) end
				continue
			end
			failed[id]=nil
			previous,current=current,record
		end
		if job==latest and job.core.Parent and job.core.PrimaryPart and not job.core:FindFirstChild("Relic") then
			local part=current.base:Clone()
			part.CFrame=job.core.PrimaryPart.CFrame*CFrame.new(current.center)
			part.Parent=job.core
		end
	end
	loading=false
end
function Relics.attach(core,id)
	request={core=core,id=id,generation=generation}
	latest=request
	if not loading then
		loading=true
		task.defer(work)
	end
end
function Relics.clear()
	generation+=1
	request,latest=nil,nil
	release(previous)
	release(current)
	current,previous=nil,nil
	if finish then finish:Destroy() end
	finish=nil
	table.clear(failed)
end
return Relics
