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

nciona:

Acceso y datos: login con roles Master y Delegado, y censo (buscador, ficha editable, altas, avisos de duplicados, guardado en Drive).
Grupos: 106 (105 categorías del SAS más Veterinario/a), con secciones A1/A2/C1/C2 Sanitario, A1/A2/C1/C2 GyS, Grupo E y Grupo A4. Se ven contraídos en Grupos y en Redactar.
Canales: todos los grupos tienen canal de Telegram y enlace de invitación. TCAE tiene canal nuevo y Pinche ya tiene su enlace.
Envío: Redactar con adjuntos, historial, WhatsApp semiautomático, y PDF de grupos y de afiliados sin grupo.
Pendientes: recibe lo que llega al bot, con botón "Elegir grupo", chips por grupo y caducidad a 7 días.

Pendiente: las tres tareas de abajo, y después sincronizarAgenda con SIMULACRO=false, el token del bot y el paso 37 (filtros combinados y PDF).

Las tres tareas

1. Interpretación del cartel. El cartel del 09.12.26 debería proponer solo 4 grupos:

Epidemiólogo/a Atención Primaria
Enfermero/a Especialista en Enfermería del Trabajo
Enfermero/a Especialista en Enfermería de Salud Mental
Téc. Salud Sanidad Ambiental

Tu captura propone Enfermero/a y otras dos especialistas equivocadas, lo que sugiere que el código puntúa por palabras sueltas ("Enfermero/a", "Especialista"). Hay dos causas más:

Los nombres que salen en la captura son los antiguos (Especialista Familiar…), así que ese móvil tiene la versión vieja.
Los carteles no escriben igual que los grupos: "Epidemiólogo/a de Atención Primaria" y "Técnico/a de Salud en Sanidad Ambiental".

La regla que te propongo: buscar nombres completos o alias, empezando por el más largo, y borrar del texto lo ya reconocido. Así "Celador/a Conductor/a" gasta esa frase y ya no puede activar "Celador/a". Vale para cualquier categoría futura que contenga a otra. No he visto group_proposer.dart, así que no puedo tocarlo todavía.

2. Abrir la imagen desde Pendientes. Lo más natural es que al tocar el título ("Imagen") se abra a pantalla completa. Para eso necesito ver cómo guarda la imagen cada pendiente y de dónde saca el token del bot, que es el otro fallo abierto.

3. Revisión de botones. Se hace pantalla por pantalla, empezando por functions_page.dart.
## Actualización 11/12/2026
- Grupos y canales cerrados: 106 grupos = 105 categorías del SAS + Veterinario/a, con nombre oficial. Todos tienen telegramChatId e inviteLink (TCAE con canal nuevo; Pinche con enlace generado con Telethon).
- desired_groups.dart pasa a nombres oficiales (antes recreaba 14 grupos con nombres antiguos al cargar el censo). Los 14 antiguos se borran de Firestore con borrar_viejos.py. Comprobar que el total sigue en 106 tras abrir la app en cada dispositivo.
- crear_canales.py: tabla ALIAS vaciada (copia en crear_canales.py.bak). Ya no queda nada por crear.
- Secciones en Grupos y Redactar: A1/A2/C1/C2 Sanitario, A1/A2/C1/C2 GyS, Grupo E y Grupo A4 (Veterinario/a). Contraídas al abrir. Definidas en group_sections.dart.

## Pendiente prioritario (por orden)
1. Interpretación de carteles en Pendientes (group_proposer.dart): ver ideas.md.
2. Abrir la imagen del pendiente al tocarla.
3. Revisar botones y funcionalidades pantalla por pantalla (empezar por functions_page.dart).
Después: sincronizarAgenda con SIMULACRO=false, token del bot, paso 37 (filtros y PDF).

## Actualización 11/12/2026 (tarea 1)
- Hecho: group_proposer.dart reescrito. Solo cuenta el nombre completo del grupo o su sigla (TCAE, TFA, TMFA, TMEI), el más largo primero, quitando del texto lo ya reconocido. Admite variantes de género y palabras de enlace (de, en, del...). Devuelve los grupos en el orden del cartel. Ya no mira centros ni ámbitos.
- Pendiente de comprobar en la app: el cartel del 09.12.26 debe proponer solo 4 grupos. Los móviles con la versión vieja deben actualizarse.
- Siguiente: tarea 2 (abrir la imagen del pendiente al tocarla), después tarea 3.


