let currentExtractPath = '';
let selectedFile = null;
let defaultDirectories = {};

function handleFileSelect(input) {
    if (input.files && input.files[0]) {
        selectedFile = input.files[0];
        document.getElementById('fileLabel').innerHTML = '✅ 已选择: ' + selectedFile.name;
        document.getElementById('fileInfo').innerHTML = '<strong>文件名:</strong> ' + selectedFile.name + '<br>' +
            '<strong>大小:</strong> ' + formatFileSize(selectedFile.size) + '<br>' +
            '<strong>类型:</strong> ' + selectedFile.type || '未知';
        document.getElementById('fileInfo').classList.add('show');
    } else {
        selectedFile = null;
        document.getElementById('fileLabel').innerHTML = '👆 点击选择文件或拖拽到此处';
        document.getElementById('fileInfo').classList.remove('show');
    }
}

async function loadDefaultDirectories() {
    try {
        const response = await fetch('/api/default-directories');
        const result = await response.json();
        if (result.success === 'true') {
            defaultDirectories = result;
        }
    } catch (error) {
        console.error('加载默认目录失败:', error);
    }
}

function setDirectory(type) {
    if (Object.keys(defaultDirectories).length === 0) {
        alert('目录信息未加载，请刷新页面重试');
        return;
    }

    let path = '';
    switch(type) {
        case 'desktop':
            path = defaultDirectories.desktop || '';
            break;
        case 'downloads':
            path = defaultDirectories.downloads || '';
            break;
        case 'documents':
            path = defaultDirectories.documents || '';
            break;
        case 'default':
            path = defaultDirectories.defaultExtract || '';
            break;
    }

    document.getElementById('targetDir').value = path;
}

// 页面加载时获取默认目录
document.addEventListener('DOMContentLoaded', loadDefaultDirectories);

function formatFileSize(bytes) {
    if (bytes === 0) return '0 Bytes';
    const k = 1024;
    const sizes = ['Bytes', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
}

async function uploadAndDecompress() {
    if (!selectedFile) {
        showStatus('请先选择要上传的压缩文件', 'error');
        return;
    }

    const targetDir = document.getElementById('targetDir').value.trim();
    const statusEl = document.getElementById('decompressStatus');

    statusEl.className = 'status-message loading';
    statusEl.innerHTML = '📤 正在上传文件...<br><small>（大文件可能需要一些时间）</small>';
    statusEl.style.display = 'block';

    try {
        // Step 1: Upload file
        const formData = new FormData();
        formData.append('file', selectedFile);

        const uploadResponse = await fetch('/api/upload-file', {
            method: 'POST',
            body: formData
        });

        const uploadResult = await uploadResponse.json();

        if (!uploadResult.success) {
            showStatus('❌ 文件上传失败: ' + uploadResult.message, 'error');
            return;
        }

        statusEl.innerHTML = '✅ 上传成功！正在解压（包含嵌套压缩包）...';

        // Step 2: Decompress file
        const decompressResponse = await fetch('/api/decompress', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                sourcePath: uploadResult.filePath,
                targetDir: targetDir || ''
            })
        });

        const decompressResult = await decompressResponse.json();

        if (decompressResult.success) {
            currentExtractPath = decompressResult.extractPath;

            // 提取目录名用于友好显示
            let displayPath = decompressResult.extractPath;
            let dirName = displayPath.split(/[\\/]/).pop() || displayPath;

            showStatus(
                `✅ 上传并解压成功！` +
                `<br>📁 原文件: <strong>${uploadResult.fileName}</strong>` +
                `<br>📂 解压目录: <code>${displayPath}</code>` +
                `<br><br>💡 <strong>提示:</strong> 文件已解压到 <strong>${dirName}</strong> 子目录中` +
                `<br>&nbsp;&nbsp;&nbsp;&nbsp;所有嵌套的 .zip/.tar.gz 文件已自动处理`,
                'success'
            );
        } else {
            showStatus(`❌ 解压失败：${decompressResult.message}`, 'error');
        }
    } catch (error) {
        console.error('操作失败:', error);
        showStatus('❌ 操作失败: ' + error.message, 'error');
    }
}

async function analyzeLogs() {
    if (!currentExtractPath) {
        alert('请先上传并解压文件');
        return;
    }

    const startTime = document.getElementById('startTime').value;
    const endTime = document.getElementById('endTime').value;
    const maxRows = parseInt(document.getElementById('maxRows').value) || 100;

    try {
        const response = await fetch('/api/analyze', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                extractDir: currentExtractPath,
                startTime,
                endTime,
                maxRows
            })
        });

        const data = await response.json();

        renderTimeline(data.actionLogs || []);
        renderProcessFailed(data.processFailedLogs || []);
        renderAgentErrors(data.agentErrorLogs || []);
        renderGaussdbFatal(data.gaussdbFatalLogs || []);

    } catch (error) {
        console.error('分析失败:', error);
        alert('分析日志时出错：' + error.message);
    }
}

function switchTab(tabName) {
    document.querySelectorAll('.tab-btn').forEach(btn => btn.classList.remove('active'));
    document.querySelectorAll('.tab-content').forEach(content => content.classList.remove('active'));

    event.target.classList.add('active');
    document.getElementById(tabName + '-tab').classList.add('active');
}

