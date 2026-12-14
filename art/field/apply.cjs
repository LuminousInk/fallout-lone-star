// Only the one-byte light index per vertex may change in an offline bake.
const fs=require('node:fs'), assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
const {createHash}=require('node:crypto')
const hash=b=>createHash('sha256').update(b).digest('hex')
const entries=[]
for(let id=1;id<=5;id++) {
    const raw=fs.readFileSync('build/Relic'+id+'.bin')
    const lit=fs.readFileSync('build/Lit'+id+'.bin')
    const image=fs.readFileSync('build/Lit'+id+'.png')
    assert.equal(image.readUInt32BE(0),0x89504e47)
    assert.equal(image.readUInt32BE(16),1280)
    assert.equal(image.readUInt32BE(20),640)
    const vertices=raw.readUInt16LE(0), triangles=raw.readUInt16LE(2), first=5+raw[4]*3
    assert.equal(raw.length,first+7*(vertices+triangles))
    assert.equal(lit.length,raw.length)
    const shades=new Set()
    let changed=0
    for(let i=first+6;i<first+7*vertices;i+=7) {
        assert(lit[i]<=15)
        shades.add(lit[i])
        if(lit[i]!==raw[i]) changed++
        raw[i]=lit[i]
    }
    assert(raw.equals(lit),'Geometry, topology or material changed in slot '+id)
    assert(changed>0 && shades.size>=7)
    entries.push({id,vertices,triangles,changed,shades:shades.size,mesh:hash(lit),plate:hash(image)})
}
fs.mkdirSync('build/lit',{recursive:true})
fs.mkdirSync('Concepts/Roundhouse/Bakes',{recursive:true})
for(const {id} of entries) {
    const file='build/lit/Relic'+id+'.bin'
    fs.copyFileSync('build/Lit'+id+'.bin',file)
    execFileSync(process.execPath,['art/cast/encode.cjs',file],{stdio:'inherit'})
    fs.copyFileSync('build/Lit'+id+'.png','Concepts/Roundhouse/Bakes/Lit'+id+'.png')
}
execFileSync(process.execPath,['tests/relics.cjs'],{stdio:'inherit'})
fs.writeFileSync('reports/roundhouse-bakes.json',JSON.stringify(entries,null,2)+'\n')
console.log('Lighting updated on',entries.reduce((sum,o)=>sum+o.changed,0),'vertices')
