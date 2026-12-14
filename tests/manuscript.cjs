const assert = require('node:assert/strict')
const {readCopy,render} = require('../scripts/manuscript.cjs')
const schema = {Caption:{public:true,max:9},Orders:{max:14},Reward:{after:' [+1]',max:5}}
const valid = 'Caption a "b" \\c\nOrders FEV\nReward OK'
const copy = readCopy(valid,schema)
assert.equal(copy.Reward,'OK [+1]')
assert.match(render(copy,schema,false),/Orders = "FEV"/)
assert(!render(copy,schema,true).includes('FEV'))
assert(render(copy,schema,true).includes('a \\"b\\" \\\\c'))
assert.throws(()=>readCopy(valid+'\nCaption d',schema),/Duplicate/)
assert.throws(()=>readCopy(valid.slice(0,-9),schema),/Missing/)
assert.throws(()=>readCopy(valid.replace('OK','123456'),schema),/length/)
assert.throws(()=>readCopy(valid.replace('OK','FEV'),schema),/Gated/)
assert.throws(()=>readCopy(valid.replace('OK','[+1]'),schema),/suffix/)
assert.throws(()=>readCopy(valid,{...schema,Orders:{public:true,max:20}}),/private orders/)
assert.throws(()=>readCopy(valid+'\nFake unexpected',schema),/Unknown/)
console.log('PASS manuscript limits, escaping, suffixes, missing and duplicate keys, reveal boundary')
const fs=require('node:fs')
const draft='writing/drafts/BrazosFactions.txt'
if (fs.existsSync(draft)) {
  const rules=require('../writing/cues.json')
  const base=fs.readFileSync('writing/Script.txt','utf8')
  const staged=readCopy(base+'\n'+fs.readFileSync(draft,'utf8'),rules)
  const speakers=['Lupe Haskell','Quanah Cole','Dolores','Dale','Odessa Lamb','Cutter Rawls','Winona Pruitt']
  speakers.forEach((name,i)=>assert(staged['FLeader'+(i+1)].includes(name)))
  console.log('PASS staged Brazos faction cues and seven speaker identities')
}
