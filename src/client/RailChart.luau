--!nonstrict
-- The 9's receiver draws a local survey from the same coordinates as the world.
local U=require(script.Parent.Yardmaster)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Road=require(game:GetService("ReplicatedStorage").Shared.Road)
local Chart={}
local rect,label,stroke,button=U.rect,U.label,U.stroke,U.button
local rgb=Color3.fromRGB
local dark,glow,ink,dust=rgb(8,29,17),U.phosphor,U.ink,U.soft
local grid,bank=rgb(22,55,30),rgb(41,84,43)
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function project(x,z)
	return 283+x*.696,214+z*.471
end

local function route(p,nodes,mode)
	local color=if mode=="rail" then rgb(106,189,93) elseif mode=="road" then rgb(77,156,83) else bank
	for i=2,#nodes do
		local a,b=nodes[i-1],nodes[i]
		local x,y,X,Y=a[1],a[2],b[1],b[2]
		local d=math.max(.01,((x-X)^2+(y-Y)^2)^.5)
		local dx,dy=(X-x)/d,(Y-y)/d
		if mode=="rail" then
			for _,s in {-1,1} do
				stroke(p,x+dy*s*2,y-dx*s*2,X+dy*s*2,Y-dx*s*2,1.8,color)
			end
			for q=4,d,7 do
				local cx,cy=x+q*dx,y+q*dy
				stroke(p,cx-dy*4,cy+dx*4,cx+dy*4,cy-dx*4,1.8,color)
			end
		elseif mode=="road" then
			for q=1,d-2,10 do
				local endAt=math.min(q+6,d)
				stroke(p,x+q*dx,y+q*dy,x+endAt*dx,y+endAt*dy,2,color)
			end
		else
			stroke(p,x,y,X,Y,1,color,.34)
		end
	end
end

local function symbol(p,name,c)
	local function l(x,y,X,Y)
		stroke(p,x+34,y+45,X+34,Y+45,2.6,c)
	end
	local function path(nodes)
		for i=3,#nodes,2 do l(nodes[i-2],nodes[i-1],nodes[i],nodes[i+1]) end
	end
	local function box(x,y,w,h)
		path({x,y,x+w,y,x+w,y+h,x,y+h,x,y})
	end
	local function mast(x,y,w,h)
		path({x-w*.5,y,x-2,y-h,x+2,y-h,x+w*.5,y})
		l(x-w*.36,y-h*.4,x+w*.36,y-h*.4)
		l(x-w*.45,y,x+w*.35,y-h*.4)
		l(x+w*.45,y,x-w*.35,y-h*.4)
		l(x-w*.35,y-h*.4,x+w*.22,y-h*.7)
		l(x+w*.35,y-h*.4,x-w*.22,y-h*.7)
	end
	local n=name:lower()
	if n:find("refinery") or n:find("works") then
		box(-28,-15,19,15)
		path({-26,-15,-26,-32,-21,-32,-21,-15})
		path({-16,-15,-16,-22,-12,-22,-12,-15})
		l(-26,-25,-22,-25)
		path({-23,-36,-18,-37,-13,-34,-7,-34})
		mast(0,0,14,28)
		box(10,-11,18,11)
		path({10,-11,15,-16,23,-16,28,-11})
		l(13,-6,26,-6)
	elseif n:find("refinery") or n:find("lease") or n:find("quarry") or n:find("oil") then
		mast(16,0,18,36)
		path({-16,0,-11,-18,-5,0})
		l(-26,-15,0,-24)
		path({-26,-15,-29,-17,-29,-9,-25,-11,-26,-15})
		l(-27,-10,-27,0)
		l(-3,-23,0,-5)
		box(-4,-6,8,6)
	elseif n:find("hotel") or n:find("settles") or n:find("galleria") then
		path({-24,0,-24,-14,-16,-14,-16,-25,-10,-25,-10,-33,-4,-33,-4,-37,4,-37,4,-33,10,-33,10,-25,16,-25,16,-14,24,-14,24,0})
		for i=-1,1 do for j=0,2 do rect(p,32+6*i,17+j*7,3.6,4,c) end end
		box(-4,-8,8,8)
	elseif n:find("webb") or n:find("field") or n:find("depot") or n:find("facility") then
		path({-27,0,-27,-8,-23,-16,-18,-20,-11,-22,5,-22,13,-19,18,-14,21,-7,21,0})
		path({-10,-22,-5,-18,0,-9,0,0})
		box(-22,-9,17,9)
		l(11,-10,30,-10)
		path({13,-10,7,-15,11,-9,10,-6,21,-6,26,-8,26,-11})
		l(21,-15,21,0)
	elseif n:find("signal") or n:find("mountain") or n:find("canyon") then
		path({-28,0,-21,-5,-16,-4,-10,-9,10,-9,14,-5,19,-7,26,0})
		mast(0,-9,15,24)
		l(0,-33,0,-39)
		for _,s in {-1,1} do
			path({8*s,-39,10*s,-35,8*s,-31})
			path({13*s,-42,17*s,-35,13*s,-28})
		end
	elseif n:find("spring") or n:find("sink") then
		path({-28,-5,-13,-17,-7,-14,0,-18,6,-11,14,-14,27,-5})
		for j=1,2 do
			for i=-1,1 do path({i*16-7,j*5-10,i*16,j*5-13,i*16+7,j*5-10}) end
		end
	elseif n:find("gin") or n:find("farm") then
		path({-28,0,-28,-17,-14,-24,0,-17,0,0})
		box(-20,-12,12,12)
		l(-20,-12,-8,0) l(-20,0,-8,-12)
		for i=0,1 do
			local x=5+12*i
			local y=-30+5*i
			box(x,y,10,-y)
			path({x,y,x+5,y-6,x+10,y})
		end
	else
		-- Three open bays and a rail signal.
		path({-19,0,-19,-16,4,-24,28,-16,28,0})
		for i=0,2 do box(i*15-16,-12,10,12) end
		l(-25,0,-25,-33)
		box(-29,-37,8,12)
		l(-25,-34,-25,-33) l(-25,-30,-25,-29)
	end
	l(-31,0,31,0)
