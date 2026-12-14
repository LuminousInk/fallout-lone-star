$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
& .\scripts\build.ps1 -Name 'Runtime'
& .\.tools\luau.exe tests\simulation.luau
if($LASTEXITCODE){throw 'Simulation failed'}
& .\.tools\lune.exe run scripts/preview.luau build/Runtime.rbxl build/Release.rbxl
if($LASTEXITCODE){throw 'Preview failed'}
Copy-Item -LiteralPath build/Release.rbxl -Destination FalloutLoneStar.rbxl -Force
(Get-FileHash FalloutLoneStar.rbxl).Hash + '  FalloutLoneStar.rbxl' | Set-Content -LiteralPath reports/sha256.txt
