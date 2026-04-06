package com.loganalyze.service;

import com.loganalyze.model.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.nio.file.*;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

@Service
public class LogParseService {

    private static final Logger logger = LoggerFactory.getLogger(LogParseService.class);

    private static final Pattern TIMESTAMP_PATTERN = Pattern.compile(
            "(\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2}(?:\\.\\d+)?)"
    );

    private static final Pattern ACTION_PATTERN = Pattern.compile(
            "(action is \\[(.+?)\\])"
    );

    private static final Pattern PROCESS_FAILED_PATTERN = Pattern.compile(
            ".*process failed.*"
    );

    private static final DateTimeFormatter[] LOG_DATE_FORMATTERS = {
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss.SSS"),
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")
    };

    private static final DateTimeFormatter ISO_FORMATTER =
            DateTimeFormatter.ISO_LOCAL_DATE_TIME;

    public AnalyzeResult analyzeLogs(String extractDir, String startTime, String endTime, int maxRows) throws IOException {
        AnalyzeResult result = new AnalyzeResult();

        LocalDateTime start = parseDateTimeFlexible(startTime);
        LocalDateTime end = parseDateTimeFlexible(endTime);

        logger.info("Time filter - Start: {}, End: {}", start, end);
        logger.info("Time filter - Raw input - Start: '{}', End: '{}'", startTime, endTime);

        List<ActionLog> actionLogs = findControllerActions(extractDir);
        List<ProcessFailedLog> processFailedLogs = findProcessFailed(extractDir);
        List<ErrorLog> agentErrorLogs = findAgentErrors(extractDir);
        List<ErrorLog> gaussdbFatalLogs = findGaussdbFatalLogs(extractDir);

        logger.info("Before filter - Actions: {}, ProcessFailed: {}, AgentErrors: {}, GaussdbFatal: {}",
                actionLogs.size(), processFailedLogs.size(), agentErrorLogs.size(), gaussdbFatalLogs.size());

        result.setActionLogs(filterByTime(actionLogs, start, end, maxRows));
        result.setProcessFailedLogs(filterByTimePF(processFailedLogs, start, end, maxRows));
        result.setAgentErrorLogs(filterByTimeError(agentErrorLogs, start, end, maxRows));
        result.setGaussdbFatalLogs(filterByTimeError(gaussdbFatalLogs, start, end, maxRows));

        logger.info("After filter - Actions: {}, ProcessFailed: {}, AgentErrors: {}, GaussdbFatal: {}",
                result.getActionLogs().size(), result.getProcessFailedLogs().size(),
                result.getAgentErrorLogs().size(), result.getGaussdbFatalLogs().size());

        return result;
    }

    private List<ActionLog> findControllerActions(String baseDir) throws IOException {
        List<ActionLog> actions = new ArrayList<>();
        Path dirPath = Paths.get(baseDir);

        if (!Files.exists(dirPath)) return actions;

        Files.walk(dirPath)
                .filter(path -> path.toString().contains("roach") &&
                        path.toString().contains("controller") &&
                        path.getFileName().toString().startsWith("roach_controller"))
                .forEach(path -> {
                    try {
                        List<String> lines = Files.readAllLines(path);
                        for (String line : lines) {
                            Matcher actionMatcher = ACTION_PATTERN.matcher(line);
                            if (actionMatcher.find()) {
                                ActionLog actionLog = new ActionLog();
                                actionLog.setFilePath(path.toAbsolutePath().toString());
                                actionLog.setTimestamp(parseTimestamp(line));
                                actionLog.setActionName(actionMatcher.group(2));

                                if (line.toLowerCase().contains("enter")) {
                                    actionLog.setType("enter");
                                } else if (line.toLowerCase().contains("leave")) {
                                    actionLog.setType("leave");
                                }

                                actions.add(actionLog);
                            }
                        }
                    } catch (IOException e) {
                        logger.error("Read file error: {}", path, e);
                    }
                });

        markIncompleteActions(actions);
        return actions;
    }

    private void markIncompleteActions(List<ActionLog> actions) {
        Map<String, Boolean> enterMap = new HashMap<>();
        Map<String, Boolean> leaveMap = new HashMap<>();

        for (ActionLog action : actions) {
            String name = action.getActionName();
            if ("enter".equals(action.getType())) {
                enterMap.put(name, true);
            } else if ("leave".equals(action.getType())) {
                leaveMap.put(name, true);
            }
        }

        for (ActionLog action : actions) {
            boolean hasEnter = enterMap.containsKey(action.getActionName());
            boolean hasLeave = leaveMap.containsKey(action.getActionName());
            action.setComplete(hasEnter && hasLeave);
        }
    }