## Resumen de sesión 11/12/2026 (para retomar en otro perfil)

### Tarea 1 (propuesta de grupos en Pendientes): HECHA, falta probar en la app
- group_proposer.dart reescrito: solo coincide el nombre completo del grupo o su sigla (tabla _aliases: TCAE, TFA, TFAD, TMFA, TMEI), el más largo primero, quitando del texto lo ya reconocido. Admite género (enfermero/a, enfermera) y palabras de enlace (de, en, del, la, y, para). Devuelve los grupos en el orden del cartel. Ya no usa centros ni ámbitos. Pasa flutter analyze.
- pending_page.dart ya tenía _maxProposals = 8, no se tocó.
- Comprobar: cartel del 09.12.26 debe proponer solo 4 grupos (Epidemiólogo/a Atención Primaria, Enfermero/a Especialista en Enfermería del Trabajo, Enfermero/a Especialista en Enfermería de Salud Mental, Téc. Salud Sanidad Ambiental). Los móviles con versión vieja deben actualizarse.
- Pendientes: tarea 2 (abrir la imagen del pendiente al tocarla; necesita ver pending_repository.dart, telegram_inbox.dart, telegram_forwarder.dart, bot_token_store.dart, pubspec.yaml) y tarea 3 (revisar botones, empezando por functions_page.dart). Después: sincronizarAgenda con SIMULACRO=false, token del bot, paso 37.

### Flujo de BAJA en la ficha del censo: EN CURSO
Situación inicial: en la ficha, Estado ACTIVO/BAJA (con motivo y fecha automática). Al guardar con BAJA, el script (quitarBajas_) borraba a la persona de Contactos y de la agenda; en el AGS Sur la fila se quedaba con ESTADO=BAJA. El botón "Eliminar del censo" (borra de censo, contactos y agenda) se mantiene igual.
Datos vistos: ambos censos ya tienen ESTADO, FECHA BAJA y MOTIVO BAJA. AGS Sur: 745 ACTIVO, 2 BAJA (motivo VIRGEN DEL ROCIO), 2 con ESTADO vacío. En el censo general la columna ESTADO está sucia (contiene categorías antiguas): no fiarse de ella.
Decisiones del usuario (tres opciones al pulsar Baja):
1. FIN DE CONTRATO: centro DESEMPLEADOS, vinculación en blanco, sigue activo en AGS Sur y en Contactos (notas vacías); mantiene sus categorías.
2. FUERA DEL AGS (centro opcional): la fila pasa a la pestaña "FUERA DEL AGS" del AGS Sur; en el general se cambia CENTRO TRABAJO al centro indicado o a "FUERA DEL AGS"; en Contactos y agenda sigue con la nota "FUERA DEL AGS: <centro>" o "FUERA DEL AGS". No usar la palabra "traslado" en ningún sitio.
3. DESAFILIADO: la fila pasa a la pestaña "DESAFILIADOS" (en AGS Sur y, por defecto, también en el general); en Contactos y agenda queda la nota "DESAFILIADO".
Las pestañas extra no cuentan en el censo ni en los grupos (la app solo lee la primera).
Hecho en Apps Script (a mano, no por PowerShell): doPost sustituido con la acción nueva "baja" (solo AGS Sur) y archivo nuevo Baja.gs (bajaPersona_, bajaMover_, bajaFilaGeneral_, bajaContactos_, bajaAgenda_, simularBaja). Con SIMULAR = true no escribe nada.
Probado: simulación de FUERA_AGS con una persona de prueba, correcta (AGS Sur, general, Contactos y agenda localizados).
Falta:
- Simular FIN_CONTRATO y DESAFILIADO. Después, hacer copia de los dos censos en Drive y probar en real con una persona de prueba.
- Publicar nueva versión del Apps Script.
- App: añadir bajaPersonaProxy en census_proxy.dart (acción baja con tel, name, tipo, centro), método en el provider (hay que ver census_providers.dart) y, en census_form_page.dart, un cuadro con las tres opciones al elegir BAJA (centro opcional en FUERA DEL AGS), con confirmación y recarga del censo al terminar.
- Decidir: mover a mano las 2 bajas antiguas (VIRGEN DEL ROCIO) a la pestaña FUERA DEL AGS y recuperar sus contactos; revisar las 2 personas con ESTADO vacío; consultar con protección de datos de CSIF si se conserva el teléfono de los desafiliados en la agenda.

