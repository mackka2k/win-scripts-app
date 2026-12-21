param(
    [string]$SpaceBefore = "",
    [string]$SpaceAfter = ""
)

try {
    $before = [int64]$SpaceBefore
    $after = [int64]$SpaceAfter
    $freed = $after - $before
    if ($freed -gt 1GB) {
        "{0:N2} GB" -f ($freed / 1GB)
    } elseif ($freed -gt 1MB) {
        "{0:N1} MB" -f ($freed / 1MB)
    } elseif ($freed -gt 0) {
        "{0:N0} KB" -f ($freed / 1KB)
    } else {
        "unknown"
    }
} catch {
    "unknown"
}
