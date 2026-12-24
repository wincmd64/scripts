:: Adds "Compile" entry to the Explorer context menu
::   [area] .ahk files
::   Output: .exe with the same name in the same folder
::   Icon:   .ico with the same name next to the script (if exists)
:: by github.com/wincmd64

@ECHO OFF
:: Use /u to undo changes
if /i "%1"=="/u" goto undo

for /f "tokens=* delims=" %%a in ('where Ahk2Exe.exe 2^>nul') do set "app=%%a"
if not defined app if exist "%temp%\Ahk2Exe.exe" set "app=%temp%\Ahk2Exe.exe"
if not exist "%app%" goto download

:register
for /f "tokens=* delims=" %%a in ('where AutoHotkey64.exe 2^>nul') do set "base=%%a"
for %%k in (HKLM HKCU) do if not defined base for /f "tokens=2,*" %%a in ('reg query "%%k\Software\AutoHotkey" /v InstallDir 2^>nul') do if exist "%%b\v2\AutoHotkey64.exe" set "base=%%b\v2\AutoHotkey64.exe"
if not defined base goto nobase
set "baseArg=/base \"%base%\""

reg add "HKCU\Software\Classes\SystemFileAssociations\.ahk\shell\wincmd64_AHK" /v "MUIVerb" /d "Compile" /f
reg add "HKCU\Software\Classes\SystemFileAssociations\.ahk\shell\wincmd64_AHK" /v "Icon" /d "%app%" /f
reg add "HKCU\Software\Classes\SystemFileAssociations\.ahk\shell\wincmd64_AHK" /v "Position" /d "Bottom" /f
:: Explorer expands %1 only; !f! / !TEMP! are expanded by cmd itself (/v:on)
:: No .ico -> back up Ahk2Exe GUI settings, clear LastIcon, compile, restore settings
reg add "HKCU\Software\Classes\SystemFileAssociations\.ahk\shell\wincmd64_AHK\command" /ve /d "cmd /d /v:on /c title Ahk2Exe & set \"f=%%1\" & echo  Compiling: !f! & if exist \"!f:~0,-4!.ico\" (\"%app%\" /in \"!f!\" %baseArg% /icon \"!f:~0,-4!.ico\") else (reg export HKCU\Software\AutoHotkey\Ahk2Exe \"!TEMP!\Ahk2Exe.reg\" /y >nul & reg add HKCU\Software\AutoHotkey\Ahk2Exe /v LastIcon /d \"\" /f >nul & \"%app%\" /in \"!f!\" %baseArg% & reg import \"!TEMP!\Ahk2Exe.reg\" 2>nul)" /f && (color A & timeout 2 & exit) || (echo. & pause & exit)

:nobase
echo. & echo  AutoHotkey v2 not found.
where winget.exe >nul 2>&1 || (color C & echo  winget is not available, install AutoHotkey v2 manually. & echo. & pause & exit)
choice /c YN /n /m " Install it for all users via winget? [Y/N] "
if errorlevel 2 exit
winget install AutoHotkey.AutoHotkey --scope machine
timeout 5
goto register

:download
echo. & echo  "Ahk2Exe.exe" not found. & echo  Try to download it to TEMP ? & echo. & pause
:: Asset name = tag name + .zip, so take the tag from the /releases/latest redirect
for /f "tokens=* delims=" %%u in ('curl.exe -sLo nul -w "%%{url_effective}" "https://github.com/AutoHotkey/Ahk2Exe/releases/latest"') do set "url=%%u"
for %%t in ("%url%") do set "tag=%%~nxt"
if not defined tag (color C & echo. & echo  Error: cannot get latest release tag. & echo. & pause & exit)
curl.exe "https://github.com/AutoHotkey/Ahk2Exe/releases/download/%tag%/%tag%.zip" -fRL# -o "%temp%\Ahk2Exe.zip"
if errorlevel 1 (color C & echo. & echo  Error: download failed. & echo. & pause & exit)
tar -xf "%temp%\Ahk2Exe.zip" -C "%temp%" 2>nul
set "app=%temp%\Ahk2Exe.exe"
if not exist "%app%" (color C & echo. & echo  Error: Ahk2Exe.exe not found in archive. & echo. & pause & exit)
goto register

:undo
reg delete "HKCU\Software\Classes\SystemFileAssociations\.ahk\shell\wincmd64_AHK" /f && (color A & timeout 2) || (echo. & pause)
