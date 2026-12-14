# Optional portable toolchain for offline rendering. No system installs.
$ErrorActionPreference='Stop'
$bin=(New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '../.tools')).FullName
$name='go1.27.5.windows-amd64.zip'
$expected='d32fac0b088b92c35df5c230fd5e8a71f3b68c5196c5c53dd349cbcb989e1847'
if(!(Test-Path -LiteralPath "$bin/$name") -or (Get-FileHash -LiteralPath "$bin/$name").Hash -ne $expected){
    curl.exe --fail --silent --show-error --location --proto '=https' --max-time 180 --retry 2 "https://go.dev/dl/$name" -o "$bin/$name.part"
    if($LASTEXITCODE -or (Get-FileHash -LiteralPath "$bin/$name.part").Hash -ne $expected){throw 'Go archive verification failed'}
    Move-Item -LiteralPath "$bin/$name.part" -Destination "$bin/$name" -Force
}
tar.exe -xf "$bin/$name" -C $bin
if($LASTEXITCODE){throw 'Cannot unpack Go'}
$env:GOTOOLCHAIN='local'
& "$bin/go/bin/go.exe" version
if($LASTEXITCODE){throw 'Portable compiler unavailable'}
