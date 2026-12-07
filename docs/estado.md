<!-- docs/estado.md -->
# Estado (actualizado 07/12/2026)

## Proyecto
App de difusión de mensajes para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows, Android y web), Firebase en la UE, Telegram (bot en canales) y WhatsApp semiautomático. Reglas completas en CLAUDE.md.

## Entorno
- Windows 11, VS Code, carpeta: C:\Programacion\GrupoDifusion\delegado_hub (ejecutar siempre los comandos desde aquí).
- Instalados: Git, Flutter, Android Studio, Visual Studio, Node.js, firebase-tools, flutterfire_cli.
- Firebase: proyecto delegado-hub-csif (Auth correo/contraseña y Firestore en Europa). Web: https://delegado-hub-csif.web.app
- Bot de Telegram (token fuera del código y de Git). Chat ID de pruebas en docs/ideas.md.
- Censo: dos hojas de Google Sheets (AGS Sur = fuente maestra; General CSIF Sevilla). Credenciales en lib/core/security/google_config.dart (fuera de Git).
- Web: el censo se lee y escribe por Apps Script "censo API" (cuenta csifagsss@gmail.com, login Firebase). Windows/Android: OAuth directo.
- Apps Script: ALLOWED_EMAILS con csifagsss@gmail.com y csifmoises@gmail.com, nueva versión publicada.

## Hecho
- Tema y logo CSIF, login con roles Master/Delegado, Firestore con reglas.
- Telegram: envío a canales, adjuntos múltiples, historial, Pendientes (bot) con reenvío copyMessage.
- WhatsApp semiautomático (wa.me).
- Censo: buscador, ficha editable con desplegables, categorías secundarias (columna CATEGORIAS SECUNDARIAS), altas, guardado en Drive, aviso de duplicados por DNI y teléfono.
- Grupos leen del CENSO AGS Sur (ya no del CSV): criterios Ámbito, Centros, Vinculación, Categorías (principal o secundaria). O dentro de cada criterio, Y entre criterios. Solo afiliados activos.
- Grupos automáticos: Todos, Hospitalaria, Primaria y uno por categoría. No duplica por nombre ni por criterios (auto_groups.dart). Los grupos por vinculación se crean a mano.
- Grupo DESEMPLEADOS: 42 miembros. Los 42 de Google Contactos pasados al censo (39 altas con centro DESEMPLEADOS, vinculación DESEMPLEADO, estado ACTIVO; 3 existentes con DESEMPLEADOS añadido como categoría secundaria).
- Grupos duplicados de enfermería y farmacia resueltos. Hoja LISTAS revisada. Categorías de desempleados completadas. sincronizar y normalización de centros revisados.
- Test antiguo de grupos (CSV) borrado. Compilación de web, Windows y APK hecha y subida a GitHub.

## Pendiente
- El bot de Telegram pide el token en cada compilación: revisar dónde se guarda (buscar "token" en lib/). Comprobar si ocurre en web, Windows o Android.
- Sesión Google caduca a los 7 días en modo "En pruebas"; Android necesitará otro login.
- Probar en Android por USB (paso 28) y recibir archivos desde Compartir de WhatsApp.
- Datos reales solo con el visto bueno del delegado de protección de datos de CSIF.
- iOS solo vía web.
- Duda abierta: ¿excluir de los grupos de su categoría a los desempleados? Ahora entran en los dos.
- Seguridad: API_KEY escrita en Code.gs (clave web de Firebase, no secreta); no subir Code.gs a un repositorio público.

## Siguiente paso
Arreglar el token del bot. Después, paso 37: filtros combinados y listados en pantalla con exportación a PDF.

## Estructura de archivos
- lib/main.dart, lib/app/ (app, auth_gate, home_page, theme)
- lib/core/firebase/, lib/core/security/
- lib/features/users/, contacts/, groups/ (group_model, group_members, auto_groups, group_terms, groups_repository, groups_page, group_form_page), census/, messages/, channels/
- firebase.json y firestore.rules en la raíz

## Cómo retomar en otra sesión
Pega este archivo al principio de la conversación nueva junto con las reglas del rol (CLAUDE.md) y di: "Continuamos".