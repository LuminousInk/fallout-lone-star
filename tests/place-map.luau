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
			-- Rojo maps init.luau to the enclosing instance itself.
			local scriptObject = if name == "init" then folder else assert(folder:FindFirstChild(name), path)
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
local starter = game:GetService("StarterPlayer").StarterPlayerScripts
local client = verify("cab", starter.Cab)
local function checkModule(module, path)
	assert(
		module:IsA("ModuleScript") and module.Source:gsub("\r", "") == fs.readFile(path):gsub("\r", ""),
		path .. " missing or stale"
	)
end
for _, name in { "WastelandNoise", "TerrainBuilder" } do
	checkModule(game:GetService("ServerScriptService").world[name], "strawn-world/" .. name .. ".luau")
end
checkModule(starter.Spring, "src/client/spr.luau")
checkModule(starter.WindShake, "vendor/WindShake/init.luau")
for _, name in { "Settings", "VectorMap" } do
	checkModule(starter.WindShake[name], "vendor/WindShake/" .. name .. ".luau")
end
print("PASS spring and WindShake modules")
assert(game:GetService("Workspace").Boneyard.Shed_09.WestTek_TankCar_17, "Boneyard missing")
print("PASS mapped sources", server, "server", client, "client, Boneyard present")
