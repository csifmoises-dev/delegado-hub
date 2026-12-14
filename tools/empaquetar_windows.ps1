# tools\empaquetar_windows.ps1 : crea dist\delegado_hub_windows_<version>_<fecha>.zip
Set-Location (Split-Path $PSScriptRoot -Parent)
$enc = New-Object System.Text.UTF8Encoding($false)
$rel = 'build\windows\x64\runner\Release'
if (-not (Test-Path "$rel\delegado_hub.exe")) { Write-Host 'Primero compila Windows en release.'; return }

$v = (Select-String -Path pubspec.yaml -Pattern '^version:\s*(.+)$').Matches[0].Groups[1].Value.Trim() -replace '\+','-'
$stamp = Get-Date -Format 'yyyyMMdd_HHmm'
$work = 'dist\_paquete'
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force -Path "$work\app" | Out-Null
Copy-Item "$rel\*" "$work\app" -Recurse -Force

# DLL de Visual C++ por si el otro PC no las tiene
foreach ($d in 'msvcp140.dll','vcruntime140.dll','vcruntime140_1.dll') {
  if (-not (Test-Path "$work\app\$d")) {
    $p = Join-Path $env:SystemRoot "System32\$d"
    if (Test-Path $p) { Copy-Item $p "$work\app" }
  }
}

$ps1 = @(
  '$dest = Join-Path $env:LOCALAPPDATA "DelegadoHub"',
  'Get-Process delegado_hub -ErrorAction SilentlyContinue | Stop-Process -Force',
  'Start-Sleep -Seconds 1',
  'if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }',
  'Copy-Item (Join-Path $PSScriptRoot "app") $dest -Recurse',
  '$exe = Join-Path $dest "delegado_hub.exe"',
  '$ws = New-Object -ComObject WScript.Shell',
  '$lnk = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath("Desktop")) "Delegado Hub.lnk"))',
  '$lnk.TargetPath = $exe',
  '$lnk.WorkingDirectory = $dest',
  '$lnk.Save()',
  'Write-Host "Instalado en $dest"',
  'Start-Process $exe'
) -join "`r`n"
[IO.File]::WriteAllText("$PWD\$work\Instalar.ps1", $ps1, $enc)

$bat = @(
  '@echo off',
  'powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Instalar.ps1"',
  'pause'
) -join "`r`n"
[IO.File]::WriteAllText("$PWD\$work\Instalar.bat", $bat, $enc)
[IO.File]::WriteAllText("$PWD\$work\VERSION.txt", "Version $v - compilada $stamp", $enc)

$zip = "dist\delegado_hub_windows_${v}_$stamp.zip"
Compress-Archive -Path "$work\*" -DestinationPath $zip -Force
Remove-Item $work -Recurse -Force

# conservar solo los 3 ultimos
Get-ChildItem dist -Filter *.zip | Sort-Object LastWriteTime -Descending | Select-Object -Skip 3 | Remove-Item -Force

Write-Host "Listo: $zip ($([math]::Round((Get-Item $zip).Length/1MB,1)) MB)"