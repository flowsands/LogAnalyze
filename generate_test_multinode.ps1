# Test Log Generator - Multi-node GaussDB Cluster Structure
# Generates compressed package matching EXACTLY the required directory structure:
#
# xxxxx.zip
# |-xxx.xxx.xxx.xxx.zip (database node IP)
# |----logfiles
# |--------log.zip (NESTED archive)
# |------------gs_log
# |----------------dn_xxxx/gaussdb-xxxx.log
# |----------------cn_xxxx/gaussdb-xxxx.log
# |------------roach
# |----------------agent/roach_agent-xxxx.log
# |----------------controller/roach_controller-xxxx.log

param(
    [string]$OutputDir = ".\test_logs",
    [string]$OutputFile = "gaussdb_cluster_logs.zip",
    [int]$NodeCount = 3
)

Write-Host "[INFO] Generating multi-node GaussDB cluster test logs..." -ForegroundColor Cyan
Write-Host "[INFO] Number of nodes: $NodeCount" -ForegroundColor Cyan

$ErrorActionPreference = "Stop"

$workDir = Join-Path $env:TEMP "gaussdb_test_$(Get-Random)"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

# Define multiple node IPs (simulating a real cluster)
$nodeIPs = @("192.168.1.100", "192.168.1.101", "192.168.1.102")
if ($NodeCount -lt 3) {
    $nodeIPs = $nodeIPs[0..($NodeCount-1)]
}

