$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
& .\scripts\build.ps1 -Name 'Runtime'
foreach($case in 'county','phantom'){
 & .\.tools\luau.exe --codegen "tests/$case.luau"
 if($LASTEXITCODE){throw "$case terrain checks failed"}
}
& .\.tools\lune.exe run tests/voxel-rows.luau
if($LASTEXITCODE){throw 'Terrain packing regression'}
& .\.tools\lune.exe run tests/characters.luau
if($LASTEXITCODE){throw 'Actor checks failed'}
& .\.tools\lune.exe run tests/coalition.luau
if($LASTEXITCODE){throw 'Coalition simulation failed'}
& .\.tools\lune.exe run tests/fieldpapers.luau
if($LASTEXITCODE){throw 'Archive simulation failed'}
foreach($case in 'replication','raid','horns','dock','road'){
 & .\.tools\lune.exe run "tests\$case.luau"
 if($LASTEXITCODE){throw "$case simulation failed"}
}
foreach($case in 'party','clock','intent','brazos','circuit','stock','expeditions'){
 & .\.tools\luau.exe "tests\$case.luau"
 if($LASTEXITCODE){throw "$case simulation failed"}
}
& .\.tools\luau.exe tests\simulation.luau
if($LASTEXITCODE){throw 'Simulation failed'}
& .\.tools\lune.exe run scripts/preview.luau build/Runtime.rbxl build/Release.rbxl
if($LASTEXITCODE){throw 'Preview failed'}
Copy-Item -LiteralPath build/Release.rbxl -Destination FalloutLoneStar-Roundhouse.rbxl -Force
(Get-FileHash FalloutLoneStar-Roundhouse.rbxl).Hash + '  FalloutLoneStar-Roundhouse.rbxl' | Set-Content -LiteralPath reports/roundhouse-sha256.txt
