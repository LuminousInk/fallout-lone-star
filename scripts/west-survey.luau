-- Export a 4-stud contour survey for the western QA cameras.
local fs=require("@lune/fs")
local P=require("../src/server/Phantom")
local prepare=P.prepare(require("../src/server/County").plan(require("../src/shared/Catalog").locations))
local rows={}
for x=-6016,-3969,128 do
 for z=-512,1535,128 do
  local sample=prepare(x+64,z+64)
  for i=x+2,x+126,4 do
   local row=rows[i] or {}
   rows[i]=row
   for k=z+2,z+126,4 do
    local h,m,exposed=sample(i,k)
    local y=math.ceil(h/4-.56)
    local inside=i>=-5632 and i< -4096 and k>=-128 and k<1152
    if inside and exposed and (m==4 or m==6) then m=P.bed(i,k,y) end
    table.insert(row,string.pack("<fB",h,m))
   end
  end
 end
end
local out={}
for x=-6014,-3969,4 do table.insert(out,table.concat(rows[x])) end
fs.writeFile(assert(require("@lune/process").args[1]),table.concat(out))