## Actualización 11/12/2026 (bajas, desafiliados y pantalla Censo)
- Baja desde la ficha: Estado BAJA + Guardar abre un cuadro con tres opciones. FIN_CONTRATO (centro DESEMPLEADOS, vinculación vacía, sigue activo), FUERA_AGS (fila a la pestaña FUERA DEL AGS del AGS Sur; en el general cambia el centro; en Contactos y agenda queda con la nota "FUERA DEL AGS: centro") y DESAFILIADO (fila a la pestaña DESAFILIADOS en AGS Sur y general; nota DESAFILIADO). Apps Script: Baja.gs, acción baja.
- Alta nueva: también se añade al general (AltaGeneral.gs, interruptor ALTA_GENERAL_SIMULAR). ESTADO queda vacío en el general. Eliminar del censo NO borra del general.
- Recuperar desafiliado: Recuperar.gs (acciones readDesaf y recuperar, interruptor RECUPERAR_SIMULAR). Vuelve siempre al general; al AGS Sur solo si el centro está en las listas del AGS Sur (excluidos DESEMPLEADOS y FUERA DEL AGS). El centro se puede cambiar antes de confirmar. En Contactos y agenda se quita la nota DESAFILIADO: área = vinculación; fuera del área = "FUERA DEL AGS: centro". Si ya existe de nuevo por DNI o teléfono, no recupera.
- App: pantalla Censo con tres botones (AGS Sur, Provincial, Desafiliados) y buscador general (3 letras mínimo, carga al empezar a escribir, resultados agrupados). Desafiliados en solo lectura con ficha y botón Recuperar (census_desaf.dart, census_desaf_page.dart, census_desaf_detail_page.dart, census_hub_page.dart). Buscador compacto y filtros en dos filas.
- Corrección en Baja.gs: en FUERA_AGS se pasa el centro (ctr) a Contactos para no dejar DESEMPLEADOS.
- Pendiente de probar: baja real con persona de prueba, recuperar en simulación y después en real (RECUPERAR_SIMULAR=false, copia de los dos censos y nueva versión del script). Decidir: las 2 bajas antiguas (VIRGEN DEL ROCIO) a la pestaña FUERA DEL AGS; las 2 personas con ESTADO vacío; protección de datos y teléfonos de desafiliados.
- Sigue: tarea 2 (abrir imagen del pendiente), tarea 3 (botones), sincronizarAgenda, token del bot, paso 37.
- Censo: botón 'Eliminar definitivamente' con confirmación en Activos, No activos y Desafiliados; envía eliminarTodo (borra de AGS Sur, General, DESAFILIADOS, contactos y agenda). Estado en ficha: 'Baja del AGS'. Pendiente: Desafiliado debe borrar del General, textos del diálogo de baja, quitar pestañas FUERA DEL AGS y DESAFILIADOS del General.

- Censo: botón 'Eliminar definitivamente' con confirmación en Activos, No activos y Desafiliados; envía eliminarTodo (borra de AGS Sur, General, DESAFILIADOS, contactos y agenda). Estado en ficha: 'Baja del AGS'. Pendiente: Desafiliado debe borrar del General, textos del diálogo de baja, quitar pestañas FUERA DEL AGS y DESAFILIADOS del General.

- Limpieza hecha: eliminadas pestaña FUERA DEL AGS (AGS Sur) y DESAFILIADOS (General). GAEL pasó al General con centro JEREZ. Hay duplicados de MOISES en DESAFILIADOS del AGS Sur (pendiente). Pendiente: moverBajasAntiguas (2 de VIRGEN DEL ROCIO).

- Buscador del censo: ahora busca también por teléfono (matchesQuery en census_search.dart; últimos 9 dígitos, parcial desde 4 dígitos). Textos de ayuda actualizados.

## Actualizacion 13/12/2026
- Fase A (group_proposer.dart reescrito, test\group_proposer_test.dart): hecha, pendiente de visto bueno. proposeGroups solo devuelve grupos si la propuesta es segura. Siguiente: fase B (chips y boton Enviar en Pendientes, OCR tambien para lo que llega por el bot, subir limite de OCR).

