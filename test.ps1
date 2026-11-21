# Uc test paketini ekransiz calistirir. Biri bile kalirsa cikis kodu 1.
#
# Neden yalnizca cikis koduna bakmiyoruz: bir test betigi derlenemezse
# Godot sahneyi betiksiz acar, kimse quit cagirmaz ve surec sonsuza kadar
# bekler. Bu yuzden her paketin bir zaman asimi var, ve basarili sayilmasi
# icin ciktisinda "N kontrol, 0 kaldı" satirinin gorunmesi sart.

# -Only world_test,rpg_test: yalnizca bu paketler.
param([int]$TimeoutSeconds = 120, [string[]]$Only = @())

$ErrorActionPreference = "Stop"
$project = $PSScriptRoot
$godot = (Get-Command godot_console -ErrorAction SilentlyContinue).Source
if (-not $godot) { $godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Links\godot_console.exe" }

$suites = @("smoke_test", "rpg_test", "enemy_test", "world_test", "feel_test", "visual_test", "skin_test", "story_test")
if ($Only) { $suites = $Only }
$failed = @()

# Yeni bir class_name eklenince Godot'nun sinif onbellegi (.godot/) ancak
# ice aktarmayla guncelleniyor; guncellenmezse o sinifi kullanan betik
# derlenmiyor ve paket zaman asimina kadar takiliyor.
$import = Start-Process -FilePath $godot -PassThru -NoNewWindow -Wait `
    -ArgumentList "--headless", "--import", "--path", "`"$project`"" `
    -RedirectStandardOutput "$env:TEMP\grimcore_import.txt" -RedirectStandardError "$env:TEMP\grimcore_import_err.txt"

foreach ($suite in $suites) {
    $out = New-TemporaryFile
    $err = New-TemporaryFile
    $proc = Start-Process -FilePath $godot -PassThru -NoNewWindow `
        -ArgumentList "--headless", "--path", "`"$project`"", "res://tests/$suite.tscn" `
        -RedirectStandardOutput $out.FullName -RedirectStandardError $err.FullName
    # Tutamaci simdiden oku: okunmazsa PowerShell 5.1'de ExitCode surec
    # bittikten sonra hep bos donuyor.
    $null = $proc.Handle

    if (-not $proc.WaitForExit($TimeoutSeconds * 1000)) {
        Stop-Process -Id $proc.Id -Force
        $proc.WaitForExit()
        Get-Content $out.FullName, $err.FullName -Encoding UTF8
        Write-Host "${suite}: $TimeoutSeconds sn icinde bitmedi (betik derlenemedi ya da takildi)." -ForegroundColor Red
        $failed += $suite
        continue
    }

    $text = (Get-Content $out.FullName -Raw -Encoding UTF8) + (Get-Content $err.FullName -Raw -Encoding UTF8)
    Write-Output $text
    $summary = [regex]::Match($text, "(\d+) kontrol, (\d+) kald")
    # Calisma anindaki bir betik hatasi o fonksiyonu yarida keser ama paket
    # yine "0 kaldi" diyebilir: hata satiri da kalmis sayilir.
    $scriptError = $text -match "SCRIPT ERROR"
    if ($scriptError) { Write-Host "${suite}: calisma aninda SCRIPT ERROR" -ForegroundColor Red }
    if ($proc.ExitCode -ne 0 -or -not $summary.Success -or $summary.Groups[2].Value -ne "0" -or $scriptError) {
        Write-Host "${suite}: BASARISIZ (cikis kodu $($proc.ExitCode))" -ForegroundColor Red
        $failed += $suite
    }
    Remove-Item $out.FullName, $err.FullName -ErrorAction SilentlyContinue
}

if ($failed.Count -gt 0) {
    Write-Host ("Kalan paketler: " + ($failed -join ", ")) -ForegroundColor Red
    exit 1
}
Write-Host "Butun paketler gecti." -ForegroundColor Green
exit 0
