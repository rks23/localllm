# Check Ollama models location
Get-ChildItem "D:\ollama\models" -Recurse | Measure-Object -Property Length -Sum

# Check running processes
Get-Process ollama* | Select-Object ProcessName, Path, WorkingSet

# Test API
Invoke-RestMethod -Uri "http://localhost:11434/api/tags" -Method Get