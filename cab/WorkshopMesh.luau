-- One editable source per synchronized group. Call PivotTo with the foot
-- transform. The owner must release its visible clones before destroy().
local assets = game:GetService("AssetService")
local codec = game:GetService("EncodingService")
local height, frames = 5.5, 10
local scale = height / 10000

local function decode(chunks)
	local pieces = table.create(#chunks)
	for i, encoded in ipairs(chunks) do
		-- Each chunk is separately padded, including intermediate chunks.
		pieces[i] = buffer.tostring(codec:Base64Decode(buffer.fromstring(encoded)))
	end
	return buffer.fromstring(table.concat(pieces))
end

local function pixels(raw, offset)
	local compressed = buffer.create(buffer.len(raw) - offset)
	buffer.copy(compressed, 0, raw, offset)
	local algorithm = Enum.CompressionAlgorithm.Zstd
	local size = 512 * 512 * 4
	assert(codec:GetDecompressedBufferSize(compressed, algorithm) == size, "Invalid workshop texture size")
	local data = codec:DecompressBuffer(compressed, algorithm)
	assert(buffer.len(data) == size, "Truncated workshop texture")
	return data
end

return function()
	assert(game:GetService("RunService"):IsStudio(), "Workshop mesh is Studio only")
	local raw = decode(require(game:GetService("ReplicatedStorage"):WaitForChild("WorkshopStock", 10)))
	local nv, nf, ms = buffer.readu16(raw, 0), buffer.readu16(raw, 2), buffer.readu16(raw, 4)
	local uvStart = 6 + nf * 6
	local clipStart = uvStart + nv * 4
	local stride = nv * 6
	local imageStart = clipStart + frames * stride
	assert(
		nv >= 3 and nv <= 60000 and nf > 0 and nf <= 20000 and ms > 0 and buffer.len(raw) > imageStart,
		"Invalid workshop mesh"
	)

	local mesh, template, image
	local vertices = table.create(nv)
	local current = clipStart
	local lastTime = 0
	local actor = {}
	function actor:destroy()
		if template then
			template:Destroy()
			template = nil
		end
		if mesh then
			mesh:Destroy()
			mesh = nil
		end
		if image then
			image:Destroy()
			image = nil
		end
		raw = nil
		table.clear(vertices)
	end
	local function position(offset)
		-- The pack is already oriented down +Z and measured upward from the soles.
		return Vector3.new(
			buffer.readi16(raw, offset),
			buffer.readi16(raw, offset + 2) - 5000,
			buffer.readi16(raw, offset + 4)
		) * scale
	end
	local function build()
		mesh = assert(assets:CreateEditableMesh(), "No editable mesh budget")
		local size = Vector2.new(512, 512)
		image = assert(assets:CreateEditableImage({ Size = size }), "No workshop texture budget")
		image:WritePixelsBuffer(Vector2.zero, size, pixels(raw, imageStart))
		local start = os.clock()
		local function budget(i)
			if i % 64 == 0 and os.clock() - start > 0.002 then
				task.wait()
				start = os.clock()
			end
		end
		local uvs = table.create(nv)
		for i = 1, nv do
			vertices[i] = mesh:AddVertex(position(current + (i - 1) * 6))
			local offset = uvStart + (i - 1) * 4
			uvs[i] = mesh:AddUV(Vector2.new(buffer.readu16(raw, offset), buffer.readu16(raw, offset + 2)) / 65535)
			budget(i)
		end
		for i = 1, nf do
			local p = 6 + (i - 1) * 6
			local a, b, c = buffer.readu16(raw, p) + 1, buffer.readu16(raw, p + 2) + 1, buffer.readu16(raw, p + 4) + 1
			assert(a <= nv and b <= nv and c <= nv and a ~= b and a ~= c and b ~= c, "Invalid worker face")
			local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
			mesh:SetFaceUVs(face, { uvs[a], uvs[b], uvs[c] })
			budget(i)
		end
		template = assert(
			assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box }),
			"No worker template"
		)
		template.Name = "Workshop worker"
		template.TextureContent = Content.fromObject(image)
		template.Anchored = true
		template.CanCollide, template.CanQuery, template.CanTouch = false, false, false
		template.Material = Enum.Material.SmoothPlastic
		template.Color = Color3.new(1, 1, 1)
		template.PivotOffset = CFrame.new(0, -height / 2, 0)
		template.CFrame = CFrame.new(0, height / 2, 0)
	end
	local ok, reason = pcall(build)
	if not ok then
		actor:destroy()
		error(reason, 0)
	end
	function actor:clone()
		assert(template, "Worker released")
		return template:Clone()
	end
	function actor:frame(elapsed)
		if not mesh then
			return false
		end
		local time = (elapsed * 1000 / ms) % frames
		if time == lastTime then
			return false
		end
		local frame = math.floor(time)
		local offset = clipStart + frame * stride
		local nextOffset = clipStart + (frame + 1) % frames * stride
		for i = 1, nv do
			local vertex = (i - 1) * 6
			local a, b = position(offset + vertex), position(nextOffset + vertex)
			mesh:SetPosition(vertices[i], a:Lerp(b, time - frame))
		end
		lastTime = time
		return true
	end
	return actor
end
