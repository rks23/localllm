# D:\Ollama\Watch-OllamaHealth.ps1
# Health monitoring and auto-restart script

$OllamaPath = "D:\Ollama"
$LogPath = "$OllamaPath\Logs\health-monitor.log"
$CheckInterval = 300  # 5 minutes in seconds
$MaxRetries = 3
$AlertThreshold = 3   # Send alert after 3 consecutive failures

# Initialize
if (-not (Test-Path "$OllamaPath\Logs")) {
    New-Item -Path "$OllamaPath\Logs" -ItemType Directory -Force | Out-Null
}

$FailureCount = 0
$ConsecutiveFailures = 0

function Write-HealthLog {
    param([string]$Message, [string]$Level = "INFO")
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $LogMessage = "[$Timestamp] [$Level] $Message"
    Add-Content -Path $LogPath -Value $LogMessage
}

function Test-OllamaHealth {
    try {
        $Response = Invoke-RestMethod -Uri "http://localhost:11434/api/tags" `
            -Method GET -TimeoutSec 10
        return @{ Healthy = $true; Models = $Response.models.Count }
    } catch {
        return @{ Healthy = $false; Error = $_.Exception.Message }
    }
}

function Restart-OllamaServer {
    Write-HealthLog "Restarting Ollama server..." -Level "WARNING"
    
    # Stop existing processes
    Get-Process -Name "ollama" -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 5
    
    # Start server
    Start-Process -FilePath "powershell.exe" `
        -ArgumentList "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$OllamaPath\Start-OllamaServer.ps1`"" `
        -NoNewWindow
    
    Start-Sleep -Seconds 30  # Wait for startup
}

function Send-Alert {
    param([string]$Message)
    Write-HealthLog "ALERT: $Message" -Level "ALERT"
    
    # Example: Send email alert (configure your SMTP)
    # Send-MailMessage -From "ollama@$env:COMPUTERNAME" -To "admin@domain.com" `
    #     -Subject "Ollama Server Alert" -Body $Message -SmtpServer "smtp.server.com"
    
    # Example: Write to Windows Event Log
    Write-EventLog -LogName "Application" -Source "Ollama" `
        -EventId 1001 -EntryType Warning -Message $Message
}

Write-HealthLog "Starting Ollama health monitor..." -Level "INFO"
Write-HealthLog "Check interval: ${CheckInterval}s" -Level "INFO"

# Main monitoring loop
while ($true) {
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $Health = Test-OllamaHealth
    
    if ($Health.Healthy) {
        $ConsecutiveFailures = 0
        Write-HealthLog "✅ Health check passed. Models: $($Health.Models)" -Level "INFO"
    } else {
        $ConsecutiveFailures++
        Write-HealthLog "❌ Health check failed: $($Health.Error)" -Level "ERROR"
        
        if ($ConsecutiveFailures -ge $MaxRetries) {
            Write-HealthLog "Attempting auto-restart (attempt $FailureCount)..." -Level "WARNING"
            Restart-OllamaServer
            $FailureCount++
            
            if ($FailureCount -ge $AlertThreshold) {
                Send-Alert "Ollama server has failed $FailureCount times and required restart"
                $FailureCount = 0  # Reset after alert
            }
            
            $ConsecutiveFailures = 0
        }
    }
    
    # Log summary every hour
    if ((Get-Date).Minute -eq 0) {
        $Uptime = if (Test-Path "$OllamaPath\status.json") {
            $Status = Get-Content "$OllamaPath\status.json" | ConvertFrom-Json
            $StartTime = [DateTime]::Parse($Status.StartTime)
            ((Get-Date) - $StartTime).ToString("dd\.hh\:mm\:ss")
        } else { "Unknown" }
        
        Write-HealthLog "📊 Hourly summary - Uptime: $Uptime" -Level "INFO"
    }
    
    Start-Sleep -Seconds $CheckInterval
}