param(
    [int]$IntervalSeconds = 60,
    [int]$Pixels = 1
)
if ($IntervalSeconds -lt 1) { $IntervalSeconds = 1 }
Add-Type -AssemblyName System.Windows.Forms
Write-Host "Mouse jiggler active. Interval=${IntervalSeconds}s. Press Ctrl+C to stop."
try {
    while ($true) {
        $pos = [System.Windows.Forms.Cursor]::Position
        [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point(($pos.X + $Pixels), $pos.Y)
        Start-Sleep -Milliseconds 120
        [System.Windows.Forms.Cursor]::Position = $pos
        Start-Sleep -Seconds $IntervalSeconds
    }
} catch [System.Management.Automation.PipelineStoppedException] {
    # Ctrl+C
}
