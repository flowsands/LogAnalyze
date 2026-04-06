package com.loganalyze.model;

import lombok.Data;
import java.util.List;

@Data
public class AnalyzeResult {
    private List<ActionLog> actionLogs;
    private List<ProcessFailedLog> processFailedLogs;
    private List<ErrorLog> agentErrorLogs;
    private List<ErrorLog> gaussdbFatalLogs;
}
