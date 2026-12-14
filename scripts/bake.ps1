# Run the Blender export first. This script has no network or cloud dependency.
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$env:GOTOOLCHAIN='local'
$compiler='.tools/go/bin/go.exe'
if(!(Test-Path $compiler)){throw 'Install portable Go with scripts/render-tools.ps1'}
& $compiler build -trimpath -ldflags='-s -w' -o build/bake.exe art/field/bake.go
if($LASTEXITCODE){throw 'Offline compiler failed'}
foreach($slot in 1..5){
 & .\build\bake.exe "build/Relic$slot.bin" "build/Lit$slot" 2048
 if($LASTEXITCODE){throw "Failed lighting pass for slot $slot"}
}
node art/field/apply.cjs
if($LASTEXITCODE){throw 'Baked payload validation failed'}
