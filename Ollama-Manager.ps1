# D:\Ollama\Ollama-Manager.ps1
# Complete Ollama management console

function Show-Menu {
    Clear-Host
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "   OLLAMA SERVER MANAGEMENT CONSOLE" -ForegroundColor Yellow
    Write-Host "   Windows Server 2022" -ForegroundColor Gray
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "1.  Start Ollama Server" -ForegroundColor Green
    Write-Host "2.  Stop Ollama Server" -ForegroundColor Red
    Write-Host "3.  Restart Ollama Server" -ForegroundColor Yellow
    Write-Host "4.  Check Server Status" -ForegroundColor Cyan
    Write-Host "5.  List Available Models" -ForegroundColor Magenta
    Write-Host "6.  Pull New Model" -ForegroundColor Blue
    Write-Host "7.  Remove Model" -ForegroundColor DarkRed
    Write-Host "8.  View Server Logs" -ForegroundColor Gray
    Write-Host "9.  Service Management" -ForegroundColor DarkCyan
    Write-Host "10. System Resources" -ForegroundColor DarkYellow
    Write-Host "11. Health Monitor" -ForegroundColor DarkGreen
    Write-Host "12. Update Ollama" -ForegroundColor DarkBlue
    Write-Host "13. Configure Settings" -ForegroundColor DarkMagenta
    Write-Host "0.  Exit" -ForegroundColor White
    Write-Host ""
}

function Get-ServerStatus {
    try {
        $Response = Invoke-RestMethod -Uri "http://localhost:11434/api/tags" -TimeoutSec 3
        $Status = @{
            Running = $true
            Models = $Response.models.Count
            Endpoint = "http://localhost:11434"
        }
    } catch {
        $Status = @{ Running = $false; Error = $_.Exception.Message }
    }
    return $Status
}

function Start-Ollama {
    Write-Host "Starting Ollama Server..." -ForegroundColor Yellow
    & "$PSScriptRoot\Start-OllamaServer.ps1"
    Pause
}

function Stop-Ollama {
    Write-Host "Stopping Ollama Server..." -ForegroundColor Yellow
    Get-Process -Name "ollama" -ErrorAction SilentlyContinue | Stop-Process -Force
    Stop-Service -Name "OllamaServer" -ErrorAction SilentlyContinue
    Write-Host "✅ Ollama stopped." -ForegroundColor Green
    Pause
}

function Show-Status {
    $Status = Get-ServerStatus
    
    if ($Status.Running) {
        Write-Host "✅ Ollama Server is RUNNING" -ForegroundColor Green
        Write-Host "   Endpoint: $($Status.Endpoint)" -ForegroundColor Gray
        Write-Host "   Models loaded: $($Status.Models)" -ForegroundColor Gray
        
        # Show running processes
        $Processes = Get-Process -Name "ollama" -ErrorAction SilentlyContinue
        if ($Processes) {
            Write-Host "   Processes: $($Processes.Count)" -ForegroundColor Gray
            $Processes | ForEach-Object {
                Write-Host "     - PID $($_.Id), CPU: $('{0:N1}' -f $_.CPU), RAM: $('{0:N1} MB' -f ($_.WorkingSet/1MB))" -ForegroundColor DarkGray
            }
        }
        
        # Show models
        try {
            $Models = Invoke-RestMethod -Uri "http://localhost:11434/api/tags" -TimeoutSec 3
            Write-Host "   Available models:" -ForegroundColor Gray
            foreach ($Model in $Models.models) {
                Write-Host "     - $($Model.name)" -ForegroundColor DarkGray
            }
        } catch { }
        
    } else {
        Write-Host "❌ Ollama Server is NOT RUNNING" -ForegroundColor Red
        Write-Host "   Error: $($Status.Error)" -ForegroundColor Yellow
    }
    
    Pause
}

