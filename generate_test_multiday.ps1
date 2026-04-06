# Test Log Generator - Multi-node with LARGE time span (3 days)
# Time range: 2024-01-14 to 2024-01-16
# Perfect for testing time-based filtering!

param(
    [string]$OutputDir = ".\test_logs",
    [string]$OutputFile = "gaussdb_cluster_multiday.zip",
    [int]$NodeCount = 3
)

Write-Host "[INFO] Generating multi-day multi-node test logs..." -ForegroundColor Cyan
Write-Host "[INFO] Time span: 2024-01-14 ~ 2024-01-16 (3 days)" -ForegroundColor Cyan
Write-Host "[INFO] Number of nodes: $NodeCount" -ForegroundColor Cyan

$ErrorActionPreference = "Stop"

$workDir = Join-Path $env:TEMP "gaussdb_multiday_$(Get-Random)"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

$nodeIPs = @("192.168.1.100", "192.168.1.101", "192.168.1.102")
if ($NodeCount -lt 3) {
    $nodeIPs = $nodeIPs[0..($NodeCount-1)]
}

foreach ($nodeIP in $nodeIPs) {
    Write-Host ""
    Write-Host "[PROCESSING] Node: $nodeIP" -ForegroundColor Yellow

    $nodeDir = Join-Path $workDir "$nodeIP.zip"
    $logfilesDir = Join-Path $nodeDir "logfiles"
    $logZipDir = Join-Path $logfilesDir "log"
    $gsLogDir = Join-Path $logZipDir "gs_log"
    $roachDir = Join-Path $logZipDir "roach"
    $agentDir = Join-Path $roachDir "agent"
    $controllerDir = Join-Path $roachDir "controller"

    $dnDir = Join-Path $gsLogDir "dn_6001"
    $cnDir = Join-Path $gsLogDir "cn_5001"

    $dirs = @($nodeDir, $logfilesDir, $logZipDir, $gsLogDir, $roachDir,
              $agentDir, $controllerDir, $dnDir, $cnDir)
    foreach ($dir in $dirs) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    # ============================================================
    # Roach Controller logs - SPANNING 3 DAYS
    # Day 1 (Jan 14): Initial setup and first backup
    # Day 2 (Jan 15): Main operations with errors
    # Day 3 (Jan 16): Cleanup and incomplete actions
    # ============================================================
    $controllerLogFile = Join-Path $controllerDir "roach_controller-2024-01.log"

    if ($nodeIP -eq "192.168.1.100") {
        $controllerLines = @(
            # === DAY 1: Jan 14, 2024 (Setup Phase) ===
            '2024-01-14 08:00:00.123[12345][INFO] System startup on node ' + $nodeIP,
            '2024-01-14 08:00:05.567[12346][INFO] action is [system_init] enter',
            '2024-01-14 08:00:10.111[12348][INFO] Initializing system components',
            '2024-01-14 08:00:15.444[12349][INFO] action is [system_init] leave',
            '2024-01-14 09:00:00.000[12350][INFO] action is [morning_backup] enter',
            '2024-01-14 09:05:00.111[12351][INFO] Starting daily morning backup',
            '2024-01-14 09:10:00.222[12352][INFO] Backup progress: 20%',
            '2024-01-14 09:15:00.333[12353][INFO] Backup progress: 45%',
            '2024-01-14 09:20:00.444[12354][INFO] action is [morning_backup] leave',

            # === DAY 2: Jan 15, 2024 (Main Operations + ERRORS) ===
            '2024-01-15 10:00:00.555[12400][INFO] New day operations starting',
            '2024-01-15 10:00:05.666[12401][INFO] action is [cluster_check] enter',
            '2024-01-15 10:00:10.777[12402][INFO] Checking cluster health status',
            '2024-01-15 10:00:15.888[12403][INFO] All nodes healthy',
            '2024-01-15 10:00:20.999[12404][INFO] action is [cluster_check] leave',
            '2024-01-15 11:00:00.111[12410][INFO] action is [full_backup] enter',
            '2024-01-15 11:05:00.222[12411][INFO] Executing full cluster backup',
            '2024-01-15 11:30:00.333[12412][WARNING] Backup running longer than expected',
            '2024-01-15 12:00:00.444[12413][ERROR] process failed - checksum verification error at block #5678',
            '2024-01-15 12:05:00.555[12414][INFO] Retrying verification...',
            '2024-01-15 12:10:00.666[12415][INFO] Verification successful on retry',
            '2024-01-15 12:15:00.777[12416][INFO] action is [full_backup] leave',
            '2024-01-15 14:00:00.888[12420][INFO] action is [incremental_sync] enter',
            '2024-01-15 14:30:00.999[12421][INFO] Synchronizing incremental changes',
            '2024-01-15 15:00:00.000[12422][INFO] action is [incremental_sync] leave',

            # === DAY 3: Jan 16, 2024 (Cleanup + INCOMPLETE actions) ===
            '2024-01-16 09:00:00.111[12500][INFO] Final day operations',
            '2024-01-16 09:05:00.222[12501][INFO] action is [cleanup_temp] enter',
            '2024-01-16 09:10:00.333[12502][INFO] Cleaning temporary files',
            '2024-01-16 09:15:00.444[12503][INFO] action is [cleanup_temp] leave',
            '2024-01-16 10:00:00.555[12510][INFO] action is [generate_final_report] enter',
            '2024-01-16 10:05:00.666[12511][INFO] Generating comprehensive report'
            # NOTE: NO leave for generate_final_report - will show as RED/incomplete!
        )
    } elseif ($nodeIP -eq "192.168.1.101") {
        $controllerLines = @(
            # === DAY 1: Jan 14 ===
            '2024-01-14 12:00:00.223[22345][INFO] Agent started on node ' + $nodeIP,
            '2024-01-14 13:00:00.334[22346][INFO] action is [data_collection] enter',
            '2024-01-14 13:30:00.445[22347][INFO] Collecting node metrics',
            '2024-01-14 14:00:00.556[22348][INFO] action is [data_collection] leave',

            # === DAY 2: Jan 15 (with ERROR) ===
            '2024-01-15 08:00:00.667[22350][INFO] Morning health check',
            '2024-01-15 09:00:00.778[22351][INFO] action is [wal_archive] enter',
            '2024-01-15 09:30:00.889[22352][INFO] Archiving WAL logs',
            '2024-01-15 10:00:00.000[22353][ERROR] process failed - WAL archive corrupted, cannot read segment 0A3F',
            '2024-01-15 10:15:00.111[22354][INFO] Attempting repair operation...',
            '2024-01-15 10:30:00.222[22355][INFO] Repair completed successfully',
            '2024-01-15 11:00:00.333[22356][INFO] action is [wal_archive] leave',
            '2024-01-15 15:00:00.444[22360][INFO] action is [index_rebuild] enter',
            '2024-01-15 16:00:00.555[22361][INFO] Rebuilding database indexes',
            '2024-01-15 17:00:00.666[22362][INFO] action is [index_rebuild] leave',

            # === DAY 3: Jan 16 ===
            '2024-01-16 11:00:00.777[22370][INFO] Post-maintenance checks',
            '2024-01-16 12:00:00.888[22371][INFO] action is [validate_cluster] enter',
            '2024-01-16 12:30:00.999[22372][INFO] Validating cluster consistency'
            # NOTE: Incomplete - no leave!
        )
    } else {
        $controllerLines = @(
            # === DAY 1: Jan 14 ===
            '2024-01-14 14:00:00.445[32345][INFO] CN Coordinator initialized on ' + $nodeIP,
            '2024-01-14 15:00:00.556[32346][INFO] action is [load_balancing_config] enter',
            '2024-01-14 15:30:00.667[32347][INFO] Configuring load balancing rules',
            '2024-01-14 16:00:00.778[32348][INFO] action is [load_balancing_config] leave',

            # === DAY 2: Jan 15 ===
            '2024-01-15 10:00:00.889[32350][INFO] Processing user queries',
            '2024-01-15 11:00:00.000[32351][INFO] action is [query_optimization] enter',
            '2024-01-15 11:30:00.111[32352][INFO] Analyzing query patterns',
            '2024-01-15 12:00:00.222[32353][INFO] Optimizing slow queries',
            '2024-01-15 13:00:00.333[32354][INFO] action is [query_optimization] leave',

            # === DAY 3: Jan 16 ===
            '2024-01-16 09:00:00.444[32360][INFO] Routine maintenance',
            '2024-01-16 10:00:00.555[32361][INFO] action is [statistics_update] enter',
            '2024-01-16 11:00:00.666[32362][INFO] Updating table statistics',
            '2024-01-16 12:00:00.777[32363][INFO] action is [statistics_update] leave',
            '2024-01-16 14:00:00.888[32370][INFO] action is [prepare_upgrade] enter',
            '2024-01-16 15:00:00.999[32371][INFO] Preparing system for version upgrade',
            '2024-01-16 15:30:00.111[32372][INFO] Downloading upgrade packages',
            '2024-01-16 16:00:00.222[32373][ERROR] process failed - upgrade package checksum mismatch',
            '2024-01-16 16:05:00.333[32374][INFO] Rolling back upgrade preparation',
            '2024-01-16 16:10:00.444[32375][INFO] action is [prepare_upgrade] leave'
        )
    }

    $controllerLines | Out-File -FilePath $controllerLogFile -Encoding UTF8
    Write-Host "  [OK] Controller log generated (3-day span)" -ForegroundColor Gray

    # ============================================================
    # Roach Agent logs - Multi-day with errors
    # ============================================================
    $agentLogFile = Join-Path $agentDir "roach_agent-2024-01.log"
    $agentLines = @(
        ('2024-01-14 07:55:00.000[10001][INFO] Agent service started on ' + $nodeIP),
        '2024-01-14 08:00:00.111[10002][DEBUG] Loading configuration from /etc/roach/agent.conf',

        # Day 1 Errors
        '2024-01-14 10:00:00.222[10003][ERROR] Failed to connect to primary database: Connection timeout after 60s',
        '2024-01-14 10:05:00.333[10004][ERROR] Retry attempt 1/3 failed: Host unreachable',

        # Day 2 Errors (more severe)
        '2024-01-15 09:00:00.444[10010][ERROR] Disk space critical warning: /data partition at 95% capacity',
        '2024-01-15 09:30:00.555[10011][ERROR] Cannot write to backup location: No space left on device (errno=28)',
        '2024-01-15 10:00:00.666[10012][ERROR] Network packet loss detected: 15% drop rate to storage server',
        '2024-01-15 14:00:00.777[10013][ERROR] SSL handshake failed with remote server: certificate expired',

        # Day 3 Errors
        '2024-01-16 08:00:00.888[10020][ERROR] Memory usage exceeded threshold: 85% of 16GB used',
        '2024-01-16 11:00:00.999[10021][ERROR] Database connection pool exhausted: all 100 connections in use'
    )
    $agentLines | Out-File -FilePath $agentLogFile -Encoding UTF8
    Write-Host "  [OK] Agent log generated (multi-day errors)" -ForegroundColor Gray

    # ============================================================
    # GaussDB DN logs - FATAL/PANIC across multiple days + duplicates
    # ============================================================
    $gaussdbDNLog = Join-Path $dnDir "gaussdb-2024-01.log"
    $gaussdbDNLines = @(
        # Day 1
        ('2024-01-14 06:00:00.000[20001][LOG] Database system starting up'),
        '2024-01-14 06:05:00.111[20002][INFO] Autovacuum launcher initialized',
        '2024-01-14 18:00:00.222[20003][FATAL] could not allocate shared memory segment: Invalid argument',
        '2024-01-14 18:00:01.333[20003][DETAIL] shmget(key=5432001, size=1073741824, 0600) failed',
        '2024-01-14 18:00:02.444[20003][HINT] This error usually means PostgreSQL request exceeded kernel limits',

        # Day 2 (Multiple FATAL/PANIC + duplicates for dedup test)
        '2024-01-15 02:00:00.555[20010][PANIC] could not write to WAL file pg_xlog/000000010000000000000002: I/O error',
        '2024-01-15 02:00:01.666[20010][CONTEXT] WAL writer process, writing 8192 bytes',
        '2024-01-15 02:00:02.777[20010][PANIC] database system was interrupted; last known up at 2024-01-15 01:59:58',
        '2024-01-15 08:00:00.888[20015][LOG] Database system recovered and ready',
        '2024-01-15 10:00:00.999[20018][FATAL] invalid page header in block 5 of relation base/16384/2662',
        '2024-01-15 10:00:01.111[20018][HINT] Possible index corruption detected, recommend REINDEX',
        '2024-01-15 14:00:00.222[20020][FATAL] out of memory: failed on request of size 10485760',
        '2024-01-15 14:00:01.333[20020][DETAIL] Query that triggered the error: SELECT * FROM large_table WHERE ...',

        # DUPLICATE entries (same message, different timestamp - for dedup testing)
        '2024-01-15 16:00:00.444[20025][FATAL] invalid page header in block 5 of relation base/16384/2662',
        '2024-01-15 16:00:01.555[20025][HINT] Possible index corruption detected, recommend REINDEX',
        '2024-01-15 18:00:00.666[20028][PANIC] could not write to WAL file pg_xlog/000000010000000000000002: I/O error',
        '2024-01-15 18:00:01.777[20028][CONTEXT] WAL writer process, writing 8192 bytes',

        # Day 3
        '2024-01-16 03:00:00.888[20035][FATAL] terminating connection due to administrator command: SHUTDOWN',
        '2024-01-16 03:00:01.999[20036][LOG] Database system shutting down'
    )
    $gaussdbDNLines | Out-File -FilePath $gaussdbDNLog -Encoding UTF8
    Write-Host "  [OK] GaussDB DN log generated (3-day FATAL/PANIC + duplicates)" -ForegroundColor Gray

    # ============================================================
    # GaussDB CN logs
    # ============================================================
    $gaussdbCNLog = Join-Path $cnDir "gaussdb-2024-01.log"
    $gaussdbCNLines = @(
        # Day 1
        ('2024-01-14 07:00:00.000[30001][LOG] CN Coordinator initializing on ' + $nodeIP),
        '2024-01-14 07:05:00.111[30002][LOG] Connected to 3 datanodes',

        # Day 2
        '2024-01-15 09:00:00.222[30005][FATAL] lost connection to datanode dn_6001 (192.168.1.100): Connection reset',
        '2024-01-15 09:00:01.333[30005][HINT] Network instability detected, check switch configuration',
        '2024-01-15 09:05:00.444[30006][LOG] Reconnected to dn_6001 after retry',
        '2024-01-15 14:00:00.555[30010][PANIC] received immediate shutdown signal from monitoring system',
        '2024-01-15 14:00:01.666[30011][LOG] Aborting 47 active transactions',

        # Day 3
        '2024-01-16 10:00:00.777[30015][FATAL] cannot allocate memory for sort operation: requires 2GB, available 512MB',
        '2024-01-16 10:00:01.888[30015][HINT] Consider increasing work_mem or simplifying the query'
    )
    $gaussdbCNLines | Out-File -FilePath $gaussdbCNLog -Encoding UTF8
    Write-Host "  [OK] GaussDB CN log generated" -ForegroundColor Gray

    # Compress inner log directory into nested archive
    $logZipPath = Join-Path $logfilesDir "log.zip"
    Compress-Archive -Path "$logZipDir\*" -DestinationPath $logZipPath -Force
    Remove-Item -Recurse -Force $logZipDir
    Write-Host "  [OK] Nested log.zip created" -ForegroundColor Gray
}

