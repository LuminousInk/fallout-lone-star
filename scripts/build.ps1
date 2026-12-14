param([string]$Name="FalloutLoneStar")
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
New-Item -Type Directory -Force -Path build | Out-Null
& node scripts/manuscript.cjs
if ($LASTEXITCODE) {throw 'Manuscript validation failed'}
& node tests/cast.cjs
if ($LASTEXITCODE) {throw 'Cast mesh validation failed'}
& node tests/pilot.cjs
if($LASTEXITCODE){throw 'Locomotive mesh checks failed'}
& node tests/relics.cjs
if ($LASTEXITCODE) {throw 'Equipment checks failed'}
& node tests/manuscript.cjs
if ($LASTEXITCODE) {throw 'Manuscript tests failed'}
$files=@(Get-ChildItem src,tests -Filter *.luau -File -Recurse | Select-Object -ExpandProperty FullName)
if($files.Count){
 & .\.tools\luau-compile.exe --null @files
 if($LASTEXITCODE){throw "Luau compilation failed"}
}
& node tests/globals.cjs
if($LASTEXITCODE){throw 'Undeclared Luau globals'}
if(Test-Path tests/rules.luau) {& .\.tools\luau.exe tests/rules.luau; if($LASTEXITCODE){throw 'Rules tests failed'}}
& .\.tools\rojo.exe sourcemap -o sourcemap.json
& .\.tools\rojo.exe build -o "build\$Name.rbxl"
if($LASTEXITCODE){throw "Rojo build failed"}
