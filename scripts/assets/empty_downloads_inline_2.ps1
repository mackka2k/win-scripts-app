param(
    [string]$Mode = 'All',       # All, Age, LargeFiles, Types
    [int]$Days = 30,
    [int]$SizeMB = 100,
    [string]$TypeSelection = ''
)

$downloadsPath = Join-Path $env:USERPROFILE 'Downloads'
if (-not (Test-Path $downloadsPath)) {
    Write-Host "[!] Downloads folder not found: $downloadsPath" -ForegroundColor Red
    exit 1
}

# ── Type category definitions ──
$typeCategories = @{
    '1' = @('.exe', '.msi', '.msix', '.appx', '.appxbundle')
    '2' = @('.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz', '.iso', '.cab')
    '3' = @('.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp', '.svg', '.ico', '.tif', '.tiff', '.heic', '.avif')
    '4' = @('.mp4', '.mkv', '.avi', '.mov', '.webm', '.wmv', '.flv', '.m4v', '.3gp')
    '5' = @('.pdf', '.doc', '.docx', '.txt', '.rtf', '.xlsx', '.xls', '.pptx', '.ppt', '.csv', '.odt', '.ods')
    '6' = @('.tmp', '.crdownload', '.partial', '.download', '.temp', '.bak', '.old', '.log')
}

# ── Gather target files ──
$allFiles = Get-ChildItem -Path $downloadsPath -Recurse -File -ErrorAction SilentlyContinue

switch ($Mode) {
    'All' {
        $targets = $allFiles
        $desc = "all files"
    }
    'Age' {
        $cutoff = (Get-Date).AddDays(-$Days)
        $targets = $allFiles | Where-Object { $_.LastWriteTime -lt $cutoff }
        $desc = "files older than $Days days"
    }
    'LargeFiles' {
        $threshold = $SizeMB * 1MB
        $targets = $allFiles | Where-Object { $_.Length -gt $threshold }
        $desc = "files larger than $SizeMB MB"
    }
    'Types' {
        $extensions = @()
        foreach ($char in $TypeSelection.ToCharArray()) {
            $key = [string]$char
            if ($typeCategories.ContainsKey($key)) {
                $extensions += $typeCategories[$key]
            }
        }
        if ($extensions.Count -eq 0) {
            Write-Host "[!] No valid type categories selected." -ForegroundColor Yellow
            exit 0
        }
        $targets = $allFiles | Where-Object { $extensions -contains $_.Extension.ToLower() }
        $desc = "files matching selected types"
    }
    default {
        Write-Host "[!] Unknown mode: $Mode" -ForegroundColor Red
        exit 1
    }
}

if (-not $targets -or $targets.Count -eq 0) {
    Write-Host "`nNo $desc found. Downloads folder is clean!" -ForegroundColor Green
    exit 0
}

# ── Preview ──
$totalSize = ($targets | Measure-Object -Property Length -Sum).Sum
$sizeLabel = if ($totalSize -gt 1GB) { '{0:N2} GB' -f ($totalSize / 1GB) }
             elseif ($totalSize -gt 1MB) { '{0:N1} MB' -f ($totalSize / 1MB) }
             else { '{0:N0} KB' -f ($totalSize / 1KB) }

Write-Host "`nFound $($targets.Count) $desc ($sizeLabel)" -ForegroundColor White
Write-Host ""

# ── Delete ──
$deleted = 0
$failCount = 0
$freedBytes = 0

foreach ($file in $targets) {
    try {
        $size = $file.Length
        Remove-Item -Path $file.FullName -Force -ErrorAction Stop
        $deleted++
        $freedBytes += $size

        # Show individual files only when count is manageable
        if ($targets.Count -le 50) {
            $sizeStr = if ($size -gt 1MB) { '{0:N1} MB' -f ($size / 1MB) }
                       elseif ($size -gt 1KB) { '{0:N0} KB' -f ($size / 1KB) }
                       else { "$size B" }
            Write-Host "[DELETED] $($file.Name) ($sizeStr)" -ForegroundColor Cyan
        }
    } catch {
        $failCount++
        if ($targets.Count -le 50) {
            Write-Host "[FAILED]  $($file.Name): $_" -ForegroundColor Red
        }
    }
}

# Clean up empty subdirectories left behind
$emptyDirs = Get-ChildItem -Path $downloadsPath -Recurse -Directory -ErrorAction SilentlyContinue |
    Sort-Object { $_.FullName.Length } -Descending |
    Where-Object { (Get-ChildItem $_.FullName -Force -ErrorAction SilentlyContinue | Measure-Object).Count -eq 0 }

$dirsRemoved = 0
foreach ($dir in $emptyDirs) {
    try {
        Remove-Item $dir.FullName -Force -ErrorAction Stop
        $dirsRemoved++
    } catch { }
}

# ── Summary ──
$freedLabel = if ($freedBytes -gt 1GB) { '{0:N2} GB' -f ($freedBytes / 1GB) }
              elseif ($freedBytes -gt 1MB) { '{0:N1} MB' -f ($freedBytes / 1MB) }
              else { '{0:N0} KB' -f ($freedBytes / 1KB) }

Write-Host ""
Write-Host "Deleted $deleted file(s), freed $freedLabel" -ForegroundColor Green
if ($dirsRemoved -gt 0) {
    Write-Host "Removed $dirsRemoved empty subfolder(s)" -ForegroundColor DarkGray
}
if ($failCount -gt 0) {
    Write-Host "Failed to delete $failCount file(s) (may be in use)" -ForegroundColor Yellow
}
