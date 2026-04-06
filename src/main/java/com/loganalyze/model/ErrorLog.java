package com.loganalyze.model;

import lombok.Data;
import java.time.LocalDateTime;

@Data
public class ErrorLog {
    private String level; // ERROR, FATAL, PANIC
    private LocalDateTime timestamp;
    private String message;
    private String filePath;
}
