# Run after syncing the existing private Studio tab. No Studio file is opened or published.
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$oldPlace=$env:PLACE
$oldWait=$env:STUDIO_WAIT
$playing=$false
try {
 $env:PLACE='LoneStarQA.rbxl'
 $env:STUDIO_WAIT='700'
 $inventory=node scripts/studio.cjs list_roblox_studios
 if($LASTEXITCODE){throw 'Cannot contact Studio'}
 $targets=@(($inventory|ConvertFrom-Json).studios|Where-Object file -eq $env:PLACE)
 if($targets.Count -ne 1 -or $targets[0].mode -ne 'Edit' -or $targets[0].persistedToCloud){
  throw 'Expected one unpublished LoneStarQA.rbxl open in Edit mode.'
 }
 function Invoke-TimetableProbe([string]$Code) {
  $payload=@{datamodel_type='Client';code=$Code}|ConvertTo-Json -Compress
  [System.IO.File]::WriteAllText((Join-Path $PWD 'build/timetable.json'),$payload)
  $output=node scripts/studio.cjs execute_luau '@build/timetable.json'
  if($LASTEXITCODE -or !$output){throw 'No reply from timetable test'}
  return ($output -join [Environment]::NewLine)
 }
 New-Item -ItemType Directory -Force -Path build | Out-Null
 $started=node scripts/studio.cjs start_stop_play '{"is_start":true}'
 if($LASTEXITCODE -or $started -notmatch 'Game Started'){throw "Unable to enter solo test. $started"}
 $playing=$true
 Start-Sleep -Seconds 6
 $ready=Invoke-TimetableProbe (Get-Content -LiteralPath scripts/timetable.luau -Raw -Encoding utf8)
 if($ready.Trim() -ne 'Ready'){throw $ready}
 foreach($batch in '2,2','3,5','6,8','9,9'){
  $result=Invoke-TimetableProbe "return game.Players.LocalPlayer.PlayerScripts.Timetable:Invoke($batch)"
  $result|Set-Content -LiteralPath build/timetable.log -Encoding utf8
  if(!$result.StartsWith('{')){throw $result}
  $report=$result|ConvertFrom-Json
  "Solo stops checked $($report.stops.Count)"
 }
 if(!$report.ok -or $report.stops.Count -ne 8 -or !$report.stops[0].returned -or !$report.stops[-1].returned){
  throw 'Incomplete solo route'
 }
 $report|ConvertTo-Json -Depth 8|Set-Content -LiteralPath reports/roundhouse-timetable.json -Encoding utf8
 "PASS solo timetable, $($report.checks.Count) checks"
} finally {
 if($playing){ node scripts/studio.cjs start_stop_play '{"is_start":false}' }
 $env:PLACE=$oldPlace
 $env:STUDIO_WAIT=$oldWait
}