function renderTimeline(actionLogs) {
    const container = document.getElementById('timelineContainer');

    if (!actionLogs || actionLogs.length === 0) {
        container.innerHTML = '<div class="no-data">暂无 Action 日志数据</div>';
        return;
    }

    container.innerHTML = actionLogs.map(log => `
        <div class="timeline-item ${!log.complete ? 'incomplete' : ''}">
            <div class="timeline-time">${formatDateTime(log.timestamp)}</div>
            <div>
                <span class="timeline-type type-${log.type}">${log.type.toUpperCase()}</span>
                <span class="timeline-action">${escapeHtml(log.actionName)}</span>
            </div>
            <div class="timeline-path">📄 ${escapeHtml(log.filePath)}</div>
        </div>
    `).join('');
}

function renderProcessFailed(logs) {
    const container = document.getElementById('processFailedContainer');

    if (!logs || logs.length === 0) {
        container.innerHTML = '<div class="no-data">暂无 Process Failed 日志</div>';
        return;
    }

    container.innerHTML = logs.map(log => `
        <div class="log-entry">
            <span class="log-timestamp">${formatDateTime(log.timestamp)}</span>
            <span class="log-message">${escapeHtml(log.message)}</span>
            <div class="log-path">📄 ${escapeHtml(log.filePath)}</div>
        </div>
    `).join('');
}

function renderAgentErrors(logs) {
    const container = document.getElementById('agentErrorsContainer');

    if (!logs || logs.length === 0) {
        container.innerHTML = '<div class="no-data">暂无 Agent ERROR 日志</div>';
        return;
    }

    container.innerHTML = logs.map(log => `
        <div class="log-entry error">
            <span class="log-timestamp">${formatDateTime(log.timestamp)}</span>
            <span class="log-level level-ERROR">${log.level}</span>
            <span class="log-message">${escapeHtml(log.message)}</span>
            <div class="log-path">📄 ${escapeHtml(log.filePath)}</div>
        </div>
    `).join('');
}

function renderGaussdbFatal(logs) {
    const container = document.getElementById('gaussdbFatalContainer');

    if (!logs || logs.length === 0) {
        container.innerHTML = '<div class="no-data">暂无 GaussDB FATAL/PANIC 日志</div>';
        return;
    }

    container.innerHTML = logs.map(log => `
        <div class="log-entry ${log.level.toLowerCase()}">
            <span class="log-timestamp">${formatDateTime(log.timestamp)}</span>
            <span class="log-level level-${log.level}">${log.level}</span>
            <span class="log-message">${escapeHtml(log.message)}</span>
            <div class="log-path">📄 ${escapeHtml(log.filePath)}</div>
        </div>
    `).join('');
}

function formatDateTime(dateTimeStr) {
    if (!dateTimeStr) return '未知时间';

    try {
        const date = new Date(dateTimeStr);
        return date.toLocaleString('zh-CN', {
            year: 'numeric',
            month: '2-digit',
            day: '2-digit',
            hour: '2-digit',
            minute: '2-digit',
            second: '2-digit'
        });
    } catch (e) {
        return dateTimeStr;
    }
}

function escapeHtml(text) {
    if (!text) return '';
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

function showStatus(message, type) {
    const statusEl = document.getElementById('decompressStatus');
    statusEl.className = `status-message ${type}`;
    statusEl.innerHTML = message;
    statusEl.style.display = 'block';
}

function resetAll() {
    // Reset file selection
    selectedFile = null;
    document.getElementById('fileInput').value = '';
    document.getElementById('fileLabel').innerHTML = '👆 点击选择文件或拖拽到此处';
    document.getElementById('fileInfo').classList.remove('show');
    document.getElementById('fileInfo').innerHTML = '';

    // Reset directory
    document.getElementById('targetDir').value = '';

    // Reset time filters
    document.getElementById('startTime').value = '2024-01-14T00:00';
    document.getElementById('endTime').value = '2024-01-16T23:59';

    // Reset max rows
    document.getElementById('maxRows').value = '100';

    // Clear extract path
    currentExtractPath = '';

    // Clear results
    renderTimeline([]);
    renderProcessFailed([]);
    renderAgentErrors([]);
    renderGaussdbFatal([]);

    // Clear status
    showStatus('✅ 状态已重置，可以重新开始', 'success');

    console.log('Application state reset');
}

async function cleanupFiles() {
    if (!confirm('确定要清理临时文件吗？这将删除解压产生的临时目录。')) {
        return;
    }

    try {
        const response = await fetch('/api/cleanup', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                extractDir: currentExtractPath
            })
        });

        const result = await response.json();

        if (result.success) {
            // Reset state after cleanup
            resetAll();
            showStatus('🗑️ 临时文件清理完成！状态已重置。', 'success');
        } else {
            showStatus('❌ 清理失败：' + result.message, 'error');
        }
    } catch (error) {
        console.error('Cleanup failed:', error);
        showStatus('❌ 清理失败：' + error.message, 'error');
    }
}
