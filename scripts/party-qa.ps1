# Run only in the dedicated, unpublished place, with its source synced first.
param([ValidateSet(2,4)][int]$Count=2,[switch]$Opening,[switch]$Convoy,[switch]$Grid,[switch]$Reactor,[switch]$Haul,[switch]$Berths,[switch]$Travel,[switch]$Regions,[switch]$Survey,[switch]$Outer,[switch]$Atlas,[switch]$Breach,[switch]$Seal,[switch]$Stations,[switch]$Relief,[switch]$Calls,[switch]$Ledger,[switch]$Contract,[switch]$Rebuild,[switch]$Yard,[switch]$Shifts,[switch]$Growth,[ValidateSet(1,2,3)][int]$Difficulty=3)
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$oldPlace=$env:PLACE
$oldWait=$env:STUDIO_WAIT
try {
 $env:PLACE='LoneStarQA.rbxl'
 $env:STUDIO_WAIT='750'
 $inventory=node scripts/studio.cjs list_roblox_studios
 if($LASTEXITCODE){throw 'Cannot contact Studio'}
 $targets=@(($inventory|ConvertFrom-Json).studios|Where-Object file -eq $env:PLACE)
 if($targets.Count -ne 1 -or $targets[0].mode -ne 'Edit' -or $targets[0].persistedToCloud){
  throw 'Expected one unpublished LoneStarQA.rbxl open in Edit mode.'
 }
 $code=(Get-Content -LiteralPath scripts/coop.luau -Raw -Encoding utf8).Replace('local CLIENT_COUNT = 2',"local CLIENT_COUNT = $Count")
 if($PSBoundParameters.ContainsKey('Difficulty') -and !$Calls){throw 'Use -Difficulty with -Calls'}
 $suite='coop'
 if($Travel -and $Count -ne 4){throw "Travel requires four players"}
 if($Outer){$Survey=[switch]::Present}
 if($Survey -and $Count -ne 4){throw 'Use -Count 4 for the walking survey'}
 if(@($Grid,$Reactor,$Opening,$Convoy,$Haul,$Berths,$Travel,$Regions,$Atlas,$Breach,$Seal,$Stations,$Relief,$Calls,$Ledger,$Contract,$Rebuild,$Yard,$Shifts,$Growth,$Survey|Where-Object IsPresent).Count -gt 1){throw 'Choose one route per test'}
 if($Opening -or $Convoy -or $Grid -or $Reactor -or $Haul -or $Berths -or $Travel -or $Regions -or $Atlas -or $Breach -or $Seal -or $Stations -or $Relief -or $Calls -or $Ledger -or $Contract -or $Rebuild -or $Yard -or $Shifts -or $Growth -or $Survey){
  $suite='opening'
  $source=Get-Content -LiteralPath "scripts/$suite.luau" -Raw -Encoding utf8
  if($source.Contains(']====]')){throw 'Unexpected delimiter in opening module'}
  $code=$code.Replace('local OPENING_SOURCE = nil',("local OPENING_SOURCE = [====["+$source+"]====]"))
 }
 if($Convoy -or $Reactor -or $Grid -or $Haul -or $Berths -or $Travel -or $Regions -or $Atlas -or $Breach -or $Seal -or $Stations -or $Relief -or $Calls -or $Ledger -or $Contract -or $Rebuild -or $Yard -or $Shifts -or $Growth -or $Survey){
  $suite=if($Travel){'travel'}elseif($Breach){'breach'}elseif($Seal){'seal'}elseif($Stations){'stations'}elseif($Relief){'relief'}elseif($Calls){'calls'}elseif($Ledger){'ledger'}elseif($Contract){'contract'}elseif($Rebuild){'rebuild'}elseif($Yard){'yard'}elseif($Shifts){'shifts'}elseif($Growth){'growth'}elseif($Atlas){'atlas'}elseif($Regions){'regions'}elseif($Survey){'survey'}elseif($Grid){'grid'}elseif($Reactor){'reactor'}elseif($Haul){'haul'}elseif($Berths){'berths'}else{'convoy'}
  $source=Get-Content -LiteralPath "scripts/$suite.luau" -Raw -Encoding utf8
  if($Calls){$source=$source.Replace('local difficulty=3',"local difficulty=$Difficulty")}
  if($Outer){
   $source=$source.Replace('local group = 1','local group = 2')
   $suite='outer'
  }
  if($source.Contains(']====]')){throw 'Unexpected delimiter in scenario module'}
  $code=$code.Replace('local SCENARIO_SOURCE = nil',("local SCENARIO_SOURCE = [====["+$source+"]====]"))
 }
 $code+="`nreturn http:JSONEncode(report)"
 $name="$suite-$Count"
 if($Calls -and $Difficulty -ne 3){$name="calls-d$Difficulty-$Count"}
 New-Item -ItemType Directory -Force -Path build | Out-Null
 $payload=@{datamodel_type='Edit';code=$code}|ConvertTo-Json -Compress
 [System.IO.File]::WriteAllText((Join-Path $PWD "build/$name.json"),$payload)
 $result=node scripts/studio.cjs execute_luau "@build/$name.json"
 if($LASTEXITCODE){throw 'Studio session failed'}
 $result|Set-Content -LiteralPath "build/$name.log" -Encoding utf8
 $report=$result|ConvertFrom-Json
 if(!$report.ok -or $report.stage -ne 'complete' -or $report.joined -ne ($Count+[int]$Convoy.IsPresent)){
  throw "Failed at $($report.stage). $($report.error) See build/$name.log"
 }
 if($Convoy){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Truck restored'){throw 'Incomplete convoy test'}
 }elseif($Breach){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Pack still sealed'){throw 'Incomplete Breach test'}
 }elseif($Seal){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Door restored'){throw 'Incomplete Seal test'}
 }elseif($Stations){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Cold again'){throw 'Incomplete Stations test'}
 }elseif($Relief){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Original roster'){throw 'Incomplete Relief test'}
 }elseif($Calls){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Trade' -or $report.route[-1].difficulty -ne $Difficulty){throw 'Incomplete Calls test'}
 }elseif($Ledger){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Payroll paid'){throw 'Incomplete Ledger test'}
 }elseif($Contract){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Contract closed'){throw 'Incomplete Contract test'}
 }elseif($Rebuild){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Original yard restored'){throw 'Incomplete Rebuild test'}
 }elseif($Yard){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Wall run restored'){throw 'Incomplete workshop test'}
 }elseif($Shifts){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'All complete'){throw 'Incomplete crew board test'}
 }elseif($Growth){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Growth restored'){throw 'Incomplete resident forecast test'}
 }elseif($Atlas){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Atlas restored'){throw 'Incomplete Sinkhole test'}
 }elseif($Travel -or $Regions -or $Survey){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Routes restored'){throw 'Incomplete district test'}
 }elseif($Berths){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Cold again'){throw 'Incomplete coach test'}
 }elseif($Haul){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Dawn recall'){throw 'Incomplete cargo test'}
 }elseif($Reactor){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Beacon restored'){throw 'Incomplete reactor test'}
 }elseif($Grid){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Clinic improved'){throw 'Incomplete grid test'}
 }elseif($Opening){
  if($report.remaining -ne $Count -or $report.route[-1].event -ne 'Governor installed'){throw 'Incomplete field trip'}
 }elseif($report.remaining -ne $Count-1 -or $report.checks.Count -lt 69){throw 'Incomplete co-op test'}
 $report|ConvertTo-Json -Depth 12|Set-Content -LiteralPath "reports/roundhouse-$name.json" -Encoding utf8
 "PASS $name, $($report.checks.Count) checks in $($report.seconds) seconds"
}finally{
 $env:PLACE=$oldPlace
 $env:STUDIO_WAIT=$oldWait
}
