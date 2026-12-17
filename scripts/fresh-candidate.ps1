# Build in an unused directory. Leave all prior builds and Studio sessions alone.
$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $folder = "build/candidate-$stamp"
    New-Item -ItemType Directory -Path $folder | Out-Null
    $raw = "$folder/raw.rbxl"
    $place = "$folder/Lone-Star.rbxl"
    $report = "$folder/results.txt"
    "Headless candidate $stamp" | Set-Content $report
    git rev-parse HEAD | Add-Content $report
    git status --short | Add-Content $report
    rojo build fresh.project.json -o $raw
    if ($LASTEXITCODE) { throw 'Rojo failed' }
    lune run scripts/yard-place $raw $place
    if ($LASTEXITCODE) { throw 'Boneyard camera assembly failed' }
    (Get-FileHash $place -Algorithm SHA256).Hash | Add-Content $report
    $cases = @(
        'place-map','garage-map','sky-rigs','workshop','frontier','boneyard','store-slice','ground-fit','scatter','salvage-world','short-frontage','block-rooms','district-size','road-profile',
        'field-passes','relay-rim','combat-rules','wilderness-stops','fresh','crew-spawn',
        'crew-rescue','rescue-site','rescue-client','cab-exit-client',
        'route','frame-bay','field-gear','pulse-crew','pulse-controls','opening-controls','fence-save','first-travel','solo-economy','solo-orders','solo-after-siege',
        'treatment','paid-treatment','supply-stock',
        'wilderness-map','district-relief','district-staff','district-look','salvage-choice','claims','horde','horde-lanes',
        'siege-hud','siege-briefing','workforce','watch-radio','watch-caption','commerce','commerce-host','checkpoint-host','checkpoint-picker',
        'camp-archive','archive-host',
        'roster-save','pacts','pact-impact','charter-roles','wave-pacing-50','economy-pacts-ui','game-over-client','enterprise','market-stalls','governor','garage','fleet-trim','ordo-path','mission-path','outlet-path','sinkhole-path','driver-swap','cab-headroom','recall','truck-freight','return-drive','caravan','ledger-client','kit-motion','guide-budget','county-drive','deadweight','maw-stream','field-jobs','relations','admin-flight','next-step-warning','rthro-fit','pipboy-theme','t3-economy-fuzz','t3-freight-factions'
    )
    $failed = @()
    foreach ($case in $cases) {
        $lines = @(lune run "tests/$case" $place 2>&1)
        if ($LASTEXITCODE) {
            $failed += $case
            "FAIL $case" | Tee-Object -FilePath $report -Append
            $lines | Select-Object -First 6 | Tee-Object -FilePath $report -Append
        } else {
            "PASS $case" | Add-Content $report
        }
    }
    "$($cases.Count - $failed.Count)/$($cases.Count) passed | $place" | Tee-Object -FilePath $report -Append
    if ($failed.Count) { throw "Failed tests $failed" }
} finally {
    Pop-Location
}
