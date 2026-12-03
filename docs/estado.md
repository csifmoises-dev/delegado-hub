<!-- docs/estado.md -->
# Estado

## Proyecto
App de difusión de mensajes para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows + Android), Firebase en la UE, Telegram (bot en canales) y WhatsApp semiautomático. Reglas completas en CLAUDE.md.

## Entorno
- Windows 11, VS Code, carpeta del proyecto: C:\Programacion\GrupoDifusion\delegado_hub (ejecutar siempre los comandos desde aquí).
- Instalados: Git, Flutter 3.50.1, Android Studio, Visual Studio, Node.js, firebase-tools, flutterfire_cli.
- Modo desarrollador de Windows activado.
- Firebase: proyecto delegado-hub-csif (Auth correo/contraseña y Firestore en Europa). Segunda cuenta añadida como Propietario.
- Bot de Telegram creado (token fuera del código y de Git). Chat ID de pruebas en docs/ideas.md.
- Fuente de contactos: Google Contactos de csifagsss@gmail.com. Firebase guarda solo nombre y categorías.

## Hecho
- Tema y logo CSIF (verde #085828, verde logo #187040, magenta #DE0C7E, fondo #EAF4EE), en lib/app/theme/.
- Firebase conectado en Windows (lib/core/firebase/). Reglas de Firestore publicadas (users, categories, contacts, groups, history).
- Login con roles Master y Delegado (lib/features/users/). Usuario Master creado y funcionando.
- Importar CSV en local; detector de duplicados y unificación de nombres, guardada en Firestore (categories/name_mappings). Probado.
- Opciones únicas por categoría guardadas en Firestore (categories/options) con el botón "Guardar opciones para grupos". Probado.
- Grupos: modelo Group (criterios por categoría: OR dentro, AND entre categorías), lógica membersOf con test (pasa), lista de grupos en Firestore, crear/editar/eliminar con desplegables para marcar valores. Botón "Grupos" en Home. Probado.
- Commits en Git: pendiente hacer commit de los pasos 18-20 (git add . y git commit -m "Grupos con selector de categorías").

## Siguiente paso
Paso 21: mostrar cuántos miembros tiene cada grupo (cruzando con el CSV cargado; los contactos no se suben a Firebase) y avisar de solapes entre grupos. Después: vincular canal de Telegram a cada grupo (enlace de invitación), redactar mensaje, enviar por Telegram (ChannelSender), WhatsApp semiautomático, historial.

## Estructura de archivos creados
- lib/main.dart, lib/app/ (app.dart, auth_gate.dart, home_page.dart, theme/)
- lib/core/firebase/ (firebase_init.dart, firebase_options.dart)
- lib/features/users/ (user_role, app_user, auth_repository, auth_providers, login_page)
- lib/features/contacts/ (category_section, category_stats, contact_cleaner, contact_model, contact_parser, csv_reader, import_page, mappings_repository, merge_dialog, name_mappings, name_normalizer, options_repository, variants_section, variant_groups)
- lib/features/groups/ (group_model, group_matcher, groups_repository, groups_page, group_form_page)
- test/group_matcher_test.dart
- firebase.json y firestore.rules en la raíz

## Pendiente / ideas
- Botón "He olvidado mi contraseña" en el login.
- Probar en Android (móvil con cable USB).
- Elegir valores del grupo desde lista: HECHO.
- Los contactos no se suben a Firebase: para contar miembros habrá que cargar el CSV en cada sesión (o guardar en local cifrado). Decidir en el paso 21.
- Datos reales solo cuando el delegado de protección de datos de CSIF dé el visto bueno.
- Fase 2: programar envíos (Cloud Functions, plan Blaze con tope de gasto), plantillas, Google Calendar y Contacts.

## Cómo retomar en otra sesión
Pega este archivo al principio de la conversación nueva junto con las reglas del rol (CLAUDE.md) y di: "Continuamos".
Hecho paso 21: contactos en memoria (rawContactsProvider) y nº de miembros por grupo.
Hecho paso 22: cada grupo guarda telegramChatId e inviteLink.
Siguiente: paso 23 = interfaz ChannelSender + TelegramSender (enviar texto de prueba al canal).
Hecho paso 24: Redactar (varios grupos, envío por Telegram) probado.
Hecho paso 25: historial en Firestore (history) y pantalla Historial; Redactar lo guarda al enviar.
Siguiente: paso 26 = adjuntos (imágenes/PDF) en Redactar y envío por Telegram.
Hecho paso 25: historial con userId, probado.
Hecho paso 26a: un adjunto (JPG/PNG/PDF) en Redactar y envío por Telegram (sendPhoto/sendDocument). Falta: arrastrar archivos (Windows) y compartir desde otras apps (Android).
Siguiente: paso 27 = botón WhatsApp semiautomático (wa.me / compartir).
Hecho paso 26b: varios adjuntos (máx. 10) apilados en Redactar; Telegram los envía uno a uno.
Falta: arrastrar archivos (Windows) y compartir desde otras apps (Android).
Siguiente: paso 27 = botón WhatsApp semiautomático (wa.me / compartir).
Hecho paso 26: adjuntos múltiples JPG/PNG/PDF en Redactar, probado. Cerrado, sin más cambios.
Hecho paso 27: WhatsApp semiautomático (WhatsappShareSender, wa.me, solo texto).
Siguiente: paso 28 = probar en Android (USB) y ajustar la interfaz responsive.
Hecho paso 27: WhatsApp semiautomático (WhatsappShareSender, wa.me, solo texto).
Paso 28 (probar en Android por USB): pendiente, sin móvil a mano. Requiere Depuración USB y cable de datos.
Pendiente Android: recibir archivos desde Compartir de WhatsApp (anotado en ideas.md).
Siguiente (en Windows): paso 29 = aviso de solapes de miembros entre grupos al redactar.
Plan bandeja revisado: 29 etiquetas de envío, 30 Pendientes (bot), 31 confirmar y reenviar con copyMessage, 32 solapes.
Android (paso 28) aplazado.
Hecho paso 30: Pendientes (lee mensajes del bot, solo IDs autorizados, propone grupos por texto del pie). Probado.
Siguiente: paso 31 = marcar grupos en Pendientes, confirmar y reenviar con copyMessage + historial
Hecho paso 31: Pendientes marca grupos propuestos, confirma y reenvía con copyMessage + historial. Probado.
Siguiente: paso 32 = aviso de solapes de miembros entre grupos marcados (en Pendientes y Redactar).
Pendiente: commit de pasos 29-31 (git add . y git commit -m "Pendientes: bandeja Telegram y reenvío").
Hecho: Home con dos botones (Funciones, Censo). Censo = pantalla vacía.
Siguiente: paso 32 = solapes de grupos. Después: Censo (carga de Excel local).
- Hecho: token y canal de Telegram funcionando; envío a canal y pendientes OK; botón Censo abre el archivo de prueba de Drive.
- Sigue: rellenar el censo con datos reales (solo tras el visto bueno del delegado de protección de datos de CSIF).
- Abierto: el ID del canal se borró una vez; comprobar que queda guardado y no se pierde.
Hecho paso 33-34: Censo carga desde Google Sheets (OAuth escritorio, sesión guardada en flutter_secure_storage) con buscador por nombre/DNI. Credenciales en lib/core/security/google_config.dart (fuera de Git).
Hecho paso 35: ficha editable con desplegables y guardado en Drive (por DNI, solo celdas cambiadas). Siguiente: paso 36 = filtros y listados en pantalla + PDF.
Abierto: sesión Google caduca a los 7 días en modo "En pruebas"; Android necesitará otro método de inicio de sesión; file_picker fijado en ^10.0.0.