$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$versionPath = Join-Path $root "version.txt"
if (-not (Test-Path -LiteralPath $versionPath)) {
    throw "Не найден version.txt: $versionPath"
}

$version = (Get-Content -Raw -LiteralPath $versionPath).Trim()
if ([string]::IsNullOrWhiteSpace($version)) {
    throw "version.txt пустой."
}

$files = @(
    "Sex3.exe",
    "Sex3.pck",
    "Sex3.console.exe",
    "updater.ps1"
)

$entries = @()
foreach ($relative in $files) {
    $path = Join-Path $root $relative
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Не найден файл для манифеста: $relative"
    }
    $item = Get-Item -LiteralPath $path
    $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    $entries += [ordered]@{
        path = $relative
        sha256 = $hash
        size = $item.Length
    }
}

$releaseTag = if ($version.StartsWith("v")) { $version } else { "v$version" }
$manifest = [ordered]@{
    version = $version
    release_tag = $releaseTag
    files = $entries
}
$json = $manifest | ConvertTo-Json -Depth 5
$out = Join-Path $root "update_manifest.json"
[IO.File]::WriteAllText(
    $out,
    $json,
    (New-Object System.Text.UTF8Encoding($false))
)
Write-Host "Готово: $out"
