// Check the exact payload Studio receives without requiring Blender on build machines.
const fs=require('node:fs'),assert=require('node:assert/strict'),zlib=require('node:zlib')
const roster=['Envoy1','Envoy2','Envoy3','Envoy5','Envoy6','Envoy7','Driver','Engineer','Medic','Mercenary','Worker','Grower','Joiner','Weaver','Surveyor','Courier','Mason','Saddler','Trader','Scout','Officer']
const required=['Hips','Chest','Head','Lids','Jaw','ArmL','ArmR','ElbowL','ElbowR','ThighL','ThighR','ShinL','ShinR']
let total=0
for(const who of roster){
    const payload=fs.readFileSync('src/shared/Mesh'+who+'.luau','utf8')
    const packed=payload.match(/return "([\w/+]+=*)"/)[1]
    const buf=zlib.zstdDecompressSync(Buffer.from(packed,'base64'))
    let pos=0
    const byte=()=>buf.readUInt8(pos++),u16=()=>buf.readUInt16LE((pos+=2)-2)
    const vertCount=u16(),triCount=u16(),palette=byte(),jointCount=byte()
    assert(vertCount>3000 && vertCount<=15000)
    assert(triCount>6000 && triCount<=20000)
    total+=triCount
    pos+=palette*3
    const names=new Set()
    for(let i=0;i<jointCount;i++){
        const len=byte(),parent=byte()
        assert(parent<=i && (parent>0 || i===0))
        for(let n=0;n<3;n++)assert(Math.abs(buf.readFloatLE((pos+=4)-4))<8)
        const name=buf.toString('ascii',pos,pos+=len)
        names.add(name)
    }
    assert.equal(names.size,jointCount)
    for(const k of required)assert(names.has(k),who+' missing '+k)
    if(who==='Envoy5')assert(names.has('Servo')&&names.has('Aureole'))
    let ymin=10,ymax=-10,blends=0
    const used=new Set()
    for(let i=0;i<vertCount;i++){
        const y=buf.readInt16LE(pos+2)/4096
        ymin=Math.min(ymin,y); ymax=Math.max(ymax,y)
        pos+=6
        const a=byte(),b=byte(),weight=byte(),shade=byte()
        assert(a<jointCount&&b<jointCount&&weight>=127&&shade<=15)
        used.add(a)
        if(weight<255){blends++;used.add(b)}
    }
    assert(blends>75&&used.size===jointCount,who+' skin weights')
    assert(Math.abs(ymin)<.035 && ymax>5.5 && ymax<7.5,who+' height')
    const faces=new Set()
    for(let i=0;i<triCount;i++){
        const a=u16(),b=u16(),c=u16(),color=byte()
        const key=[a,b,c].sort((x,y)=>x-y).join("/")
        assert(!faces.has(key),who+" duplicate face "+key)
        faces.add(key)
        assert(a!==b&&b!==c&&a!==c&&a<vertCount&&b<vertCount&&c<vertCount&&color<palette)
    }
    assert.equal(pos,buf.length)
}
console.log('Cast payloads verified:',roster.length,'rigs,',total,'triangles')
