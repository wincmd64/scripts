:: Wrapper for TrID — file identifier utility
:: by github.com/wincmd64

:: [USAGE]
:: Create a shortcut to this .bat file in the Shell:SendTo folder
:: or button in TotalCmd with the %P%S parameter

:: [COMMAND LINE ARGUMENTS]
:: /s - create shortcut in Shell:SendTo folder
:: (no arguments) - check/update software in script dir

@echo off
setlocal
chcp 65001 >nul

:: [SETTINGS]
set "app=trid.exe"
set "dir=%~dp0"
set "url=https://mark0.net/download/trid_win64.zip"
cd /d "%dir%"

:: app exists and args given - proceed, else - download or update
if exist "%app%" if not "%~1"=="" goto run

:: local file date
for %%F in ("%app%") do if exist "%%~F" set "file_date=%%~tF"

:: server file date
if defined file_date for /f "tokens=3-5" %%a in ('curl -sI "%url%" ^| findstr /i "Last-Modified"') do set "server_date=%%a %%b %%c"

if defined file_date (
    echo. & echo  Local file date:  %file_date% & echo  Server file date: %server_date% & echo. & echo  Update? & echo.
) else (
    echo. & echo  Download TrID CLI to "%dir%" ? & echo.
)
pause

:: download and unpack
curl.exe -fRLO# "%url%" --output-dir "%temp%" || (color C & echo. & echo  Error: download failed. & echo. & pause & exit /b)
tar -xf "%temp%\trid_win64.zip" -C "%temp%"
"%temp%\TrID_setup.exe" /VERYSILENT /DIR="%dir%"
"%app%" -u
echo. & echo. & echo  DONE. & echo. & pause
if "%~1"=="" exit /b

:run
if /i "%~1"=="/s" goto shortcut
title %dir%%app%

:: build file list: files as is, folders - top-level files only
:: (plain FOR over "folder\*" returns files only, no subfolders)
set "list=%TEMP%\tridlist_%RANDOM%.txt"
set "csv=%TEMP%\trid_%RANDOM%.csv"
(for %%i in (%*) do (
    if exist "%%~fi\" (
        for %%x in ("%%~fi\*") do echo %%~fx
    ) else echo %%~fi
)) > "%list%"

:: count lines in the list and show a progress message
for /f %%n in ('find /c /v "" ^< "%list%"') do set "count=%%n"
echo. & echo  Loading... scanning %count% file(s), please wait.

"%app%" -d "triddefs.trd" -f "%list%" --out "%csv%" >nul
del "%list%"
if not exist "%csv%" (color C & echo. & echo  Error: CSV was not created. & echo. & pause & exit /b)

:: CSV is read into memory and deleted at once, then the grid lives on its own
start "" powershell -NoP -W Hidden -C "$r = Import-Csv $env:csv; Remove-Item $env:csv; $r | Out-GridView -Title 'TrID results' -Wait"
exit

:shortcut
powershell -NoP -C "$s = (New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('SendTo') + '\File Identifier.lnk'); $s.TargetPath = '%~f0'; $s.IconLocation = '%dir%%app%'; $s.Save()"
echo. & echo  Shortcut 'File Identifier.lnk' created. & echo. & timeout 2
exit /b
