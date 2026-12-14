const {spawn} = require('node:child_process')
const path = require('node:path')
const fs = require('node:fs')
const rl = require('node:readline')
const root = path.join(process.env.LOCALAPPDATA,'Roblox','Versions')
const exe = fs.readdirSync(root).filter(ver=>fs.existsSync(path.join(root,ver,'StudioMCP.exe'))).map(ver=>path.join(root,ver,'StudioMCP.exe')).sort((a,b)=>fs.statSync(b).mtimeMs-fs.statSync(a).mtimeMs)[0]
const server = spawn(exe,[],{windowsHide:true,stdio:['pipe','pipe','inherit']})
let counter=0
const requests = new Map()
rl.createInterface({input:server.stdout}).on('line',line=>{
    try {
      const {id,result,error}=JSON.parse(line)
      if (requests.has(id)) {requests.get(id)(result??{error});requests.delete(id)}
    } catch(err){console.error(err.message)}
})
const send=(msg)=>server.stdin.write(JSON.stringify({jsonrpc:'2.0',...msg})+'\n')
const rpc=(method,params)=>new Promise(res=>{requests.set(++counter,res);send({id:counter,method,params})})
const call=(name,args)=>rpc('tools/call',{name,arguments:args})
const timeout=setTimeout(()=>{process.exitCode=1;server.kill()},130000)
async function run(){
 const init=await rpc('initialize',{protocolVersion:'2025-06-18',capabilities:{},clientInfo:{name:'Lone Star Tests',version:'1.0'}})
 if(init.error) throw new Error(JSON.stringify(init))
 send({method:'notifications/initialized'})
 if(process.env.STUDIO_WAIT)await new Promise(ok=>setTimeout(ok,Number(process.env.STUDIO_WAIT))); const args=process.argv.slice(2)
 let target
 if(!['help','list_roblox_studios'].includes(args[0]) && !/^LoneStar|^FalloutLoneStar/.test(process.env.PLACE||''))throw Error('Set PLACE to the project file name'); if(process.env.PLACE) {
   for(let i=0;i<15;i++){
     const list=await call('list_roblox_studios',{})
     try{ target=JSON.parse(list.content[0].text).studios.find(s=>s.file===process.env.PLACE)?.id }catch{}
     if(target)break
     await new Promise(ok=>setTimeout(ok,480))
   }
   if(!target)throw new Error('Not connected to '+process.env.PLACE)
 }
 if(!args.length || args[0]==='help') {
   const list=await rpc('tools/list',{})
   if(args.length>1) console.log(JSON.stringify(list.tools.filter(t=>args.includes(t.name)),null,2))
   else console.log(list.tools?.map(t=>t.name)||list)
 }else{
   for(let i=0;i<args.length;i+=2) {
    let json=args[i+1]||'{}'
    if(json.startsWith('@'))json=fs.readFileSync(json.substring(1),'utf8')
    const parsed=JSON.parse(json)
    if(target)parsed.studio_id=target
    const result=await call(args[i],parsed)
    if(!result.content)console.log(result)
    else for(const item of result.content){
      if(item.type==='text')console.log(item.text)
      if(item.type==='image'){const dest=process.env.SNAPSHOT||('build/'+(parsed.capture_id||'Studio')+'.png');fs.writeFileSync(dest,Buffer.from(item.data,'base64'));console.log(dest)}
    }
   }
 }
}
run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>{clearTimeout(timeout);server.kill()})




