local rb, fs = require("@lune/roblox"), require("@lune/fs")
local file = require("@lune/process").args[1]
local storage = rb.deserializePlace(fs.readFile(file)):GetService("ServerStorage")
local bank = storage:FindFirstChild("FrontierStock")
if not bank then
	assert(not fs.isFile("kit/FrontierStock.rbxm"), "missing local character kit in place")
	print("SKIP private character bank unavailable")
	return
end
local selected = { "12005693785", "121265943696500", "10075631926", "138706089383799",
	"4725588371", "8294284058", "2836790988", "2637498203", "6482838225", "2515051629",
	"115318395690689", "73940446093300" }
for _, id in selected do assert(bank:FindFirstChild(id), id) end
for _, m in bank:GetChildren() do
	assert(m.PrimaryPart == m.HumanoidRootPart and m.PrimaryPart.Anchored)
	assert(m:FindFirstChildOfClass("AnimationController"):FindFirstChildOfClass("Animator"))
	local seen, count = {}, 0
	for _, v in m:GetDescendants() do
		assert(not v:IsA("LuaSourceContainer"))
		if v:IsA("Motor6D") then
			assert(v.Part0 and v.Part1 and v.Parent == v.Part1 and not seen[v.Part1], m.Name)
			seen[v.Part1] = v.Part0
			count += 1
		end
	end
	assert(count == 15, m.Name)
	for part in seen do
		local parent = part
		for _ = 1, 15 do parent = seen[parent] or parent end
		assert(parent == m.PrimaryPart, "disconnected " .. m.Name)
	end
end
print("PASS", #bank:GetChildren(), "script-free rigs with rooted joints and 12 assigned bodies")
