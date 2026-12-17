-- One editable source per synchronized group. Call PivotTo with the foot
-- transform. The owner must release its visible clones before destroy().
local assets = game:GetService("AssetService")
local codec = game:GetService("EncodingService")
local compact = require(script.Parent.CompactRig)
local Rthro = require(script.Parent.Rthro)
local frames = 10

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

return function(vendor, crewClips, actorHeight, profile)
	local height = actorHeight or Rthro.standing
	local raw
	if vendor then
		local packed = decode(vendor)
		local algorithm = Enum.CompressionAlgorithm.Zstd
		local size = codec:GetDecompressedBufferSize(packed, algorithm)
		assert(size > 0 and size <= 2400000, "Invalid merchant data")
		raw = codec:DecompressBuffer(packed, algorithm)
		assert(buffer.len(raw) == size, "Truncated merchant data")
	else
		raw = decode(require(game:GetService("ReplicatedStorage"):WaitForChild("WorkshopStock", 10)))
	end
	local nv, nf, ms = buffer.readu16(raw, 0), buffer.readu16(raw, 2), buffer.readu16(raw, 4)
	local waveMS, waveCount = buffer.readu16(raw, 6), buffer.readu16(raw, 8)
	local uvStart = 10 + nf * 6
	local clipStart = uvStart + nv * 4
	local stride = nv * 6
	local waveStart = clipStart + frames * stride
	local imageStart = waveStart + waveCount * stride
	if crewClips then
		assert(waveCount == (crewClips - 1) * frames, "Incomplete crew animations")
	end
	assert(waveMS > 0 and waveCount >= 2, "Invalid workshop wave")
	assert(
		nv >= 3 and nv <= 60000 and nf > 0 and nf <= 20000 and ms > 0 and buffer.len(raw) > imageStart,
		"Invalid workshop mesh"
	)

	-- Footprint of the first idle pose (spread arms count) feeds the Rthro span cap.
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for i = 0, nv - 1 do
		local x, z = buffer.readi16(raw, clipStart + i * 6), buffer.readi16(raw, clipStart + i * 6 + 4)
		minX, maxX, minZ, maxZ = math.min(minX, x), math.max(maxX, x), math.min(minZ, z), math.max(maxZ, z)
	end
	local place = Rthro.shaper(profile or "realistic", height, 10000, Rthro.extent(minX, maxX, minZ, maxZ))

	local mesh, template, image
	local vertices = table.create(nv)
	local lastTime, lastGreeting, lastClip = 0, nil, 1
	local duration = (waveCount - 1) * waveMS / 1000
	local fade = math.min(0.35, duration * 0.5)
	local actor = { greetingSeconds = duration }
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
		return place(buffer.readi16(raw, offset), buffer.readi16(raw, offset + 2), buffer.readi16(raw, offset + 4))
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
			vertices[i] = mesh:AddVertex(position(clipStart + (i - 1) * 6))
			local offset = uvStart + (i - 1) * 4
			uvs[i] = mesh:AddUV(Vector2.new(buffer.readu16(raw, offset), buffer.readu16(raw, offset + 2)) / 65535)
			budget(i)
		end
		for i = 1, nf do
			local p = 10 + (i - 1) * 6
			local a, b, c = buffer.readu16(raw, p) + 1, buffer.readu16(raw, p + 2) + 1, buffer.readu16(raw, p + 4) + 1
			assert(a <= nv and b <= nv and c <= nv and a ~= b and a ~= c and b ~= c, "Invalid worker face")
			local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
			mesh:SetFaceUVs(face, { uvs[a], uvs[b], uvs[c] })
			budget(i)
		end
		local fixed, mapped = compact(assets, mesh, vertices, 1)
		if fixed then
			mesh:Destroy()
			mesh, vertices = fixed, mapped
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
	function actor:frame(elapsed, greetingElapsed)
		if not mesh then
			return false
		end
		local clip = 1
		if crewClips then
			clip, elapsed, greetingElapsed = elapsed, greetingElapsed, nil
			assert(clip >= 1 and clip <= crewClips, "Unknown crew animation")
			-- Bound vertex updates on the textured rig. Feet still move every tick.
			elapsed = math.floor(elapsed * 24) / 24
		end
		local period = if clip == 1 then ms else waveMS
		local time = (elapsed * 1000 / period) % frames
		local greeting = if greetingElapsed
				and greetingElapsed > 0
				and greetingElapsed < duration
			then greetingElapsed
			else nil
		if clip == lastClip and time == lastTime and greeting == lastGreeting then
			return false
		end
		-- Idle keeps its phase underneath the one-shot pose, including its loop seam.
		local frame = math.floor(time)
		lastClip = clip
		local base = clipStart + (clip - 1) * frames * stride
		local offset = base + frame * stride
		local nextOffset = base + (frame + 1) % frames * stride
		local fraction = time - frame
		local weight, waveOffset, waveFraction = 0, 0, 0
		if greeting then
			local edge = math.min(1, greeting / fade, (duration - greeting) / fade)
			weight = edge * edge * (3 - 2 * edge)
			local sample = greeting * 1000 / waveMS
			local index = math.min(math.floor(sample), waveCount - 2)
			waveOffset = waveStart + index * stride
			waveFraction = sample - index
			-- Outside the fades only one pair of frames needs decoding.
			if weight == 1 then
				offset, nextOffset, fraction = waveOffset, waveOffset + stride, waveFraction
			end
		end
		local blend = weight > 0 and weight < 1
		for i = 1, nv do
			local vertex = (i - 1) * 6
			local pos = position(offset + vertex):Lerp(position(nextOffset + vertex), fraction)
			if blend then
				local first = waveOffset + vertex
				local wave = position(first):Lerp(position(first + stride), waveFraction)
				pos = pos:Lerp(wave, weight)
			end
			mesh:SetPosition(vertices[i], pos)
		end
		lastTime, lastGreeting = time, greeting
		return true
	end
	return actor
end
