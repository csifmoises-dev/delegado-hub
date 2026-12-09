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
Hecho paso A (canales): detector de canales de Telegram (channel_detector.dart), pantalla "Detectar canales" (link_channels_page.dart) y aviso "Falta canal" en Grupos. Todo lo hecho hasta ahora funciona.
Nota: el modelo Group real usa areas, centers, categories y links (no criteria). Los grupos en formato antiguo no se pueden vincular hasta guardarlos de nuevo.
Siguiente: paso B = Pendientes con solo 2 o 3 propuestas (sin listado enorme), botón "Elegir otro grupo", icono Dudas que parpadea e icono Enviados arriba a la derecha (caduca a 7 días). Archivos: telegram_inbox.dart, pending_page.dart, group_proposer.dart, repositorio nuevo de enviados, firestore.rules.
Después: validar tabla de colectivos (A1, A2, C1, C2, Gestión y Servicios), palabras clave por grupo, reglas por tema (traslados, carrera profesional, bolsa, oposiciones), envío automático con la app abierta, canales generales TODOS y ACTIVOS.
Abierto: Pendientes puede borrar de la cola de Telegram las actualizaciones de canal antes de que el detector las lea; token del bot que se pierde (revisar allowBackup en AndroidManifest); cuelgue al dar permisos en Android; commit de Git pendiente.
Que en el archivo pendiente no mep onga todas las cateogrias, queiro el boton de Lanzados  o pendinets para poder mandar a la categoria q sea , pero con un desplegable no todo el lsitaod, q visualkmente queda muy feo.

Ultimo comando ejcutado es este python crear_canales.py --crear --max 5 --excluir "Todos;Primaria;GESTION Y SERVICIOS COMUNES;ENFERMERA ESP.;EPIDEM. A.P.;TFA;Prueba"

NEcesito crear el id canal de todos los grupos, estamos en proceso, seria el sigueinte paso.
A.P.;TFA;Prueba"
Grupos leídos en 'groups': 53
Sin canal: 45
[creado] TEC. FARMACIA -> -1005652595821
[bot admin] TEC. FARMACIA
[guardado en la app] TEC. FARMACIA
[creado] TEC. DOCUMENTACION -> -1006096962080
[bot admin] TEC. DOCUMENTACION
[guardado en la app] TEC. DOCUMENTACION
[creado] FEA OFTALMOLOGIA -> -1005967247459
[bot admin] FEA OFTALMOLOGIA
[guardado en la app] FEA OFTALMOLOGIA
[creado] CELADOR -> -1005637723283
[bot admin] CELADOR
[guardado en la app] CELADOR
[creado] PEON -> -1005997007173
[bot admin] PEON
[guardado en la app] PEON
PS C:\Programacion\GrupoDifusion\delegado_hub\tools\canales_auto> 
## PENDIENTE DE INVESTIGAR (recordar al retomar)
- BEMBIBRE BLANCO, MARIA DEL PILAR (H. Valme, jefe de servicio, interina sustituta): categoría real desconocida. Provisional = Técnico/a Función Administrativa. Averiguar su categoría base.
- VARGAS MUÑOZ, ENRIQUE JOSE (Dispositivo de Apoyo, "Gestión y Servicios Comunes"): categoría real desconocida.
- GARCIA MARTINEZ, MANUEL (H. Valme) y ESCUDERO PAZOS, MARIA DOLORES (centro desconocido), ambos "MEDICO": averiguar especialidad.

## Recategorizar en la ficha del censo (nombre oficial exacto)
- Médico/a de Familia: Rodríguez Izquierdo, Cortés Moreno, Espigares Jiménez, Palomino Páez, Pavón Gómez.
- Epidemiólogo/a de Atención Primaria: Roldán López.
- Farmacéutico/a de Atención Primaria: Fernández López, Framiñán Torres.
- FEA Farmacia Hospitalaria: Panadero Ruz, Jiménez Bellido, Rosales Jaren.
- Enfermero/a Especialista Familiar y Comunitaria: Barroso Rodríguez (confirmar).
- Técnico/a Función Administrativa: Álvarez Villa (TFA), Romero Castillo, Cobo Muñoz, Jiménez Guerrero, Bembibre Blanco (provisional).
- Administrativo/a: Amoreti Morales.
- FEA Obstetricia y Ginecología: Salas Álvarez (MIR).
- Médico/a de Familia en Unidades de Urgencia Hospitalaria / Servicios de Cuidados Críticos y Urgencias (SCCU): Donoso Guisado (grupo ya creado). Después borrar FEA URGENCIAS con borrar_duplicados.py.
- Revisar las 79 personas activas con categoría en blanco (20 son DESEMPLEADOS).
- Sin grupo en la lista, se mantienen: veterinarios, MEDICO DCCU, jefes.
- Canales de Telegram: crear solo cuando el grupo tenga gente (crear_canales.py --crear --solo "NOMBRE" --max 1).
Hecho: PDF de grupos y miembros (pestaña Grupos) y PDF de afiliados sin grupo (pestaña Sin grupo), en groups_pdf.dart. Reutiliza pdf y printing.
Abierto: crear los canales de Telegram que faltan con crear_canales.py (--crear, por tandas).

Censo AGS Sur limpiado el 08-09/12/2026: 58 duplicados fusionados (se conserva la fila con DNI y las demás categorías pasan a secundarias), categorías normalizadas (Celador/a, Auxiliar Administrativo/a...), desempleados solo con centro DESEMPLEADOS y 31 categorías puestas. 20 desempleados añadidos a la hoja de Contactos.
Pendiente: 31 afiliados sin categoría (17 de H. Valme y otros, 14 desempleados; incluye GESTION Y SERVICIOS y DESCONOCIDO), 3 con secundaria DESEMPLEADOS y centro H. VALME (BUENAVISTA, PEREZ DURAN, SALAS MORO), grupo DESEMPLEADOS a definir por Centros, revisar grupos con nombres de categoría antiguos, sincronizarAgenda aún en SIMULACRO (261 contactos por crear).
Siguiente: sincronizarAgenda con SIMULACRO=false, después token del bot (paso 37 después).