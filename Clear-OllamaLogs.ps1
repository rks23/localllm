# D:\Ollama\Clear-OllamaLogs.ps1
# Clean up old log files

$LogPath = "D:\Ollama\Logs"
$DaysToKeep = 7

Write-Host "Cleaning up logs older than $DaysToKeep days..." -ForegroundColor Yellow

$Files = Get-ChildItem -Path $LogPath -Recurse -File | 
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$DaysToKeep) }

if ($Files.Count -gt 0) {
    $Files | ForEach-Object {
        Write-Host "Deleting: $($_.Name)" -ForegroundColor Gray
        Remove-Item $_.FullName -Force
    }
    Write-Host "Deleted $($Files.Count) files." -ForegroundColor Green
} else {
    Write-Host "No old files to delete." -ForegroundColor Yellow
}

# Also clean up empty directories
Get-ChildItem -Path $LogPath -Directory -Recurse | 
    Where-Object { (Get-ChildItem $_.FullName -Recurse -File).Count -eq 0 } |
    Remove-Item -Force -Recurse