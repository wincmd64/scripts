:: Wrapper for Tesseract OCR
:: by github.com/wincmd64

:: [USAGE]
:: Create a shortcut to this .bat file in the Shell:SendTo folder
:: or button in TotalCmd with the /l %L parameter (list file, any number of files)

:: [COMMAND LINE ARGUMENTS]
:: /s       - create shortcut in Shell:SendTo folder
:: /l FILE  - take the file names from a list file (TotalCmd: %L, %UL or %WL)
:: /m       - no menu, no OCR: just merge images into one PDF (TotalCmd: /m /l %L)

@echo off
setlocal
:: use system ANSI codepage: tesseract.exe expects file names in it
for /f "tokens=3" %%a in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Nls\CodePage" /v ACP 2^>nul') do chcp %%a >nul

:: defaults
set layout=single
set lang=ukr+rus
set ext=pdf
set ocr=on
set order=by name

:: arguments
if /i "%~1"=="/s" (if "%~2"=="" goto shortcut)
set "quick="
if /i "%~1"=="/m" set "quick=1"
:: no outer quotes here: quotes in the arguments must keep protecting special characters
set TQ_ARGS=%*
set "TQ_SELF=%~f0"
set "TQ_LIST=%TEMP%\tesseract_Q_%RANDOM%%RANDOM%"
set PS=powershell -NoP -C "iex ([IO.File]::ReadAllText($env:TQ_SELF) -split '(?m)^#PS#\r?$')[1]"

:: path to tesseract.exe -- custom if needed
set "app="
set "myapp="
if defined myapp if exist "%myapp%" set "app=%myapp%"
:: path to tesseract.exe -- from PATH
if not defined app for /f "delims=" %%a in ('where tesseract.exe 2^>nul') do if not defined app set "app=%%a"
:: path to tesseract.exe -- same folder
if not defined app if exist "%~dp0tesseract.exe" set "app=%~dp0tesseract.exe"
:: path to tesseract.exe -- from registry (installed for all users)
if not defined app for /f "tokens=2*" %%a in ('reg query "HKLM\SOFTWARE\Tesseract-OCR" /v Path 2^>nul') do if exist "%%b\tesseract.exe" set "app=%%b\tesseract.exe"
:: path to tesseract.exe -- from registry (installed for current user)
if not defined app for /f "tokens=2*" %%a in ('reg query "HKCU\Software\Tesseract-OCR" /v InstallDir 2^>nul') do if exist "%%b\tesseract.exe" set "app=%%b\tesseract.exe"
:: without tesseract only merging is available
if defined app (TITLE %app%) else (set "ocr=off")

:: build two lists of files: as passed (.raw) and naturally sorted (.srt)
set TQ_MODE=list
%PS%
set count=0
if exist "%TQ_LIST%.raw" for /f "usebackq delims=" %%k in ("%TQ_LIST%.raw") do set /a count+=1
if %count% equ 0 (echo. & echo  No files selected & echo. & pause & goto quit)
if defined quick (set "ocr=off" & goto start)

