# Complete setup script for D: drive
param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("Server1","Server2")]
    [string]$ServerRole
)

# Create directories
New-Item -ItemType Directory -Path "D:\ollama" -Force
New-Item -ItemType Directory -Path "D:\ollama\models" -Force
New-Item -ItemType Directory -Path "D:\ollama\bin" -Force
New-Item -ItemType Directory -Path "D:\ollama\logs" -Force

# Set environment variables
[System.Environment]::SetEnvironmentVariable('OLLAMA_MODELS', 'D:\ollama\models', 'Machine')
[System.Environment]::SetEnvironmentVariable('OLLAMA_HOME', 'D:\ollama', 'Machine')
[System.Environment]::SetEnvironmentVariable('OLLAMA_HOST', '0.0.0.0:11434', 'Machine')
[System.Environment]::SetEnvironmentVariable('OLLAMA_NUM_PARALLEL', '2', 'Machine')
[System.Environment]::SetEnvironmentVariable('OLLAMA_MAX_LOADED_MODELS', '2', 'Machine')
[System.Environment]::SetEnvironmentVariable('OLLAMA_KEEP_ALIVE', '24h', 'Machine')

# Refresh environment
$env:OLLAMA_MODELS = "D:\ollama\models"
$env:OLLAMA_HOME = "D:\ollama"

Write-Host "Installing Ollama... Please run OllamaSetup.exe manually if not automated"
Write-Host "After installation, run: ollama serve"

# Pull models based on server role
if ($ServerRole -eq "Server1") {
    Write-Host "Pulling models for Server 1..."
    ollama pull deepseek-coder-v2:236b-q4
    ollama pull codellama:70b-q5
} else {
    Write-Host "Pulling models for Server 2..."
    ollama pull qwen2.5-coder:32b-instruct-q6
    ollama pull starcoder2:15b-q8
    ollama pull nomic-embed-text
}

Write-Host "Setup complete! Models are stored in D:\ollama\models"
Write-Host "Start Ollama with: ollama serve"