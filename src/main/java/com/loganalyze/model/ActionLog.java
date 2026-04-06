package com.loganalyze.model;

import lombok.Data;
import java.time.LocalDateTime;

@Data
public class ActionLog {
    private String actionName;
    private String type; // "enter" or "leave"
    private LocalDateTime timestamp;
    private String filePath;
    private boolean isComplete; // true if has both enter and leave
}
