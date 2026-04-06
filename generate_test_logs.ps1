# Test Log Generator for LogAnalyze Tool
# Generates compressed log package matching the required directory structure

param(
    [string]$OutputDir = ".\test_logs",
    [string]$OutputFile = "test_log_package.zip"
)

Write-Host "[INFO] Starting test log file generation..." -ForegroundColor Cyan

$ErrorActionPreference = "Stop"

# Create temporary working directory
$workDir = Join-Path $env:TEMP "log_analyze_test_$(Get-Random)"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

# IP address (simulating database node)
$nodeIP = "192.168.1.100"

# ============================================================
# 1. Create top-level directory structure
# ============================================================
$nodeDir = Join-Path $workDir "$nodeIP.zip"
$logfilesDir = Join-Path $nodeDir "logfiles"
$logZipDir = Join-Path $logfilesDir "log"
$gsLogDir = Join-Path $logZipDir "gs_log"
$roachDir = Join-Path $logZipDir "roach"
$agentDir = Join-Path $roachDir "agent"
$controllerDir = Join-Path $roachDir "controller"

# GaussDB subdirectories (dn and cn nodes)
$dnDir = Join-Path $gsLogDir "dn_6001"
$cnDir = Join-Path $gsLogDir "cn_5001"

# Create all directories
$dirs = @($nodeDir, $logfilesDir, $logZipDir, $gsLogDir, $roachDir, $agentDir, $controllerDir, $dnDir, $cnDir)
foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}

Write-Host "[OK] Directory structure created" -ForegroundColor Green

# ============================================================
# 2. Generate Roach Controller log file
# ============================================================
$controllerLogFile = Join-Path $controllerDir "roach_controller-2024-01-15.log"
$controllerLines = @(
    '2024-01-15 10:00:00.123[12345][INFO] System startup completed',
    '2024-01-15 10:00:01.234[12345][DEBUG] Initializing components...',
    '2024-01-15 10:00:05.567[12346][INFO] action is [backup_start] enter',
    '2024-01-15 10:00:06.789[12347][INFO] Starting backup process for database cluster',
    '2024-01-15 10:00:10.111[12348][INFO] action is [check_cluster_status] enter',
    '2024-01-15 10:00:11.222[12348][INFO] Checking cluster health status',
    '2024-01-15 10:00:12.333[12348][INFO] action is [check_cluster_status] leave',
    '2024-01-15 10:00:15.444[12349][INFO] action is [create_backup_task] enter',
    '2024-01-15 10:00:16.555[12350][INFO] Creating backup task with ID: TASK-001',
    '2024-01-15 10:00:17.666[12350][INFO] action is [create_backup_task] leave',
    '2024-01-15 10:00:20.777[12351][INFO] action is [execute_backup] enter',
    '2024-01-15 10:00:21.888[12352][INFO] Executing backup operation on all nodes',
    '2024-01-15 10:00:25.999[12353][WARNING] Backup progress: 30% complete',
    '2024-01-15 10:00:30.000[12354][INFO] action is [execute_backup] leave',
    '2024-01-15 10:00:35.111[12355][INFO] action is [verify_backup] enter',
    '2024-01-15 10:00:36.222[12356][INFO] Verifying backup integrity and consistency',
    '2024-01-15 10:00:40.333[12357][ERROR] process failed - unable to verify checksum',
    '2024-01-15 10:00:41.444[12357][INFO] Retrying verification...',
    '2024-01-15 10:00:45.555[12358][INFO] action is [verify_backup] leave',
    '2024-01-15 10:00:50.666[12359][INFO] action is [cleanup_temp_files] enter',
    '2024-01-15 10:00:51.777[12360][INFO] Cleaning up temporary files from backup process',
    '2024-01-15 10:00:55.888[12361][INFO] action is [cleanup_temp_files] leave',
    '2024-01-15 10:01:00.999[12362][INFO] action is [send_notification] enter',
    '2024-01-15 10:01:01.000[12363][INFO] Sending completion notification to admin',
    '2024-01-15 10:01:05.111[12364][INFO] action is [send_notification] leave',
    '2024-01-15 10:01:10.222[12365][INFO] action is [backup_complete] enter',
    '2024-01-15 10:01:11.333[12365][INFO] Backup process completed successfully',
    '2024-01-15 10:01:15.444[12366][INFO] action is [generate_report] enter',
    '2024-01-15 10:01:16.555[12367][INFO] Generating backup report and statistics'
)
$controllerLines | Out-File -FilePath $controllerLogFile -Encoding UTF8
Write-Host "[OK] Roach Controller logs generated" -ForegroundColor Green

