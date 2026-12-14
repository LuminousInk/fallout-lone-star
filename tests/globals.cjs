// The standalone analyzer lacks the Studio environment. Check unknown global
// references separately from engine type diagnostics, even in nonstrict code.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {spawnSync} = require('node:child_process')
process.chdir(path.join(__dirname, '..'))
const globals = new Set([
  'game','script','workspace','task','warn','Enum','Instance','Content','TweenInfo',
  'CFrame','Color3','ColorSequence','ColorSequenceKeypoint','NumberRange','NumberSequence','Rect',
  'NumberSequenceKeypoint','Random','RaycastParams','OverlapParams','Region3','UDim','UDim2','Vector2','Vector3'
])
const src = fs.readdirSync('src',{recursive:true}).filter(file=>file.endsWith('.luau')).map(file=>path.join('src',file))
const result = spawnSync('.tools/luau-analyze.exe',['--formatter=plain',...src],{
  encoding:'utf8', windowsHide:true, maxBuffer:32*1024*1024
})
if (result.error) throw result.error
const messages = (result.stdout+'\n'+result.stderr).split(/\r?\n/)
const missing = []
for (const line of messages) {
  const match = line.match(/Unknown global '([^']+)'/)
  if (match && !globals.has(match[1])) missing.push(line)
}
// Verify that a change in the analyzer's message format cannot hide errors.
assert(messages.some(line=>line.includes("Unknown global 'game'")), 'Check the Luau analyzer output format')
assert.equal(missing.length,0,missing.join('\n'))
console.log('PASS no undeclared runtime globals across',src.length,'scripts')
