# Optional independent, offline inspection of the 14 Blender GLB exports.
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$raea=Join-Path $root '.tools/raea-0.2.0/raea/bin/raea.exe'
$old=$env:RAEA_OFFLINE
try {
    $env:RAEA_OFFLINE='1'
    Push-Location (Join-Path $root 'build')
    $rows=foreach($data in Get-ChildItem ../src/shared/Mesh*.luau){
        $name=$data.BaseName.Substring(4)
        $file=$name+'.glb'
        if(!(Test-Path -LiteralPath $file)){throw "Missing Blender export $file"}
        $report=(& $raea check $file --rig --faces 20000 --json | ConvertFrom-Json)
        if($LASTEXITCODE -or !$report.passed){throw "Raea check failed for $file"}
        [ordered]@{actor=$name;passed=$report.passed;errors=$report.errors;warnings=$report.warnings;findings=@($report.findings|Where-Object severity -eq 'warn'|ForEach-Object {$_.source})}
    }
    $rows|ConvertTo-Json -Depth 6|Set-Content -Encoding utf8 ../reports/roundhouse-raea.json
    $rows|ForEach-Object {"$($_.actor) passed $($_.passed) warnings $($_.warnings) $($_.findings -join ',')"}
} finally {
    Pop-Location
    $env:RAEA_OFFLINE=$old
}
