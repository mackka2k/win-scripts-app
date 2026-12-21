param(
    [string]$ScanPath,
    [int]$Delete = 1   # 1 = preview only, 2 = delete
)

if (-not (Test-Path $ScanPath)) {
    Write-Host "[!] Path not found: $ScanPath" -ForegroundColor Red
    exit 1
}

# Directories to never touch (system-critical or hidden by design)
$excludePatterns = @(
    '\.git$',
    '\.svn$',
    '\.hg$',
    '\.vs$',
    '\.vscode$',
    '\.idea$',
    '__pycache__',
    'node_modules',
    '\$Recycle\.Bin',
    'System Volume Information',
    'AppData\\Local\\Packages',
    'WindowsApps'
)

Write-Host "Scanning: $ScanPath" -ForegroundColor White
Write-Host ""

# Get all directories, deepest first (so children are processed before parents)
$allDirs = Get-ChildItem -Path $ScanPath -Directory -Recurse -Force -ErrorAction SilentlyContinue |
    Sort-Object { $_.FullName.Length } -Descending

$emptyDirs = @()
foreach ($dir in $allDirs) {
    # Skip excluded directories
    $skip = $false
    foreach ($pattern in $excludePatterns) {
        if ($dir.FullName -match $pattern) {
            $skip = $true
            break
        }
    }
    if ($skip) { continue }

    # Check if truly empty (no files, no subdirectories, ignoring desktop.ini and thumbs.db)
    $contents = Get-ChildItem $dir.FullName -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notin @('desktop.ini', 'Thumbs.db') }

    if (($contents | Measure-Object).Count -eq 0) {
        $emptyDirs += $dir
    }
}

if ($emptyDirs.Count -eq 0) {
    Write-Host "No empty folders found! Everything is clean." -ForegroundColor Green
    exit 0
}

Write-Host "Found $($emptyDirs.Count) empty folder(s):" -ForegroundColor Yellow
Write-Host ""

if ($Delete -eq 1) {
    # Preview mode
    foreach ($dir in $emptyDirs) {
        $relative = $dir.FullName.Replace($ScanPath, '').TrimStart('\')
        Write-Host "  [EMPTY] $relative" -ForegroundColor DarkGray
    }
    Write-Host ""
    Write-Host "Preview only. No folders were deleted." -ForegroundColor Yellow
    Write-Host "Run again and select 'Delete all' to remove them." -ForegroundColor DarkGray
} else {
    # Delete mode
    $deleted = 0
    $failed  = 0
    foreach ($dir in $emptyDirs) {
        $relative = $dir.FullName.Replace($ScanPath, '').TrimStart('\')
        try {
            # Also remove desktop.ini / Thumbs.db that we ignored for emptiness check
            Get-ChildItem $dir.FullName -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
            Remove-Item $dir.FullName -Force -Recurse -ErrorAction Stop
            Write-Host "  [DELETED] $relative" -ForegroundColor Cyan
            $deleted++
        } catch {
            Write-Host "  [FAILED]  $relative (access denied or in use)" -ForegroundColor Red
            $failed++
        }
    }
    Write-Host ""
    Write-Host "Deleted $deleted folder(s)." -ForegroundColor Green
    if ($failed -gt 0) {
        Write-Host "Failed to delete $failed folder(s)." -ForegroundColor Yellow
    }
}
