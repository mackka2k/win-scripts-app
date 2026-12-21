# Analyze Downloads folder and display summary with breakdown by type
$downloadsPath = Join-Path $env:USERPROFILE 'Downloads'

if (-not (Test-Path $downloadsPath)) {
    Write-Host "Downloads folder not found!" -ForegroundColor Red
    exit 1
}

$files   = Get-ChildItem -Path $downloadsPath -Recurse -File -ErrorAction SilentlyContinue
$folders = Get-ChildItem -Path $downloadsPath -Recurse -Directory -ErrorAction SilentlyContinue

$totalSize = ($files | Measure-Object -Property Length -Sum).Sum
$sizeLabel = if ($totalSize -gt 1GB) { '{0:N2} GB' -f ($totalSize / 1GB) }
             elseif ($totalSize -gt 1MB) { '{0:N1} MB' -f ($totalSize / 1MB) }
             else { '{0:N0} KB' -f ($totalSize / 1KB) }

Write-Host "  Location:    " -NoNewline
Write-Host $downloadsPath -ForegroundColor Cyan
Write-Host "  Files:       " -NoNewline
Write-Host "$($files.Count)" -ForegroundColor Yellow
Write-Host "  Folders:     " -NoNewline
Write-Host "$($folders.Count)" -ForegroundColor Yellow
Write-Host "  Total Size:  " -NoNewline

if ($totalSize -gt 1GB) {
    Write-Host $sizeLabel -ForegroundColor Red
} else {
    Write-Host $sizeLabel -ForegroundColor Yellow
}

if ($files.Count -eq 0) { exit 0 }

# Breakdown by category
$categories = [ordered]@{
    'Installers' = @('.exe','.msi','.msix','.appx')
    'Archives'   = @('.zip','.rar','.7z','.tar','.gz','.iso','.cab')
    'Images'     = @('.jpg','.jpeg','.png','.gif','.bmp','.webp','.svg','.ico','.heic')
    'Videos'     = @('.mp4','.mkv','.avi','.mov','.webm','.wmv','.flv')
    'Audio'      = @('.mp3','.wav','.flac','.aac','.ogg','.wma','.m4a')
    'Documents'  = @('.pdf','.doc','.docx','.txt','.rtf','.xlsx','.pptx','.csv')
    'Temp/Junk'  = @('.tmp','.crdownload','.partial','.download','.bak','.log')
}

Write-Host ""
Write-Host "  Breakdown:" -ForegroundColor White
$otherCount = 0; $otherSize = 0
$matchedFiles = @()

foreach ($cat in $categories.Keys) {
    $matched = $files | Where-Object { $categories[$cat] -contains $_.Extension.ToLower() }
    if ($matched.Count -gt 0) {
        $matchedFiles += $matched
        $catSize = ($matched | Measure-Object -Property Length -Sum).Sum
        $catLabel = if ($catSize -gt 1GB) { '{0:N2} GB' -f ($catSize / 1GB) }
                    elseif ($catSize -gt 1MB) { '{0:N1} MB' -f ($catSize / 1MB) }
                    else { '{0:N0} KB' -f ($catSize / 1KB) }
        $padCat = $cat.PadRight(13)
        Write-Host "    $padCat " -NoNewline
        Write-Host "$($matched.Count) files" -ForegroundColor DarkCyan -NoNewline
        Write-Host " ($catLabel)"
    }
}

$other = $files | Where-Object { $_ -notin $matchedFiles }
if ($other.Count -gt 0) {
    $otherSize = ($other | Measure-Object -Property Length -Sum).Sum
    $otherLabel = if ($otherSize -gt 1GB) { '{0:N2} GB' -f ($otherSize / 1GB) }
                  elseif ($otherSize -gt 1MB) { '{0:N1} MB' -f ($otherSize / 1MB) }
                  else { '{0:N0} KB' -f ($otherSize / 1KB) }
    Write-Host "    Other          " -NoNewline
    Write-Host "$($other.Count) files" -ForegroundColor DarkCyan -NoNewline
    Write-Host " ($otherLabel)"
}

# Show oldest and newest file
$oldest = $files | Sort-Object LastWriteTime | Select-Object -First 1
$newest = $files | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Host ""
Write-Host "  Oldest file: " -NoNewline
Write-Host "$($oldest.Name) ($($oldest.LastWriteTime.ToString('yyyy-MM-dd')))" -ForegroundColor DarkGray
Write-Host "  Newest file: " -NoNewline
Write-Host "$($newest.Name) ($($newest.LastWriteTime.ToString('yyyy-MM-dd')))" -ForegroundColor DarkGray

# Count files older than common thresholds
$now = Get-Date
$old7  = ($files | Where-Object { $_.LastWriteTime -lt $now.AddDays(-7) }).Count
$old30 = ($files | Where-Object { $_.LastWriteTime -lt $now.AddDays(-30) }).Count
$old90 = ($files | Where-Object { $_.LastWriteTime -lt $now.AddDays(-90) }).Count

Write-Host ""
Write-Host "  Age breakdown:  >7d: $old7  |  >30d: $old30  |  >90d: $old90" -ForegroundColor DarkGray