    private List<ProcessFailedLog> findProcessFailed(String baseDir) throws IOException {
        List<ProcessFailedLog> logs = new ArrayList<>();
        Path dirPath = Paths.get(baseDir);

        if (!Files.exists(dirPath)) return logs;

        Files.walk(dirPath)
                .filter(path -> path.toString().contains("roach") &&
                        path.toString().contains("controller") &&
                        path.getFileName().toString().startsWith("roach_controller"))
                .forEach(path -> {
                    try {
                        List<String> lines = Files.readAllLines(path);
                        for (String line : lines) {
                            Matcher matcher = PROCESS_FAILED_PATTERN.matcher(line);
                            if (matcher.matches()) {
                                ProcessFailedLog log = new ProcessFailedLog();
                                log.setFilePath(path.toAbsolutePath().toString());
                                log.setTimestamp(parseTimestamp(line));
                                log.setMessage(line.trim());
                                logs.add(log);
                            }
                        }
                    } catch (IOException e) {
                        logger.error("Read file error: {}", path, e);
                    }
                });

        return logs;
    }

    private List<ErrorLog> findAgentErrors(String baseDir) throws IOException {
        List<ErrorLog> errors = new ArrayList<>();
        Path dirPath = Paths.get(baseDir);

        if (!Files.exists(dirPath)) return errors;

        Files.walk(dirPath)
                .filter(path -> path.toString().contains("roach") &&
                        path.toString().contains("agent") &&
                        path.getFileName().toString().startsWith("roach_agent"))
                .forEach(path -> {
                    try {
                        List<String> lines = Files.readAllLines(path);
                        for (String line : lines) {
                            if (line.contains("ERROR")) {
                                ErrorLog errorLog = new ErrorLog();
                                errorLog.setFilePath(path.toAbsolutePath().toString());
                                errorLog.setTimestamp(parseTimestamp(line));
                                errorLog.setLevel("ERROR");
                                errorLog.setMessage(line.trim());
                                errors.add(errorLog);
                            }
                        }
                    } catch (IOException e) {
                        logger.error("Read file error: {}", path, e);
                    }
                });

        return errors;
    }

    private List<ErrorLog> findGaussdbFatalLogs(String baseDir) throws IOException {
        List<ErrorLog> fatalLogs = new ArrayList<>();
        Path dirPath = Paths.get(baseDir);

        if (!Files.exists(dirPath)) return fatalLogs;

        Files.walk(dirPath)
                .filter(path -> {
                    String pathStr = path.toString();
                    return pathStr.contains("gs_log") &&
                            (pathStr.contains("/dn_") || pathStr.contains("\\dn_") ||
                             pathStr.contains("/cn_") || pathStr.contains("\\cn_")) &&
                            path.getFileName().toString().startsWith("gaussdb");
                })
                .forEach(path -> {
                    try {
                        List<String> lines = Files.readAllLines(path);
                        for (String line : lines) {
                            if (line.contains("FATAL") || line.contains("PANIC")) {
                                ErrorLog fatalLog = new ErrorLog();
                                fatalLog.setFilePath(path.toAbsolutePath().toString());
                                fatalLog.setTimestamp(parseTimestamp(line));

                                if (line.contains("FATAL")) {
                                    fatalLog.setLevel("FATAL");
                                } else {
                                    fatalLog.setLevel("PANIC");
                                }

                                fatalLog.setMessage(line.trim());
                                fatalLogs.add(fatalLog);
                            }
                        }
                    } catch (IOException e) {
                        logger.error("Read file error: {}", path, e);
                    }
                });

        return deduplicateFatalLogs(fatalLogs);
    }

    private List<ErrorLog> deduplicateFatalLogs(List<ErrorLog> logs) {
        Map<String, ErrorLog> uniqueLogs = new LinkedHashMap<>();

        for (ErrorLog log : logs) {
            String contentWithoutTimestamp = removeTimestamp(log.getMessage());
            if (!uniqueLogs.containsKey(contentWithoutTimestamp)) {
                uniqueLogs.put(contentWithoutTimestamp, log);
            }
        }

        return new ArrayList<>(uniqueLogs.values());
    }

