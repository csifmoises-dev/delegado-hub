<!-- docs/estado.md -->
# Estado (actualizado 06/12/2026)

## Proyecto
App de difusión de mensajes y gestión de censos para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows, Android y web), Firebase en la UE, Telegram (bot en canales), WhatsApp semiautomático, censos en Google Sheets con Apps Script ("censo API") y agenda de Google Contactos (csifagsss@gmail.com). Reglas completas en CLAUDE.md.

## Entorno
- Windows 11, VS Code. Carpeta: C:\Programacion\GrupoDifusion\delegado_hub (ejecutar los comandos siempre desde aquí).
- Flutter 3.50.1, Git, Android Studio, Visual Studio, Node.js, firebase-tools, flutterfire_cli.
- Firebase: proyecto delegado-hub-csif (Auth, Firestore en Europa, Hosting). Usar siempre --project delegado-hub-csif.
- Web: https://delegado-hub-csif.web.app (compilada con --pwa-strategy=none). firebase.json lleva Cache-Control no-cache para html, js y json: la web se actualiza sola al abrir y no pierde la sesión.
- Secretos fuera de Git: env.json, lib/core/security/google_config.dart, token del bot.
- GitHub: repositorio privado.
- Los archivos se entregan como comando de PowerShell con function W (se pega en la terminal, nunca dentro de un archivo).

## Cómo compilar y publicar todo (siempre este)
flutter pub get; if ($?) { flutter build web --release --pwa-strategy=none }; if ($?) { firebase deploy --only hosting --project delegado-hub-csif }; if ($?) { flutter build apk --release --dart-define-from-file=env.json }; if ($?) { flutter build windows --release --dart-define-from-file=env.json }; if ($?) { git add .; git commit -m "Actualizacion"; git push }; if ($?) { & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\app\outputs\flutter-apk\app-release.apk }
- El último paso instala el APK en el móvil conectado por cable (Depuración USB aceptada). adb no está en el PATH: usar la ruta completa.
- APK: build\app\outputs\flutter-apk\app-release.apk
- Reglas de Firestore: firebase deploy --only firestore:rules --project delegado-hub-csif
- Probar en el móvil con cable: flutter run --dart-define-from-file=env.json
- Tras cambiar Apps Script: Implementar > Gestionar implementaciones > lápiz > Nueva versión > Implementar.
- iPhone: abrir la web en Safari > Compartir > Añadir a pantalla de inicio.

## Hecho
- Tema y logo CSIF en lib/app/theme/. Login con roles Master y Delegado.
- Pantalla principal: botón Cerrar sesión arriba a la derecha, con confirmación "¿Seguro que quieres cerrar sesión?" (home_page.dart, todas las plataformas). Quitado "Cambiar cuenta de Google" del Censo.
- Contactos: importar CSV, unificar nombres, opciones por categoría. Grupos con criterios, miembros por grupo, canal de Telegram e invitación. El modelo Group ya tiene etiquetas (tags) y sinónimos (synonyms).
- Difusión: Redactar (varios grupos, adjuntos JPG/PNG/PDF, máximo 10), envío por Telegram, WhatsApp semiautomático, historial (últimos 100).
- Censos: AGS Sur (pequeño, Censo_PRUEBA) y General CSIF Sevilla (grande), vinculados a Google Sheets. En web usan Apps Script con login Firebase; en Windows/Android, OAuth directo.
- Normalizados centros, categorías y vinculación del pequeño. Pequeño y general sincronizados.
- Guardar una ficha la pasa al otro censo, a la hoja CONTACTOS y a la agenda de Google (paso B). Sincronización con el móvil comprobada.
- Pantalla de censo: buscador, filtros con buscador interno, listado PDF según filtros (paso A), botón "Nuevo afiliado" (solo AGS Sur). Orden alfabético por defecto con menú para ordenar por centro, categoría, servicio o vinculación (vacíos al final).
- Censo: DNI opcional. Obligatorios nombre y teléfono (9 dígitos), también al editar. Teléfono repetido bloquea; DNI repetido bloquea solo si se rellena.
- Desplegables de la ficha y de Nuevo afiliado con buscador y opción "Añadir valor nuevo". Pestaña LISTAS en el censo pequeño.
- pasarAContactos_ corregido: lo guardado desde la app va siempre a Notes; el texto libre previo se anota en AVISOS.
- Desempleados: etiqueta ASIDUOS renombrada a DESEMPLEADOS. En la agenda, centro DESEMPLEADOS y sin prefijo "DESEMPLEADO - " en el nombre (DesempleadosAgenda.gs). Laura Aguado, Claudia Alarcón y Carmen Jiménez salen de la etiqueta con su centro original (RestaurarExcluidos.gs, ya ejecutado).
- Pendientes en Firestore (colección pending): solo referencia, texto y texto OCR, máximo 50, caducan a los 7 días (borrado sin aviso al abrir la pantalla), se borran al enviarse sin fallos. Cualquier delegado puede enviar o descartar. Reenvío con copyMessage. Reglas de Firestore con pending.
- Compartir desde WhatsApp Business a la app (Android): MainActivity.kt, AndroidManifest.xml, share_receiver.dart, share_importer.dart. Sube al canal privado Almacén (el bot es administrador) y guarda la referencia en pending. Comprobado.
- NUEVO, lectura de carteles (OCR) paso 1: al compartir un JPG/PNG en Android, Google ML Kit (google_mlkit_text_recognition) lee el texto en el propio móvil y lo guarda en pending/ocrText (solo para proponer grupos, no se envía; máx. 1500 caracteres). Archivos: ocr_reader.dart, ocr_stub.dart, ocr_mlkit.dart. Comprobado: lee el texto del cartel.
- NUEVO, detección de grupos: group_proposer.dart compara por palabra entera (ya no por trozo) los términos del grupo (nombre, criterios, etiquetas, sinónimos; group_terms.dart) con pie + texto leído, y marca los grupos propuestos.
- NUEVO, pantalla Pendientes: ya no muestra el texto leído ni "(sin pie…)". Cada pendiente indica "Se enviará a: Grupo1, Grupo2" o "No hay grupos relacionados" (se actualiza al marcar/desmarcar a mano). Cambio entregado; falta compilar, instalar y comprobarlo.
- Funciones activo en web/APK para csifmoises@gmail.com (en local para todos).
- Móvil: modo inmersivo (botones del sistema ocultos).

