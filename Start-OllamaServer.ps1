# D:\Ollama\Start-OllamaServer.ps1
# Windows Server 2022 Ollama Startup Script

#region Configuration
$OllamaPath = "D:\Ollama"
$LogPath = "$OllamaPath\Logs"
$ServerName = $env:COMPUTERNAME
$DateTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
#endregion

#region Functions
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $LogMessage = "[$Timestamp] [$Level] $Message"
    Add-Content -Path "$LogPath\ollama-server.log" -Value $LogMessage
    Write-Host $LogMessage
}

function Test-OllamaEndpoint {
    try {
        $Response = Invoke-RestMethod -Uri "http://localhost:11434/api/tags" `
            -Method GET -TimeoutSec 5 -ErrorAction Stop
        return $true
    } catch {
        return $false
    }
}

function Stop-OllamaProcesses {
    Write-Log "Stopping any existing Ollama processes..."
    Get-Process -Name "ollama" -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2
    
    # Kill processes on port 11434
    $PortProcess = Get-NetTCPConnection -LocalPort 11434 -ErrorAction SilentlyContinue | 
        Select-Object -ExpandProperty OwningProcess -Unique
    if ($PortProcess) {
        Stop-Process -Id $PortProcess -Force
        Start-Sleep -Seconds 2
    }
}
#endregion

#region Main Execution
try {
    # Initialize
    Clear-Host
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "   OLLAMA AI SERVER STARTUP SCRIPT" -ForegroundColor Yellow
    Write-Host "   Windows Server 2022" -ForegroundColor Gray
    Write-Host "   Server: $ServerName" -ForegroundColor Gray
    Write-Host "   Time: $DateTime" -ForegroundColor Gray
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""

    # Create directories
    if (-not (Test-Path $LogPath)) {
        New-Item -Path $LogPath -ItemType Directory -Force | Out-Null
    }

    Write-Log "Starting Ollama Server startup sequence..."

    # Set environment variables (50% of 32 cores = 16 cores)
    Write-Log "Setting resource limits..."
    $env:OLLAMA_NUM_PARALLEL = 16
    $env:OLLAMA_MAX_LOADED_MODELS = 3
    $env:OLLAMA_GPU_LAYERS = 0
    $env:OLLAMA_KEEP_ALIVE = "15m"
    $env:OLLAMA_MODEL_LOAD_TIMEOUT = "10m"

    # Set persistent environment variables
    [System.Environment]::SetEnvironmentVariable("OLLAMA_NUM_PARALLEL", "16", "Machine")
    [System.Environment]::SetEnvironmentVariable("OLLAMA_MAX_LOADED_MODELS", "3", "Machine")

    # Add to PATH if not present
    $CurrentPath = [System.Environment]::GetEnvironmentVariable("PATH", "Machine")
    if ($CurrentPath -notlike "*$OllamaPath*") {
        [System.Environment]::SetEnvironmentVariable("PATH", "$CurrentPath;$OllamaPath", "Machine")
    }

    # Stop existing processes
    Stop-OllamaProcesses

    # Start Ollama server
    Write-Log "Starting Ollama Server with limits: CPU=16 cores, Max Models=3"
    $ProcessInfo = New-Object System.Diagnostics.ProcessStartInfo
    $ProcessInfo.FileName = "ollama.exe"
    $ProcessInfo.Arguments = "serve"
    $ProcessInfo.RedirectStandardOutput = $true
    $ProcessInfo.RedirectStandardError = $true
    $ProcessInfo.UseShellExecute = $false
    $ProcessInfo.CreateNoWindow = $true

    $Process = New-Object System.Diagnostics.Process
    $Process.StartInfo = $ProcessInfo
    $Process.Start() | Out-Null

    # Save process ID
    $ProcessId = $Process.Id
    Write-Log "Ollama process started with PID: $ProcessId"
    $ProcessId | Out-File "$OllamaPath\ollama.pid"

    # Wait for server to initialize
    Write-Log "Waiting for server to initialize..."
    $MaxWait = 30
    $WaitCount = 0
    $ServerReady = $false

    while ($WaitCount -lt $MaxWait -and -not $ServerReady) {
        Start-Sleep -Seconds 2
        $WaitCount += 2
        
        if (Test-OllamaEndpoint) {
            $ServerReady = $true
            Write-Log "Server ready after ${WaitCount} seconds" -Level "SUCCESS"
        } else {
            Write-Log "Waiting for server... (${WaitCount}s)" -Level "DEBUG"
        }
    }

    if ($ServerReady) {
        # Get server info
        $Models = Invoke-RestMethod -Uri "http://localhost:11434/api/tags" -TimeoutSec 5
        
        Write-Log "========================================" -Level "SUCCESS"
        Write-Log "✅ OLLAMA SERVER STARTED SUCCESSFULLY" -Level "SUCCESS"
        Write-Log "   Endpoint: http://localhost:11434" -Level "INFO"
        Write-Log "   Endpoint: http://$ServerName`:11434" -Level "INFO"
        Write-Log "   PID: $ProcessId" -Level "INFO"
        Write-Log "   Available Models: $($Models.models.Count)" -Level "INFO"
        
        # List models
        foreach ($Model in $Models.models) {
            Write-Log "     - $($Model.name)" -Level "INFO"
        }
        
        Write-Log "========================================" -Level "SUCCESS"
        
        # Create success marker
        @{
            Status = "Running"
            StartTime = $DateTime
            PID = $ProcessId
            Endpoint = "http://$ServerName`:11434"
            Models = $Models.models.Count
        } | ConvertTo-Json | Out-File "$OllamaPath\status.json"
        
        # Keep process running (for service mode)
        if ($args -contains "--service") {
            $Process.WaitForExit()
            Write-Log "Ollama process exited with code: $($Process.ExitCode)" -Level "WARNING"
        }
        
    } else {
        Write-Log "❌ Failed to start Ollama server (timeout)" -Level "ERROR"
        Stop-OllamaProcesses
        exit 1
    }

} catch {
    Write-Log "❌ Startup error: $($_.Exception.Message)" -Level "ERROR"
    Write-Log "Stack trace: $($_.ScriptStackTrace)" -Level "ERROR"
    exit 1
}
#endregion