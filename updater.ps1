param(
    [string]$Root = ""
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {
}
try {
    $OutputEncoding = [Console]::OutputEncoding = [Text.Encoding]::UTF8
} catch {
}

if ([string]::IsNullOrWhiteSpace($Root)) {
    $Root = (Get-Location).Path
}
$Root = [IO.Path]::GetFullPath($Root)
$RootWithSlash = $Root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
$Repo = "Teokonor/sex3_client"
$Branch = "main"
$RawBase = "https://raw.githubusercontent.com/$Repo/$Branch"
$ReleasesBase = "https://github.com/$Repo/releases/download"
$ExePath = Join-Path $Root "Sex3.exe"
$PckPath = Join-Path $Root "Sex3.pck"
$VersionPath = Join-Path $Root "version.txt"
$Stage = Join-Path $Root ".update_stage"

function Write-Info([string]$Text) {
    Write-Host $Text -ForegroundColor Cyan
}

function Write-Ok([string]$Text) {
    Write-Host $Text -ForegroundColor Green
}

function Write-Warn([string]$Text) {
    Write-Host $Text -ForegroundColor Yellow
}

function Get-RemoteText([string]$Path) {
    $url = $RawBase + "/" + $Path + "?nocache=" + [DateTime]::Now.Ticks
    $response = Invoke-WebRequest -UseBasicParsing -Uri $url -Headers @{
        "Cache-Control" = "no-cache"
    }
    return ([string]$response.Content).Trim()
}

function Get-ReleaseAssetUrl([string]$RelativePath) {
    $encodedParts = @()
    foreach ($part in ($RelativePath -split "/")) {
        $encodedParts += [Uri]::EscapeDataString($part)
    }
    return $ReleaseBase + "/" + ($encodedParts -join "/")
}

function Stop-Game {
    $running = Get-Process -ErrorAction SilentlyContinue | Where-Object {
        $_.ProcessName -like "Sex3*"
    }
    if ($null -ne $running) {
        Write-Info "Закрываю запущенную игру..."
        $running | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 700
    }
}

function Start-Game {
    if ((Test-Path -LiteralPath $ExePath) -and (Test-Path -LiteralPath $PckPath)) {
        Stop-Game
        Write-Ok "Запускаю игру..."
        Start-Process -FilePath $ExePath -WorkingDirectory $Root | Out-Null
        return $true
    }
    return $false
}

function Get-LocalVersion {
    if (-not (Test-Path -LiteralPath $VersionPath)) {
        return ""
    }
    return (Get-Content -Raw -LiteralPath $VersionPath).Trim()
}

try {
    $remoteVersion = Get-RemoteText "version.txt"
    if ([string]::IsNullOrWhiteSpace($remoteVersion)) {
        throw "На GitHub пустой version.txt."
    }

    $localVersion = Get-LocalVersion
    $filesMissing = (
        -not (Test-Path -LiteralPath $ExePath) -or
        -not (Test-Path -LiteralPath $PckPath)
    )

    if ($remoteVersion -eq $localVersion -and -not $filesMissing) {
        if (Start-Game) {
            exit 0
        }
        throw "Не найдены Sex3.exe или Sex3.pck."
    }

    $localLabel = "нет"
    if (-not [string]::IsNullOrWhiteSpace($localVersion)) {
        $localLabel = $localVersion
    }
    Write-Info "Доступна версия $remoteVersion (локально: $localLabel)."

    $manifestText = Get-RemoteText "update_manifest.json"
    $manifest = $manifestText | ConvertFrom-Json
    if ($null -eq $manifest -or $null -eq $manifest.files) {
        throw "Некорректный update_manifest.json."
    }

    $targetVersion = [string]$manifest.version
    if ([string]::IsNullOrWhiteSpace($targetVersion)) {
        $targetVersion = $remoteVersion
    }
    if ($targetVersion -ne $remoteVersion) {
        throw "Версия в update_manifest.json ($targetVersion) не совпадает с version.txt ($remoteVersion)."
    }

    $releaseTag = [string]$manifest.release_tag
    if ([string]::IsNullOrWhiteSpace($releaseTag)) {
        if ($targetVersion.StartsWith("v", [StringComparison]::OrdinalIgnoreCase)) {
            $releaseTag = $targetVersion
        } else {
            $releaseTag = "v$targetVersion"
        }
    }
    $ReleaseBase = $ReleasesBase + "/" + [Uri]::EscapeDataString($releaseTag)
    Write-Info "Источник файлов: GitHub Release $releaseTag."

    Stop-Game

    if (Test-Path -LiteralPath $Stage) {
        Remove-Item -LiteralPath $Stage -Recurse -Force
    }
    New-Item -ItemType Directory -Path $Stage -Force | Out-Null

    $toInstall = @()
    $fileIndex = 0
    foreach ($entry in @($manifest.files)) {
        $relative = [string]$entry.path
        if ([string]::IsNullOrWhiteSpace($relative)) {
            throw "В манифесте пустой путь к файлу."
        }

        $dest = [IO.Path]::GetFullPath((Join-Path $Root $relative))
        if (-not $dest.StartsWith($RootWithSlash, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Недопустимый путь в манифесте: $relative"
        }

        $expectedHash = ([string]$entry.sha256).ToLowerInvariant()
        if ([string]::IsNullOrWhiteSpace($expectedHash)) {
            throw "Для $relative не указан SHA256."
        }
        $expectedSize = [int64]$entry.size

        $currentHash = ""
        if (Test-Path -LiteralPath $dest) {
            $currentHash = (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash.ToLowerInvariant()
        }
        if ($currentHash -eq $expectedHash) {
            continue
        }

        Write-Info "Скачиваю $relative из релиза $releaseTag..."
        $fileIndex++
        $stageFile = Join-Path $Stage ("file_" + $fileIndex)
        $url = Get-ReleaseAssetUrl $relative
        try {
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $stageFile -Headers @{
                "Cache-Control" = "no-cache"
            }
        } catch {
            throw "Не удалось скачать $relative из релиза ${releaseTag} ($url): $($_.Exception.Message)"
        }

        $actualSize = (Get-Item -LiteralPath $stageFile).Length
        if ($expectedSize -gt 0 -and $actualSize -ne $expectedSize) {
            throw "Неверный размер $relative ($actualSize вместо $expectedSize)."
        }
        $actualHash = (Get-FileHash -LiteralPath $stageFile -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actualHash -ne $expectedHash) {
            throw "Неверная контрольная сумма $relative."
        }

        $toInstall += [pscustomobject]@{
            Path = $relative
            Dest = $dest
            StageFile = $stageFile
        }
    }

    if ($toInstall.Count -eq 0) {
        Write-Ok "Файлы уже актуальны."
    } else {
        $replaced = @()
        try {
            foreach ($item in $toInstall) {
                $backup = $item.Dest + ".bak"
                if (Test-Path -LiteralPath $backup) {
                    Remove-Item -LiteralPath $backup -Force
                }
                $hadOld = Test-Path -LiteralPath $item.Dest
                if ($hadOld) {
                    Move-Item -LiteralPath $item.Dest -Destination $backup -Force
                }
                try {
                    $parent = Split-Path -Parent $item.Dest
                    if (-not (Test-Path -LiteralPath $parent)) {
                        New-Item -ItemType Directory -Path $parent -Force | Out-Null
                    }
                    Move-Item -LiteralPath $item.StageFile -Destination $item.Dest -Force
                    $replaced += [pscustomobject]@{
                        Dest = $item.Dest
                        Backup = $backup
                        HadOld = $hadOld
                    }
                } catch {
                    if ($hadOld) {
                        Move-Item -LiteralPath $backup -Destination $item.Dest -Force -ErrorAction SilentlyContinue
                    }
                    throw
                }
            }
        } catch {
            foreach ($item in $replaced) {
                if ($item.HadOld -and (Test-Path -LiteralPath $item.Backup)) {
                    Move-Item -LiteralPath $item.Backup -Destination $item.Dest -Force -ErrorAction SilentlyContinue
                }
            }
            throw
        }
        foreach ($item in $replaced) {
            if (Test-Path -LiteralPath $item.Backup) {
                Remove-Item -LiteralPath $item.Backup -Force
            }
        }
    }

    Set-Content -LiteralPath $VersionPath -Value $targetVersion -NoNewline -Encoding ASCII
    if (Test-Path -LiteralPath $Stage) {
        Remove-Item -LiteralPath $Stage -Recurse -Force
    }

    Write-Ok "Обновление до версии $targetVersion завершено."
    if (Start-Game) {
        exit 0
    }
    throw "После обновления не найдены Sex3.exe или Sex3.pck."
} catch {
    Write-Warn ("Ошибка обновления: " + $_.Exception.Message)
    if (Test-Path -LiteralPath $Stage) {
        Remove-Item -LiteralPath $Stage -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (Start-Game) {
        Write-Warn "Запускаю текущую версию."
        exit 0
    }
    exit 1
}