# ============================================================
# Create structure for EACH node
# ============================================================
foreach ($nodeIP in $nodeIPs) {
    Write-Host ""
    Write-Host "[PROCESSING] Node: $nodeIP" -ForegroundColor Yellow

    # Create directory tree for this node
    # Note: The IP folder is named as "IP.zip" to match the requirement
    $nodeDir = Join-Path $workDir "$nodeIP.zip"
    $logfilesDir = Join-Path $nodeDir "logfiles"
    $logZipDir = Join-Path $logfilesDir "log"  # This will become log.zip
    $gsLogDir = Join-Path $logZipDir "gs_log"
    $roachDir = Join-Path $logZipDir "roach"
    $agentDir = Join-Path $roachDir "agent"
    $controllerDir = Join-Path $roachDir "controller"

    # GaussDB subdirectories
    $dnDir = Join-Path $gsLogDir "dn_6001"
    $cnDir = Join-Path $gsLogDir "cn_5001"

    # Create all directories for this node
    $dirs = @($nodeDir, $logfilesDir, $logZipDir, $gsLogDir, $roachDir,
              $agentDir, $controllerDir, $dnDir, $cnDir)
    foreach ($dir in $dirs) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    Write-Host "  [OK] Directory structure created" -ForegroundColor Green

    # ============================================================
    # Generate Roach Controller log for this node
    # ============================================================
    $controllerLogFile = Join-Path $controllerDir "roach_controller-2024-01-15.log"

    # Different actions per node to show variety
    if ($nodeIP -eq "192.168.1.100") {
        $controllerLines = @(
            '2024-01-15 10:00:00.123[12345][INFO] Roach Controller started on node ' + $nodeIP,
            '2024-01-15 10:00:05.567[12346][INFO] action is [cluster_backup_start] enter',
            '2024-01-15 10:00:06.789[12347][INFO] Initializing backup session',
            '2024-01-15 10:00:10.111[12348][INFO] action is [check_node_status] enter',
            '2024-01-15 10:00:11.222[12348][INFO] Checking health of all nodes in cluster',
            '2024-01-15 10:00:12.333[12348][INFO] action is [check_node_status] leave',
            '2024-01-15 10:00:15.444[12349][INFO] action is [create_backup_plan] enter',
            '2024-01-15 10:00:16.555[12350][INFO] Creating backup plan for full cluster',
            '2024-01-15 10:00:17.666[12350][INFO] action is [create_backup_plan] leave',
            '2024-01-15 10:00:20.777[12351][INFO] action is [execute_backup] enter',
            '2024-01-15 10:00:25.999[12353][WARNING] Backup progress: 45% complete',
            '2024-01-15 10:00:30.000[12354][INFO] action is [execute_backup] leave',
            '2024-01-15 10:00:35.111[12355][INFO] action is [verify_integrity] enter',
            '2024-01-15 10:00:40.333[12357][ERROR] process failed - checksum verification error on data block #1234',
            '2024-01-15 10:00:41.444[12357][INFO] Retrying with alternative verification method...',
            '2024-01-15 10:00:45.555[12358][INFO] action is [verify_integrity] leave',
            '2024-01-15 10:00:50.666[12359][INFO] action is [generate_report] enter'
            # NOTE: generate_report has NO leave - will show as RED/incomplete
        )
    } elseif ($nodeIP -eq "192.168.1.101") {
        $controllerLines = @(
            '2024-01-15 10:01:00.000[22345][INFO] Roach Controller started on node ' + $nodeIP,
            '2024-01-15 10:01:05.111[22346][INFO] action is [incremental_backup] enter',
            '2024-01-15 10:01:06.222[22347][INFO] Starting incremental backup since last full',
            '2024-01-15 10:01:10.333[22348][INFO] Scanning for changed data pages',
            '2024-01-15 10:01:15.444[22349][INFO] action is [incremental_backup] leave',
            '2024-01-15 10:01:20.555[22350][INFO] action is [archive_wal_logs] enter',
            '2024-01-15 10:01:25.666[22351][INFO] Archiving WAL logs to backup storage',
            '2024-01-15 10:01:30.777[22352][INFO] action is [archive_wal_logs] leave',
            '2024-01-15 10:01:35.888[22353][ERROR] process failed - WAL archive corrupted',
            '2024-01-15 10:01:40.999[22354][INFO] Attempting repair...'
        )
    } else {
        $controllerLines = @(
            '2024-01-15 10:02:00.000[32345][INFO] Roach Controller started on node ' + $nodeIP,
            '2024-01-15 10:02:05.111[32346][INFO] action is [restore_prepare] enter',
            '2024-01-15 10:02:10.222[32347][INFO] Preparing for point-in-time recovery',
            '2024-01-15 10:02:15.333[32348][INFO] action is [restore_prepare] leave',
            '2024-01-15 10:02:20.444[32349][INFO] action is [validate_backup] enter',
            '2024-01-15 10:02:25.555[32350][INFO] Validating backup consistency',
            '2024-01-15 10:02:30.666[32351][INFO] action is [validate_backup] leave'
        )
    }

    $controllerLines | Out-File -FilePath $controllerLogFile -Encoding UTF8
    Write-Host "  [OK] Roach Controller log generated" -ForegroundColor Gray

    # ============================================================
    # Generate Roach Agent log (with ERROR entries) for this node
    # ============================================================
    $agentLogFile = Join-Path $agentDir "roach_agent-2024-01-15.log"
    $agentLines = @(
        ('2024-01-15 09:59:55.000[10001][INFO] Agent initialized on node ' + $nodeIP),
        '2024-01-15 09:59:56.111[10002][DEBUG] Loading agent configuration',
        '2024-01-15 10:00:02.333[10004][INFO] Connected to controller service',
        '2024-01-15 10:00:08.555[10006][ERROR] Failed to establish connection to database port 5432: Connection refused',
        '2024-01-15 10:00:09.666[10006][ERROR] Database connection timeout after 30 seconds',
        '2024-01-15 10:00:15.888[10008][INFO] Successfully reconnected to database',
        '2024-01-15 10:00:20.999[10009][INFO] Starting data collection phase',
        '2024-01-15 10:00:25.000[10010][ERROR] Disk space critically low: only 5% remaining on /data partition',
        '2024-01-15 10:00:26.111[10010][ERROR] Cannot write backup file: No space left on device',
        '2024-01-15 10:00:40.444[10013][ERROR] Network interruption during data upload: Connection reset by peer'
    )
    $agentLines | Out-File -FilePath $agentLogFile -Encoding UTF8
    Write-Host "  [OK] Roach Agent log generated (with ERROR)" -ForegroundColor Gray

    # ============================================================
    # Generate GaussDB DN node log (with FATAL/PANIC + duplicates)
    # ============================================================
    $gaussdbDNLog = Join-Path $dnDir "gaussdb-2024-01-15.log"
    $gaussdbDNLines = @(
        ('2024-01-15 09:58:00.000[20001][LOG] GaussDB DN node started on ' + $nodeIP),
        '2024-01-15 09:58:05.222[20003][INFO] Autovacuum launcher initialized',
        '2024-01-15 09:59:00.333[20004][WARNING] Checkpoint starting: time since last checkpoint 3600s',
        '2024-01-15 10:00:00.555[20006][FATAL] could not map segment shared memory: Cannot allocate memory',
        '2024-01-15 10:00:01.666[20006][DETAIL] Failed system call was shmget(key=5432001, size=1073741824, 03600)',
        '2024-01-15 10:00:02.777[20006][HINT] This usually means PostgreSQL request exceeded available memory or swap space.',
        '2024-01-15 10:00:03.888[20006][FATAL] terminating connection due to administrator command',
        '2024-01-15 10:00:05.000[20007][PANIC] could not write to file pg_xlog/000000010000000000000001: No space left on device',
        '2024-01-15 10:00:06.111[20007][CONTEXT] WAL writer process',
        '2024-01-15 10:00:07.222[20007][PANIC] database system was interrupted; last known up at 2024-01-15 09:59:55 CST',
        '2024-01-15 10:00:15.444[20009][LOG] Database system ready to accept connections',
        '2024-01-15 10:00:20.555[20010][FATAL] invalid page header in block 0 of relation base/16384/1259',
        '2024-01-15 10:00:21.666[20010][HINT] Possible corruption of system catalog table pg_class',
        # DUPLICATE entries for testing deduplication feature
        '2024-01-15 10:00:30.888[20012][FATAL] could not map segment shared memory: Cannot allocate memory',
        '2024-01-15 10:00:31.999[20012][DETAIL] Failed system call was shmget(key=5432001, size=1073741824, 03600)',
        '2024-01-15 10:00:35.000[20013][PANIC] could not write to file pg_xlog/000000010000000000000001: No space left on device',
        '2024-01-15 10:00:36.111[20013][CONTEXT] WAL writer process'
    )
    $gaussdbDNLines | Out-File -FilePath $gaussdbDNLog -Encoding UTF8
    Write-Host "  [OK] GaussDB DN log generated (FATAL/PANIC + duplicates)" -ForegroundColor Gray

    # ============================================================
    # Generate GaussDB CN node log
    # ============================================================
    $gaussdbCNLog = Join-Path $cnDir "gaussdb-2024-01-15.log"
    $gaussdbCNLines = @(
        ('2024-01-15 09:57:00.000[30001][LOG] Coordinator CN node starting on ' + $nodeIP),
        '2024-01-15 09:57:05.222[30003][LOG] Established connections to all datanodes',
        '2024-01-15 09:58:00.333[30004][INFO] Query dispatcher ready',
        '2024-01-15 10:00:12.444[30005][FATAL] cannot connect to datanode dn_6001 at 192.168.1.100: Connection timed out',
        '2024-01-15 10:00:13.555[30005][HINT] Check if datanode is running and network connectivity is stable',
        '2024-01-15 10:00:20.666[30006][LOG] Reconnected to datanode successfully',
        '2024-01-15 10:00:30.777[30007][PANIC] received fast shutdown request from admin',
        '2024-01-15 10:00:31.888[30007][LOG] Aborting active transactions',
        '2024-01-15 10:00:32.999[30007][LOG] Coordinator shutting down'
    )
    $gaussdbCNLines | Out-File -FilePath $gaussdbCNLog -Encoding UTF8
    Write-Host "  [OK] GaussDB CN log generated" -ForegroundColor Gray

    # ============================================================
    # Compress inner "log" directory into log.zip (NESTED ARCHIVE)
    # ============================================================
    $logZipPath = Join-Path $logfilesDir "log.zip"
    Compress-Archive -Path "$logZipDir\*" -DestinationPath $logZipPath -Force

    # Remove original log directory (keep only the zip)
    Remove-Item -Recurse -Force $logZipDir
    Write-Host "  [OK] Created nested log.zip archive" -ForegroundColor Gray
}

