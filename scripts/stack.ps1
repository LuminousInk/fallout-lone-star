# Optional development tools from Diego's stack. Local to this checkout.
$ErrorActionPreference='Stop'
$bin=(New-Item -ItemType Directory -Path (Join-Path $PSScriptRoot '../.tools') -Force).FullName
function Get-StackAsset([string]$address,[string]$target,[string]$digest){
    if(!(Test-Path -LiteralPath $target) -or (Get-FileHash -LiteralPath $target).Hash -ne $digest){
        curl.exe -fsSL --retry 3 --max-time 150 -o "$target.part" $address
        if($LASTEXITCODE -or (Get-FileHash -LiteralPath "$target.part").Hash -ne $digest){throw "Digest mismatch for $address"}
        Move-Item -LiteralPath "$target.part" -Destination $target -Force
    }
}
Get-StackAsset 'https://github.com/1Axen/blink/releases/download/v0.18.9/blink-windows-x86_64.tar.gz' "$bin/blink-0.18.9.tar.gz" 'db5e31ed9578c4bba37592765f5da2eb26f490770ff3021206e014ca8028b487'
tar.exe -xf "$bin/blink-0.18.9.tar.gz" -C $bin blink.exe
if($LASTEXITCODE){throw 'Blink extraction failed'}
Get-StackAsset 'https://github.com/pesde-pkg/pesde/releases/download/v0.7.6%2Bregistry.0.2.4/pesde-0.7.6-windows-x86_64.zip' "$bin/pesde-0.7.6.zip" '862dc1f822c016b336a37839e943d11eded56e7b1be8823ecea98f4cdb803656'
tar.exe -xf "$bin/pesde-0.7.6.zip" -C $bin pesde.exe
if($LASTEXITCODE){throw 'pesde extraction failed'}
& "$bin/blink.exe" --version
if($LASTEXITCODE){throw 'Blink failed'}
& "$bin/pesde.exe" --version
if($LASTEXITCODE){throw 'pesde failed'}
$cache=(New-Item -ItemType Directory -Force -Path "$bin/spr").FullName
foreach($row in @('spr.lua b92c60843a6dbff4f95c38879963fcaee52eb44b','LICENSE 80dc9a3e54325ad5fd6d2bad4a3c876b9bed76e3')){
    $name,$sha=$row -split ' '
    curl.exe -fsSL --retry 3 --max-time 60 "https://raw.githubusercontent.com/fraktality/spr/665be1721c2a85e5cdfd9d44888d85dfc920626a/$name" -o "$cache/$name"
    if($LASTEXITCODE -or (git hash-object --no-filters "$cache/$name") -ne $sha){throw "Unverified spr source $name"}
}
& "$bin/luau-compile.exe" --null "$cache/spr.lua"
if($LASTEXITCODE){throw 'spr failed to compile'}