## Siguiente: Funciones (difusión) y lectura de carteles
1. Compilar con el comando completo, instalar el APK y comprobar el texto "Se enviará a / No hay grupos relacionados".
2. Crear grupos de prueba con sinónimos y comprobar que el cartel los marca solo (categoría, centro o tema).
3. Revisar group_form_page.dart: ¿se pueden editar etiquetas y sinónimos en la ficha del grupo? Si no, añadirlo.
4. OCR paso 4: PDF (convertir la primera página en imagen y leerla).
5. OCR paso 5: Windows y web (hoy solo Android; en esas plataformas no lee).
6. Pie de foto al compartir: opciones, pedir el pie al compartir o añadirlo en Pendientes antes de enviar. Con el OCR puede quedar resuelto; decidir.
7. Probar el flujo completo: compartir, ver en Pendientes, enviar a un grupo de prueba, comprobar que desaparece. A los 7 días, comprobar que copyMessage sigue valiendo.
8. Aviso de solapes de miembros entre grupos marcados (Redactar y Pendientes).
9. Crear usuarios Delegado para compañeros y decidir si Funciones se abre a todos en web y APK.
10. Etiquetas de envío: revisar que funcionan.

## Censo (pendiente, después)
- "Nuevo afiliado" debe leer también la pestaña LISTAS (ahora solo la ficha).
- Avisos en pantalla al guardar en la ficha (Nuevo afiliado ya los muestra).
- Botón "Sincronizar censos y agenda" (Revisar = simulacro; Aplicar = por tandas). Después, eliminar el activador de sincronizar.
- Pendientes y alta de personas nuevas desde la agenda.
- Comprobar que Alta.gs y la sincronización aceptan fichas sin DNI.

## Abiertos
- Ahora mismo no hay grupos creados en la app: sin grupos el OCR no marca nada (la lectura sí funciona).
- Pendientes de PDF: sin OCR todavía, hay que marcar los grupos a mano.
- Login web que se queda "pensando" tras compilar: probar en incógnito o pasar la consola (F12) y los archivos main.dart, router.dart, app.dart, auth_repository.dart y la pantalla de login.
- 32 desempleados de la agenda no están en el censo AGS Sur (ninguno coincide por teléfono; el alta pide DNI). Decidir: alta a mano con "Nuevo afiliado" o cruce por nombre.
- Hoja CONTACTOS desfasada respecto a la agenda real (faltan contactos recientes).
- Rotar la API_KEY de Firebase (se pegó en el chat dos veces) y restringirla en Google Cloud. Quitarla siempre antes de pegar código.
- SIMULACRO = true en Faltantes.gs, LimpiezaContactos.gs, Estilo.gs, sincronizar(), funciones aplicar*, DesempleadosAgenda.gs y RestaurarExcluidos.gs. Revisar anadirAlPequeno (218 altas) antes de ejecutarla en real. Borrar DesempleadosContactos.gs si sigue.
- 116 filas del pequeño sin DNI pero con centro (no sincronizan). 198 fichas solo en Contactos. 21 dudosas. DESCONOCIDO: 3 en categoría y 2 en centro.
- Borrar las hojas REVISION_ALTAS y MAPA_NORMALIZACION (llevan datos).
- Sesión de Google en Windows/Android caduca a los 7 días (modo "En pruebas"). Android necesitará otro método de login.
- Pendiente de decidir: formato "C.S." con punto, C.E. a C.P.E., autorizar a otros delegados, pasar la hoja Contactos a la agenda de Google.
- Canal Almacén (ID -1005723615063): no añadir a nadie más.
- Token del bot en web: se guarda por navegador (en cada navegador nuevo, ponerlo en Ajustes con la cuenta Master).
- Datos reales pendientes del visto bueno del delegado de protección de datos de CSIF (el archivo se llama PRUEBA).

## Cómo retomar en otra sesión o sitio
1. Abre un chat nuevo y pega este archivo y CLAUDE.md. En un Proyecto de Claude, súbelos como archivos y vuelve a subirlos cuando cambien.
2. Escribe: "Continuamos. Lee estado.md y dime el siguiente paso."
3. Si vas a tocar el censo, adjunta antes lib/features/census/ y los .gs que cambies. Quita la API_KEY.
4. Al cerrar cada paso, pega aquí 3 líneas: hecho, siguiente y abiertos.