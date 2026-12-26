@echo off
chcp 65001 >nul
setlocal

set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
set "MOD_ROOT=%GAME_DIR%\ModData\ThirdPerson"

echo ========================================================
echo   BF1 Third Person Offline - 卸载还原
echo ========================================================
echo.

if not exist "%MOD_ROOT%" (
    echo [提示] 未发现 ModData\ThirdPerson，无需卸载。
    pause
    exit /b 0
)

REM 先用不带 /s 的 rmdir 仅拆除目录联接，确保绝不触及原版 Data / Update
if exist "%MOD_ROOT%\Data" rmdir "%MOD_ROOT%\Data"
if exist "%MOD_ROOT%\Update" rmdir "%MOD_ROOT%\Update"
if exist "%MOD_ROOT%" rmdir /s /q "%MOD_ROOT%"

if exist "%MOD_ROOT%" (
    echo [错误] 未能完全删除 ModData\ThirdPerson，请确认游戏已关闭后重试。
    pause
    exit /b 1
)

echo [完成] 已移除 ModData\ThirdPerson，未修改任何原版游戏文件。
pause
exit /b 0
