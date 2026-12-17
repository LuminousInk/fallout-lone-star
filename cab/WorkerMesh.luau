-- One editable source per synchronized group. Call PivotTo with the foot
-- transform. The owner must release its visible clones before destroy().
local assets = game:GetService("AssetService")
local codec = game:GetService("EncodingService")
local Rthro = require(script.Parent.Rthro)
local frames = 10

return function(encoded, actorHeight, profile)
	local height = actorHeight or Rthro.standing
	local place = Rthro.shaper(profile or "stylized", height, 10000)
	local raw = codec:Base64Decode(buffer.fromstring(encoded))
	local nv, nf = buffer.readu16(raw, 0), buffer.readu16(raw, 2)
	local colorStart = 4 + nf * 6
	local clipStart = colorStart + nv * 3
	local stride = 2 + frames * nv * 6
	local clips = (buffer.len(raw) - clipStart) / stride
	assert(
		nv >= 3 and nv <= 15000 and nf > 0 and nf <= 20000 and (clips == 3 or clips == 4),
		"Invalid worker mesh"
	)
	local durations = {}
	for i = 1, clips do
		local ms = buffer.readu16(raw, clipStart + (i - 1) * stride)
		assert(ms > 0, "Invalid worker timing")
		durations[i] = ms
	end

	local mesh, template
	local vertices = table.create(nv)
	local current = clipStart + 2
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
		raw = nil
		table.clear(vertices)
	end
	local function position(offset)
		-- The pack is already oriented down +Z and measured upward from the soles.
		return place(buffer.readi16(raw, offset), buffer.readi16(raw, offset + 2), buffer.readi16(raw, offset + 4))
	end
	local function build()
		mesh = assert(assets:CreateEditableMesh(), "No editable mesh budget")
		local start = os.clock()
		local function budget(i)
			if i % 64 == 0 and os.clock() - start > 0.002 then
				task.wait()
				start = os.clock()
			end
		end
		local colors = table.create(nv)
		for i = 1, nv do
			vertices[i] = mesh:AddVertex(position(current + (i - 1) * 6))
			local c = colorStart + (i - 1) * 3
			colors[i] = mesh:AddColor(
				Color3.fromRGB(buffer.readu8(raw, c), buffer.readu8(raw, c + 1), buffer.readu8(raw, c + 2)),
				1
			)
			budget(i)
		end
		for i = 1, nf do
			local p = 4 + (i - 1) * 6
			local a, b, c = buffer.readu16(raw, p) + 1, buffer.readu16(raw, p + 2) + 1, buffer.readu16(raw, p + 4) + 1
			assert(a <= nv and b <= nv and c <= nv and a ~= b and a ~= c and b ~= c, "Invalid worker face")
			local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
			mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
			budget(i)
		end
		template = assert(
			assets:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box }),
			"No worker template"
		)
		template.Name = "Camp worker"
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
	-- 1 Idle, 2 Walk, 3 PickUp, optional 4 Walk_Carry. Frame offsets also distinguish clip switches.
	function actor:frame(clip, elapsed)
		if not mesh then
			return false
		end
		local ms = assert(durations[clip], "Invalid worker clip")
		local frame = math.floor(elapsed * 1000 / ms) % frames
		local offset = clipStart + (clip - 1) * stride + 2 + frame * nv * 6
		if current == offset then
			return false, frame + 1
		end
		for i = 1, nv do
			mesh:SetPosition(vertices[i], position(offset + (i - 1) * 6))
		end
		current = offset
		return true, frame + 1
	end
	return actor
end
