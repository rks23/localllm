$processName = "ollama_llama_server"
$cpuLimit = 50
$maxCores = 16  # 50% of 32 cores

while ($true) {
    $processes = Get-Process $processName -ErrorAction SilentlyContinue
    if ($processes) {
        $processes | ForEach-Object {
            # Set affinity to first 16 cores (0xFFFF in hex = first 16 bits)
            $_.ProcessorAffinity = 0xFFFF
        }
    }
    Start-Sleep -Seconds 30
}
