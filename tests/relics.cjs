// Verify the shipping payloads without requiring Blender, Roblox or external assets.
const fs=require('node:fs'), assert=require('node:assert/strict'), zlib=require('node:zlib')
const patina=fs.readFileSync('src/shared/Patina.luau','utf8').match(/return "([\w/+]+=*)"/)[1]
const pixels=zlib.zstdDecompressSync(Buffer.from(patina,'base64'))
assert(pixels.length===256*256 && new Set(pixels).size>100)
const signatures=new Set()
let triangles=0
for(let id=1; id<=5; ++id) {
    const source=fs.readFileSync('src/shared/Relic'+id+'.luau','utf8')
    const packed=source.match(/return "([\w/+]+=*)"/)[1]
    assert(packed.length<190000)
    const raw=zlib.zstdDecompressSync(Buffer.from(packed,'base64'))
    let at=0
    const u16=()=>raw.readUInt16LE((at+=2)-2), byte=()=>raw.readUInt8(at++)
    const coord=()=>raw.readInt16LE((at+=2)-2)
    const n=u16(), t=u16(), p=byte()
    assert(n>=5000&&n<14000&&t>9500&&t<=19000&&p>=8)
    triangles+=t
    at+=p*3
    const vertices=[],shades=new Set(),used=new Set()
    for(let i=0;i<n;i++){
        const x=coord(),y=coord(),z=coord(),shade=byte()
        assert(Math.abs(x)<4200&&Math.abs(y)<3600&&z>-20500&&z<4200&&shade<=15)
        shades.add(shade)
        vertices.push([x,y,z])
    }
    for(let i=0;i<t;i++){
        const a=vertices[u16()],b=vertices[u16()],c=vertices[u16()],color=byte()
        assert(a&&b&&c&&color<p)
        const u=b.map((x,k)=>x-a[k]),v=c.map((x,k)=>x-a[k])
        assert(u.some((x,k)=>x*v[(k+1)%3]!==v[k]*u[(k+1)%3]),'Collapsed triangle in slot '+id+' #'+i)
        used.add(color)
    }
    assert(at===raw.length&&shades.size>=7&&used.size>=9)
    signatures.add(n+'-'+t)
}
assert.equal(signatures.size,5)
console.log('PASS five local equipment meshes, '+triangles+' triangles, color, bounds and area checks')
