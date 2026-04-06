# Test Log Generator with Nested Archives
# Generates compressed log package with nested zip/tar.gz files for testing

param(
    [string]$OutputDir = ".\test_logs",
    [string]$OutputFile = "test_nested_package.zip"
)

Write-Host "[INFO] Starting test log file generation with NESTED archives..." -ForegroundColor Cyan

$ErrorActionPreference = "Stop"

$workDir = Join-Path $env:TEMP "log_analyze_nested_test_$(Get-Random)"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

$nodeIP = "192.168.1.100"

# ============================================================
# 1. Create directory structure (simulating the actual structure)
# ============================================================
$nodeDir = Join-Path $workDir "$nodeIP.zip"
$logfilesDir = Join-Path $nodeDir "logfiles"
$logZipDir = Join-Path $logfilesDir "log"
$gsLogDir = Join-Path $logZipDir "gs_log"
$roachDir = Join-Path $logZipDir "roach"
$agentDir = Join-Path $roachDir "agent"
$controllerDir = Join-Path $roachDir "controller"

$dnDir = Join-Path $gsLogDir "dn_6001"
$cnDir = Join-Path $gsLogDir "cn_5001"

$dirs = @($nodeDir, $logfilesDir, $logZipDir, $gsLogDir, $roachDir, $agentDir, $controllerDir, $dnDir, $cnDir)
foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}

Write-Host "[OK] Base directory structure created" -ForegroundColor Green

# ============================================================
# 2. Generate Roach Controller log file
# ============================================================
$controllerLogFile = Join-Path $controllerDir "roach_controller-2024-01-15.log"
$controllerLines = @(
    '2024-01-15 10:00:00.123[12345][INFO] System startup completed',
    '2024-01-15 10:00:05.567[12346][INFO] action is [backup_start] enter',
    '2024-01-15 10:00:30.000[12354][INFO] action is [backup_start] leave',
    '2024-01-15 10:00:40.333[12357][ERROR] process failed - unable to verify checksum'
)
$controllerLines | Out-File -FilePath $controllerLogFile -Encoding UTF8

# ============================================================
# 3. Generate Roach Agent log file (with ERROR)
# ============================================================
$agentLogFile = Join-Path $agentDir "roach_agent-2024-01-15.log"
$agentLines = @(
    ('2024-01-15 09:59:55.000[10001][INFO] Agent started on node ' + $nodeIP),
    '2024-01-15 10:00:08.555[10006][ERROR] Failed to connect to database port 5432',
    '2024-01-15 10:00:25.000[10010][ERROR] Disk space low on /data partition'
)
$agentLines | Out-File -FilePath $agentLogFile -Encoding UTF8

# ============================================================
# 4. Generate GaussDB DN node log (with FATAL/PANIC + duplicates)
# ============================================================
$gaussdbDNLog = Join-Path $dnDir "gaussdb-2024-01-15.log"
$gaussdbDNLines = @(
    '2024-01-15 09:58:00.000[20001][LOG] Database system ready',
    '2024-01-15 10:00:00.555[20006][FATAL] could not map segment shared memory',
    '2024-01-15 10:00:05.000[20007][PANIC] could not write to file pg_xlog',
    # Duplicate for dedup testing
    '2024-01-15 10:00:30.888[20012][FATAL] could not map segment shared memory'
)
$gaussdbDNLines | Out-File -FilePath $gaussdbDNLog -Encoding UTF8

# ============================================================
# 5. Generate GaussDB CN node log
# ============================================================
$gaussdbCNLog = Join-Path $cnDir "gaussdb-2024-01-15.log"
$gaussdbCNLines = @(
    '2024-01-15 09:57:00.000[30001][LOG] Coordinator starting up',
    '2024-01-15 10:00:12.444[30005][FATAL] cannot connect to datanode dn_6001',
    '2024-01-15 10:00:30.777[30007][PANIC] received fast shutdown request'
)
$gaussdbCNLines | Out-File -FilePath $gaussdbCNLog -Encoding UTF8

Write-Host "[OK] All log files generated" -ForegroundColor Green

# ============================================================
# 6. Create NESTED archive structure:
#    Outer: test_nested_package.zip
#      └── 192.168.1.100.zip/
#          └── logfiles/
#              └── log.zip  <-- INNER ARCHIVE (nested!)
#                  ├── gs_log/...
#                  └── roach/...
# ============================================================

Write-Host ""
Write-Host "[INFO] Creating NESTED archive structure..." -ForegroundColor Yellow

# Step 1: Compress inner "log" directory into log.zip (this creates the NESTED archive)
$logZipPath = Join-Path $logfilesDir "log.zip"
Compress-Archive -Path "$logZipDir\*" -DestinationPath $logZipPath -Force
Write-Host "   [OK] Created NESTED archive: log.zip (inside logfiles)" -ForegroundColor Gray

# Step 2: Remove original log directory (keep only the zip to simulate real scenario)
Remove-Item -Recurse -Force $logZipDir
Write-Host "   [OK] Removed original log directory (keeping only log.zip)" -ForegroundColor Gray

# Step 3: Compress everything into final outer package
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

$finalOutputPath = Join-Path $OutputDir $OutputFile
Compress-Archive -Path "$nodeDir\*" -DestinationPath $finalOutputPath -Force

Write-Host "[OK] Final package created: $finalOutputPath" -ForegroundColor Green

# Clean up temp
Remove-Item -Recurse -Force $workDir

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "[SUCCESS] Nested archive test package created!" -ForegroundColor Cyan
Write-Host "" -ForegroundColor Cyan
Write-Host ("Location: " + $finalOutputPath) -ForegroundColor White
Write-Host "" -ForegroundColor White
Write-Host "Archive Structure:" -ForegroundColor White
Write-Host "  test_nested_package.zip (OUTER)" -ForegroundColor Gray
Write-Host "  └-- 192.168.1.100.zip/" -ForegroundColor Gray
Write-Host "      └-- logfiles/" -ForegroundColor Gray
Write-Host "          └-- log.zip (NESTED - will be auto-extracted!)" -ForegroundColor Yellow
Write-Host "              |-- gs_log/dn_6001/gaussdb-*.log" -ForegroundColor Gray
Write-Host "              |-- gs_log/cn_5001/gaussdb-*.log" -ForegroundColor Gray
Write-Host "              |-- roach/agent/roach_agent-*.log" -ForegroundColor Gray
Write-Host "              +-- roach/controller/roach_controller-*.log" -ForegroundColor Gray
Write-Host "" -ForegroundColor White
Write-Host "This tests:" -ForegroundColor White
Write-Host "  1. Windows native file chooser dialog" -ForegroundColor Gray
Write-Host "  2. Recursive nested archive extraction" -ForegroundColor Gray
Write-Host "  3. All log parsing features" -ForegroundColor Gray
Write-Host "=========================================" -ForegroundColor Cyan
