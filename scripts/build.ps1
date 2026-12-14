param([string]$Name="FalloutLoneStar")
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
New-Item -Type Directory -Force -Path build | Out-Null
$files=@(Get-ChildItem src,tests -Filter *.luau -File -Recurse | Select-Object -ExpandProperty FullName)
if($files.Count){
 & .\.tools\luau-compile.exe --null @files
 if($LASTEXITCODE){throw "Luau compilation failed"}
}
if(Test-Path tests/rules.luau) {& .\.tools\luau.exe tests/rules.luau; if($LASTEXITCODE){throw 'Rules tests failed'}}
& .\.tools\rojo.exe sourcemap -o sourcemap.json
& .\.tools\rojo.exe build -o "build\$Name.rbxl"
if($LASTEXITCODE){throw "Rojo build failed"}
