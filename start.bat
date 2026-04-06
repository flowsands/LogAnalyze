@echo off
chcp 65001 >nul
set JAVA_OPTS=-Dfile.encoding=UTF-8 -Dsun.jnu.encoding=UTF-8 -Dconsole.encoding=UTF-8
echo ============================================
echo   LogAnalyze - Log Analysis Tool
echo ============================================
echo.
echo Starting with UTF-8 encoding...
echo.

mvn spring-boot:run %JAVA_OPTS%

pause
