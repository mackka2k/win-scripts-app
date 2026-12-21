param(
    [switch]$DryRun,
    [switch]$IncludeShortcuts,
    [switch]$Undo
)

# ── Undo Mode ──────────────────────────────────────────────
$manifestDir  = Join-Path ([Environment]::GetFolderPath('Desktop')) '.desktop_organizer'
$manifestFile = Join-Path $manifestDir 'last_organize.json'

if ($Undo) {
    if (-not (Test-Path $manifestFile)) {
        Write-Host "`n[!] No undo manifest found. Nothing to reverse." -ForegroundColor Yellow
        exit 0
    }
    $manifest = Get-Content $manifestFile -Raw | ConvertFrom-Json
    $restored = 0
    foreach ($entry in $manifest) {
        if (Test-Path $entry.To) {
            try {
                Move-Item -Path $entry.To -Destination $entry.From -Force -ErrorAction Stop
                Write-Host "[RESTORED] $($entry.Name)" -ForegroundColor Green
                $restored++
            } catch {
                Write-Host "[FAILED]   $($entry.Name): $_" -ForegroundColor Red
            }
        } else {
            Write-Host "[SKIP]     $($entry.Name) (file no longer exists)" -ForegroundColor DarkGray
        }
    }
    # Clean up empty category folders
    $desktopPath = [Environment]::GetFolderPath('Desktop')
    foreach ($entry in $manifest) {
        $folder = Split-Path $entry.To -Parent
        if ((Test-Path $folder) -and (Get-ChildItem $folder -Force | Measure-Object).Count -eq 0) {
            Remove-Item $folder -Force -ErrorAction SilentlyContinue
        }
    }
    Remove-Item $manifestFile -Force -ErrorAction SilentlyContinue
    Write-Host "`nRestored $restored file(s). Undo manifest cleared." -ForegroundColor Green
    exit 0
}

# ── Category Definitions ───────────────────────────────────
$categories = [ordered]@{
    'Images'      = @('.jpg','.jpeg','.png','.gif','.bmp','.webp','.svg','.ico',
                       '.psd','.ai','.tif','.tiff','.raw','.cr2','.nef','.heic','.avif')
    'Documents'   = @('.pdf','.doc','.docx','.txt','.rtf','.odt','.ods',
                       '.xlsx','.xls','.pptx','.ppt','.csv','.epub','.md','.tex','.log')
    'Media'       = @('.mp3','.wav','.mp4','.mkv','.mov','.avi','.flac','.aac','.ogg',
                       '.wma','.wmv','.webm','.m4a','.m4v','.flv','.3gp')
    'Archives'    = @('.zip','.rar','.7z','.tar','.gz','.bz2','.xz','.iso','.cab')
    'Code'        = @('.py','.js','.ts','.html','.css','.bat','.ps1','.sh','.cpp','.c',
                       '.h','.cs','.java','.go','.rs','.rb','.php','.sql',
                       '.json','.xml','.yaml','.yml','.toml','.ini','.cfg','.conf')
    'Installers'  = @('.exe','.msi','.msix','.appx','.appxbundle')
    'Fonts'       = @('.ttf','.otf','.woff','.woff2','.eot')
    'Torrents'    = @('.torrent','.magnet')
    '3D Models'   = @('.stl','.obj','.fbx','.blend','.3ds','.dae','.gltf','.glb')
    'Databases'   = @('.db','.sqlite','.sqlite3','.mdb','.accdb')
}

if ($IncludeShortcuts) {
    $categories['Shortcuts'] = @('.lnk','.url')
}

# ── Gather Files ───────────────────────────────────────────
$desktopPaths = @(
    [Environment]::GetFolderPath('Desktop'),
    'C:\Users\Public\Desktop'
)
$userDesktop = [Environment]::GetFolderPath('Desktop')

# Folders created by this script (so we don't move them into themselves)
$categoryNames = $categories.Keys | ForEach-Object { $_ }
$categoryNames += 'Misc'

$allFiles = @()
foreach ($path in $desktopPaths) {
    if (Test-Path $path) {
        $allFiles += Get-ChildItem -Path $path -File -ErrorAction SilentlyContinue |
            Where-Object {
                $_.Name -ne 'desktop.ini' -and
                $_.Directory.Name -notin $categoryNames
            }
    }
}

