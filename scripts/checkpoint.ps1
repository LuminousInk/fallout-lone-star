param([switch]$LocalOnly)
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
if(git status --porcelain){throw 'Commit the intended project changes before taking a backup.'}
$branch=(git branch --show-current)
if($branch -notin @('main','roundhouse')){throw 'Not on a release branch.'}
$game=if ($branch -eq 'main') {'FalloutLoneStar.rbxl'} else {'FalloutLoneStar-Roundhouse.rbxl'}
$sha=(git rev-parse --short=12 HEAD)
$dir=(New-Item -Type Directory -Force -Path "D:\CodexBackups\FalloutLoneStar\$sha").FullName
git bundle create "$dir\source.bundle" $branch
if($LASTEXITCODE){throw 'Git bundle failed'}
git bundle verify "$dir\source.bundle"
if($LASTEXITCODE){throw 'Git verification failed'}
if(Test-Path $game){
 Copy-Item -LiteralPath $game -Destination "$dir\$game" -Force
 if((Get-FileHash $game).Hash -ne (Get-FileHash "$dir\$game").Hash){throw 'Game backup hash mismatch'}
}
if(!$LocalOnly -and (git remote get-url origin)){
 $env:GIT_TERMINAL_PROMPT='0'
 $env:GCM_INTERACTIVE='never'
 git push -u origin $branch
 if($LASTEXITCODE){throw "Check GitHub sign-in. Backup verified in $dir"}
 if((git ls-remote origin refs/heads/$branch).Split()[0] -ne (git rev-parse HEAD)){throw 'GitHub head could not be verified'}
}
Write-Host "Verified $dir"
