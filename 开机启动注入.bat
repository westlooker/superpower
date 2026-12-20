@echo off
chcp 936 >nul
setlocal EnableExtensions
title SuperPower 注入控制

set "DIR=%~dp0"
if "%DIR:~-1%"=="\" set "DIR=%DIR:~0,-1%"
set "INJ=%DIR%\superpower_inject.exe"
set "STOP=%DIR%\superpower_stop.exe"
set "LOG=%DIR%\superpower_inject.log"
set "LNK=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\superpower_inject.lnk"
set "SP_CLI="
if not "%~1"=="" set "SP_CLI=1"

if /i "%~1"=="start" goto do_start
if /i "%~1"=="stop" goto do_stop
if /i "%~1"=="install" goto do_install
if /i "%~1"=="uninstall" goto do_uninstall
if /i "%~1"=="status" goto do_status

:menu
cls
echo ============================================================
echo   SuperPower 注入控制
echo   目录: %DIR%
echo ============================================================
call :status_lines
echo.
echo   1. 启动注入（静默常驻，游戏启动后自动注入）
echo   2. 停止注入（只结束伴生注入器，不影响游戏）
echo   3. 开启开机自启（登录后静默启动注入器）
echo   4. 关闭开机自启
echo   5. 查看状态与最近日志
echo   0. 退出
echo.
set "CH="
set /p "CH=请选择 [0-5]: "
if "%CH%"=="1" goto do_start
if "%CH%"=="2" goto do_stop
if "%CH%"=="3" goto do_install
if "%CH%"=="4" goto do_uninstall
if "%CH%"=="5" goto do_status
if "%CH%"=="0" goto :eof
goto menu

:do_start
call :check_run
if "%SP_RUN%"=="1" (
    echo 注入器已在运行。
) else (
    if not exist "%INJ%" (
        echo 找不到 superpower_inject.exe
    ) else (
        start "" /D "%DIR%" "%INJ%"
        echo 已启动注入器，后台等待游戏进程自动注入。
    )
)
call :done
goto :eof

:do_stop
if not exist "%STOP%" (
    echo 找不到 superpower_stop.exe
) else (
    start "" /D "%DIR%" /wait "%STOP%"
    echo 已发送停止指令。
)
call :done
goto :eof

:do_install
if not exist "%INJ%" (
    echo 找不到 superpower_inject.exe，无法开启开机自启。
    call :done
    goto :eof
)
set "VBS=%TEMP%\sp_mklnk.vbs"
>"%VBS%" echo Set ws = CreateObject("WScript.Shell")
>>"%VBS%" echo Set l = ws.CreateShortcut(WScript.Arguments(0))
>>"%VBS%" echo l.TargetPath = WScript.Arguments(1)
>>"%VBS%" echo l.WorkingDirectory = WScript.Arguments(2)
>>"%VBS%" echo l.Description = "SuperPower Injector"
>>"%VBS%" echo l.Save
cscript //nologo "%VBS%" "%LNK%" "%INJ%" "%DIR%" >nul
if exist "%VBS%" del "%VBS%" >nul 2>nul
if exist "%LNK%" (
    echo 已开启开机自启：登录后静默启动 superpower_inject.exe。
) else (
    echo 设置失败：无法写入启动文件夹。
)
call :done
goto :eof

:do_uninstall
if exist "%LNK%" (
    del "%LNK%"
)
if exist "%LNK%" (
    echo 关闭失败：无法删除启动项。
) else (
    echo 已关闭开机自启。
)
call :done
goto :eof

:do_status
echo 目录: %DIR%
call :status_lines
echo.
echo 最近日志:
if exist "%LOG%" (
    powershell -NoProfile -Command "Get-Content -LiteralPath '%LOG%' -Tail 5 -Encoding UTF8" 2>nul
) else (
    echo   无日志文件
)
call :done
goto :eof

:check_run
tasklist /FI "IMAGENAME eq superpower_inject.exe" /NH 2>nul | "%SystemRoot%\System32\find.exe" /I "superpower_inject.exe" >nul
if errorlevel 1 (set "SP_RUN=0") else (set "SP_RUN=1")
goto :eof

:status_lines
call :check_run
if "%SP_RUN%"=="1" (echo   注入器: 运行中) else (echo   注入器: 未运行)
if exist "%LNK%" (echo   开机自启: 已开启) else (echo   开机自启: 已关闭)
goto :eof

:done
echo.
if not "%SP_CLI%"=="" goto :eof
pause
goto menu
