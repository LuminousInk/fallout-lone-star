-- Run on a single client in the unpublished Studio place with the
-- camera already settled. Samples frame intervals in seconds.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0)
local ok,l=pcall(function() return settings().Rendering.QualityLevel.Name end)
local ok2,b=pcall(function() return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Name end)
local stats=game:GetService("Stats")
local cam=workspace.CurrentCamera
local samples={}
local run=game:GetService("RunService")
local depot=workspace.Frontier.Roundhouse
run.RenderStepped:Wait()
local t=os.clock()
local duration=0
while duration<6 do
 local dt=run.RenderStepped:Wait()
 duration+=dt
 table.insert(samples,dt)
 if os.clock()-t>15 then break end
end
table.sort(samples)
local function pct(p) return math.round(samples[math.ceil(#samples*p)]*10000)/10 end
return {tier=depot:GetAttribute("ReactorTier"),players=#game.Players:GetPlayers(),count=#samples,seconds=math.round(duration*100)/100,studioQuality=ok and l or "Unavailable",clientQuality=ok2 and b or "Unavailable",at=tostring(cam.CFrame.Position),fov=math.round(cam.FieldOfView),clock=math.round(game.Lighting.ClockTime*100)/100,viewport=tostring(cam.ViewportSize),fps=math.round(#samples/duration*10)/10,medianMs=pct(.5),p95Ms=pct(.95),p99Ms=pct(.99),objects=#depot:GetDescendants()}