# Create final package
Write-Host ""
Write-Host "[INFO] Creating final package..." -ForegroundColor Yellow

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

$finalOutputPath = Join-Path $OutputDir $OutputFile
Compress-Archive -Path "$workDir\*" -DestinationPath $finalOutputPath -Force

Remove-Item -Recurse -Force $workDir

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "[SUCCESS] Multi-day test package created!" -ForegroundColor Cyan
Write-Host "" -ForegroundColor Cyan
Write-Host ("Location: " + $finalOutputPath) -ForegroundColor White
Write-Host "" -ForegroundColor White
Write-Host "Time Coverage:" -ForegroundColor White
Write-Host "  * Day 1: 2024-01-14 (System init, morning backup)" -ForegroundColor Gray
Write-Host "  * Day 2: 2024-01-15 (Main ops, multiple FATAL/ERROR)" -ForegroundColor Red
Write-Host "  * Day 3: 2024-01-16 (Cleanup, incomplete actions)" -ForegroundColor Yellow
Write-Host "" -ForegroundColor White
Write-Host "Test Time Filtering:" -ForegroundColor White
Write-Host "  * Try: 2024-01-14 00:00 to 2024-01-15 23:59 (2 days)" -ForegroundColor Gray
Write-Host "  * Try: 2024-01-15 08:00 to 2024-01-15 18:00 (Day 2 only)" -ForegroundColor Gray
Write-Host "  * Try: 2024-01-16 00:00 to 2024-01-16 23:59 (incomplete actions)" -ForegroundColor Gray
Write-Host "" -ForegroundColor White
Write-Host "Features Tested:" -ForegroundColor White
Write-Host "  + HTML5 file upload (Win11 compatible!)" -ForegroundColor Green
Write-Host "  + Nested archive extraction (.zip inside .zip)" -ForegroundColor Green
Write-Host "  + Multi-node cluster (3 IPs)" -ForegroundColor Green
Write-Host "  + Action timeline (with RED incomplete markers)" -ForegroundColor Green
Write-Host "  + Process Failed detection" -ForegroundColor Green
Write-Host "  + Agent ERROR filtering (uppercase only)" -ForegroundColor Green
Write-Host "  + GaussDB FATAL/PANIC with deduplication" -ForegroundColor Green
Write-Host "  + Time-range filtering (3-day span)" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Cyan