# ============================================================
# Create final outer package containing all nodes
# ============================================================
Write-Host ""
Write-Host "[INFO] Creating final package..." -ForegroundColor Yellow

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

$finalOutputPath = Join-Path $OutputDir $OutputFile
Compress-Archive -Path "$workDir\*" -DestinationPath $finalOutputPath -Force

# Clean up temporary directory
Remove-Item -Recurse -Force $workDir

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "[SUCCESS] Multi-node test package created!" -ForegroundColor Cyan
Write-Host "" -ForegroundColor Cyan
Write-Host ("Output: " + $finalOutputPath) -ForegroundColor White
Write-Host "" -ForegroundColor White
Write-Host "Package Structure:" -ForegroundColor White
Write-Host "  $OutputFile (OUTER ZIP)" -ForegroundColor Gray
foreach ($ip in $nodeIPs) {
    Write-Host "  +-- $ip.zip/" -ForegroundColor Yellow
    Write-Host "      +-- logfiles/" -ForegroundColor Gray
    Write-Host "          +-- log.zip (NESTED - auto-extracted)" -ForegroundColor Magenta
    Write-Host "              +-- gs_log/" -ForegroundColor Gray
    Write-Host "              |   +-- dn_6001/gaussdb-*.log (FATAL/PANIC)" -ForegroundColor Red
    Write-Host "              |   +-- cn_5001/gaussdb-*.log (FATAL/PANIC)" -ForegroundColor Red
    Write-Host "              +-- roach/" -ForegroundColor Gray
    Write-Host "                  +-- agent/roach_agent-*.log (ERROR)" -ForegroundColor Red
    Write-Host "                  +-- controller/roach_controller-*.log (Actions+Failed)" -ForegroundColor Green
}
Write-Host "" -ForegroundColor White
Write-Host "Test Coverage:" -ForegroundColor White
Write-Host "  * Multiple IP nodes (GaussDB cluster simulation)" -ForegroundColor Gray
Write-Host "  * Nested archives (.zip inside .zip)" -ForegroundColor Gray
Write-Host "  * Action timeline (enter/leave tracking)" -ForegroundColor Gray
Write-Host "  * Incomplete actions (RED markers)" -ForegroundColor Gray
Write-Host "  * Process Failed detection" -ForegroundColor Gray
Write-Host "  * Agent ERROR logs" -ForegroundColor Gray
Write-Host "  * GaussDB FATAL/PANIC with deduplication" -ForegroundColor Gray
Write-Host "=========================================" -ForegroundColor Cyan
