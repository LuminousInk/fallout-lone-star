local fs, rb = require("@lune/fs"), require("@lune/roblox")
local game = rb.deserializePlace(fs.readFile(assert(require("@lune/process").args[1], "place path required")))
local function verify(dir, folder)
	local count = 0
	for _, file in fs.readDir(dir) do
		local path = dir .. "/" .. file
		if fs.isDir(path) then
			count += verify(path, assert(folder:FindFirstChild(file), path))
		elseif file:match("%.luau$") then
			local name = file:match("^([^.]+)")
			local scriptObject = assert(folder:FindFirstChild(name), path)
			local class = if file:match("%.client%.")
				then "LocalScript"
				elseif file:match("%.server%.") then "Script"
				else "ModuleScript"
			assert(scriptObject.ClassName == class, path)
			assert(scriptObject.Source:gsub("\r", "") == fs.readFile(path):gsub("\r", ""), path .. " stale")
			count += 1
		end
	end
	return count
end
local server = verify("fresh", game:GetService("ServerScriptService").Strawn)
local client = verify("cab", game:GetService("StarterPlayer").StarterPlayerScripts.Cab)
assert(game:GetService("Workspace").Boneyard.Shed_09.WestTek_TankCar_17, "Boneyard missing")
print("PASS mapped sources", server, "server", client, "client, Boneyard present")
