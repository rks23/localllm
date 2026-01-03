# D:\Ollama\Register-OllamaStartupTask.ps1
# Register Ollama as a Task Scheduler startup task

#Requires -RunAsAdministrator

$TaskName = "OllamaServerStartup"
$ScriptPath = "D:\Ollama\Start-OllamaServer.ps1"
$LogPath = "D:\Ollama\Logs\TaskScheduler.log"

Write-Host "Creating Task Scheduler startup task..." -ForegroundColor Yellow

# Delete existing task if it exists
if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    Write-Host "Removed existing task: $TaskName" -ForegroundColor Yellow
}

# Create task action
$Action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""

# Create task trigger (on system startup, delay 1 minute)
$Trigger = New-ScheduledTaskTrigger -AtStartup
$Trigger.Delay = "PT1M"

# Create task settings
$Settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -RestartInterval (New-TimeSpan -Minutes 1) `
    -RestartCount 3 `
    -ExecutionTimeLimit (New-TimeSpan -Days 365) `
    -MultipleInstances IgnoreNew

# Create task principal (run as SYSTEM)
$Principal = New-ScheduledTaskPrincipal `
    -UserId "SYSTEM" `
    -LogonType ServiceAccount `
    -RunLevel Highest

# Register the task
$Task = New-ScheduledTask `
    -Action $Action `
    -Trigger $Trigger `
    -Settings $Settings `
    -Principal $Principal

Register-ScheduledTask -TaskName $TaskName -InputObject $Task

Write-Host "✅ Task created: $TaskName" -ForegroundColor Green
Write-Host "   Trigger: System Startup (delayed 1 minute)" -ForegroundColor Gray
Write-Host "   Runs as: SYSTEM" -ForegroundColor Gray
Write-Host ""
Write-Host "Management Commands:" -ForegroundColor Magenta
Write-Host "  Run now:    Start-ScheduledTask -TaskName `"$TaskName`"" -ForegroundColor White
Write-Host "  Stop:       Stop-ScheduledTask -TaskName `"$TaskName`"" -ForegroundColor White
Write-Host "  Status:     Get-ScheduledTask -TaskName `"$TaskName`"" -ForegroundColor White
Write-Host "  Delete:     Unregister-ScheduledTask -TaskName `"$TaskName`" -Confirm:`$false" -ForegroundColor White