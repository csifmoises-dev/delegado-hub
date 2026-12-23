# tools\publicar.ps1 - publica una version nueva: APK en Drive, web, Windows y Git.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$id = '1a_KLw-ZKtXfxtHGoXqHqCgexv_kpu5Zl'
$huella = '81B40FC97B45DE32E3D3174E07D4699A68C1E51B7F62B853417DF40469965D8D'

function Comprobar($paso) { if ($LASTEXITCODE -ne 0) { throw "Ha fallado: $paso" } }

if ((Get-FileHash "$env:USERPROFILE\.android\debug.keystore").Hash -ne $huella) {
  throw 'Este PC firma con otra clave: los moviles rechazarian el APK.'
}

git pull; Comprobar 'git pull'
flutter pub get; Comprobar 'pub get'
flutter analyze; Comprobar 'analyze'
flutter test; Comprobar 'test'
.\tools\subir_version.ps1
flutter build apk --release --dart-define-from-file=env.json; Comprobar 'APK'
$apk = Join-Path $PWD 'build\app\outputs\flutter-apk\app-release.apk'

# Ruta del APK: se sube a mano a Drive y el script lo detecta solo.
Start-Process "https://drive.google.com/file/d/$id/view"
explorer.exe /select,"$apk"
Write-Host 'SUBE AHORA el APK a Drive (Administrar versiones). No hay que pulsar nada aqui.'

# La web no se publica hasta que Drive entregue el APK nuevo.
$ProgressPreference = 'SilentlyContinue'
$tmp = Join-Path $env:TEMP 'delegado_hub_drive.apk'
$local = (Get-FileHash $apk).Hash
$subido = $false
for ($n = 1; $n -le 30 -and -not $subido; $n++) {
  Start-Sleep -Seconds 60
  Write-Host "Comprobando si ya esta en Drive ($n de 30)..."
  try {
    Invoke-WebRequest "https://drive.usercontent.google.com/download?id=$id&export=download&confirm=t" -OutFile $tmp -UseBasicParsing
    $subido = (Get-FileHash $tmp).Hash -eq $local
  } catch {}
}
if (-not $subido) { throw 'Drive no entrega el APK nuevo: la web no se ha publicado.' }
Remove-Item $tmp
Write-Host 'APK nuevo en Drive. Publicando la web...'

flutter build web --release --pwa-strategy=none; Comprobar 'web'
firebase deploy --only hosting --project delegado-hub-csif; Comprobar 'deploy'
flutter build windows --release --dart-define-from-file=env.json; Comprobar 'Windows'
git add .
git commit -m "Actualizacion"; Comprobar 'commit'
git push; Comprobar 'push'
Write-Host 'Publicado.'