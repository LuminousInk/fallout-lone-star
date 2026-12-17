local rb,fs,luau=require("@lune/roblox"),require("@lune/fs"),require("@lune/luau")
local env=table.clone(rb)
env.game=rb.deserializePlace(fs.readFile(require("@lune/process").args[1]))
local garage=env.game:GetService("Workspace").Boneyard.Maintenance
local slots=require("../fresh/Slots")(luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"),{environment=env})())
local plan=require("../fresh/Plan")(slots)
luau.load(fs.readFile("fresh/GarageMap.luau"),{environment=env})()(garage,slots,plan.roads)
local board=garage["County survey"]
local sheet=env.game:GetService("ReplicatedStorage").CountySheet
assert(board.ReadSurvey and board.CFrame.LookVector.X < -0.99)
for _,s in slots do assert(sheet:FindFirstChild(s.key) and board["Route sheet"]:FindFirstChild(s.key)) end
luau.compile(fs.readFile("cab/FieldGuide.client.luau"))
print("PASS nine map pins, wall orientation, reader, tutorial compile")
