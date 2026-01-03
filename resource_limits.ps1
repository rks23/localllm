# Create resource limiter on D: drive for each server
$limiterScript = @"
`$processName = "ollama_llama_server"
`$cpuLimit = 50
`$maxCores = 16  # 50% of 32 cores

while (`$true) {
    `$processes = Get-Process `$processName -ErrorAction SilentlyContinue
    if (`$processes) {
        `$processes | ForEach-Object {
            # Set affinity to first 16 cores (0xFFFF in hex = first 16 bits)
            `$_.ProcessorAffinity = 0xFFFF
        }
    }
    Start-Sleep -Seconds 30
}
"@

$limiterScript | Out-File -FilePath "D:\ollama\limit-resources.ps1" -Encoding UTF8

# Create scheduled task to run on startup
$action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File D:\ollama\limit-resources.ps1"
$trigger = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
Register-ScheduledTask -TaskName "OllamaResourceLimiter" -Action $action -Trigger $trigger -Principal $principal