    private String removeTimestamp(String logLine) {
        Matcher matcher = TIMESTAMP_PATTERN.matcher(logLine);
        if (matcher.find()) {
            return logLine.substring(matcher.end()).trim();
        }
        return logLine;
    }

    private LocalDateTime parseTimestamp(String line) {
        Matcher matcher = TIMESTAMP_PATTERN.matcher(line);
        if (matcher.find()) {
            String timeStr = matcher.group(1);
            for (DateTimeFormatter formatter : LOG_DATE_FORMATTERS) {
                try {
                    return LocalDateTime.parse(timeStr, formatter);
                } catch (Exception ignored) {}
            }
        }
        return null;
    }

    private LocalDateTime parseDateTimeFlexible(String dateTimeStr) {
        if (dateTimeStr == null || dateTimeStr.isEmpty() || dateTimeStr.equals("undefined")) {
            return null;
        }

        // Try ISO format first (from HTML5 datetime-local): 2024-01-14T00:00
        try {
            return LocalDateTime.parse(dateTimeStr, ISO_FORMATTER);
        } catch (Exception ignored) {}

        // Try standard format: 2024-01-14 00:00:00
        for (DateTimeFormatter formatter : LOG_DATE_FORMATTERS) {
            try {
                return LocalDateTime.parse(dateTimeStr, formatter);
            } catch (Exception ignored) {}
        }

        // Try with 'T' replaced by space
        try {
            String normalized = dateTimeStr.replace('T', ' ');
            return LocalDateTime.parse(normalized, DateTimeFormatter.ISO_LOCAL_DATE_TIME);
        } catch (Exception ignored) {}

        logger.warn("Failed to parse date time: '{}'", dateTimeStr);
        return null;
    }

    private <T> List<T> applyMaxRows(List<T> list, int maxRows) {
        if (list == null || list.isEmpty()) return list;
        if (list.size() <= maxRows) return list;
        return list.subList(0, maxRows);
    }

    private List<ActionLog> filterByTime(List<ActionLog> logs, LocalDateTime start, LocalDateTime end, int maxRows) {
        if (logs == null || logs.isEmpty()) return logs;

        logger.debug("Filtering ActionLogs - Total: {}, Start: {}, End: {}", logs.size(), start, end);

        List<ActionLog> filtered = logs.stream()
                .filter(log -> {
                    LocalDateTime ts = log.getTimestamp();

                    // If timestamp is null, include it (can't filter without time info)
                    if (ts == null) return true;

                    // If no time range specified, include all
                    if (start == null && end == null) return true;

                    // Apply filters
                    if (start != null && ts.isBefore(start)) {
                        logger.debug("Filtered out (before start): {} at {}", log.getActionName(), ts);
                        return false;
                    }
                    if (end != null && ts.isAfter(end)) {
                        logger.debug("Filtered out (after end): {} at {}", log.getActionName(), ts);
                        return false;
                    }

                    return true;
                })
                .collect(Collectors.toList());

        logger.debug("ActionLogs after time filter: {} (was {})", filtered.size(), logs.size());

        return applyMaxRows(filtered, maxRows);
    }

    private List<ProcessFailedLog> filterByTimePF(List<ProcessFailedLog> logs, LocalDateTime start, LocalDateTime end, int maxRows) {
        if (logs == null || logs.isEmpty()) return logs;

        List<ProcessFailedLog> filtered = logs.stream()
                .filter(log -> {
                    LocalDateTime ts = log.getTimestamp();
                    if (ts == null) return true;
                    if (start == null && end == null) return true;
                    if (start != null && ts.isBefore(start)) return false;
                    if (end != null && ts.isAfter(end)) return false;
                    return true;
                })
                .collect(Collectors.toList());

        return applyMaxRows(filtered, maxRows);
    }

    private List<ErrorLog> filterByTimeError(List<ErrorLog> logs, LocalDateTime start, LocalDateTime end, int maxRows) {
        if (logs == null || logs.isEmpty()) return logs;

        List<ErrorLog> filtered = logs.stream()
                .filter(log -> {
                    LocalDateTime ts = log.getTimestamp();
                    if (ts == null) return true;
                    if (start == null && end == null) return true;
                    if (start != null && ts.isBefore(start)) return false;
                    if (end != null && ts.isAfter(end)) return false;
                    return true;
                })
                .collect(Collectors.toList());

        return applyMaxRows(filtered, maxRows);
    }
}
