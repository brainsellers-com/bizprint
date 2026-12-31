@echo off
rem Keep this file ASCII only: cmd.exe reads it in the OS default code page.
rem MSBuild writes its output in the console code page. Set MSBUILD_CODEPAGE=65001 to get UTF-8 (used by CI).
if defined MSBUILD_CODEPAGE chcp %MSBUILD_CODEPAGE% >nul
MSBuild.exe %*
exit /b %ERRORLEVEL%