end

function Chart.draw(panel,s,ctx)
	local map=rect(panel,0,0,568,425,dark)
	map.Name="Midland district chart"
	map.ClipsDescendants=false
	U.rim(map,U.dim)
	for i=1,13 do rect(map,i*41,0,1,425,grid) end
	for i=1,10 do rect(map,0,i*40,568,1,grid) end
	-- Half-erased survey contours and the dry creek line.
	for i=0,2 do
		local d=i*9
		route(map,{{0,43+d},{41,47+d},{88,51+d},{123,65+d},{133,83+d},{101,97+d},{86,113+d},{37,113+d},{0,137+d}})
		route(map,{{496+d,0},{457+d,34},{469+d,67},{513+d,74},{523+d,123},{568,138+d}})
		route(map,{{568,325+d},{504,322+d},{479,339+d},{446,345+d},{428,377+d},{452,425+d}})
		route(map,{{0,344+d},{53,329+d},{98,343+d},{137,356+d},{158,399+d},{208,424}})
	end
	route(map,{{0,230},{63,213},{144,209},{207,218},{281,214},{367,218},{412,208},{474,196},{568,188}},"rail")
	route(map,{{0,250},{70,231},{149,233},{255,246},{375,231},{453,215},{568,205}},"road")
	route(map,{{188,0},{213,71},{236,121},{264,135},{285,218},{269,268},{298,312},{312,363},{340,425}},"road")
	route(map,{{4,316},{74,271},{156,243},{206,239}},"road")
	route(map,{{120,218},{152,167},{216,119}},"road")
	route(map,{{329,216},{354,165},{391,130},{421,109},{490,103},{513,24}},"road")
	route(map,{{367,218},{396,231},{435,265},{512,267},{568,299}},"rail")
	route(map,{{147,397},{168,379},{189,317},{205,301},{214,257},{227,231},{237,193},{260,159},{273,86},{290,74},{325,66},{348,25},{371,0}})
	label(map,10,0,273,27,"SANTA FE   /   BRAZOS SCORCH",14,dust,true)
	label(map,288,0,269,27,"W E S T   T E X A S",14,dust,true,right)
	label(map,12,393,357,26,"+  YOU      ═  RAIL      --  ROAD",14,dust)
	label(map,382,393,174,26,"SHEET  07-39",14,dust,true,right)
	local function marker(name,x,y)
		local t=label(map,x,y,58,17,name,13,dust,false,center)
		t.BackgroundColor3=dark t.BackgroundTransparency=.04
		U.rim(t,U.dim)
	end
	marker("I-20",9,185)
	marker("US 87",231,103)
	label(map,445,313,118,18,"SALT FLATS",13,rgb(76,129,79),false,center).Rotation=-9
	label(map,20,81,120,18,"RED BLUFF",13,rgb(76,129,79),false,center).Rotation=11
	stroke(map,531,38,531,73,1.6,glow)
	stroke(map,531,38,525,52,1.7,glow)
	stroke(map,531,38,537,52,1.7,glow)
	label(map,518,73,26,15,"N",15,glow,true,center)
	local points={}
	local function name(i)
		if i==1 and s.town.name and s.town.name~="" then return s.town.name end
		return C.locations[i].name
	end
	for i,l in C.locations do
		local x,y=project(l.x,l.z)
		local icon=rect(map,x-34,y-47,68,48,dark,.12)
		symbol(icon,if i==1 then "Roundhouse" else l.name,U.paper)
		local cap=if i==1 then 153 else math.min(166,math.max(98,#name(i)*8.15+9))
		local tag=label(map,math.clamp(x-cap/2,2,566-cap),y+3,cap,19,string.upper(name(i)),15,glow,true,center)
		tag.BackgroundColor3=dark tag.BackgroundTransparency=.02
		tag.TextTruncate=Enum.TextTruncate.AtEnd
		local hit=Instance.new("TextButton")
		hit.Name=l.name
		hit.Size=UDim2.fromOffset(86,68)
		hit.Position=UDim2.fromOffset(x-43,y-46)
		hit.Text="" hit.BackgroundTransparency=1 hit.Parent=map
		points[i]={tag=tag,hit=hit}
	end
	local focus=rect(map,0,0,8,8,U.warning)
	focus.Rotation=45
	-- Vehicle roots already replicate to the party. Follow those roots
	-- rather than putting moving coordinates on the campaign stream.
	local pins,keys={},{}
	local function locate(i)
		if not s.town[Road.slots[i].key] then return end
		ctx.waypoint(-i)
		ctx.close()
	end
	for i,row in Road.slots do
		local pin=rect(map,0,0,4,4,U.warning)
		pin.Name="Position"..row.name
		local dx=if i==1 then -12 else 12
		stroke(pin,2,2,dx+2,21,2,U.warning)
		local letter=button(pin,dx-9,11,22,22,row.name:sub(1,1),function() locate(i) end,true)
		letter.TextSize=16
		pins[i]=pin
	end
	local me=rect(map,0,0,13,13,ink,0,7)
	U.rim(me,U.warning,2)
	rect(me,5,1,3,11,U.warning)
	rect(me,1,5,11,3,U.warning)
	local pick=ctx.tracked() or 1
	if not points[pick] then pick=1 end
	local inspector=rect(panel,584,0,312,426,ink,1)
	local function select(i)
		pick=i
		inspector:ClearAllChildren()
		local l=C.locations[i]
		local x,y=project(l.x,l.z)
		focus.Position=UDim2.fromOffset(x-4,y-4)
		for j,p in points do
			p.tag.BackgroundColor3=if j==i then glow else dark
			p.tag.TextColor3=if j==i then ink else glow
		end
		label(inspector,0,0,310,24,"DISPATCH   /   WAYBILL",16,U.soft,true)
		local index=rect(inspector,0,27,310,189,dark,1)
		local step=math.min(29,math.floor(197/#C.locations))
		for j in C.locations do
			local caption=name(j)
			local row=button(index,0,(j-1)*step,310,step-3,
				(" %02d  %s"):format(j,string.upper(caption)),function() select(j) end,i==j)
			row.TextXAlignment=Enum.TextXAlignment.Left
			row.TextSize=math.min(16,step-4)
			row.TextTruncate=Enum.TextTruncate.AtEnd
			if s.town.claimed[j] then
				label(row,278,0,30,step-3,"+",17,if i==j then ink else glow,true,center)
			end
		end
		rect(inspector,0,232,310,1,U.dim)
		local known=s.town.claimed[i]
		local left=s.progress and (s.progress[i] or s.progress[tostring(i)]) or 0
		label(inspector,0,235,310,27,if known then "OPEN LINE" else (if left>0 then left.." HOSTILES" else "CLAIM THE MARKER"),17,if known then glow else U.warning,true)
		local note=label(inspector,0,264,304,65,if known then (l.reward or "Your crew unloads supplies near the Roundhouse.") else l.detail,16,U.paper)
		note.TextWrapped=true note.TextYAlignment=Enum.TextYAlignment.Top
		button(inspector,0,335,149,43,"TRACK",function()
			ctx.waypoint(i) ctx.close() ctx.notify("Tracking "..name(i))
		end,true)
		local open=known and s.town.phase~=3
		button(inspector,160,335,150,43,if open then "TRAVEL" else "CLOSED",function()
			if open then ctx.send("Travel",{id=i}) ctx.close()
			else ctx.notify(if known then "Travel closes during a siege" else "Secure this district to open travel") end
		end,false)
		table.clear(keys)
		if s.town.truck or s.town.buggy then
			for slot,row in Road.slots do
				if not s.town[row.key] then continue end
				local title=C.copy["MotorPin"..row.name]
				local btn=button(inspector,(slot-1)*160,388,150,34,title,function() locate(slot) end,ctx.tracked()==-slot)
				btn.Name="Locate"..row.name btn.TextSize=15
				keys[slot]=btn
			end
		else
			label(inspector,0,381,308,41,"Select a stop on the map or index.",15,U.soft).TextWrapped=true
		end
	end
	for i,item in points do item.hit.Activated:Connect(function() select(i) end) end
	select(pick)
	local function move(v)
		local x,y=project(v.X,v.Z)
		me.Position=UDim2.fromOffset(math.clamp(x-7,3,550),math.clamp(y-7,2,409))
		local props=workspace:FindFirstChild("Interactives")
		for i,row in Road.slots do
			local car=s.town[row.key] and Road.model(props,row)
			local pin=pins[i]
			pin.Visible=not not car
			if car then
				local p=car.PrimaryPart.Position
				local u,vv=project(p.X,p.Z)
				pin.Position=UDim2.fromOffset(math.clamp(u-2,22,541),math.clamp(vv-2,2,390))
				if keys[i] then
					local text=C.copy["MotorPin"..row.name]
					keys[i].Text=text.."  "..math.round((p-v).Magnitude).."m"
				end
			end
		end
	end
	move(ctx.pos())
	-- The survey is static. Update the index and selected stop only when the
	-- shared ledger, tracked destination or active raid changes.
	local function refresh(nextState,reopen)
		local change=reopen or nextState.town.phase~=s.town.phase or nextState.town.name~=s.town.name
			or nextState.town.truck~=s.town.truck or nextState.town.buggy~=s.town.buggy
		for j in C.locations do
			if nextState.town.claimed[j]~=s.town.claimed[j] then change=true end
			local a,b=nextState.progress or {},s.progress or {}
			if (a[j] or a[tostring(j)])~=(b[j] or b[tostring(j)]) then change=true end
		end
		s=nextState
		if change then
			points[1].tag.Text=string.upper(name(1))
			local destination=if reopen and points[ctx.tracked()] then ctx.tracked() else pick
			select(destination)
		end
		move(ctx.pos())
	end
	return refresh
end
return Chart
