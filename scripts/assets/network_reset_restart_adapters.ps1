try {
    Get-NetAdapter -ErrorAction Stop |
        Where-Object { $_.Status -eq 'Up' } |
        Restart-NetAdapter -Confirm:$false -ErrorAction SilentlyContinue
} catch {
    # Ignore adapter restart errors on unsupported systems or permissions.
}
