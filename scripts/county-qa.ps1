# Run during Play in the local QA place. Neither test changes the live party.
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$previousPlace=$env:PLACE
$previousWait=$env:STUDIO_WAIT
try {
 $env:PLACE='LoneStarQA.rbxl'
 $env:STUDIO_WAIT='900'
 $inventory=node scripts/studio.cjs list_roblox_studios
 if ($LASTEXITCODE) { throw 'Cannot contact Studio' }
 $targets=@(($inventory|ConvertFrom-Json).studios|Where-Object file -eq $env:PLACE)
 if ($targets.Count -ne 1 -or $targets[0].persistedToCloud -or $targets[0].mode -eq 'Edit') {
  throw 'Expected one unpublished LoneStarQA.rbxl in Play'
 }
 foreach($suite in 'clearance','county') {
  $payload=@{code=(Get-Content "scripts/$suite.luau" -Raw -Encoding utf8);datamodel_type='Server'}
  $payload|ConvertTo-Json -Compress|Set-Content build/county-test.json -Encoding utf8
  $result=node scripts/studio.cjs execute_luau '@build/county-test.json'
  if ($LASTEXITCODE) { throw 'Studio session failed' }
  $report=$result|ConvertFrom-Json
  if (!$report.ok) { throw "$suite failed. $result" }
  $name=if($suite -eq 'clearance'){'road-clearance'}else{'county'}
  $report|ConvertTo-Json -Depth 6|Set-Content "reports/roundhouse-$name.json" -Encoding utf8
  Write-Output "PASS $name"
 }
} finally {
 $env:PLACE=$previousPlace
 $env:STUDIO_WAIT=$previousWait
}
