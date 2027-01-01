# Firefox installer DOWNLOADER
# by github.com/wincmd64

# [SETTINGS] the first value in each list is the default
$menu = @(
    @{ Name = 'Edition';  Values = 'ESR', 'Standard';     Cur = 0 }
    @{ Name = 'Platform'; Values = 'x64', 'x32';          Cur = 0 }
    @{ Name = 'Language'; Values = 'uk', 'en-US', 'ru';   Cur = 0 }
)
$product = @{ ESR = 'firefox-esr-latest'; Standard = 'firefox-latest' }
$os      = @{ x64 = 'win64'; x32 = 'win' }
$link    = 'https://download.mozilla.org/?product={0}&os={1}&lang={2}'

# work in the Downloads folder
Set-Location (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path

# get latest versions: the link redirects to .../releases/<version>/...
Write-Host "`n  Getting latest versions..."
$version = @{}
foreach ($e in $menu[0].Values) {
    $url = curl.exe -s -o NUL -w '%{redirect_url}' ($link -f $product[$e], 'win64', 'en-US')
    if ("$url" -notmatch '/releases/([^/]+)/') {
        Write-Host "  ERROR: $e version not found." -ForegroundColor Red
        Read-Host "  Press Enter to exit"; exit 1
    }
    $version[$e] = $Matches[1]
}

# menu: 1-3 switch a value, Enter downloads, Esc exits
do {
    Clear-Host
    Write-Host "`n  Download Firefox to `"$PWD`"`n"
    for ($i = 0; $i -lt $menu.Count; $i++) {
        Write-Host ("  [{0}] {1,-10}" -f ($i + 1), $menu[$i].Name) -NoNewline
        foreach ($v in $menu[$i].Values) {
            $color = if ($v -eq $menu[$i].Values[$menu[$i].Cur]) { 'Green' } else { 'DarkGray' }
            $text  = if ($version[$v]) { "$v ($($version[$v] -replace 'esr'))" } else { $v }
            Write-Host " $text" -ForegroundColor $color -NoNewline
        }
        Write-Host
    }
    Write-Host "`n  [Enter] download   [Esc] exit`n"

    $key = [Console]::ReadKey($true)
    if ($key.Key -eq 'Escape') { exit }
    $n = '123'.IndexOf($key.KeyChar)
    if ($n -ge 0) { $menu[$n].Cur = ($menu[$n].Cur + 1) % $menu[$n].Values.Count }
} until ($key.Key -eq 'Enter')

$edition, $arch, $lang = $menu | ForEach-Object { $_.Values[$_.Cur] }
$file = "Firefox_$($version[$edition])_${arch}_$lang.exe"
Write-Host "  Downloading $file ..."
Start-BitsTransfer ($link -f $product[$edition], $os[$arch], $lang) "$PWD\$file"
if (-not $?) { Read-Host "  Press Enter to exit"; exit 1 }

# show the file: new tab in the active Total Commander panel, otherwise Explorer
if ($env:COMMANDER_EXE) { Start-Process $env:COMMANDER_EXE "/O /S /T /A /L=`"$PWD\$file`"" }
else { Start-Process explorer.exe "/select,`"$PWD\$file`"" }