# ============================================================
# 3. Generate Roach Agent log file (containing ERROR)
# ============================================================
$agentLogFile = Join-Path $agentDir "roach_agent-2024-01-15.log"
$agentLines = @(
    ('2024-01-15 09:59:55.000[10001][INFO] Agent started on node ' + $nodeIP),
    '2024-01-15 09:59:56.111[10002][DEBUG] Loading configuration from /etc/roach/agent.conf',
    '2024-01-15 09:59:57.222[10003][INFO] Connected to controller at 192.168.1.1:8080',
    '2024-01-15 10:00:02.333[10004][INFO] Received backup task: TASK-001',
    '2024-01-15 10:00:03.444[10005][INFO] Starting data collection phase',
    '2024-01-15 10:00:08.555[10006][ERROR] Failed to connect to database port 5432: Connection refused',
    '2024-01-15 10:00:09.666[10006][ERROR] Database connection timeout after 30 seconds',
    '2024-01-15 10:00:10.777[10007][WARNING] Retrying database connection... attempt 2/3',
    '2024-01-15 10:00:15.888[10008][INFO] Successfully connected to database',
    '2024-01-15 10:00:20.999[10009][INFO] Data collection in progress - table: users',
    '2024-01-15 10:00:25.000[10010][ERROR] Disk space low on /data partition: only 5% remaining',
    '2024-01-15 10:00:26.111[10010][ERROR] Unable to write to backup location: No space left on device',
    '2024-01-15 10:00:27.222[10011][WARNING] Attempting to compress data to reduce size',
    '2024-01-15 10:00:35.333[10012][INFO] Compression completed - reduced size by 40%',
    '2024-01-15 10:00:40.444[10013][INFO] Uploading backup data to storage server',
    '2024-01-15 10:00:45.555[10014][ERROR] Network error during upload: Connection reset by peer',
    '2024-01-15 10:00:46.666[10014][ERROR] Upload failed - will retry in 60 seconds',
    '2024-01-15 10:01:00.777[10015][INFO] Retry upload attempt successful',
    '2024-01-15 10:01:05.888[10016][INFO] Agent task completed'
)
$agentLines | Out-File -FilePath $agentLogFile -Encoding UTF8
Write-Host "[OK] Roach Agent logs generated (with ERROR)" -ForegroundColor Green

# ============================================================
# 4. Generate GaussDB DN node log file (containing FATAL/PANIC)
# ============================================================
$gaussdbDNLog = Join-Path $dnDir "gaussdb-2024-01-15.log"
$gaussdbDNLines = @(
    '2024-01-15 09:58:00.000[20001][LOG] Database system is ready to accept connections',
    '2024-01-15 09:58:01.111[20002][LOG] Starting background worker processes',
    '2024-01-15 09:58:05.222[20003][INFO] Autovacuum launcher started',
    '2024-01-15 09:59:00.333[20004][WARNING] Checkpoint started: time since last checkpoint 3600s',
    '2024-01-15 09:59:10.444[20005][LOG] Checkpoint complete: wrote 1024 buffers (8.0%)',
    '2024-01-15 10:00:00.555[20006][FATAL] could not map segment shared memory: Cannot allocate memory',
    '2024-01-15 10:00:01.666[20006][DETAIL] Failed system call was shmget(key=5432001, size=1073741824, 03600)',
    '2024-01-15 10:00:02.777[20006][HINT] This error usually means that PostgreSQL request for a shared memory segment exceeded available memory or swap space.',
    '2024-01-15 10:00:03.888[20006][FATAL] terminating connection due to administrator command',
    '2024-01-15 10:00:05.000[20007][PANIC] could not write to file pg_xlog/000000010000000000000001: No space left on device',
    '2024-01-15 10:00:06.111[20007][CONTEXT] WAL writer process',
    '2024-01-15 10:00:07.222[20007][PANIC] database system was interrupted; last known up at 2024-01-15 09:59:55 CST',
    '2024-01-15 10:00:10.333[20008][LOG] database system was shut down at 2024-01-15 10:00:08 CST',
    '2024-01-15 10:00:15.444[20009][LOG] database system is ready to accept connections',
    '2024-01-15 10:00:20.555[20010][FATAL] invalid page header in block 0 of relation base/16384/1259',
    '2024-01-15 10:00:21.666[20010][HINT] This might indicate corruption of the pg_class table',
    '2024-01-15 10:00:25.777[20011][LOG] checkpoint starting: time 10:00:25',
    # Add duplicate FATAL/PANIC for testing deduplication feature
    '2024-01-15 10:00:30.888[20012][FATAL] could not map segment shared memory: Cannot allocate memory',
    '2024-01-15 10:00:31.999[20012][DETAIL] Failed system call was shmget(key=5432001, size=1073741824, 03600)',
    '2024-01-15 10:00:35.000[20013][PANIC] could not write to file pg_xlog/000000010000000000000001: No space left on device',
    '2024-01-15 10:00:36.111[20013][CONTEXT] WAL writer process'
)
$gaussdbDNLines | Out-File -FilePath $gaussdbDNLog -Encoding UTF8
Write-Host "[OK] GaussDB DN logs generated (with FATAL/PANIC and duplicates)" -ForegroundColor Green

