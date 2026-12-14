// Execute in the dedicated, unpublished local Studio QA copy, already open in Edit.
// Run node scripts/sync.cjs first. The fixture never enters the shipping data model.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {spawnSync} = require('node:child_process')
process.chdir(path.resolve(__dirname, '..'))
const place = 'LoneStarQA.rbxl'
fs.mkdirSync('build', {recursive:true})
const temp = fs.mkdtempSync(path.join('build','controls-'))
function studio(...jobs) {
  const params = ['scripts/studio.cjs']
  jobs.forEach(([name, data], i) => {
    const file=path.join(temp,i+'.json')
    fs.writeFileSync(file,JSON.stringify(data))
    params.push(name, '@'+file)
  })
  const result = spawnSync(process.execPath,params,{
    windowsHide:true, encoding:'utf8',
    env:{...process.env, PLACE:place, STUDIO_WAIT:'750'}
  })
  if (result.status || result.error) throw Error(result.error || result.stderr+'\n'+result.stdout)
  return result.stdout.trim()
}
const lua = code => ['execute_luau',{datamodel_type:'Client',code}]
const wait = ms => ({action:'wait',wait_time_ms:ms})
const key = (...steps) => ['user_keyboard_input',{datamodel_type:'Client',actions:steps.map(step=>{
  if(typeof step==='number') return wait(step)
  const action=({'+':'keyDown','-':'keyUp'})[step[0]] || 'keyPress'
  return {action,key_code:action==='keyPress'?step:step.slice(1)}
})}]
const mouse = (...steps) => ['user_mouse_input',{datamodel_type:'Client',actions:steps.map(step=>
  typeof step==='number'?wait(step):{action:'mouseButton'+step,mouse_button:'left',x:406,y:255})}]

