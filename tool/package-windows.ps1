$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$version = (Select-String -Path "$root/pubspec.yaml" -Pattern '^version: ([0-9A-Za-z.-]+)\+').Matches[0].Groups[1].Value
$source = Join-Path $root 'build/windows/x64/runner/Release'
$dist = Join-Path $root 'build/dist'
$target = Join-Path $dist "AegisVault-v$version-windows-x64.zip"
foreach ($name in @('aegis_vault.exe','flutter_windows.dll','data/app.so','data/icudtl.dat','data/flutter_assets','local_auth_windows_plugin.dll','flutter_secure_storage_windows_plugin.dll')) {
    if (!(Test-Path -LiteralPath (Join-Path $source $name))) { throw "Missing runtime component $name" }
}
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$crt = Get-ChildItem -Path "$vs/VC/Redist/MSVC/*/x64/Microsoft.VC*.CRT" -Directory | Sort-Object FullName -Descending | Select-Object -First 1
if (!$crt) { throw 'Install the Visual C++ x64 redistributable files with Visual Studio.' }
foreach ($dll in @('msvcp140.dll','vcruntime140.dll','vcruntime140_1.dll')) {
    Copy-Item -LiteralPath (Join-Path $crt.FullName $dll) -Destination $source
}
New-Item -Path $dist -ItemType Directory -Force | Out-Null
Compress-Archive -Path "$source/*" -DestinationPath $target -Force
$zip = [IO.Compression.ZipFile]::OpenRead($target)
try {
    foreach ($entry in $zip.Entries) {
        if ($entry.FullName -match '\.(db|aegis|pem|key|pfx|jks|bak)$') { throw 'Unexpected private file' }
    }
    if ($zip.Entries.Count -lt 9) { throw 'Incomplete archive' }
} finally { $zip.Dispose() }
Get-FileHash -Algorithm SHA256 -LiteralPath $target | Format-List
$compiler = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (Test-Path -LiteralPath $compiler) {
    & $compiler "/DAppVersion=$version" "$PSScriptRoot/windows.iss"
    if ($LASTEXITCODE -ne 0) { throw 'Installer compilation failed' }
}