## Actualizacion 13/12/2026 (2)
- Sin canal general TODOS: el aviso general (permisos, bolsa, VIH, carrera profesional, csif informa) se propone a todas las categorias con canal, sin repetir canal; traslados/concurso/OPE sin categorias no proponen nada.
- Pendientes: campo sentTo en Firestore, al reintentar solo se envia a los grupos que faltan; los grupos sin canal no cuentan como fallo.
- Historial: con mas de 12 grupos una sola linea (Enviado a X de Y grupos) mas los fallidos.
- Pendiente de decidir: personas cuya categoria no tiene grupo.

## Actualizacion 13/12/2026 (3)
- OCR de Windows 11 integrado (ocr_mlkit.dart, via powershell.exe con script temporal; sin paquetes nuevos). Android sigue con ML Kit; web sin OCR. Nueva funcion readImageBytes en ocr_reader.
- Redactar: al adjuntar JPG/PNG lee el cartel, usa group_proposer y marca grupos solo si la propuesta es segura. Boton Proponer grupos, nota con lo propuesto o lo no reconocido, confirmacion con mas de 12 grupos e historial en una linea.
- Pendiente: usar el OCR tambien en Pendientes para lo que llega por el bot (descargar el archivo y leerlo en Windows), abrir imagen del pendiente, revisar botones.

## Actualizacion 13/12/2026 (resumen de sesion)
- Aviso general sin canal TODOS: va a todas las categorias con canal (sin repetir), con confirmacion ("Aviso general a N canales"), reintento solo de fallidos (campo sentTo en Firestore) e historial en una linea (mas de 12 grupos).
- group_proposer: si el cartel nombra una categoria reconocida, se propone aunque queden palabras sin reconocer (van en la nota "Sin reconocer"). Sin categoria reconocida, queda a mano. Test ajustado.
- OCR: Windows 11 integrado (ocr_mlkit.dart, powershell.exe con script temporal, readImageBytes), Android ML Kit, web sin OCR. lastOcrError para depurar.
- Redactar: lee cada adjunto por separado (nota por cartel), envia junto a la suma de grupos. Boton Proponer grupos, vista previa ampliable, Marcar todos / Quitar todos por seccion. Pendiente quitar la nota de depuracion [Leido: ...].
- Menu: "Funciones" pasa a "Difusion" con 4 botones (Pendientes App, Redactar, Historial, Grupos). Ajustes = engranaje arriba a la derecha (solo Master). Importar contactos quitado del menu (import_page.dart se conserva). Funciones habilitado para csifmoises@gmail.com y csifagsss@gmail.com.
- Pendientes App: add_posters.dart (icono foto con "+": elige JPG/PNG/PDF, OCR del dispositivo, sube al canal almacen, guarda en Firestore solo referencia, file_id y texto leido). Escoba = Limpiar (seleccionar todo, borrar). "Ver lectura" por cartel (tipo, seguro, nota, grupos, texto leido; es diagnostico).
- La Bandeja por carpeta (tray_page, folder_scanner) NO se ha creado: se sustituyo por Pendientes compartido en Firestore.
- Probado en Windows con 4 carteles: lee bien. Pendiente probar APK y web.
- Web: sin OCR, los carteles anadidos desde la web entran sin texto y quedan sin propuesta.
- Pendiente: afinar Urologia y "Administrativo" que se cuela por el texto legal; probar APK; primer envio real solo a un canal de pruebas; quitar diagnosticos; decidir personas cuya categoria no tiene grupo; leer PDF; que la web lea el cartel en el primer dispositivo con OCR; vigilar carpeta en Windows; nivel B (envio automatico solo en lo claro); login csifagsss@gmail.com (comprobar en Firebase Authentication).

