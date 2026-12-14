param([ValidateSet(2,4)][int]$Count=2,[string]$Place='build\Alpha.rbxl')
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$exe=(Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Select-Object -First 1).Path
if(!$exe){$exe=(Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName}
$stamp=Get-Date -Format yyyyMMdd-HHmmss
$run=Join-Path $PWD "build\Coop-$Count-$stamp"
Copy-Item -LiteralPath $Place -Destination "$run.rbxl"
(Get-Content scripts\coop.luau -Raw).Replace('local CLIENT_COUNT = 2',"local CLIENT_COUNT = $Count")|Set-Content "$run.luau" -Encoding utf8
$proc=Start-Process -FilePath $exe -WindowStyle Hidden -ArgumentList '--task','RunScript','--localPlaceFile',('"'+$run+'.rbxl"'),'--runScriptFile',('"'+$run+'.luau"'),'--outputFile',('"'+$run+'.log"'),'--quitAfterExecution' -PassThru
Write-Host "Co-op QA process $($proc.Id) report $run.log"
if(!$proc.WaitForExit(175000)){throw "Studio didn't finish within 175s. Check $run.log"}
$line=Get-Content "$run.log" | Where-Object {$_ -match 'LONESTAR_COOP \{'} | Select-Object -Last 1
if(!$line){throw "No structured report in $run.log"}
$report=($line -replace '.*LONESTAR_COOP ','') | ConvertFrom-Json
$report|ConvertTo-Json -Depth 10|Set-Content "reports\coop-$Count.json"
$report|Format-List ok,stage,seconds,checks,joined,error
if(!$report.ok){throw 'Co-op QA failed'}
