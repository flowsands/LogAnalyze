package com.loganalyze.service;

import org.springframework.stereotype.Service;

import javax.swing.*;
import java.io.File;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.CountDownLatch;

@Service
public class FileSelectService {

    public Map<String, String> selectFile() {
        Map<String, String> result = new HashMap<>();
        final CountDownLatch latch = new CountDownLatch(1);
        final int[] returnValue = {-1};
        final File[] selectedFile = {null};

        try {
            SwingUtilities.invokeAndWait(() -> {
                try {
                    JFileChooser fileChooser = new JFileChooser();
                    fileChooser.setDialogTitle("选择压缩日志文件");
                    fileChooser.setFileFilter(new javax.swing.filechooser.FileNameExtensionFilter(
                            "压缩文件 (*.zip, *.tar.gz, *.tgz)", "zip", "tar.gz", "tgz"));
                    fileChooser.setAcceptAllFileFilterUsed(false);

                    returnValue[0] = fileChooser.showOpenDialog(null);

                    if (returnValue[0] == JFileChooser.APPROVE_OPTION) {
                        selectedFile[0] = fileChooser.getSelectedFile();
                    }
                } finally {
                    latch.countDown();
                }
            });

            latch.await();

            if (returnValue[0] == JFileChooser.APPROVE_OPTION && selectedFile[0] != null) {
                result.put("success", "true");
                result.put("filePath", selectedFile[0].getAbsolutePath());
                result.put("fileName", selectedFile[0].getName());
            } else {
                result.put("success", "false");
                result.put("message", "用户取消了选择");
            }
        } catch (Exception e) {
            result.put("success", "false");
            result.put("message", "打开文件选择器失败: " + e.getMessage());
            e.printStackTrace();
        }

        return result;
    }

    public Map<String, String> selectDirectory() {
        Map<String, String> result = new HashMap<>();
        final CountDownLatch latch = new CountDownLatch(1);
        final int[] returnValue = {-1};
        final File[] selectedDir = {null};

        try {
            SwingUtilities.invokeAndWait(() -> {
                try {
                    JFileChooser fileChooser = new JFileChooser();
                    fileChooser.setDialogTitle("选择解压目标目录");
                    fileChooser.setFileSelectionMode(JFileChooser.DIRECTORIES_ONLY);
                    fileChooser.setAcceptAllFileFilterUsed(false);

                    returnValue[0] = fileChooser.showOpenDialog(null);

                    if (returnValue[0] == JFileChooser.APPROVE_OPTION) {
                        selectedDir[0] = fileChooser.getSelectedFile();
                    }
                } finally {
                    latch.countDown();
                }
            });

            latch.await();

            if (returnValue[0] == JFileChooser.APPROVE_OPTION && selectedDir[0] != null) {
                result.put("success", "true");
                result.put("directoryPath", selectedDir[0].getAbsolutePath());
            } else {
                result.put("success", "false");
                result.put("message", "用户取消了选择");
            }
        } catch (Exception e) {
            result.put("success", "false");
            result.put("message", "打开目录选择器失败: " + e.getMessage());
            e.printStackTrace();
        }

        return result;
    }
}