## Actualizacion 14/12/2026
- Prueba OCR web (tools\ocr_web_prueba, comparar.ps1): variante elegida para la web = GRIS (12 de 13 carteles igual que Windows; orig falla en 3 porque pierde los titulos en recuadro de color; combo e inv no aportan).
- Cartel 03.12 (Bolsa A1 y A2 sanitarios): en gris se leia "A!" y el proposer proponia solo A2 Sanitario (10 grupos) como seguro. Corregido en group_proposer.dart: alias OCR (a/al/ai + "y A2/C1/C2" = A1) y colectivo con nivel colgando = no seguro. Tests nuevos.
- Orig no se usa en la web: sin el texto rosa caeria en aviso general (106).
- Pendiente: integrar OCR web (gris) en la app, leer PDF, probar APK.
## Actualizacion 14/12/2026
- Prueba OCR web (tools\ocr_web_prueba, comparar.ps1): variante elegida para la web = GRIS (12 de 13 carteles igual que Windows; orig falla en 3 porque pierde los titulos en recuadro de color; inv y combo no aportan).
- Cartel 03.12 (Bolsa A1 y A2 sanitarios): la web leia "A!" y el proposer proponia solo A2 Sanitario (10 grupos) como seguro. Corregido en group_proposer.dart: alias OCR (a/al/ai + "y A2/C1/C2" = A1) y colectivo con nivel colgando = no seguro. Dos tests nuevos, 15 en verde, analyze limpio.
- Orig no se usa en la web: sin el texto rosa caeria en aviso general (106 grupos).
- Pendiente: integrar el OCR web (gris) en la app, leer PDF, probar APK.

## Actualizacion 14/12/2026 (2)
- OCR web integrado: Tesseract.js con lectura en gris. Archivos: web/ocr/ (lib, lang, ocr_web.js), lib/features/inbox/ocr_web.dart, ocr_reader.dart (export condicional js_interop) y script en web/index.html. readImageBytes ya lee en web, asi que Redactar y Pendientes App funcionan igual que en Windows.
- Limite de texto OCR sigue en 1500 caracteres (_maxOcr en add_posters.dart).
- Pendiente: probar en la web publicada (cartel 03.12, Urologia), leer PDF, probar APK.

## Actualizacion 14/12/2026 (2)
- Prueba OCR Android (laboratorio, 11 carteles, variantes orig / gris / gris sin ampliar): ML Kit lee bien los titulos en recuadro con la imagen original. El gris ampliado empeora (ŞIF, activVo, LISTAD0). Decision: Android sigue con orig, sin preprocesar.
- ML Kit lee "/a" como "la" (Tecnicola, Epidemiologola, Enfermerola, Monitorla). group_proposer.dart admite "ola" y "la" en las palabras con barra. Tests nuevos con texto real del movil.
- readImageBytes usa Platform.pathSeparator (antes dejaba archivos sueltos en la cache de Android).
- lib/main_ocr_lab.dart: APK de laboratorio (flutter build apk -t lib/main_ocr_lab.dart). No forma parte de la app.
- Pendiente: token del bot en el APK (se pierde), probar Varios en el APK, leer PDF, integrar OCR web en la app.

15/12: envío automático en código, pendiente de reglas de Firestore. Cola con estados en pending (autoState: programado, enviando, duda, error, cancelado), auto_sender.dart y auto_settings.dart, interruptor en Ajustes (documento settings/app).
Redactar: límite de 50 y arrastrar y soltar con desktop_drop. Con el mensaje vacío envía en automático. Lo dudoso o fallido queda en Pendientes, con nota.
Avisos generales (más de 12 canales): espera configurable (0, 1, 5, 10 o 30 min) con "Cancelar envío". Ritmo de 1,5 s por canal. Funciona con la app abierta y se retoma al reabrir.
Aviso: las reglas de firestore.rules del proyecto no coinciden con lo que hace la app (pending sin update). No desplegar sin comparar con las de la consola.
15/12: decidido que el envío automático en el APK en segundo plano se haga con servicio en primer plano (flutter_foreground_task), sin coste. Solo activo mientras haya envíos programados o en curso. Pendiente: volcado de la configuración de Android, bloque y prueba en el móvil, con la batería en "Sin restricciones".
## Actualizacion 15/12/2026 (columna Servicio en PDF)
- Todos los listados PDF llevan ahora la columna Servicio: census_pdf.dart (Censo, entre Centro y Estado) y groups_pdf.dart (PDF de Grupos y de Sin grupo, tras Centro). Pendiente de probar en Windows.
## Actualizacion 15/12/2026 (nombres cortos en el lector)
- group_proposer.dart: tabla _extra con nombres cortos para ~60 grupos (copia en .bak3), variantes automaticas (FEA sin "FEA"; Tecnico/a Especialista X como "Tecnico/a X" y "Tecnico/a Superior X") y funcion _phrasesFor. Test nuevo test\group_aliases_test.dart. Pendiente: probar con JPG reales; despues leer PDF (pdfrx + OCR). Sigue pendiente subir _maxOcr (1500).

