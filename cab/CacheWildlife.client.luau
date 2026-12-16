local tags = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local trail = require(script.Parent.CacheTrail)
local build = require(script.Parent.WorkerMesh)
local active
local closed = false
local scared = setmetatable({}, { __mode = "k" })

local function ground(point)
	local hit = workspace:Raycast(point + Vector3.yAxis * 7, -Vector3.yAxis * 16)
	if hit and hit.Instance == workspace.Terrain and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.85 then
		return hit.Position
	end
end

local function release()
	if active then
		if active.part then
			active.part:Destroy()
		end
		active.mesh:destroy()
		active = nil
	end
end
script.Destroying:Connect(function()
	closed = true
	release()
end)

local function approach(origin)
	for _, crate in tags:GetTagged("WildernessCache") do
		local anchor = crate:FindFirstChildWhichIsA("BasePart")
		if not anchor or not crate:IsDescendantOf(workspace) then
			continue
		end
		local range = (origin - anchor.Position).Magnitude
		if range > 95 then
			scared[crate] = nil
		elseif range < 80 and range > 16 and not scared[crate] and crate:GetAttribute("Spent") == false then
			scared[crate] = true
			local radius = anchor.Size.Magnitude / 2 + 1.5
			local path = trail.find(anchor.Position, radius, ground)
			if path then
				local mesh = build(require(script.Parent.CacheRatData), 0.76)
				if closed or not crate:IsDescendantOf(workspace) or crate:GetAttribute("Spent") then
					mesh:destroy()
					return
				end
				active = { mesh = mesh, crate = crate, path = path, distance = 10, flee = false }
				local part = mesh:clone()
				active.part = part
				part.Name = "Pack rat"
				part:PivotTo((trail.step(active, 0, false)))
				part.Parent = workspace
				return
			end
		end
	end
end

local function tickAnimal(dt)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		release()
		return
	end
	local r = active
	if not r then
		approach(root.Position)
		return
	end
	if not r.crate:IsDescendantOf(workspace) or (root.Position - r.path[1]).Magnitude > 105 then
		release()
		return
	end
	local near = (root.Position - r.part:GetPivot().Position).Magnitude < 12
	local pose, clip, gone = trail.step(r, math.min(dt, 0.12), near or r.crate:GetAttribute("Spent"))
	if gone then
		release()
		return
	end
	r.part:PivotTo(pose)
	r.mesh:frame(clip, os.clock())
	if r.flee then
		r.part.Transparency = math.clamp((r.distance - 11) / 3, 0, 1)
	end
end

while not closed and script.Parent do
	local dt = task.wait(if active then 0.04 else 0.5)
	local ok, reason = pcall(tickAnimal, dt)
	if not ok then
		-- Editable meshes can be unavailable. Salvage remains server-owned.
		release()
		if game:GetService("RunService"):IsStudio() then
			warn("Cache wildlife unavailable", reason)
		end
		task.wait(30)
	end
end
release()
