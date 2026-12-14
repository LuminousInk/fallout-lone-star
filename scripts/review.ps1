param([string]$Focus = 'Opening tutorial, game feel, campaign choices, persistence and writing', [switch]$Wait)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$t3 = Join-Path $env:USERPROFILE '.local\bin\t3.cmd'
if (!(Test-Path -LiteralPath $t3)) { throw 'Local T3 CLI unavailable. Continue independent verification.' }
$hour = Get-Date -Format 'yyyy-MM-dd-HH'
$head = git rev-parse --short HEAD
New-Item -ItemType Directory -Force -Path .private\reviews | Out-Null
$marker = ".private\reviews\$hour.txt"
if (Test-Path -LiteralPath $marker) {
 $id = (Get-Content -LiteralPath $marker -First 1)
} else {
 $task = @"
Independent, read-only review of the active private Roblox game at $head including uncommitted workspace changes. Inspect the local source and latest progress notes. Focus on $Focus. Do not write or execute code, contact anyone, use cloud resources, post commits or make edits. Reply in 300 words at most with 2 specific high-impact findings, file references, and report any writing issues after reading the project writing instructions and applying the avoid-ai-writing skill in .private/avoid-ai-writing/SKILL.md. The Brazos Scorch in North-Central Texas, 2294. Follow docs/BRAZOS-73H.md and the latest supplied build spec. Start with a wreck, no power, no water or settlers. Dead oil field, fixed engine, visible repair. No plot spoilers before looting orders following wave 50. Victory on day 60. Avoid instructions about real arms, science or machinery. The lead will judge your suggestions independently.
"@
 $task = $task -replace '\r?\n',' '
 $raw = & $t3 thread start "$PWD" $task --title "Lone Star review $hour" --provider claudeAgent --model claude-sonnet-5-5 --json
 if ($LASTEXITCODE) { throw 'Claude review could not be started' }
 $id = [regex]::Match(($raw -join ' '),'mcp:[0-9a-fA-F-]{36}').Value
 if (!$id) { throw 'T3 did not return a review thread id' }
 Set-Content -LiteralPath $marker -Value $id -Encoding utf8
}
if ($id -notmatch '^mcp:[0-9a-fA-F-]{36}$') {throw 'Invalid review id'}
$limit = (Get-Date).AddMinutes(4)
do {
 $data = & $t3 thread show $id --messages 5 --json | ConvertFrom-Json
 if ($data.thread.status -eq 'completed') {
  $reply = $data.messages | Where-Object role -eq 'assistant' | Select-Object -Last 1 -ExpandProperty text
  if ($reply) { $reply | Set-Content -LiteralPath ".private\reviews\$hour.md" -Encoding utf8; Write-Output $reply; return }
 }
 if (!$Wait -or $data.thread.status -in @('failed','error','interrupted')) { break }
 Start-Sleep -Seconds 8
} while ((Get-Date) -lt $limit)
Write-Output "T3 review $id is $($data.thread.status). Run this script again within the hour to read it."