## Actualizacion 16/12/2026 (Administrativo y texto legal)
- group_proposer.dart (_prep): se borra "caracter/naturaleza/indole + administrativo/a" antes de reconocer categorias, para que "con caracter administrativo" no active Administrativo/a. Test nuevo: test\group_admin_test.dart (24 tests en verde, analyze limpio). Copia en group_proposer.dart.bak4.
- Pendiente de probar con un cartel real (campo Leido de "Ver lectura").
- Aparcado: selector de Pendientes por secciones (A1, A2...), el bloque no se llegó a aplicar. Sin compilar todavía.
## Actualizacion 16/12/2026 (traslados, fase 1)
- Censo AGS Sur: icono sincronizar (arriba a la derecha) abre traslados_page.dart. Adjunta Excel de traslados (varios), cruza por nombre parecido y 4 digitos centrales del DNI con AGS Sur y Provincial y muestra informe por casos. Solo simulacion, no escribe. Archivos: traslados_matcher.dart, traslados_destinos.dart, traslados_page.dart, test\traslados_matcher_test.dart.
- Pendiente: validar informe con el Excel real, completar codigos AGS Sur, fase 2 (aplicar via Apps Script con simulacion y copia; necesita Scripts.txt).
- Traslados: quitado el bloque DIAGNOSTICO y el aviso de afiliados sin DNI de traslados_page.dart (copia .bak2).
4## Actualización 16/12/2026 (traslados)
- traslados_matcher.dart: dniWindow admite documentos enmascarados ***3336** (posición 3) y ****9533* (posición 4, pasaportes y similares). El índice busca en ambas posiciones. trasladosSkipped cuenta las filas que no se pueden leer y traslados_page.dart lo muestra como "Sin leer". analyze y test en verde. Sin compilación completa todavía.
- Pendiente: probar la pantalla con un listado real de traslados y revisar los resultados (Coinciden, Sin leer, ambiguos) antes de aplicar ningún cambio al censo.
## Actualización 17/12/2026 (traslados)
- Censo: botón pequeño "Sincronizar" en la cabecera (menú con Traslados; OPEs, Acoplamientos y Otros movimientos desactivados por ahora).
- Traslados (traslados_page.dart, traslados_matcher.dart): admite varios .xlsx a la vez, busca la cabecera en las primeras 5 filas, quita personas repetidas entre hojas, documentos enmascarados ***3336** y ****9533*, y muestra "Sin leer". Grupos contraídos. Diagnóstico provisional: DNI cruzable por censo y lista "DNI coincide pero el nombre no" (quitar al terminar). Lista "Vinculación a cambiar a FIJO" (solo simulación).
- Probado con Grupo E, C1 y C2 GyS, A2 GyS y A1 GyS: 1.401 filas, 0 sin leer, 46 coincidencias. AGS Sur: 653 de 751 con DNI cruzable.
- Destinos: AGS Sur = 8218 (DISPOSITIVO DE APOYO SEVILLA SUR) y 8925 (H. VALME). Resto de 8xxx = Provincial. Resto = otras provincias. traslados_destinos.dart tiene la tabla código → nombre de censo de los hospitales de Andalucía y trasladosHospitales para desplegables.
- Ficha: en el Provincial, el desplegable de centro incluye esos hospitales; en AGS Sur, "Fuera del AGS" tiene desplegable de hospitales (se puede escribir otro).
- Pendiente: Apps Script con acción de traslados (SIMULAR = true, copia de seguridad), aplicar con resumen de cifras, decidir qué pasa con Provincial → otra provincia, quitar el acceso antiguo a Traslados en census_page.dart (línea 98), completar DNI de las 98 personas del AGS Sur sin DNI cruzable, revisar los 103 "DNI coincide pero el nombre no".
## Actualización 17/12/2026 (censo, sincronizar)
- Hecho: selector "Centro en AGS Sur" en el alta desde el Provincial (todos los centros del censo AGS Sur más las listas guardadas, sin DESEMPLEADOS, JUBILADOS ni FUERA DEL AGS). Quitado el botón antiguo "Sincronizar traslados" dentro del censo AGS Sur.
- Siguiente: opción "Censo" la primera del menú Sincronizar. Carpeta de Drive del censo: 1lxtzOJfqr45C61c80AcwObdlnvEpyrQG. Carpeta de traslados: 1o01z0o_w0VloyVJipeoM6dkk1wo5d88r. Acepta Excel y Google Sheets (el Sheet se exporta a .xlsx).
- Reglas: casar por DNI y teléfono; altas y bajas reflejadas; centro del AGS Sur va al AGS Sur y el resto al Provincial; resumen antes de aplicar.
- Archivo de muestra: Censo_Provincial_17_12_2026.xlsx, hoja "sanidad a 9-12-2026", 6.301 filas, columnas NOMBRE COMPLETO, DNI, CATEGORÍA CENTRO TRABAJO, CENTRO TRABAJO, E-MAIL, EMPRESA, GRUPO SECTOR, PUESTO CENTRO TRABAJO, SUBGRUPO SECTOR, TELÉFONO 1.
- Pendiente de decidir: criterio AGS Sur (centro o EMPRESA = AREA SUR), qué es una baja del Provincial, permiso de Drive para listar carpetas (ahora el login solo tiene Sheets).
## Actualización 17/12/2026 (reglas de Sincronizar > Censo, cerradas)
- Archivo: Excel o Google Sheets de la carpeta de Drive 1lxtzOJfqr45C61c80AcwObdlnvEpyrQG. Casar por DNI y, si no, por teléfono con nombre casi idéntico; si hay duda, a revisión.
- Existentes: no se edita nada. Excepciones: DNI vacío se rellena (si difiere, se pone el del archivo), teléfono vacío se rellena, centro vacío se rellena con el del archivo. Nunca se tocan categoría, servicio, vinculación ni centro con valor.
- Altas nuevas: si el centro del archivo es del AGS Sur (normalizando variantes), al AGS Sur; si no, al Provincial. Empresa AREA SUR sin centro reconocido: a revisión.
- Los que ya están en el Provincial se quedan en el Provincial, aunque el archivo los ponga en el AGS Sur.
- Bajas: quien no aparece en el archivo (AGS Sur y Provincial) pasa a Desafiliados. En Contactos, si existe se pone la nota DESAFILIADO; si no existe, no se crea.
- Todo con simulación y resumen de cifras antes de escribir, y copia de seguridad.
- Prueba con el archivo del 17/12: 6.301 personas; 19 del AGS Sur y 105 del Provincial no aparecen; 363 altas nuevas (32 al AGS Sur, 1 a revisión, 330 al Provincial).
## Actualización 17/12/2026 (Sincronizar > Censo, fase 1: simulación)
- Nuevos: censo_sync.dart (lectura del xlsx y comparación), censo_sync_page.dart (pantalla) y test\censo_sync_test.dart. Menú Sincronizar: "Censo" primera opción.
- Archivo elegido desde el equipo (de momento). Casa por DNI y, si no, por teléfono con nombre igual; nombre parecido = revisión. Solo simulación, no escribe.
- Resumen: no están en el archivo (AGS Sur y Provincial → Desafiliados), altas (AGS Sur / Provincial / revisar), DNI, teléfono y centro vacíos a rellenar, nombres dudosos, ya en Provincial con centro AGS Sur (no se mueven).
- Pendiente: leer la carpeta de Drive vía Apps Script (necesita Scripts.txt y las carpetas compartidas con csifagsss@gmail.com), fase de escritura (altas, rellenos, desafiliados con nota en Contactos), normalizar el centro al rellenar en AGS Sur (ahora solo rellena si coincide con un centro ya existente).
## Actualización 17/12/2026 (validez del DNI)
- Columna nueva VALIDEZ DNI al final de AGS Sur (O) y Provincial (N), formato Texto sin formato. La ficha muestra "Validez del DNI" bajo el DNI si la hoja tiene la columna.
- census_date_input.dart: DateSlashFormatter (10122026 -> 10/12/2026) y isValidEsDate. Validación al guardar. Ficha de desafiliados la muestra en solo lectura. Test: test\census_date_input_test.dart.
- Pendiente de comprobar: que el Apps Script lea y escriba la columna nueva (rango y formato), que baja/recuperar la copien, y añadirla al formulario de alta nueva.