# Filter out shortcuts unless explicitly included
if (-not $IncludeShortcuts) {
    $shortcutCount = ($allFiles | Where-Object { $_.Extension -in @('.lnk','.url') }).Count
    $allFiles = $allFiles | Where-Object { $_.Extension -notin @('.lnk','.url') }
    if ($shortcutCount -gt 0) {
        Write-Host "[INFO] Skipping $shortcutCount shortcut(s) (use -IncludeShortcuts to include)" -ForegroundColor DarkGray
    }
}

if ($allFiles.Count -eq 0) {
    Write-Host "`nDesktop is already clean! No files to organize." -ForegroundColor Green
    exit 0
}

# ── Preview / Summary ─────────────────────────────────────
$plan = @{}
foreach ($file in $allFiles) {
    $ext   = $file.Extension.ToLower()
    $dest  = 'Misc'
    foreach ($cat in $categories.Keys) {
        if ($categories[$cat] -contains $ext) {
            $dest = $cat
            break
        }
    }
    if (-not $plan.ContainsKey($dest)) { $plan[$dest] = @() }
    $plan[$dest] += $file
}

Write-Host "`n  Category         Files" -ForegroundColor White
Write-Host "  ────────────────────────" -ForegroundColor DarkGray
foreach ($cat in ($plan.Keys | Sort-Object)) {
    $count = $plan[$cat].Count
    $label = $cat.PadRight(18)
    Write-Host "  $label $count" -ForegroundColor Cyan
}
$totalFiles = $allFiles.Count
$totalSize  = ($allFiles | Measure-Object -Property Length -Sum).Sum
$sizeLabel  = if ($totalSize -gt 1GB) { '{0:N2} GB' -f ($totalSize/1GB) }
              elseif ($totalSize -gt 1MB) { '{0:N1} MB' -f ($totalSize/1MB) }
              else { '{0:N0} KB' -f ($totalSize/1KB) }
Write-Host "  ────────────────────────" -ForegroundColor DarkGray
Write-Host "  Total: $totalFiles files ($sizeLabel)" -ForegroundColor White

if ($DryRun) {
    Write-Host "`n  [DRY RUN] No files were moved. Here's what would happen:`n" -ForegroundColor Yellow
    foreach ($cat in ($plan.Keys | Sort-Object)) {
        foreach ($file in $plan[$cat]) {
            Write-Host "  [WOULD MOVE] $($file.Name) -> $cat/" -ForegroundColor DarkYellow
        }
    }
    exit 0
}

# ── Move Files ─────────────────────────────────────────────
Write-Host ""
$moveCount = 0
$moveLog   = @()

foreach ($cat in ($plan.Keys | Sort-Object)) {
    $targetDir = Join-Path $userDesktop $cat
    if (-not (Test-Path $targetDir)) {
        $null = New-Item -Path $targetDir -ItemType Directory
    }

    foreach ($file in $plan[$cat]) {
        # Handle duplicates: append (1), (2), etc. instead of overwriting
        $destPath = Join-Path $targetDir $file.Name
        if (Test-Path $destPath) {
            $baseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
            $ext      = $file.Extension
            $counter  = 1
            do {
                $destPath = Join-Path $targetDir "$baseName ($counter)$ext"
                $counter++
            } while (Test-Path $destPath)
            $renamed = Split-Path $destPath -Leaf
            Write-Host "[RENAMED] $($file.Name) -> $renamed (duplicate)" -ForegroundColor DarkYellow
        }

        try {
            $fromPath = $file.FullName
            Move-Item -Path $fromPath -Destination $destPath -Force -ErrorAction Stop
            Write-Host "[MOVED]   $($file.Name) -> $cat/" -ForegroundColor Cyan
            $moveLog += [PSCustomObject]@{
                Name = $file.Name
                From = $fromPath
                To   = $destPath
            }
            $moveCount++
        } catch {
            Write-Host "[FAILED]  $($file.Name): $_" -ForegroundColor Red
        }
    }
}

# ── Save Undo Manifest ────────────────────────────────────
if ($moveCount -gt 0) {
    if (-not (Test-Path $manifestDir)) {
        $null = New-Item -Path $manifestDir -ItemType Directory -Force
        # Hide the manifest folder
        (Get-Item $manifestDir -Force).Attributes = 'Hidden'
    }
    $moveLog | ConvertTo-Json -Depth 3 | Set-Content -Path $manifestFile -Encoding UTF8
}

Write-Host "`nOrganized $moveCount file(s) into $(($plan.Keys | Measure-Object).Count) categories." -ForegroundColor Green
