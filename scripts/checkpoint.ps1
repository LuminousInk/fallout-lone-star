param([switch]$LocalOnly)
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
if(git status --porcelain){throw 'Commit the intended project changes before taking a backup.'}
$sha=(git rev-parse --short=12 HEAD)
$dir=(New-Item -Type Directory -Force -Path "D:\CodexBackups\FalloutLoneStar\$sha").FullName
git bundle create "$dir\source.bundle" main
if($LASTEXITCODE){throw 'Git bundle failed'}
git bundle verify "$dir\source.bundle"
if($LASTEXITCODE){throw 'Git verification failed'}
if(Test-Path 'FalloutLoneStar.rbxl'){
 Copy-Item -LiteralPath 'FalloutLoneStar.rbxl' -Destination "$dir\FalloutLoneStar.rbxl" -Force
 if((Get-FileHash 'FalloutLoneStar.rbxl').Hash -ne (Get-FileHash "$dir\FalloutLoneStar.rbxl").Hash){throw 'Game backup hash mismatch'}
}
if(!$LocalOnly -and (git remote get-url origin)){
 $env:GIT_TERMINAL_PROMPT='0'
 $env:GCM_INTERACTIVE='never'
 git push origin main
 if($LASTEXITCODE){throw "Check GitHub sign-in. Backup verified in $dir"}
 if((git ls-remote origin refs/heads/main).Split()[0] -ne (git rev-parse HEAD)){throw 'GitHub head could not be verified'}
}
Write-Host "Verified $dir"
