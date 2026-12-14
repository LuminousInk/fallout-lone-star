-- Run from the project root in Lune after generating the manuscript.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local fs=require("@lune/fs")
local function loadModule(path,env)
 return luau.load(fs.readFile("src/"..path..".luau"),{environment=env,debugName=path})()
end
local public=loadModule("shared/DisplayText",{})
local script={Parent={DisplayText=public}}
local private=loadModule("server/DialogueText",{})
local C=loadModule("shared/Catalog",{script=script,require=function(v) return v end})
local R=loadModule("shared/Rules",{})
local env={
 script={Parent={DialogueText=private}},
 game={GetService=function() return {Shared={Catalog=C}} end},
 require=function(v) return v end,
 Instance=rb.Instance,Vector3=rb.Vector3,CFrame=rb.CFrame,Enum=rb.Enum,Color3=rb.Color3,
}
local Papers=loadModule("server/FieldPapers",env)
local s={t=R.town(),runtime={owner={deployed=true},guest={deployed=true},waiting={}},drops=rb.Instance.new("Folder")}
local triggered,awards,calls={},0,{}
function s.prompt(plate,title,word,_,action)
 assert(plate.Parent.PrimaryPart==plate and word==public.ReadPaper)
 assert(title==C.locations[#triggered+2].name)
 table.insert(triggered,action)
end
function s.emit(who,kind,data)
 assert(kind=="Folio" and who~="waiting")
 calls[who]=data
end
function s.award(_,xp)
 assert(xp==15)
 awards+=1
end
Papers.install(s)
assert(#triggered==6)
s.sendPapers("waiting")
local ids={"Gin","Hotel","Webb","Oil","Signal","Sink"}
for n=0,63 do
 s.t.folio=n
 s.runtime.owner.seenFolio=nil
 s.sendPapers("owner")
 local d=calls.owner
 local seen=0
 for _,record in d.entries do
  local bit=bit32.lshift(1,record.id-1)
  assert(bit32.btest(n,bit) and not bit32.btest(seen,bit))
  seen=bit32.bor(seen,bit)
  assert(record.title==private[ids[record.id].."Object"])
  assert(record.body==private[ids[record.id].."Page"])
 end
 assert(seen==n)
 calls.owner=nil
 s.sendPapers("owner")
 assert(not calls.owner)
end
s.t.folio=0
for i,trigger in triggered do
 trigger("owner")
 trigger("guest")
 assert(awards==i and calls.owner.open==i and #calls.guest.entries==i)
end
assert(s.t.folio==63)
s.t.folio=0
s.t.won=true
triggered[1]("guest")
s.sendPapers("owner")
assert(awards==6 and #calls.owner.entries==1)
print("PASS all 64 collection states, six paper props, party sharing, duplicate rewards and late joins")
