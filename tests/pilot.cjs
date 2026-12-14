// Read the same packed streams used by the local Studio clients.
const fs=require('node:fs'), assert=require('node:assert/strict'), zlib=require('node:zlib')
function load(...names) {
 const pieces=names.map(name=>{
    const text=fs.readFileSync('src/shared/Pilot'+name+'.luau','utf8')
    assert(text.length<198000)
    return text.match(/return "([\w/+]+=*)"/)[1]
 })
 return zlib.zstdDecompressSync(Buffer.from(pieces.join(''),'base64'))
}
const b=load('Geometry','Tail'), texture=load('Weather')
assert(texture.length===256*256*4 && new Set(texture).size>64)
const v=b.readUInt16LE(0), n=b.readUInt16LE(2)
assert(n>=10000 && n<20000 && v>=6000 && b.length===16+16*v+6*n)
const origin=[4,8,12].map(o=>b.readFloatLE(o))
const points=[]
for(let i=0;i<v;i++) {
 const j=16+16*i
 const p=origin.map((c,k)=>c+b.readInt16LE(j+2*k)/1024)
 assert(Math.abs(p[0])<10.5&&p[1]>=0&&p[1]<23&&p[2]>22&&p[2]<43)
 assert(Math.abs(Math.hypot(...[6,7,8].map(k=>b.readInt8(j+k)))-127)<1.1)
 points.push(p)
}
for(let i=0;i<n;i++){
 const j=16+16*v+6*i
 const [x,y,z]=[0,2,4].map(k=>points[b.readUInt16LE(j+k)])
 assert(x&&y&&z)
 const a=y.map((c,k)=>c-x[k]),d=z.map((c,k)=>c-x[k])
 assert(Math.hypot(...a.map((c,k)=>c*d[(k+1)%3]-d[k]*a[(k+1)%3]))>1e-9,'Collapsed face '+i)
}
console.log('PASS cab, pilot and enamel relief',v,'vertices',n,'triangles',texture.length,'RGBA bytes')
