# Download only the CC0 modeling inputs pinned by git blob, never run remote code.
$ErrorActionPreference='Stop'
$ref='0bf1118c5918b60c6f86c7ad7f05fa3cf1012613'
$dest=Join-Path $PSScriptRoot '../../.tools/mpfb'
New-Item -ItemType Directory -Path $dest -Force | Out-Null
foreach($line in Get-Content (Join-Path $PSScriptRoot 'assets.lock')){
    $sha,$path=$line -split ' ',2
    $out=Join-Path $dest (Split-Path $path -Leaf)
    if (!(Test-Path $out) -or (git hash-object --no-filters $out) -ne $sha){
        curl.exe -fsSL --retry 3 --max-time 45 "https://raw.githubusercontent.com/makehumancommunity/mpfb2/$ref/src/mpfb/data/$path" -o $out
        if($LASTEXITCODE -or (git hash-object --no-filters $out) -ne $sha){throw "Unverified source $path"}
    }
    Write-Output $path
}
