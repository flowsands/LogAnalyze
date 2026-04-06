package com.loganalyze.model;

import lombok.Data;
import java.time.LocalDateTime;

@Data
public class ProcessFailedLog {
    private LocalDateTime timestamp;
    private String message;
    private String filePath;
}
