@echo off
set OLLAMA_MODELS=D:\ollama\models
set OLLAMA_HOME=D:\ollama
set OLLAMA_HOST=0.0.0.0:11434
set OLLAMA_NUM_PARALLEL=2
set OLLAMA_MAX_LOADED_MODELS=2

cd /d D:\ollama
ollama serve
