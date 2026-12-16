-- Counters own all prices, stock and prompts. A streamed vendor is cosmetic.
local tags = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local build = require(script.Parent.WorkshopMesh)
local pose = require(script.Parent.VendorPose)
local active
local closed = false

local function release()
	local r = active
	active = nil
	if r then
		if r.part then
			r.part:Destroy()
		end
		r.mesh:destroy()
	end
end

script.Destroying:Connect(function()
	closed = true
	release()
end)

local function nearby(stand, position, radius)
	local post = stand:GetAttribute("VendorPost")
	return post and stand:IsDescendantOf(workspace) and (post.Position - position).Magnitude <= radius
end

local function load(position)
	-- The four stops are miles apart. Only one mesh needs to be resident.
	for _, stand in tags:GetTagged("FreightVendor") do
		local hub = stand:GetAttribute("VendorHub")
		if hub and nearby(stand, position, 90) then
			local mesh = build(require(script.Parent["VendorStock" .. hub]))
			if closed or not stand:IsDescendantOf(workspace) then
				mesh:destroy()
				return
			end
			active = { stand = stand, mesh = mesh, start = os.clock() }
			active.part = mesh:clone()
			active.part.Name = "Freight merchant"
			return
		end
	end
end

local function update()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		release()
		return
	end
	if not active then
		load(root.Position)
	end
	local r = active
	if not r then
		return
	end
	if not root.Parent or not nearby(r.stand, root.Position, 115) then
		release()
		return
	end
	local cf, clip, elapsed =
		pose(r, r.stand:GetAttribute("VendorPost"), r.stand:GetAttribute("VendorStock"), root.Position, os.clock())
	r.mesh:frame(os.clock() - r.start, if clip == 3 then elapsed else nil)
	r.part:PivotTo(cf)
	if not r.part.Parent then
		r.part.Parent = workspace
	end
end

while not closed and script.Parent do
	task.wait(if active then 0.06 else 0.5)
	local ok, reason = pcall(update)
	if not ok then
		release()
		if game:GetService("RunService"):IsStudio() then
			warn("Freight merchant unavailable", reason)
		end
		task.wait(60)
	end
end
release()
