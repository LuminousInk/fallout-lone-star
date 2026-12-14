local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local w=rb.deserializePlace(fs.readFile(require("@lune/process").args[1])):GetService("Workspace").Preview
for i,l in require("../src/shared/Catalog").locations do
 if i==1 then continue end
 local a,b,c,d=0,0,0,0
 for _,p in w[l.name]:GetDescendants() do
 if p:IsA("BasePart") then
 for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
 local q=p.CFrame*(p.Size*rb.Vector3.new(x,y,z)/2)
 a=math.min(a,q.X-l.x) b=math.max(b,q.X-l.x) c=math.min(c,q.Z-l.z) d=math.max(d,q.Z-l.z)
 end end end
 end end
 local prior=({0,4638,9227,21983,11760,13844,11788,2007})[i]
 local ratio=prior and (b-a)*(d-c)/prior or 0
 if prior then assert(ratio>=3 and ratio<=4,tostring(i).." ratio "..ratio) end
 print(i,ratio,math.floor(a),math.ceil(b),math.floor(c),math.ceil(d),math.floor((b-a)*(d-c)))
end
