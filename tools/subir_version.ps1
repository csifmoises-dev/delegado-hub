# tools\subir_version.ps1
# Sube 1 el numero de compilacion en pubspec.yaml, lib\app\build_info.dart y web\app_version.json.
# Ejecutar ANTES de compilar cada publicacion (tras git pull).
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
$utf8 = New-Object System.Text.UTF8Encoding $false
$apkUrl = 'https://drive.google.com/uc?export=download&id=1enALjm3R3TXWRPozj2ERZrLVE1MbwGZ8'

$t = [IO.File]::ReadAllText((Join-Path $root 'pubspec.yaml'), $utf8)
$m = [regex]::Match($t, '(?m)^version:[ \t]*(\d+\.\d+\.\d+)\+(\d+)[ \t]*(?=\r?$)')
if (-not $m.Success) { throw 'No encuentro la linea version: x.y.z+n en pubspec.yaml' }
$n = [int]$m.Groups[2].Value + 1
$t = $t.Substring(0, $m.Index) + "version: $($m.Groups[1].Value)+$n" + $t.Substring($m.Index + $m.Length)
[IO.File]::WriteAllText((Join-Path $root 'pubspec.yaml'), $t, $utf8)

$bi = "// lib/app/build_info.dart`r`n// Lo escribe tools\subir_version.ps1. No editar a mano.`r`nconst int kBuildNumber = $n;`r`n"
[IO.File]::WriteAllText((Join-Path $root 'lib\app\build_info.dart'), $bi, $utf8)

$js = "{`"build`": $n, `"apkUrl`": `"$apkUrl`"}"
[IO.File]::WriteAllText((Join-Path $root 'web\app_version.json'), $js, $utf8)

Write-Host "Version nueva: $($m.Groups[1].Value)+$n"
Write-Host 'Orden: 1) compilar el APK  2) subirlo a Drive (Administrar versiones)  3) compilar la web y desplegar al final  4) git add, commit y push.'