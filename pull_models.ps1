# Verify environment
$env:OLLAMA_MODELS = "D:\ollama\models"

# Pull models
ollama pull qwen2.5-coder:32b-instruct-q6
ollama pull starcoder2:15b-q8

# Verify
Get-ChildItem "D:\ollama\models" -Recurse