@echo off
chcp 65001 >nul
setlocal

cd /d "%~dp0"

if not exist "bf1_no_drm.exe" (
    echo [错误] 未找到 bf1_no_drm.exe。
    echo 本 Mod 基于 MSK 大佬的 bf1offline 开发，请先自行安装配置好 bf1offline 后再使用本脚本。
    pause
    exit /b 1
)

if not exist "ModData\ThirdPerson\patch\layout.toc" (
    echo [错误] 未检测到已安装的第三人称 ModData\ThirdPerson。
    echo 请先双击运行 1_安装第三人称.bat。
    pause
    exit /b 1
)

if exist "dinput8.dll.off" ren "dinput8.dll.off" "dinput8.dll"
if exist "wtsapi32.dll.off" ren "wtsapi32.dll.off" "wtsapi32.dll"

echo 正在启动《战地 1》离线版（第三人称 Mod）...
echo 局内按 C 键切换第一人称 / 第三人称；翻窗或翻越障碍物前请先按 C 切回 1P。
start "" "bf1_no_drm.exe" -dataPath "./ModData/ThirdPerson"

if exist "%~dp0BF1OfflineTrainer\BF1OfflineTrainer.exe" (
    start "" "%~dp0BF1OfflineTrainer\BF1OfflineTrainer.exe"
)
exit /b 0