# ============================================================
# 5. Generate GaussDB CN node log file
# ============================================================
$gaussdbCNLog = Join-Path $cnDir "gaussdb-2024-01-15.log"
$gaussdbCNLines = @(
    '2024-01-15 09:57:00.000[30001][LOG] Coordinator node starting up',
    '2024-01-15 09:57:01.111[30002][INFO] Loading global catalog information',
    '2024-01-15 09:57:05.222[30003][LOG] Established connection to all datanodes',
    '2024-01-15 09:58:00.333[30004][INFO] Query dispatcher ready',
    '2024-01-15 10:00:12.444[30005][FATAL] cannot connect to datanode dn_6001: Connection timed out',
    '2024-01-15 10:00:13.555[30005][HINT] Check if the datanode is running and network connectivity',
    '2024-01-15 10:00:20.666[30006][LOG] Reconnected to datanode dn_6001 successfully',
    '2024-01-15 10:00:30.777[30007][PANIC] received fast shutdown request',
    '2024-01-15 10:00:31.888[30007][LOG] aborting any active transactions',
    '2024-01-15 10:00:32.999[30007][LOG] coordinator shutting down'
)
$gaussdbCNLines | Out-File -FilePath $gaussdbCNLog -Encoding UTF8
Write-Host "[OK] GaussDB CN logs generated" -ForegroundColor Green

# ============================================================
# 6. Compress files
# ============================================================
Write-Host ""
Write-Host "[INFO] Creating compressed package..." -ForegroundColor Yellow

# Create output directory
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

# Step 1: Compress log directory contents into log.zip (inside logfiles directory)
$logZipPath = Join-Path $logfilesDir "log.zip"
Compress-Archive -Path "$logZipDir\*" -DestinationPath $logZipPath -Force
Write-Host "   [OK] Inner log.zip created" -ForegroundColor Gray

# Step 2: Remove original log directory (keep only zip)
Remove-Item -Recurse -Force $logZipDir

# Step 3: Compress entire node directory into final zip package
$finalOutputPath = Join-Path $OutputDir $OutputFile
Compress-Archive -Path "$nodeDir\*" -DestinationPath $finalOutputPath -Force

Write-Host "[OK] Final package generated: $finalOutputPath" -ForegroundColor Green

# Clean up temporary directory
Remove-Item -Recurse -Force $workDir

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "[SUCCESS] Test log files generation completed!" -ForegroundColor Cyan
Write-Host "" -ForegroundColor Cyan
Write-Host ("Output location: " + $finalOutputPath) -ForegroundColor White
Write-Host "" -ForegroundColor White
Write-Host "Test data included:" -ForegroundColor White
Write-Host "   - Action timeline logs (including incomplete actions)" -ForegroundColor Gray
Write-Host "   - Process Failed logs" -ForegroundColor Gray
Write-Host "   - Agent ERROR logs (multiple entries)" -ForegroundColor Gray
Write-Host "   - GaussDB FATAL/PANIC logs (with duplicates for dedup testing)" -ForegroundColor Gray
Write-Host "=========================================" -ForegroundColor Cyan
