# Create startup script
$scriptContent = @"
@echo off
set OLLAMA_MODELS=D:\ollama\models
set OLLAMA_HOME=D:\ollama
set OLLAMA_HOST=0.0.0.0:11434
set OLLAMA_NUM_PARALLEL=2
set OLLAMA_MAX_LOADED_MODELS=2

cd /d D:\ollama
ollama serve
"@

$scriptContent | Out-File -FilePath "D:\ollama\start-ollama.bat" -Encoding ASCII

# Create service using NSSM (Non-Sucking Service Manager)
# Download NSSM first
Invoke-WebRequest -Uri "https://nssm.cc/release/nssm-2.24.zip" -OutFile "D:\nssm.zip"
Expand-Archive -Path "D:\nssm.zip" -DestinationPath "D:\nssm" -Force

# Install Ollama as service
D:\nssm\nssm-2.24\win64\nssm.exe install OllamaService "D:\ollama\start-ollama.bat"
D:\nssm\nssm-2.24\win64\nssm.exe set OllamaService AppDirectory "D:\ollama"
D:\nssm\nssm-2.24\win64\nssm.exe set OllamaService AppEnvironmentExtra OLLAMA_MODELS=D:\ollama\models OLLAMA_HOME=D:\ollama OLLAMA_HOST=0.0.0.0:11434

# Start service
Start-Service OllamaService