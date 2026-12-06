<!-- docs/estado.md -->
# Estado (actualizado 06/12/2026)

## Proyecto
App de difusión de mensajes y gestión de censos para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows, Android y web), Firebase en la UE, Telegram (bot en canales), WhatsApp semiautomático, censos en Google Sheets con Apps Script ("censo API") y agenda de Google Contactos (csifagsss@gmail.com). Reglas completas en CLAUDE.md.

## Entorno
- Windows 11, VS Code. Carpeta: C:\Programacion\GrupoDifusion\delegado_hub (ejecutar los comandos siempre desde aquí).
- Flutter 3.50.1, Git, Android Studio, Visual Studio, Node.js, firebase-tools, flutterfire_cli.
- Firebase: proyecto delegado-hub-csif (Auth, Firestore en Europa, Hosting). Usar siempre --project delegado-hub-csif.
- Web: https://delegado-hub-csif.web.app (compilada con --pwa-strategy=none para evitar caché vieja).
- Secretos fuera de Git: env.json, lib/core/security/google_config.dart, token del bot.
- GitHub: repositorio privado, al día.

## Cómo compilar y publicar todo
flutter pub get; if ($?) { flutter build web --release --pwa-strategy=none }; if ($?) { firebase deploy --only hosting --project delegado-hub-csif }; if ($?) { flutter build apk --release --dart-define-from-file=env.json }; if ($?) { flutter build windows --release --dart-define-from-file=env.json }; if ($?) { git add .; git commit -m "Actualizacion"; git push }
- APK: build\app\outputs\flutter-apk\app-release.apk
- Tras cambiar Apps Script: Implementar > Gestionar implementaciones > lápiz > Nueva versión > Implementar.
- iPhone: abrir la web en Safari > Compartir > Añadir a pantalla de inicio.

## Hecho
- Tema y logo CSIF en lib/app/theme/. Login con roles Master y Delegado.
- Contactos: importar CSV, unificar nombres, opciones por categoría. Grupos con criterios, miembros por grupo, canal de Telegram e invitación.
- Difusión: Redactar (varios grupos, adjuntos JPG/PNG/PDF), envío por Telegram, WhatsApp semiautomático, historial.
- Pendientes: bandeja del bot (mensajes y channel_post), reenvío con copyMessage.
- Censos: AGS Sur (pequeño, Censo_PRUEBA) y General CSIF Sevilla (grande), vinculados a Google Sheets. En web usan Apps Script con login Firebase; en Windows/Android, OAuth directo.
- Normalizados centros, categorías y vinculación del pequeño. Pequeño y general sincronizados.
- Guardar una ficha la pasa al otro censo, a la hoja CONTACTOS y a la agenda de Google (paso B). Sincronización con el móvil comprobada.
- Pantalla de censo: buscador, filtros con buscador interno, listado PDF según filtros (paso A), botón "Nuevo afiliado" (solo AGS Sur).
- Desplegables de la ficha y de Nuevo afiliado con buscador y opción "Añadir valor nuevo".
- Pestaña LISTAS en el censo pequeño (Listas.gs): la ficha guarda ahí los valores nuevos y los conserva.
- pasarAContactos_ corregido: lo que se guarda desde la app se escribe siempre en Notes; el texto libre previo se anota en AVISOS.
- Móvil: modo inmersivo (botones del sistema ocultos). Funciones queda gris salvo con flutter run (kDebugMode).
- Comprobado: vinculación nueva > LISTAS > Contactos > agenda, volver a FIJO, y paso automático a ADMINISTRATIVO.

## Siguiente: Funciones (difusión)
Solo se prueba con flutter run (en web y APK el botón está en gris).
1. Probar Redactar a varios grupos con adjuntos (en local y, si se activa Funciones, en web).
2. Paso 32: aviso de solapes de miembros entre grupos marcados (Redactar y Pendientes).
3. Crear usuarios Delegado para compañeros y probar sus permisos.
4. Decidir cuándo activar Funciones en web/APK (por rol Master o para todos).
5. Etiquetas de envío y detección de grupo por texto del cartel: revisar que funcionan.

## Censo (pendiente, después)
- "Nuevo afiliado" debe leer también la pestaña LISTAS (ahora solo la ficha).
- Avisos en pantalla al guardar en la ficha (Nuevo afiliado ya los muestra).
- Botón "Sincronizar censos y agenda" (Revisar = simulacro; Aplicar = por tandas). Después, eliminar el activador de sincronizar.
- Pendientes y alta de personas nuevas desde la agenda.

## Abiertos
- Rotar la API_KEY de Firebase (se pegó en el chat dos veces) y restringirla en Google Cloud. Quitarla siempre antes de pegar código.
- SIMULACRO = true en Faltantes.gs, LimpiezaContactos.gs, Estilo.gs, sincronizar() y funciones aplicar*. Revisar anadirAlPequeno (218 altas) antes de ejecutarla en real.
- 116 filas del pequeño sin DNI pero con centro (no sincronizan). 198 fichas solo en Contactos. 21 dudosas. DESCONOCIDO: 3 en categoría y 2 en centro.
- Borrar las hojas REVISION_ALTAS y MAPA_NORMALIZACION (llevan datos).
- Sesión de Google en Windows/Android caduca a los 7 días (modo "En pruebas"). Android necesitará otro método de login.
- Pendiente de decidir: formato "C.S." con punto, C.E. a C.P.E., autorizar a otros delegados, pasar la hoja Contactos a la agenda real.
- Datos reales pendientes del visto bueno del delegado de protección de datos de CSIF (el archivo se llama PRUEBA).

## Cómo retomar en otra sesión o sitio
1. Abre un chat nuevo y pega este archivo y CLAUDE.md. En un Proyecto de Claude, súbelos como archivos y vuelve a subirlos cuando cambien.
2. Escribe: "Continuamos. Lee estado.md y dime el siguiente paso."
3. Si vas a tocar el censo, adjunta antes lib/features/census/ y los .gs que cambies. Quita la API_KEY.
4. Al cerrar cada paso, pega aquí 3 líneas: hecho, siguiente y abiertos.
- Censo: orden por defecto alfabético (nombre) con menú para ordenar por centro, categoría, servicio o vinculación (census_sort.dart, census_sort_menu.dart). Vacíos al final.
- Filtros: "Marcar todos / Quitar todos" ya no se salen del recuadro (Wrap).
- Censo cerrado: orden alfabético por defecto con menú (centro, categoría, servicio, vinculación); "Quitar todos" ya no se sale del recuadro; la barra solo tiene el botón PDF (los de Drive/archivo quedan en la pantalla vacía para reintentar).

En "## Siguiente" deja solo: Funciones (difusión): ver lista de abajo. Censo en orden.
## Pendientes (diseño cerrado, sin implementar)
- Objetivo: hasta 50 pendientes (texto, JPG, PDF) que se borran al enviarse y caducan a los 7 días.
- Entrada: Compartir desde WhatsApp (7 números) a la app Android. Los 7 móviles son Android, así que no hace falta alternativa.
- Guardado: el archivo se sube una vez al chat privado del bot; en Firestore solo file_id/message_id, tipo, texto y fecha de caducidad (+7 días). Sin adjuntos en Firebase.
- Caducados: se borran solos, sin aviso.
- Permisos: cualquier delegado puede enviar o borrar. No se guarda quién lo envió.
- A probar antes de fiarse: que el file_id siga válido a los 7 días.
- Para retomar: lib/features/ de Pendientes y el archivo que llama a getUpdates (sin token).