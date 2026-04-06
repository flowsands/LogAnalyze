package com.loganalyze.service;

import org.apache.commons.compress.archivers.tar.TarArchiveEntry;
import org.apache.commons.compress.archivers.tar.TarArchiveInputStream;
import org.apache.commons.compress.compressors.gzip.GzipCompressorInputStream;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.io.*;
import java.nio.file.*;
import java.util.ArrayList;
import java.util.Enumeration;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

@Service
public class DecompressService {

    private static final Logger logger = LoggerFactory.getLogger(DecompressService.class);
    private static final int MAX_RECURSION_DEPTH = 5;

    public String decompress(String sourcePath, String targetDir) throws IOException {
        Path source = Paths.get(sourcePath);
        if (!Files.exists(source)) {
            throw new FileNotFoundException("Source file not found: " + sourcePath);
        }

        Path target = Paths.get(targetDir);
        Files.createDirectories(target);

        String fileName = source.getFileName().toString();
        String baseName = getBaseNameWithoutExt(fileName);

        Path extractDir = target.resolve(baseName);
        Files.createDirectories(extractDir);

        logger.info("Starting decompression: {} -> {}", fileName, extractDir.toAbsolutePath());

        if (fileName.endsWith(".tar.gz") || fileName.endsWith(".tgz")) {
            decompressTarGz(source, extractDir);
        } else if (fileName.endsWith(".zip")) {
            decompressZip(source, extractDir);
        } else {
            throw new IllegalArgumentException("Unsupported file format: " + fileName);
        }

        logger.info("Outer layer decompressed, processing nested archives...");

        Set<String> processedFiles = new HashSet<>();
        decompressNestedArchives(extractDir, processedFiles, 0);

        logger.info("All decompression completed! Result path: {}", extractDir.toAbsolutePath());

        return extractDir.toString();
    }

    private void decompressNestedArchives(Path directory, Set<String> processedFiles, int depth) throws IOException {
        if (depth > MAX_RECURSION_DEPTH) {
            logger.warn("Max recursion depth reached: {}, stopping", depth);
            return;
        }

        List<Path> nestedArchives = new ArrayList<>();

        try {
            Files.walk(directory)
                    .filter(path -> !Files.isDirectory(path))
                    .filter(path -> {
                        String name = path.getFileName().toString().toLowerCase();
                        return name.endsWith(".zip") || name.endsWith(".tar.gz") || name.endsWith(".tgz");
                    })
                    .forEach(nestedArchives::add);
        } catch (Exception e) {
            logger.error("Failed to scan directory: {}", directory, e);
            return;
        }

        for (Path archive : nestedArchives) {
            String archiveKey = archive.toAbsolutePath().toString();

            if (processedFiles.contains(archiveKey)) {
                continue;
            }
            processedFiles.add(archiveKey);

            Path extractDir = archive.getParent();

            try {
                String fileName = archive.getFileName().toString();
                long fileSize = Files.size(archive);
                logger.info("[Depth{}] Found nested archive: {} ({})", depth + 1, fileName, formatFileSize(fileSize));

                if (fileName.toLowerCase().endsWith(".tar.gz") || fileName.toLowerCase().endsWith(".tgz")) {
                    decompressTarGz(archive, extractDir);
                } else if (fileName.toLowerCase().endsWith(".zip")) {
                    decompressZip(archive, extractDir);
                }

                Files.deleteIfExists(archive);
                logger.info("[OK] Nested archive decompressed and deleted: {}", fileName);

            } catch (Exception e) {
                logger.error("[ERROR] Failed to decompress nested file: {}, error: {}", archive, e.getMessage());
            }
        }

        if (!nestedArchives.isEmpty()) {
            decompressNestedArchives(directory, processedFiles, depth + 1);
        }
    }

    private void decompressZip(Path zipPath, Path targetDir) throws IOException {
        try (ZipFile zipFile = new ZipFile(zipPath.toFile())) {
            Enumeration<? extends ZipEntry> entries = zipFile.entries();

            while (entries.hasMoreElements()) {
                ZipEntry entry = entries.nextElement();

                String entryName = entry.getName();
                if (entryName.contains("..") || entryName.startsWith("/") || entryName.startsWith("\\")) {
                    logger.warn("Skipping unsafe ZIP entry: {}", entryName);
                    continue;
                }

                Path entryPath = targetDir.resolve(entryName);

                if (!entryPath.startsWith(targetDir.normalize())) {
                    logger.warn("Skipping path traversal attempt: {}", entryName);
                    continue;
                }

                if (entry.isDirectory()) {
                    Files.createDirectories(entryPath);
                } else {
                    Files.createDirectories(entryPath.getParent());
                    try (InputStream is = zipFile.getInputStream(entry);
                         OutputStream os = Files.newOutputStream(entryPath)) {
                        byte[] buffer = new byte[8192];
                        int length;
                        while ((length = is.read(buffer)) > 0) {
                            os.write(buffer, 0, length);
                        }
                    }
                }
            }
        } catch (Exception e) {
            throw new IOException("Failed to decompress ZIP: " + zipPath, e);
        }
    }

    private void decompressTarGz(Path tarGzPath, Path targetDir) throws IOException {
        try (InputStream fi = Files.newInputStream(tarGzPath);
             InputStream bi = new BufferedInputStream(fi);
             InputStream gzi = new GzipCompressorInputStream(bi);
             TarArchiveInputStream tarIs = new TarArchiveInputStream(gzi)) {

            TarArchiveEntry entry;
            while ((entry = tarIs.getNextTarEntry()) != null) {
                String entryName = entry.getName();

                if (entryName.contains("..")) {
                    logger.warn("Skipping unsafe TAR entry: {}", entryName);
                    continue;
                }

                Path entryPath = targetDir.resolve(entryName);

                if (!entryPath.startsWith(targetDir.normalize())) {
                    logger.warn("Skipping path traversal attempt: {}", entryName);
                    continue;
                }

                if (entry.isDirectory()) {
                    Files.createDirectories(entryPath);
                } else {
                    Files.createDirectories(entryPath.getParent());
                    try (OutputStream os = Files.newOutputStream(entryPath)) {
                        byte[] buffer = new byte[8192];
                        int length;
                        while ((length = tarIs.read(buffer)) > 0) {
                            os.write(buffer, 0, length);
                        }
                    }
                }
            }
        } catch (Exception e) {
            throw new IOException("Failed to decompress TAR.GZ: " + tarGzPath, e);
        }
    }

    private String getBaseNameWithoutExt(String fileName) {
        String name = fileName;
        if (name.endsWith(".tar.gz") || name.endsWith(".tgz")) {
            name = name.substring(0, name.lastIndexOf('.'));
        }
        int dotIndex = name.lastIndexOf('.');
        if (dotIndex > 0) {
            name = name.substring(0, dotIndex);
        }
        return name;
    }

    private String formatFileSize(long bytes) {
        if (bytes < 1024) return bytes + " B";
        if (bytes < 1024 * 1024) return String.format("%.1f KB", bytes / 1024.0);
        if (bytes < 1024 * 1024 * 1024) return String.format("%.1f MB", bytes / (1024.0 * 1024));
        return String.format("%.1f GB", bytes / (1024.0 * 1024 * 1024));
    }
}