:main
cls
::: 
:::   _____                                 _      ___   ____ ____  
:::  |_   _|__  ___ ___  ___ _ __ __ _  ___| |_   / _ \ / ___|  _ \ 
:::    | |/ _ \/ __/ __|/ _ \ '__/ _` |/ __| __| | | | | |   | |_) |
:::    | |  __/\__ \__ \  __/ | | (_| | (__| |_  | |_| | |___|  _ < 
:::    |_|\___||___/___/\___|_|  \__,_|\___|\__|  \___/ \____|_| \_\
:::                                                                 
:::
for /f "delims=: tokens=*" %%A in ('findstr /b ::: "%~f0"') do @echo(%%A

echo  Processing: %count% file(s)
if exist "%TQ_LIST%.msg" type "%TQ_LIST%.msg"
if not defined app echo  NOTICE: tesseract.exe not found, OCR is not available. Download: https://github.com/stweil/tesseract/wiki
echo.
echo  Options:
echo  1 = layout: as %layout% file
if "%ocr%"=="on" echo  2 = specify language^(s^) used for OCR: %lang%
if "%ocr%"=="on" echo  3 = output: %ext%
if "%ocr%"=="on" (echo  4 = OCR: on) else (echo  4 = OCR: off, just images to PDF)
echo  5 = page order: %order%
echo.
echo  Enter = start
echo.
set userchoice=
set /p userchoice=^> 
if "%userchoice%"=="1" echo. & goto Option_1
if "%userchoice%"=="2" if "%ocr%"=="on" echo. & goto Option_2
if "%userchoice%"=="3" if "%ocr%"=="on" echo. & goto Option_3
if "%userchoice%"=="4" goto Option_4
if "%userchoice%"=="5" goto Option_5
if "%userchoice%"==""  echo. & goto start
goto quit

:Option_1
if %count% equ 1 (echo  Only 1 file is selected - nothing to merge & echo. & pause & goto main)
if "%layout%"=="single" (set "layout=multiple") else (set "layout=single")
goto main

:Option_2
:: hide header and non-language data: osd (orientation detection), script\* (whole alphabets)
echo  Available languages:
"%app%" --list-langs 2>&1 | findstr /v /b "List osd script"
echo.
set /p lang=Enter language(s) (LANG[+LANG]): 
goto main

:Option_3
set /p ext=Enter output format (pdf, txt, ...): 
goto main

:Option_4
if not defined app goto main
if "%ocr%"=="on" (set "ocr=off") else (set "ocr=on")
goto main

:Option_5
if "%order%"=="by name" (set "order=as selected") else (set "order=by name")
goto main

:start
set "err="
set "list=%TQ_LIST%.srt"
if not "%order%"=="by name" set "list=%TQ_LIST%.raw"
if "%ocr%"=="off" goto merge

if "%layout%"=="multiple" (
    for /f "usebackq delims=" %%k in ("%list%") do (
        echo  FILE: "%%~k"
        "%app%" "%%~k" "%%~dpnk_%lang%" -l %lang% %ext%
        if errorlevel 1 set "err=1"
    )
    goto done
)
:: single: tesseract reads the list file itself, output is named after the first page
set "first="
for /f "usebackq delims=" %%k in ("%list%") do if not defined first set "first=%%~dpnk"
"%app%" "%list%" "%first%_%lang%" -l %lang% %ext%
if errorlevel 1 set "err=1"
goto done

:merge
set TQ_MODE=merge
set "TQ_FROM=%list%"
set "TQ_LAYOUT=%layout%"
%PS%
if errorlevel 1 set "err=1"

:done
if defined err (color C & pause) else (color A & timeout 2)
:quit
del "%TQ_LIST%.raw" "%TQ_LIST%.srt" "%TQ_LIST%.msg" 2>nul
exit

:shortcut
powershell -NoP -C ^
"$s = (New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('SendTo') + '\Tesseract OCR.lnk'); ^
$s.TargetPath = '%~f0'; $s.IconLocation = 'shell32.dll,201'; $s.Save()"
echo. & echo  Shortcut 'Tesseract OCR.lnk' created. & echo. & timeout 2
exit

:: PowerShell part, runs from memory via %PS%. Keep it ASCII only
#PS#
$ErrorActionPreference = 'Stop'
$acp = [int](Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Nls\CodePage').ACP
if ($acp -eq 65001) { $ansi = New-Object Text.UTF8Encoding $false } else { $ansi = [Text.Encoding]::GetEncoding($acp) }

if ($env:TQ_MODE -eq 'list') {
    $names = @([regex]::Matches($env:TQ_ARGS, '"([^"]*)"|(\S+)') | % { $_.Groups[1].Value + $_.Groups[2].Value } | ? { $_ -and $_ -ne '/m' })
    if ($names.Count -ge 2 -and $names[0] -eq '/l') {
        # list file: BOM wins, then strict UTF-8, then ANSI
        $b = [IO.File]::ReadAllBytes($names[1])
        if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { $t = [Text.Encoding]::Unicode.GetString($b) }
        else { try { $t = (New-Object Text.UTF8Encoding $false, $true).GetString($b) } catch { $t = $ansi.GetString($b) } }
        $names = @($t.TrimStart([char]0xFEFF) -split '\r?\n' | ? { $_ })
    }
    $files = @($names | ? { [IO.File]::Exists($_) } | % { [IO.Path]::GetFullPath($_) })
    $good = @($files | ? { $ansi.GetString($ansi.GetBytes($_)) -ceq $_ })
    $msg = @()
    if ($names.Count -gt $files.Count) { $msg += " NOTICE: skipped (folder or not found): $($names.Count - $files.Count)" }
    if ($files.Count -gt $good.Count) { $msg += " NOTICE: skipped (characters outside the system codepage in the name): $($files.Count - $good.Count)" }
    if ($msg) { $msg | Out-Host; [IO.File]::WriteAllLines("$env:TQ_LIST.msg", [string[]]$msg) }
    # pad numbers with zeros so that 2.jpg goes before 10.jpg
    $pad = { param($m) $m.Value.PadLeft(20, '0') }
    $sorted = @($good | Sort-Object { [IO.Path]::GetDirectoryName($_) }, { [regex]::Replace([IO.Path]::GetFileNameWithoutExtension($_), '\d+', $pad) }, { $_ })
    [IO.File]::WriteAllLines("$env:TQ_LIST.raw", [string[]]$good, $ansi)
    [IO.File]::WriteAllLines("$env:TQ_LIST.srt", [string[]]$sorted, $ansi)
    exit 0
}

Add-Type -AssemblyName System.Drawing

# number of color components of a JPEG (1 = gray, 3 = color, 4 = CMYK), 0 if not found
function Get-JpegComponents($b) {
    $i = 2
    while ($i + 9 -lt $b.Length) {
        if ($b[$i] -ne 0xFF) { return 0 }
        $m = $b[$i + 1]
        if ($m -eq 0xFF) { $i++; continue }
        if ($m -ge 0xC0 -and $m -le 0xCF -and $m -notin 0xC4, 0xC8, 0xCC) { return [int]$b[$i + 9] }
        $i += 2 + [int]$b[$i + 2] * 256 + $b[$i + 3]
    }
    0
}

function Write-Pdf($files, $out) {
    $tmp = "$out.tmp"
    $fs = [IO.File]::Create($tmp)
    $ofs = @{}
    $put = { param($s) $x = [Text.Encoding]::ASCII.GetBytes($s); $fs.Write($x, 0, $x.Length) }
    $inv = [Globalization.CultureInfo]::InvariantCulture
    try {
        & $put "%PDF-1.4`n"
        $n = 0
        foreach ($f in $files) {
            Write-Host " + $f"
            $raw = [IO.File]::ReadAllBytes($f)
            try { $img = [Drawing.Image]::FromFile($f) } catch { throw "Not a supported image: $f" }
            $isJpg = $raw[0] -eq 0xFF -and $raw[1] -eq 0xD8
            $isTif = $img.RawFormat.Guid -eq [Drawing.Imaging.ImageFormat]::Tiff.Guid
            $frames = 1
            if ($isTif) { $frames = $img.GetFrameCount([Drawing.Imaging.FrameDimension]::Page) }
            # EXIF orientation -> page rotation
            $rot = 0
            if ($img.PropertyIdList -contains 0x112) { $v = $img.GetPropertyItem(0x112).Value; $rot = switch ($v[0] -bor $v[1]) { 3 { 180 } 6 { 90 } 8 { 270 } default { 0 } } }
            for ($p = 0; $p -lt $frames; $p++) {
                if ($isTif) { [void]$img.SelectActiveFrame([Drawing.Imaging.FrameDimension]::Page, $p) }
                $w = $img.Width; $h = $img.Height; $cs = 'DeviceRGB'; $data = $raw
                $c = 0
                if ($isJpg) { $c = Get-JpegComponents $raw }
                if ($c -eq 1) { $cs = 'DeviceGray' }
                elseif ($c -ne 3) {
                    # not a plain JPEG: draw on white and encode with quality 95
                    $bmp = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format24bppRgb)
                    $g = [Drawing.Graphics]::FromImage($bmp)
                    $g.Clear([Drawing.Color]::White); $g.DrawImage($img, 0, 0, $w, $h); $g.Dispose()
                    $enc = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | ? { $_.MimeType -eq 'image/jpeg' }
                    $ep = New-Object Drawing.Imaging.EncoderParameters 1
                    $ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long]95)
                    $o = New-Object IO.MemoryStream
                    $bmp.Save($o, $enc, $ep); $bmp.Dispose(); $data = $o.ToArray()
                }
                # long side = A4 height, proportions are kept
                $k = 842 / [Math]::Max($w, $h)
                $pw = ($w * $k).ToString('0.##', $inv); $ph = ($h * $k).ToString('0.##', $inv)
                $id = 3 + 3 * $n
                $cm = "q $pw 0 0 $ph 0 0 cm /I Do Q"
                $ofs[$id] = $fs.Position
                & $put "$id 0 obj`n<</Type/Page/Parent 2 0 R/MediaBox[0 0 $pw $ph]/Rotate $rot/Resources<</XObject<</I $($id + 2) 0 R>>>>/Contents $($id + 1) 0 R>>`nendobj`n"
                $ofs[$id + 1] = $fs.Position
                & $put "$($id + 1) 0 obj`n<</Length $($cm.Length)>>`nstream`n$cm`nendstream`nendobj`n"
                $ofs[$id + 2] = $fs.Position
                & $put "$($id + 2) 0 obj`n<</Type/XObject/Subtype/Image/Width $w/Height $h/ColorSpace/$cs/BitsPerComponent 8/Filter/DCTDecode/Length $($data.Length)>>`nstream`n"
                $fs.Write($data, 0, $data.Length)
                & $put "`nendstream`nendobj`n"
                $n++
            }
            $img.Dispose()
        }
        $kids = (0..($n - 1) | % { "$(3 + 3 * $_) 0 R" }) -join ' '
        $ofs[1] = $fs.Position; & $put "1 0 obj`n<</Type/Catalog/Pages 2 0 R>>`nendobj`n"
        $ofs[2] = $fs.Position; & $put "2 0 obj`n<</Type/Pages/Count $n/Kids[$kids]>>`nendobj`n"
        $xref = $fs.Position; $size = 3 + 3 * $n
        & $put "xref`n0 $size`n0000000000 65535 f `n"
        for ($i = 1; $i -lt $size; $i++) { & $put ('{0:D10} 00000 n ' -f [long]$ofs[$i] + "`n") }
        & $put "trailer`n<</Size $size/Root 1 0 R>>`nstartxref`n$xref`n%%EOF`n"
        $fs.Close()
        [IO.File]::Delete($out); [IO.File]::Move($tmp, $out)
        Write-Host "`n $out ($n page(s))"
    } catch { $fs.Close(); [IO.File]::Delete($tmp); throw }
}

$files = @([IO.File]::ReadAllLines($env:TQ_FROM, $ansi) | ? { $_ })
$code = 0
if ($env:TQ_LAYOUT -eq 'multiple') { $jobs = $files | % { , @($_) } } else { $jobs = , $files }
foreach ($j in $jobs) {
    $out = [IO.Path]::Combine([IO.Path]::GetDirectoryName($j[0]), [IO.Path]::GetFileNameWithoutExtension($j[0]) + '_merged.pdf')
    try { Write-Pdf $j $out } catch { Write-Host " ERROR: $($_.Exception.Message)" -ForegroundColor Red; $code = 1 }
}
exit $code
