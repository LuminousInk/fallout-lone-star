// Inspect a local GLB without uploading it. This checks the general mesh
// triangle budget only. Avatar and rig qualification still need Studio.
const fs = require("node:fs");
const assert = require("node:assert/strict");
function inspect(file) {
  const data = fs.readFileSync(file);
  assert.equal(data.toString("ascii",0,4),"glTF");
  assert.equal(data.readUInt32LE(4),2);
  assert.equal(data.readUInt32LE(8),data.length);
  assert.equal(data.toString("ascii",16,20),"JSON");
  const doc = JSON.parse(data.toString("utf8",20,20+data.readUInt32LE(12)));
  assert(doc.meshes?.length);
  const meshes = doc.meshes.map((mesh,index) => {
    const triangles = mesh.primitives.reduce((total,p) => {
      const count = doc.accessors[p.indices ?? p.attributes.POSITION].count;
      const mode = p.mode ?? 4;
      assert(count>=3 && [4,5,6].includes(mode),"Unsupported primitive");
      if (mode===4) assert.equal(count%3,0);
      return total + (mode===4 ? count/3 : count-2);
    },0);
    return {name:mesh.name ?? String(index),triangles,withinBudget:triangles<=20000};
  });
  return {meshes,skins:doc.skins?.length??0,animations:doc.animations?.length??0,
    images:doc.images?.length??0,required:doc.extensionsRequired??[]};
}
if (require.main===module) {
  assert(process.argv.length>2,"Supply at least one GLB");
  for (const file of process.argv.slice(2)) {
    const result=inspect(file);
    console.log(JSON.stringify(result,null,2));
    if (result.meshes.some(m=>!m.withinBudget)) process.exitCode=1;
  }
}
module.exports=inspect;
