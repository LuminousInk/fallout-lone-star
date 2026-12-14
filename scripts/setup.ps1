param([switch]$Art)
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$bin=(New-Item -Type Directory -Path .tools -Force).FullName
function Install-VerifiedArchive($url,$hash,$dest,$cache) {
 $name=Split-Path $url -Leaf
 $archive=Join-Path $cache $name
 if (!(Test-Path $archive) -or (Get-FileHash $archive).Hash -ne $hash) {
   Write-Host "Downloading $name"
   curl.exe -fLsS --retry 2 --max-time 360 -o "$archive.part" $url
   if ($LASTEXITCODE -or (Get-FileHash "$archive.part").Hash -ne $hash) {throw "Failed download or verification $name"}
   Move-Item -LiteralPath "$archive.part" -Destination $archive -Force
 }
 if(Test-Path 'C:\Program Files\7-Zip\7z.exe'){
   & 'C:\Program Files\7-Zip\7z.exe' x -y -aoa "-o$dest" $archive | Out-Null
   if($LASTEXITCODE){throw "Extraction error $name"}
 }else{Expand-Archive $archive $dest -Force}
 Write-Host "Verified $name"
}
if($Art) {
 $cache=(New-Item -Type Directory -Force -Path 'D:\GameDev\Downloads').FullName
 $apps=(New-Item -Type Directory -Force -Path 'D:\GameDev\Tools').FullName
 Install-VerifiedArchive https://github.com/RodZill4/material-maker/releases/download/1.8/material_maker_1_8_windows.zip 4dc604a09b8f2143f429aaba42e0829a83137c4e8b0d91b79d610c542c5ee9ff "$apps\MaterialMaker" $cache
 Install-VerifiedArchive https://github.com/audacity/audacity/releases/download/Audacity-4.0.2/audacity-win-4.0.2-x86_64.7z 6f375602254672b4f0db959e8b1e6fd46a97462aeab85b7ff21e1e9d9a54c5b3 "$apps\Audacity" $cache
 $url='https://download.kde.org/stable/krita/5.3.5/krita-x64-5.3.5.zip'
 $digest=(curl.exe -fsSL "$url.sha256" | Select-Object -First 1).Split(' ')[0]
 if($digest -notmatch '^[0-9a-f]{64}$'){throw 'No KDE checksum'}
 Install-VerifiedArchive $url $digest "$apps\Krita" $cache
 return
}
$archives=@{
 'rojo-rbx/rojo/releases/download/v7.7.1/rojo-7.7.1-windows-x86_64.zip'='d4dfa3493a1613a43fc87312d6dac660d7c8bf38e6a99aa5dcd0d26154ba0b82'
 'lune-org/lune/releases/download/v0.11.2/lune-0.11.2-windows-x86_64.zip'='6d57c0becb358e5865abc60a5b8c442f4a48e3882439c6e7c39f24216b623790'
 'luau-lang/luau/releases/download/0.750/luau-windows.zip'='9b89613725cf6c665020f0bdb3feee5c9dbc7884aec78db92a38b7bc3419dba4'
 'JohnnyMorganz/StyLua/releases/download/v2.7.0/stylua-windows-x86_64.zip'='137708771affeb81cafae6f16fdc34c8c180a9948f7fb1782379bc46edc43c50'
 'JohnnyMorganz/luau-lsp/releases/download/1.71.0/luau-lsp-win64.zip'='161e790671463b39b2f5060df1846c2e7cb1caa62bb579d0e49c695045cf1693'
 'Kampfkarren/selene/releases/download/0.33.0/selene-0.33.0-windows.zip'='6f8f04a0958bc2a68ba7c2498db38395f31621c871d9a39a34d3d864e6b12795'
 'rojo-rbx/rokit/releases/download/v1.2.0/rokit-1.2.0-windows-x86_64.zip'='f9ba1704014ff67d51e8005f605955c7c26d2429a5312a9419dc477fc310e96d'
}
foreach($a in $archives.Keys){Install-VerifiedArchive "https://github.com/$a" $archives[$a] $bin $bin}