// Unlocking is tested separately by the party suite. Stage only the five
// slots and reserve here via the disposable Studio campaign import.
const fixture = lua(`
assert(game:GetService("RunService"):IsStudio())
local rs=game:GetService("ReplicatedStorage")
local pl=game.Players.LocalPlayer
local stream=require(rs:WaitForChild("Shared"):WaitForChild("StateStream"))
local bus=rs:WaitForChild("Dispatch",10)
local state,save
local cursor={}
bus.OnClientEvent:Connect(function(kind,data)
 if kind=="State" then state=stream.decode(cursor,data) or state
 elseif kind=="SaveCode" then save=data end
end)
local function untilReady(test)
 local deadline=os.clock()+8
 repeat task.wait(.12) until test() or os.clock()>deadline
 assert(test(),"Fixture timed out")
end
bus:FireServer("Sync",{})
untilReady(function() return state~=nil end)
assert(not state.deployed and #game.Players:GetPlayers()==1)
bus:FireServer("Deploy",{id=3,name="Sundown",difficulty=1,flagBase=3,flagInk=2,flagMark=1})
untilReady(function() return state.deployed and state.players==1 end)
task.wait(.6)
bus:FireServer("Export",{})
untilReady(function() return save~=nil end)
local http=game.HttpService
local record=http:JSONDecode(save:sub(15))
for _,p in record.people do p.owned=5 p.reserve=180 end
local raw=http:JSONEncode(record)
local a,b=1,0
for i=1,#raw do a=(a+raw:byte(i))%65521 b=(b+a)%65521 end
local code="FLS2-"..string.format("%04x%04x",b,a).."-"..raw
bus:FireServer("Import",{code=code})
untilReady(function() return state.owned==5 end)
local bridge=Instance.new("BindableFunction")
bridge.Name="Witness"
bridge.Parent=pl.PlayerScripts
local audio=game:GetService("SoundService")
local hosts=workspace:WaitForChild("LocalPulses",5)
local loaded={}
local function identify(obj)
 if not obj:IsA("Sound") then return nil end
 return obj.SoundId:match("^rbxasset://sounds/(.+)$")
end
audio.ChildAdded:Connect(function(obj)
 local file=identify(obj)
 if not file then return end
 if obj.IsLoaded then loaded[file]=true else
  obj.Loaded:Once(function() loaded[file]=true end)
 end
end)
bridge.OnInvoke=function()
 local t={slot=state.weapon,owned=state.owned,count=state.ammo,stock=state.reserve,reload=state.reloading,mag=state.p.mags}
 local cam=workspace.CurrentCamera
 local w=cam:FindFirstChild("Workshop guides")
 local rig=cam:FindFirstChild("Dryline · First person")
 local mesh=rig and rig:FindFirstChild("Relic",true)
 local root=pl.Character.PrimaryPart
 t.x=math.round(root.Position.X*100)/100 t.z=math.round(root.Position.Z*100)/100
 t.fov=math.round(cam.FieldOfView*100)/100 t.sens=math.round(game.UserInputService.MouseDeltaSensitivity*100)/100
 t.speed=math.round(Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude*10)/10
 t.aimY=math.round(pl.Character.Humanoid.CameraOffset.Y*100)/100
 t.locked=pl.CameraMode==Enum.CameraMode.LockFirstPerson t.build=w~=nil t.rig=rig~=nil
 if mesh then t.tilt=math.round(cam.CFrame.LookVector:Dot(mesh.CFrame.LookVector)*100)/100 end
 t.reload=t.reload==true
 t.localSounds=0
 for _,obj in audio:GetChildren() do if identify(obj) then t.localSounds+=1 end end
 t.effects=#hosts:GetChildren()
 t.loaded=loaded
 t.render=mesh and mesh:GetAttribute("Slot")
 t.textured=mesh and mesh:GetAttribute("Patina")~=nil
 return t
end
task.wait(.75)
return "FIXTURE_READY"
`)
const point = label => lua(`
 local t=game.Players.LocalPlayer.PlayerScripts.Witness:Invoke()
 t.label="${label}"
 return game.HttpService:JSONEncode(t)
`)
const strafe = (name, slot, dir) => [key('+'+dir,100,slot,490),point(name),key('-'+dir,190)]
const run = [
  point('start'),key('X',570,'+D',150),point('inspect'),key('-D',150),
  mouse('Down',520,'Up',360),point('heldSingle'),
  key('R',205),point('refill'),
  ...strafe('two','Two','A'),mouse('Down',435),point('heldAuto'),
  key('B',390),point('workshop'),key('X',460),point('return'),
  mouse('Up',300),point('released'),
  ...strafe('three','Three','D'),mouse('Down',115,'Up',350),point('threeUsed'),
  ...strafe('four','Four','A'),mouse('Down',545,'Up',350),point('fourUsed'),
  ...strafe('five','Five','D'),mouse('Down',990,'Up',350),point('fiveUsed'),
  ...strafe('one','One','A'),key('C',360),point('low'),
  key('B',370),point('upright'),key('B',400),point('restored'),
  key('R',1700),point('complete'),key(3000),point('idle')
]
function verify(rows) {
  const result = Object.fromEntries(rows.map(r=>[r.label,r]))
  const {start,inspect,heldSingle,refill,two,heldAuto,workshop,released,threeUsed,fourUsed,fiveUsed,one,low,upright,restored,complete}=result
  assert.deepEqual(start.mag,[10,24,6,16,5])
  assert.equal(start.stock,180)
  assert(inspect.speed>4 && Math.abs(inspect.tilt)<.7,'Inspection interrupted by movement')
  assert(heldSingle.count===9 && heldSingle.tilt>.92 && refill.reload,'Inspection to single shot')
  assert(!two.reload && two.stock===start.stock && two.mag[0]===9,'Switch during refill')
  for (const [index,tag] of ['one','two','three','four','five'].entries()) {
    const r=result[tag]
    assert(r.speed>4 && r.locked && r.slot===index+1 && r.render===r.slot && r.textured,'Moving slot '+tag)
  }
  assert(heldAuto.count<23 && heldAuto.count>0,'Held automatic input')
  for(const r of [workshop,upright]) {
    assert(r.build && r.locked && !r.rig && r.aimY===0,'Workshop handoff')
    assert(Math.abs(r.fov-start.fov)<.2 && r.sens===start.sens,'Workshop camera')
  }
  for(const r of [result.return,released]) {
    assert(r.locked && !r.build && r.render===2 && r.tilt>.92,'Workshop exit')
    assert.deepEqual(r.mag,workshop.mag,'Held input carried out of workshop')
  }
  assert(threeUsed.count===5 && fourUsed.count<15 && fiveUsed.count===4,'Slots 3, 4 and 5')
  assert.deepEqual(one.mag,[9,released.count,5,fourUsed.count,4])
  assert(low.aimY<-.85 && restored.aimY===0 && restored.render===1 && !restored.build)
  assert(Math.max(...rows.map(r=>r.localSounds))>1 && result.idle.localSounds===0,'Audio retirement')
  assert(heldAuto.effects>0 && rows.every(r=>r.effects<=128) && result.idle.effects===0,'Live effect retirement')
  for (const file of ['action_jump_land.mp3','impact_explosion_03.mp3','volume_slider.ogg']) {
    assert(result.idle.loaded[file],'Bundled sound did not load: '+file)
  }
  assert(complete.count===10 && complete.stock===179 && !complete.reload,'Final refill')
}
let started=false
try {
  const inventory=JSON.parse(studio(['list_roblox_studios',{}]))
  const found=inventory.studios.filter(s=>s.file===place)
  assert(found.length===1 && found[0].mode==='Edit' && !found[0].persistedToCloud,'Open only the disposable QA file in Edit')
  const start=studio(['start_stop_play',{is_start:true}])
  started=start.includes('Game Started')
  assert(started,start)
  const ready=studio(key(5400),fixture)
  assert(ready.includes('FIXTURE_READY'), ready)
  const output=studio(...run)
  fs.writeFileSync('build/input-probe.log',output)
  const rows=output.split(/\r?\n/).filter(line=>line.startsWith('{')).map(line=>JSON.parse(line))
  assert.equal(rows.length,run.filter(([method])=>method==='execute_luau').length,output)
  verify(rows)
  const report={ok:true,environment:place,fixture:'Studio-only five slots and 180 reserve, simulated keyboard and mouse',rows}
  fs.writeFileSync('reports/roundhouse-input.json',JSON.stringify(report,null,2)+'\n')
  console.log('Passed',rows.length,'samples with all five slots in motion.')
} finally {
  if(started) console.log(studio(['start_stop_play',{is_start:false}]))
  for(const file of fs.readdirSync(temp)) fs.unlinkSync(path.join(temp,file))
  fs.rmdirSync(temp)
}
