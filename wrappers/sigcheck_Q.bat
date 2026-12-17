:: Wrapper for SigCheck x64 CLI - check a files status on VirusTotal
:: by github.com/wincmd64

:: [USAGE]
:: Create a shortcut to this .bat file in the Shell:SendTo folder
:: or button in TotalCmd with the %P%S parameter

:: [COMMAND LINE ARGUMENTS]
:: /s - create shortcut in Shell:SendTo folder

@echo off
setlocal
chcp 65001 >nul

:: [SETTINGS]
set "app=sigcheck64.exe"
set "dir=%~dp0"
cd /d "%dir%"

:: /s arg
if exist "%app%" if /i "%~1"=="/s" goto shortcut

:download
if not exist "%app%" (
    echo. & echo  Download %app% to "%dir%" ? & echo. & pause
    curl.exe -fRLO# "https://live.sysinternals.com/sigcheck64.exe"
    if errorlevel 1 (echo. & echo  Download failed. Retrying in 5 seconds... & echo. & timeout 5 & goto download)
)

cls
title %dir%%app%
set "exe=%dir%%app%"
set "list=%TEMP%\sigcheck_%RANDOM%.txt"
set "out=%TEMP%\sigcheck_%RANDOM%"

:: no args - check all running processes
if "%~1"=="" (
    echo. & echo  No objects selected. Scan all running processes with VirusTotal instead ? & echo. & pause
    powershell -NoP -C "Get-Process | Where-Object {$_.Path} | Select-Object -ExpandProperty Path -Unique" > "%list%"
    set "flag=-v"
    goto scan
)

:: build list: one path per line (folders are passed to sigcheck as is)
(for %%i in (%*) do echo %%~fi) > "%list%"
echo. & echo  Processing selected object(s). & echo.

:: reports are opened from the grid (select rows + OK), so -vr / -vrs are not needed
echo   [1]  -v    query VirusTotal.com based on file hash
echo   [2]  -vs   also upload files not previously scanned
echo.
CHOICE /C 12 /M "Your choice?:" >nul 2>&1
:: pick the Nth word by the CHOICE result
for /f "tokens=%errorlevel%" %%f in ("-v -vs") do set "flag=%%f"

:scan
cls
title %app% -nobanner -accepteula -c -vt %flag%
for /f %%n in ('find /c /v "" ^< "%list%"') do set "count=%%n"
md "%out%"
set n=0
echo.
:: one CSV per path; cmd redirection keeps sigcheck's UTF-16 output untouched
for /f "usebackq delims=" %%p in ("%list%") do call :one "%%p"
del "%list%"

:: merge all CSVs, remove the temp folder, put 'VT detection' first and sort by it (most detections on top)
:: in the grid: select rows and press OK to open their VT links in the browser
start "" powershell -NoP -W Hidden -C "$r = Get-ChildItem -LiteralPath $env:out -Filter *.csv | Sort-Object {[int]$_.BaseName} | ForEach-Object { Import-Csv -LiteralPath $_.FullName -Encoding Unicode }; Remove-Item -LiteralPath $env:out -Recurse; $c = 'VT detection'; if ($r) { $cols = @($c) + ($r[0].PSObject.Properties.Name -ne $c); $r = $r | Sort-Object { ($_.$c -split '\|')[0] -as [int] } -Descending | Select-Object $cols }; $r | Out-GridView -Title 'SigCheck - VirusTotal (select rows + OK = open VT links)' -PassThru | Where-Object { $_.'VT link' -like 'http*' } | ForEach-Object { Start-Process $_.'VT link' }"
exit

:one
set /a n+=1
echo  [%n%/%count%] %~1
"%exe%" -nobanner -accepteula -c -vt %flag% "%~1" > "%out%\%n%.csv" 2>nul
exit /b

:shortcut
powershell -NoP -C "$s = (New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('SendTo') + '\VirusTotal.lnk'); $s.TargetPath = '%~f0'; $s.IconLocation = 'imageres.dll,101'; $s.Save()"
echo. & echo  Shortcut 'VirusTotal.lnk' created. & echo. & timeout 2
exit /b
