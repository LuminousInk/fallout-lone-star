// Refresh scripts only inside the dedicated QA copy. Never write to another Studio file.
const fs = require('node:fs'), path=require('node:path'),cp=require('node:child_process');
process.chdir(path.join(__dirname,'..'));
let args=['scripts/studio.cjs'],counter=0;
function queue(code) {
  const dest='build/qa-'+(++counter)+'.json'
  fs.writeFileSync(dest,JSON.stringify({datamodel_type:'Edit',code}))
  args.push('execute_luau','@'+dest)
}
let batch='';
const roots={server:"game.ServerScriptService.Game",client:"game.StarterPlayer.StarterPlayerScripts.Game",shared:"game.ReplicatedStorage.Shared"};
const only=process.argv.slice(2);
for (const [dir,root] of Object.entries(roots)){
 for(const fn of fs.readdirSync('src/'+dir)){
  if(!fn.endsWith('.luau')) continue;
  const [name,ext]=fn.split('.');
  if(only.length&&!only.includes(name))continue;
  const type=ext==='client'?'LocalScript':ext==='server'?'Script':'ModuleScript';
  const source=fs.readFileSync('src/'+dir+'/'+fn,'utf8')
  if(source.includes(']====]'))throw Error(fn)
  batch+="do local p="+root+" local old=p:FindFirstChild('"+name+"') if old then old:Destroy() end local inst=Instance.new('"+type+"') inst.Name='"+name+"' inst.Source=[====["+source+"]====] inst.Parent=p end\n"
  if(batch.length>25000){queue(batch+"return 'updated: "+fn+"'");batch=''}
 }
}
if(batch)queue(batch+"return 'updated final batch'")
const result=cp.spawnSync(process.execPath,args,{env:{...process.env,STUDIO_WAIT:'900',PLACE:'LoneStarQA.rbxl'},encoding:'utf8',windowsHide:true});
console.log(result.stdout)
if(result.status!==0 || /Error|failed/i.test(result.stdout)){console.error(result.stderr);process.exitCode=1}
