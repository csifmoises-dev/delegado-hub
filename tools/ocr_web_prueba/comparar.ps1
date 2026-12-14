Set-Location C:\Programacion\GrupoDifusion\delegado_hub
$j = Get-ChildItem "$env:USERPROFILE\Downloads" -Filter 'ocr_carteles_web*.json' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $j) { Write-Host 'No encuentro ocr_carteles_web.json en Descargas. Pulsa "Descargar JSON" en la pagina.'; return }
New-Item -ItemType Directory -Force -Path contextos | Out-Null
Copy-Item $j.FullName contextos\ocr_carteles_web.json -Force
if (-not (Test-Path contextos\ocr_carteles_windows.json)) { Write-Host 'Falta contextos\ocr_carteles_windows.json'; return }
Copy-Item tools\ocr_web_prueba\comparar_test.dart.txt test\tmp_comparar_test.dart -Force
flutter test test\tmp_comparar_test.dart
Remove-Item test\tmp_comparar_test.dart -Force -ErrorAction SilentlyContinue
if (Test-Path contextos\informe_comparacion_ocr.txt) { Get-Content contextos\informe_comparacion_ocr.txt -Raw -Encoding UTF8 } else { Write-Host 'No se genero el informe.' }