Set-Location C:\Programacion\GrupoDifusion\delegado_hub
$enc = New-Object System.Text.UTF8Encoding($false)
if (-not (Test-Path docs\estado.md)) { Write-Host "No existe docs\estado.md, no toco nada"; return }
Copy-Item docs\estado.md docs\estado.md.bak_simplificado -Force
$txt = @'
<!-- docs/estado.md -->
# Estado (simplificado 18/12/2026)

## Proyecto
App de difusión para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows, Android, web), Firebase en la UE, Telegram (bot en canales) y WhatsApp semiautomático. Reglas en CLAUDE.md; ideas en ideas.md.

## Entorno
- Carpeta: C:\Programacion\GrupoDifusion\delegado_hub (ejecutar siempre desde aquí). Hay dos PCs; el segundo tiene Visual Studio 2026 (se borró build\windows una vez por el cambio de generador de CMake).
- Firebase: proyecto delegado-hub-csif (Auth correo/contraseña, Firestore UE). Web: https://delegado-hub-csif.web.app
- Censo: dos Google Sheets (AGS Sur = maestro; Provincial/General). Credenciales en lib/core/security/google_config.dart (fuera de Git). Web lee y escribe por Apps Script "censo API"; Windows/Android por OAuth directo. ALLOWED_EMAILS: csifagsss@gmail.com y csifmoises@gmail.com.
- Apps Script (.gs): Code, Contactos, SyncAgenda, Baja, AltaGeneral, Recuperar (editados a mano en Google). Interruptores de simulación: ALTA_GENERAL_SIMULAR, RECUPERAR_SIMULAR, SIMULACRO.
- Herramientas Python en tools\ (canales_auto, ocr_web_prueba). Carpetas de Drive: censo 1lxtzOJfqr45C61c80AcwObdlnvEpyrQG, traslados 1o01z0o_w0VloyVJipeoM6dkk1wo5d88r.

## Hecho
- Base: tema CSIF, login Master/Delegado (casilla "Recordar en este equipo"), Firestore con reglas.
- Censo: buscador (también por teléfono), ficha editable, altas (también al General), avisos de duplicados, columna VALIDEZ DNI, pantalla Censo con AGS Sur / Provincial / Desafiliados.
- Bajas: tres opciones (FIN_CONTRATO, FUERA_AGS, DESAFILIADO), recuperar desafiliados y "Eliminar definitivamente" (Baja.gs, Recuperar.gs).
- Grupos: 106 (105 categorías SAS + Veterinario/a), secciones A1/A2/C1/C2 Sanitario y GyS, Grupo E, A4. Todos con canal de Telegram e inviteLink. PDF de grupos y de afiliados sin grupo (con columna Servicio).
- Envío: Redactar (adjuntos, máx. 50, arrastrar y soltar), historial en una línea con más de 12 grupos, WhatsApp semiautomático, reintento solo de fallidos (sentTo).
- Lectura de carteles: group_proposer.dart (nombre completo o sigla, más largo primero, nombres cortos, alias OCR, "ola/la" de ML Kit, ignora "carácter administrativo"). OCR: Windows 11, Android ML Kit (imagen original), web Tesseract.js en gris. Sin categoría reconocida queda a mano.
- Pendientes App (Firestore compartido): añadir carteles (add_posters.dart), "Ver lectura", Limpiar. Menú "Difusión" con 4 botones; Ajustes = engranaje (solo Master).
- Envío automático en código (auto_sender.dart, auto_settings.dart): cola con estados, espera configurable en avisos generales, funciona con la app abierta.
- Token del bot: local primero y, si falta, desde Firestore settings/bot (allowBackup="false" en AndroidManifest).
- Traslados (solo simulación): traslados_page.dart y matcher, con destinos AGS Sur 8218 y 8925.
- Sincronizar > Censo (solo simulación): censo_sync.dart, censo_sync_page.dart y PDF con todos los listados.

## Reglas de Sincronizar > Censo (cerradas)
- Casar por DNI o teléfono (clave máxima); nombre parecido = revisión.
- Existentes: no se edita nada salvo DNI vacío o distinto (se pone el del archivo más reciente), teléfono vacío y centro vacío.
- Altas: centro del AGS Sur al AGS Sur, resto al Provincial, empresa AREA SUR sin centro reconocido a revisión. JUBILADOS entran a No activos.
- Ausentes: Provincial se quita del Provincial; AGS Sur caso a caso. En Contactos solo se pone la nota DESAFILIADO si ya existe.
- Todo con simulación, resumen de cifras y copia de seguridad antes de escribir.

## Pendiente (por prioridad)
1. Sincronizar > Censo: separar ausentes (posibles desafiliados / alta posterior al 9-12), alta directa de jubilados, aviso "mismo nombre, otro DNI", formato de nombre APELLIDOS, NOMBRE, pantalla de revisión de ausentes y fase de escritura con Apps Script (necesita Scripts.txt). Leer la carpeta de Drive vía Apps Script.
2. Traslados: acción en Apps Script (SIMULAR=true, copia), decidir Provincial → otra provincia, quitar el acceso antiguo en census_page.dart, revisar los "DNI coincide pero el nombre no", DNI de las personas sin DNI cruzable.
3. Apps Script: publicar nueva versión (borrarFila_ por fila y nombre) y probar con persona de prueba. Comprobar que lee y escribe VALIDEZ DNI y añadirla al alta nueva.
4. Envío automático: reglas de firestore.rules NO coinciden con lo que hace la app (pending sin update); no desplegar sin comparar con la consola. Servicio en primer plano para el APK (flutter_foreground_task), con batería en "Sin restricciones".
5. Probar en APK (token del bot, login recordado, Varios) y en la web publicada (cartel 03.12, Urología). Primer envío real solo a un canal de pruebas.
6. Leer PDF (pdfrx + OCR), subir _maxOcr (1500), quitar notas de diagnóstico ([Leido: ...], "Ver lectura", DNI coincide), selector de Pendientes por secciones (aparcado).
7. Datos: sincronizarAgenda con SIMULACRO=false (261 contactos por crear), 31 afiliados sin categoría y 79 activos con categoría en blanco, 2 bajas antiguas (VIRGEN DEL ROCIO) a moverBajasAntiguas, 2 con ESTADO vacío, duplicados de MOISES en DESAFILIADOS, categorías por investigar (Bembibre, Vargas, García Martínez, Escudero Pazos).
8. Paso 37: filtros combinados y listados con PDF (logo y colores CSIF).
- Decisiones abiertas: personas cuya categoría no tiene grupo; excluir desempleados de su grupo de categoría; protección de datos de CSIF (datos reales, teléfonos de desafiliados); sesión Google caduca a los 7 días en "En pruebas".

## Seguridad
- Datos personales solo en Sheets y agenda, nunca en Firebase. Tokens fuera de Git. API_KEY en Code.gs (clave web de Firebase, no secreta): no subir Code.gs a un repositorio público.
'@
[IO.File]::WriteAllText("$PWD\docs\estado.md", $txt, $enc)
Write-Host "Listo. Copia en docs\estado.md.bak_simplificado"
- 18/12/2026: PDF de Sincronizar censo en columnas (censo_sync_pdf.dart y censo_sync_page.dart, nuevo _tables). Copias .bak.
