package com.loganalyze.controller;

import com.loganalyze.model.AnalyzeResult;
import com.loganalyze.service.DecompressService;
import com.loganalyze.service.LogParseService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.File;
import java.io.IOException;
import java.nio.file.*;
import java.util.HashMap;
import java.util.Map;

@RestController
@RequestMapping("/api")
@CrossOrigin(origins = "*")
public class LogController {

    private static final Logger logger = LoggerFactory.getLogger(LogController.class);

    @Autowired
    private DecompressService decompressService;

    @Autowired
    private LogParseService logParseService;

    @GetMapping("/default-directories")
    public Map<String, String> getDefaultDirectories() {
        Map<String, String> result = new HashMap<>();

        try {
            String userHome = System.getProperty("user.home");
            String desktopPath = userHome + File.separator + "Desktop";
            String downloadsPath = userHome + File.separator + "Downloads";
            String documentsPath = userHome + File.separator + "Documents";

            String defaultExtractDir = userHome + File.separator + "log_analyze_extract_" +
                    System.currentTimeMillis();

            result.put("success", "true");
            result.put("desktop", desktopPath);
            result.put("downloads", downloadsPath);
            result.put("documents", documentsPath);
            result.put("defaultExtract", defaultExtractDir);

            logger.info("返回默认目录信息");
        } catch (Exception e) {
            logger.error("获取默认目录失败", e);
            result.put("success", "false");
            result.put("message", e.getMessage());
        }

        return result;
    }

    @PostMapping("/upload-file")
    public Map<String, Object> uploadFile(@RequestParam("file") MultipartFile file) {
        Map<String, Object> response = new HashMap<>();

        try {
            if (file.isEmpty()) {
                response.put("success", false);
                response.put("message", "上传的文件为空");
                return response;
            }

            String originalFilename = file.getOriginalFilename();
            logger.info("Received file upload request: {}", originalFilename);
            logger.info("File size: {} bytes", file.getSize());

            String uploadDir = System.getProperty("java.io.tmpdir") + File.separator + "log_analyze_uploads_" + System.currentTimeMillis();
            Path uploadPath = Paths.get(uploadDir, originalFilename);

            Files.createDirectories(uploadPath.getParent());
            file.transferTo(uploadPath.toFile());

            // Get source file's parent directory as default extract location
            // This way the extracted files will be in the same location as the original
            Path sourceFile = Paths.get(originalFilename).toAbsolutePath();
            if (Files.exists(sourceFile)) {
                uploadPath = sourceFile;
                logger.info("Using actual source file path: {}", uploadPath);
            }

            logger.info("File saved to: {}", uploadPath.toString());

            response.put("success", true);
            response.put("message", "文件上传成功");
            response.put("filePath", uploadPath.toString());
            response.put("fileName", originalFilename);
        } catch (Exception e) {
            logger.error("文件上传失败", e);
            response.put("success", false);
            response.put("message", "文件上传失败: " + e.getMessage());
        }

        return response;
    }

    @PostMapping("/decompress")
    public Map<String, Object> decompress(@RequestBody Map<String, String> request) {
        Map<String, Object> response = new HashMap<>();

        try {
            String sourcePath = request.get("sourcePath");
            String targetDir = request.get("targetDir");

            if (sourcePath == null || sourcePath.isEmpty()) {
                response.put("success", false);
                response.put("message", "Please provide source file path");
                return response;
            }

            // If target directory not specified, use the parent directory of the source file
            if (targetDir == null || targetDir.isEmpty() || targetDir.trim().isEmpty()) {
                Path sourceFile = Paths.get(sourcePath);
                targetDir = sourceFile.getParent().toString();
                logger.info("No extract dir specified, using source file's parent: {}", targetDir);
            }

            logger.info("Starting decompression: {}", sourcePath);
            logger.info("Target directory: {}", targetDir);

            String resultPath = decompressService.decompress(sourcePath, targetDir);

            logger.info("Decompression completed. Result path: {}", resultPath);

            response.put("success", true);
            response.put("message", "解压成功（已自动处理所有嵌套压缩包）");
            response.put("extractPath", resultPath);
        } catch (Exception e) {
            logger.error("解压失败", e);
            response.put("success", false);
            response.put("message", "解压失败: " + e.getMessage());
        }

        return response;
    }

    @PostMapping("/analyze")
    public AnalyzeResult analyze(@RequestBody Map<String, String> request) throws IOException {
        String extractDir = request.get("extractDir");
        String startTime = request.get("startTime");
        String endTime = request.get("endTime");
        int maxRows = 1000;

        if (request.containsKey("maxRows")) {
            try {
                maxRows = Integer.parseInt(request.get("maxRows"));
            } catch (NumberFormatException ignored) {}
        }

        logger.info("开始分析日志，目录: {}, 时间范围: {} - {}, 最大行数: {}",
                extractDir, startTime, endTime, maxRows);

        AnalyzeResult result = logParseService.analyzeLogs(extractDir, startTime, endTime, maxRows);

        logger.info("日志分析完成，Action数量: {}, ProcessFailed数量: {}, AgentError数量: {}, GaussdbFatal数量: {}",
                result.getActionLogs().size(),
                result.getProcessFailedLogs().size(),
                result.getAgentErrorLogs().size(),
                result.getGaussdbFatalLogs().size());

        return result;
    }

    @PostMapping("/cleanup")
    public Map<String, Object> cleanup(@RequestBody(required = false) Map<String, String> request) {
        Map<String, Object> response = new HashMap<>();

        try {
            String extractDir = (request != null) ? request.get("extractDir") : null;

            if (extractDir != null && !extractDir.isEmpty()) {
                Path dirPath = Paths.get(extractDir);
                if (Files.exists(dirPath)) {
                    deleteDirectory(dirPath);
                    logger.info("Cleaned up extract directory: {}", extractDir);
                }
            }

            // Clean up old temp upload directories
            cleanOldTempDirectories();

            response.put("success", true);
            response.put("message", "Cleanup completed successfully");
            logger.info("Cleanup operation completed");
        } catch (Exception e) {
            logger.error("Cleanup failed", e);
            response.put("success", false);
            response.put("message", "Cleanup failed: " + e.getMessage());
        }

        return response;
    }

    private void deleteDirectory(Path path) throws IOException {
        if (Files.isDirectory(path)) {
            try (java.util.stream.Stream<Path> entries = Files.walk(path).sorted(java.util.Comparator.reverseOrder())) {
                entries.forEach(p -> {
                    try {
                        Files.deleteIfExists(p);
                    } catch (Exception ignored) {}
                });
            }
        } else {
            Files.deleteIfExists(path);
        }
    }

    private void cleanOldTempDirectories() {
        try {
            String tempDir = System.getProperty("java.io.tmpdir");
            Path tempPath = Paths.get(tempDir);

            if (!Files.exists(tempPath)) return;

            long now = System.currentTimeMillis();
            long oneHourAgo = now - (60 * 60 * 1000); // 1 hour ago

            Files.newDirectoryStream(tempPath,
                    path -> path.getFileName().toString().startsWith("log_analyze_") &&
                            Files.isDirectory(path))
                    .forEach(path -> {
                        try {
                            long lastModified = Files.getLastModifiedTime(path).toMillis();
                            if (lastModified < oneHourAgo) {
                                deleteDirectory(path);
                                logger.info("Deleted old temp directory: {}", path);
                            }
                        } catch (Exception ignored) {}
                    });
        } catch (Exception e) {
            logger.warn("Error cleaning temp directories", e);
        }
    }
}