function Show-ServiceManagement {
    Clear-Host
    Write-Host "Service Management" -ForegroundColor Cyan
    Write-Host "------------------" -ForegroundColor Cyan
    Write-Host ""
    
    if (Get-Service -Name "OllamaServer" -ErrorAction SilentlyContinue) {
        $Service = Get-Service -Name "OllamaServer"
        Write-Host "Service: $($Service.DisplayName)" -ForegroundColor Gray
        Write-Host "Status: $($Service.Status)" -ForegroundColor $(if ($Service.Status -eq "Running") {"Green"} else {"Red"})
        Write-Host "Startup: $($Service.StartType)" -ForegroundColor Gray
        Write-Host ""
        Write-Host "1. Start Service" -ForegroundColor Green
        Write-Host "2. Stop Service" -ForegroundColor Red
        Write-Host "3. Restart Service" -ForegroundColor Yellow
        Write-Host "4. View Service Logs" -ForegroundColor Blue
        Write-Host "5. Back" -ForegroundColor Gray
        
        $Choice = Read-Host "`nSelect option"
        switch ($Choice) {
            "1" { Start-Service -Name "OllamaServer"; Write-Host "Service started." -ForegroundColor Green }
            "2" { Stop-Service -Name "OllamaServer"; Write-Host "Service stopped." -ForegroundColor Red }
            "3" { Restart-Service -Name "OllamaServer"; Write-Host "Service restarted." -ForegroundColor Yellow }
            "4" { 
                if (Test-Path "D:\Ollama\Logs\service-stdout.log") {
                    Get-Content "D:\Ollama\Logs\service-stdout.log" -Tail 50
                } else {
                    Write-Host "No service logs found." -ForegroundColor Yellow
                }
            }
        }
        if ($Choice -ne "5") { Pause }
    } else {
        Write-Host "OllamaServer service not installed." -ForegroundColor Yellow
        Write-Host ""
        Write-Host "1. Install as Windows Service" -ForegroundColor Green
        Write-Host "2. Install as Task Scheduler task" -ForegroundColor Blue
        Write-Host "3. Back" -ForegroundColor Gray
        
        $Choice = Read-Host "`nSelect option"
        switch ($Choice) {
            "1" { & "$PSScriptRoot\Install-OllamaService.ps1" }
            "2" { & "$PSScriptRoot\Register-OllamaStartupTask.ps1" }
        }
    }
}

# Main loop
do {
    Show-Menu
    $Choice = Read-Host "`nSelect option"
    
    switch ($Choice) {
        "1" { Start-Ollama }
        "2" { Stop-Ollama }
        "3" { Stop-Ollama; Start-Sleep -Seconds 3; Start-Ollama }
        "4" { Show-Status }
        "5" { 
            $Models = ollama list
            Write-Host "Available models:" -ForegroundColor Cyan
            $Models
            Pause 
        }
        "6" { 
            $Model = Read-Host "Enter model name (e.g., codellama:7b)"
            Write-Host "Pulling $Model..." -ForegroundColor Yellow
            ollama pull $Model
            Pause
        }
        "7" { 
            $Model = Read-Host "Enter model name to remove"
            Write-Host "Removing $Model..." -ForegroundColor Yellow
            ollama rm $Model
            Pause
        }
        "8" { 
            Get-ChildItem "D:\Ollama\Logs\*.log" | Sort-Object LastWriteTime -Descending | 
                Select-Object -First 5 | ForEach-Object {
                    Write-Host "`n$($_.Name) (Last modified: $($_.LastWriteTime))" -ForegroundColor Cyan
                    Get-Content $_.FullName -Tail 10
                }
            Pause
        }
        "9" { Show-ServiceManagement }
        "10" {
            $Processes = Get-Process -Name "ollama" -ErrorAction SilentlyContinue
            if ($Processes) {
                $TotalCPU = ($Processes | Measure-Object CPU -Sum).Sum
                $TotalRAM = ($Processes | Measure-Object WorkingSet -Sum).Sum / 1MB
                Write-Host "Ollama Resource Usage:" -ForegroundColor Cyan
                Write-Host "  Total CPU: $('{0:N1}' -f $TotalCPU)%" -ForegroundColor Gray
                Write-Host "  Total RAM: $('{0:N1}' -f $TotalRAM) MB" -ForegroundColor Gray
                Write-Host "  Processes: $($Processes.Count)" -ForegroundColor Gray
            } else {
                Write-Host "No Ollama processes running." -ForegroundColor Yellow
            }
            Pause
        }
        "11" { 
            Write-Host "Starting health monitor in background..." -ForegroundColor Yellow
            Start-Process -FilePath "powershell.exe" `
                -ArgumentList "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSScriptRoot\Watch-OllamaHealth.ps1`"" `
                -NoNewWindow
            Write-Host "Health monitor started." -ForegroundColor Green
            Pause
        }
        "12" { 
            Write-Host "Updating Ollama..." -ForegroundColor Yellow
            Invoke-WebRequest -Uri "https://ollama.com/install.ps1" -OutFile "$env:TEMP\install-ollama.ps1"
            & "$env:TEMP\install-ollama.ps1"
            Pause
        }
        "13" {
            Write-Host "Current Environment Variables:" -ForegroundColor Cyan
            Get-ChildItem Env: | Where-Object Name -like "OLLAMA_*" | Format-Table Name, Value
            Write-Host "`n1. Change CPU cores (current: $env:OLLAMA_NUM_PARALLEL)" -ForegroundColor Gray
            Write-Host "2. Change max models (current: $env:OLLAMA_MAX_LOADED_MODELS)" -ForegroundColor Gray
            $ConfigChoice = Read-Host "`nSelect option"
            if ($ConfigChoice -eq "1") {
                $Cores = Read-Host "Enter number of CPU cores to use (1-32)"
                [System.Environment]::SetEnvironmentVariable("OLLAMA_NUM_PARALLEL", $Cores, "Machine")
                Write-Host "Updated. Restart Ollama for changes to take effect." -ForegroundColor Green
            }
            Pause
        }
    }
} while ($Choice -ne "0")

Write-Host "Goodbye!" -ForegroundColor Cyan