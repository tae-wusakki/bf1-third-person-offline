@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion

set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
set "MOD_ROOT=%GAME_DIR%\ModData\ThirdPerson"
set "MOD_PATCH=%MOD_ROOT%\patch"
set "XD=%GAME_DIR%\tools\xdelta3.exe"

echo ========================================================
echo   BF1 Third Person Offline v0.1.0 - 安装脚本 (免 Frosty)
echo   基于 MSK 大佬 bf1offline 开发
echo ========================================================
echo.

if not exist "%GAME_DIR%\Patch\layout.toc" (
    echo [错误] 未在当前目录找到 Patch\layout.toc。
    echo 请将本压缩包全部文件解压到《战地 1》游戏根目录（与 bf1.exe 同级）后再运行。
    pause
    exit /b 1
)
if not exist "%GAME_DIR%\Data" (
    echo [错误] 未在当前目录找到 Data 目录。
    pause
    exit /b 1
)
if not exist "%XD%" (
    echo [错误] 缺少 tools\xdelta3.exe。
    pause
    exit /b 1
)
if not exist "%GAME_DIR%\patches\patches.tsv" (
    echo [错误] 缺少 patches\patches.tsv。
    pause
    exit /b 1
)
if not exist "%GAME_DIR%\patches\added.tsv" (
    echo [错误] 缺少 patches\added.tsv。
    pause
    exit /b 1
)

if exist "%MOD_ROOT%" (
    echo [提示] 检测到旧的 ModData\ThirdPerson，先安全清理...
    if exist "%MOD_ROOT%\Data" rmdir "%MOD_ROOT%\Data"
    if exist "%MOD_ROOT%\Update" rmdir "%MOD_ROOT%\Update"
    rmdir /s /q "%MOD_ROOT%"
)

mkdir "%MOD_PATCH%" || (echo [错误] 无法创建 %MOD_PATCH% & pause & exit /b 1)

echo [1/4] 创建 Data / Update 目录联接（零管理员权限、零磁盘复制）...
mklink /J "%MOD_ROOT%\Data" "%GAME_DIR%\Data" >nul || (echo [错误] 创建 Data 联接失败 & pause & exit /b 1)
if exist "%GAME_DIR%\Update" (
    mklink /J "%MOD_ROOT%\Update" "%GAME_DIR%\Update" >nul || (echo [错误] 创建 Update 联接失败 & pause & exit /b 1)
)

echo [2/4] 使用 xdelta3 合成 137 个差异补丁...
set /a DIFF_OK=0
for /f "usebackq tokens=1,2,3,4 delims=	" %%A in ("%GAME_DIR%\patches\patches.tsv") do (
    set "SRC=%GAME_DIR%\Patch\%%A"
    set "PAT=%GAME_DIR%\%%B"
    set "DST=%MOD_PATCH%\%%A"
    if not exist "!SRC!" (
        echo [错误] 缺少原版文件: !SRC!
        pause
        exit /b 1
    )
    if not exist "!PAT!" (
        echo [错误] 缺少差分补丁: !PAT!
        pause
        exit /b 1
    )
    for %%D in ("!DST!") do if not exist "%%~dpD" mkdir "%%~dpD"
    "%XD%" -f -d -s "!SRC!" "!PAT!" "!DST!" >nul
    if errorlevel 1 (
        echo [错误] 差分还原失败: %%A
        echo 请确认你的游戏版本与本补丁对应的原版 Patch 一致。
        pause
        exit /b 1
    )
    set /a DIFF_OK+=1
)
echo       已完成 !DIFF_OK! 个差异文件。

echo [3/4] 写入新增资源负载...
set /a ADD_OK=0
for /f "usebackq tokens=1,2,3 delims=	" %%A in ("%GAME_DIR%\patches\added.tsv") do (
    set "PAY=%GAME_DIR%\%%B"
    set "DST=%MOD_PATCH%\%%A"
    for %%D in ("!DST!") do if not exist "%%~dpD" mkdir "%%~dpD"
    copy /Y "!PAY!" "!DST!" >nul || (echo [错误] 复制负载失败: %%A & pause & exit /b 1)
    set /a ADD_OK+=1
)
echo       已完成 !ADD_OK! 个新增文件。

echo [4/4] 对未修改的原版 Patch 文件建立硬链接（不占额外空间、不改原版）...
set "PATCH_PREFIX=%GAME_DIR%\Patch\"
set /a LINK_OK=0
for /r "%GAME_DIR%\Patch" %%F in (*) do (
    set "FULL=%%~fF"
    set "REL=!FULL:%PATCH_PREFIX%=!"
    set "DST=%MOD_PATCH%\!REL!"
    if not exist "!DST!" (
        for %%D in ("!DST!") do if not exist "%%~dpD" mkdir "%%~dpD"
        mklink /H "!DST!" "!FULL!" >nul
        if errorlevel 1 (
            echo [错误] 创建硬链接失败: !REL!
            echo 请确认游戏目录位于 NTFS 分区且未跨盘符。
            pause
            exit /b 1
        )
        set /a LINK_OK+=1
    )
)
echo       已建立 !LINK_OK! 个硬链接。

> "%MOD_PATCH%\mods.json" (
    echo [
    echo   {
    echo     "name": "BF1 Third Person Offline",
    echo     "version": "0.1.0",
    echo     "category": "Camera",
    echo     "link": "",
    echo     "file_name": "bf1-third-person-offline"
    echo   }
    echo ]
)

echo.
echo [完成] 安装成功！
echo   差异合成: !DIFF_OK!  新增文件: !ADD_OK!  原版硬链接: !LINK_OK!
echo   接下来双击 2_启动第三人称.bat 开始游戏（局内按 C 键切换 1P / 3P）。
echo   提示: 翻窗/翻越障碍物前请先按 C 切回 1P，翻过后再切回 3P。
echo.
pause
exit /b 0
