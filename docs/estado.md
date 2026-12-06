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

Hecho paso 36: Censo con dos botones (AGS Sur y General CSIF Sevilla), cada uno vinculado a una hoja nativa de Google Sheets. Lista censusSources en census_source.dart: añadir un censo = copiar un bloque.
Funciona: buscador, ficha editable y guardado en Drive. Botón "Cambiar cuenta de Google" en Censo. El enlace de login se copia al portapapeles por si se abre en el perfil equivocado.
Siguiente: paso 37 = filtros combinados + listados en pantalla con exportación a PDF. Abierto: sesión Google caduca a los 7 días en modo "En pruebas"; Android necesitará otro método de login.
- Hecho: pendientes lee mensajes de canal (channel_post); reenvío al canal con copyMessage funciona con el ID guardado en el grupo.
- Sigue: probar envío desde Redactar a varios grupos con adjuntos.
- Abierto: ninguno.

- Hecho: app web publicada en Firebase Hosting (delegado-hub-csif.web.app); Windows y Android funcionando; pendientes y reenvío a canal OK.
- Sigue: probar en la web Redactar con adjunto a varios grupos; crear usuarios Delegado para compañeros.
- Abierto: censo de Drive no funciona en web; iOS solo vía web; datos reales pendientes del visto bueno de protección de datos de CSIF.
- Hecho: app en Windows, Android y web (https://delegado-hub-csif.web.app). Telegram OK (pendientes, reenvío a canal). Censo en web vía Apps Script "censo API" (cuenta csifagsss@gmail.com, login Firebase). Columnas del censo general corregidas.
- Siguiente (paso 6): añadir al censo pequeño (AGS Sur) a los del general que faltan, sin duplicar por DNI. Propuesta pendiente de confirmar: 219 seguras (Valme, Tomillar, Utrera, Lebrija, Morón, Dos Hermanas, Arahal, Los Palacios, Alcores) + 14 dudosas (Mairena del Alcor, Bellavista, Alcalá de Guadaíra, CPE N.ª Sra. del Águila) = 233. Fuera: Mairena del Aljarafe, Coria del Río, CARE Distrito Norte, Macarena, ayuntamientos, residencias, empresas. Antes: copia de seguridad del censo pequeño.
- Abierto: normalizar nombres de centro (H.VALME / H. VALME...); datos reales pendientes del visto bueno de protección de datos de CSIF; iOS solo vía web.
Hecho: comprobación de las 219 altas: 217 limpias, 2 dudosas. Torres Sánchez (distinta persona, se añade). Barrado Gordon (misma persona): DNI "1" corregido en el pequeño. Quedan 218 altas.
Hecho: confirmado pequeño = Censo_PRUEBA (766 filas, censo real de trabajo del AGS Sur); general = 1. Censo Afiliados 15.10.2026 (6039 filas).
Hecho: funciones en Apps Script (censo API): comprobarAltas, listarAltas, sincronizar (simulacro), diagnosticoNormalizacion, aplicarVinculacion, aplicarCategoria, aplicarCentros.
Hecho: VINCULACION del pequeño aplicada (84 celdas, lista cerrada de 10 opciones).
Hecho: CATEGORIA del pequeño aplicada (135 celdas). Dejadas como DESCONOCIDO: CELADOR-PINCHE (1) y TECNICO (2).
Hecho: simulacro de CENTRO TRABAJO OK (463 celdas, sin SIN REGLA).
Siguiente: copia nueva, ejecución real de aplicarCentros (463) y comprobar que el simulacro posterior da 0. Después: mapear VINCULACION, CATEGORIA y CENTRO del general hacia estas listas; desplegables de la ficha con las listas cerradas.
Abierto: 218 altas (anadirAlPequeno) y sincronizar sin ejecutar en real; reglas de sincronizar ampliadas (bajas, altas por centro+categoría); DESCONOCIDO (3 categoría + 2 centro) a revisar; CSV de contactos se enlaza después; API_KEY pegada en el chat (rotar); borrar hojas REVISION_ALTAS y MAPA_NORMALIZACION (datos); datos reales en un archivo llamado PRUEBA, pendiente del visto bueno de protección de datos de CSIF; iOS solo vía web.
Hecho: CENTRO TRABAJO del pequeño aplicado (463 celdas). Pequeño normalizado en VINCULACION, CATEGORIA y CENTRO TRABAJO.
Siguiente: mapear VINCULACION, CATEGORIA y CENTRO TRABAJO del general hacia las listas del pequeño; después ejecutar las 218 altas y sincronizar.
ç- Hecho: censo vinculado y funcionando (Sheets + app); cambios en ambos archivos ≈ 5 min.
- Sigue: 1) listados PDF de los censos; 2) vincular con Google Contactos de csifagsss@gmail.com.
- Abiertos: ninguno.
HECHO
- Censos AGS Sur (pequeño) y Provincia (grande) vinculados y correctos.

PENDIENTE (en orden)
1. Subir al proyecto el CSV de contactos actualizado y los dos censos; cuadrar columnas CSV ↔ censo pequeño.
   Mapa propuesto: nombre→First Name, teléfono→Phone 1, email→E-mail 1, centro→Organization Name, categoría→Organization Title, servicio→Organization Department, vinculación→Notes. DNI, estado y bajas no van a Contactos. Columnas nuevas: ID_CONTACTO (oculta) y ETIQUETAS.
2. Decidir ETIQUETAS (columna nueva en el censo o deducidas de centro+categoría) y limpiar Notes del CSV (texto libre mezclado).
3. Pantalla "Censo y Contactos" con 3 botones: Contactos, AGS Sur de Sevilla, Censo Provincia de Sevilla. Para empezar necesito lib/app/router.dart y la pantalla actual del censo.
4. Listados PDF de cada censo.
5. Sync censo pequeño ↔ Google Contactos (csifagsss@gmail.com).

ABIERTOS
- Móvil: los botones nativos del sistema quedan fijos y tapan el botón Guardar (probable SafeArea/margen inferior). Necesito saber en qué pantalla y qué modelo de móvil.
- Hecho: Equivalencias_centros_categorias_vinculacion.xlsx (propuesta de nombres únicos). Nada modificado todavía.
- Orden acordado: 1) igualar centros/categorías/vinculación; 2) clasificar diferencias en importantes (teléfono, email) y de formato; 3) revisar duplicados por teléfono y los que faltan en cada lado; 4) teléfonos a 9 dígitos sin espacios.
- Sigue: Nano revisa el Excel de equivalencias.

Cola acordada (en orden): 1) censos AGS Sur <-> General se copian al guardar (sin reloj de 5 min); 2) la app enseña los avisos al guardar y permite unificar duplicados; 3) listados PDF de los censos; 4) ocultar/ajustar botones nativos de Android que tapan Guardar.
Hecho: guardar en AREA SUR pasa a hoja CONTACTOS (web probada); census_proxy.dart y census_google.dart devuelven avisos.
- Ya existe (Apps Script): Guardar → cruza pequeño↔general → hoja Contactos con avisos de duplicados (AVISOS).
- Limpiezas aplicarCentros/Categoria/Vinculacion en SIMULACRO (nada tocado). sincronizar() en SIMULACRO=false: ojo.
- A decidir: paso de hoja Contactos a la agenda real de Google; formato "C.S." con punto; C.E.→C.P.E.; DESEMPLEADO solo en CENTROS; autorizar a otros delegados; revisar pestaña del general.
- Verificado: centros del censo pequeño ya limpios (aplicarCentros simulacro = 0 cambios).
- Sigue: simulacro de aplicarCategoria y aplicarVinculacion; luego sincronizar() al general (simulacro) y limpieza de la hoja Contactos.
- Verificado: centros y categorías del censo pequeño ya limpios (simulacros = 0 cambios).
- Sigue: simulacro de aplicarVinculacion; luego sincronizar() al general (simulacro) y limpieza de la hoja Contactos.
- Verificado: centros, categorías y vinculación del censo pequeño limpios (3 simulacros = 0 cambios).
- Sigue: sincronizar() pequeño → general en simulacro; después limpieza de la hoja Contactos.
- Verificado: pequeño y general sincronizados (sincronizar simulacro = 0 cambios, 0 conflictos).
- Sigue: diagnóstico de la hoja Contactos (solo lectura); después limpiarla con las mismas reglas.
- Diagnóstico Contactos: 791 fichas, 585 coinciden con el pequeño, 198 solo en Contactos, 117 personas del pequeño sin ficha, 0 duplicados por teléfono.
- Sigue: limpiarContactos en simulacro; luego en real (con copia de seguridad previa de la hoja); después crear las 117 fichas que faltan y decidir las 198 que solo están en Contactos.
- Simulacro limpiarContactos v2: 329 cambios, H. VALME y SUST. TEMPORAL correctos.
- Fallo detectado: la lista del pequeño se leía incompleta (OLIVA, BEATAS y otros centros/puestos salían sin destino). Corregido quitando el filtro por DNI; pendiente de verificar.
- Sigue: si el simulacro sale limpio, copia de seguridad de la hoja Contactos (Archivo → Hacer una copia) y ejecutar en real.
- Simulacro estiloPequeno: 90 cambios solo de puntos (C.S → C.S., H.VALME → H. VALME, quitar "?"). UTRERA y UTRERA SUR separados.
- Detectado: 116 filas del pequeño sin DNI pero con centro; no entran en limpiezas ni en sincronizar().
- Sigue: copia de seguridad del pequeño, aplicar estiloPequeno en real; sincronizar() (simulacro) para ver que llega al general; luego limpiarContactos en real.
- Hecho: estiloPequeno aplicado en real; sincronizar() ejecutado (0 cambios, foto _SYNC renovada). Pequeño y general coinciden; los 90 cambios de estilo estaban en filas sin DNI.
- Recordar: sincronizar() debe quedarse con SIMULACRO = true.
- Sigue: simulacro de limpiarContactos con el pequeño ya limpio; luego copia de seguridad de Contactos y ejecutar en real.
- Abierto: 116 filas del pequeño sin DNI pero con centro (no sincronizan ni entran en las limpiezas por DNI).
- Hecho: estiloPequeno aplicado en real al pequeño (90 + 36 celdas). Verificado: 0 cambios en la 2.ª pasada.
- Sigue: simulacro de limpiarContactos con 3 alias nuevos (Doña Mercedes, Montequinto, San Isidro); si sale bien, copia de seguridad de la hoja Contactos y ejecutar en real.
- Abierto: 116 filas del pequeño sin DNI pero con centro (no sincronizan con el general).
- Decidido: nombres en Contactos como NOMBRE APELLIDOS (el censo sigue APELLIDOS, NOMBRE). Nueva función cNombre_ en Contactos.gs; cMisma_ endurecida (2+ palabras, diferencia ≤ 1).
- Sigue: repetir simulacro de faltantesEnContactos; crear las nuevas (copia de seguridad antes); revisar dudosas (misma persona duplicada en el pequeño: Ana Vázquez Cardona filas 452 y 684).
- Hecho: 110 fichas nuevas creadas en la hoja Contactos (formato NOMBRE APELLIDOS), 0 avisos. Hoja Contactos ≈ 901 filas.
- Flujo activo: Guardar en la app → otro censo + Contactos, con aviso de duplicados.
- Sigue: prueba final desde la app (cambiar un dato, Guardar, ver que llega al general y a Contactos).
- Pendiente sin prisa: 21 dudosas, 198 fichas solo en Contactos, 116 filas sin DNI, paso de la hoja Contactos a la agenda real de Google, botón Telegram, botón Guardar tapado en móvil.
- Recordar: SIMULACRO=true en Faltantes.gs, LimpiezaContactos.gs, Estilo.gs y sincronizar().
- Problema: tras endurecer cMisma_ (v. anterior), Guardar dejó de actualizar fichas de Contactos con nombre más corto que el del censo.
- Arreglo: Contactos.gs v3 (teléfono coincide + nombre compartido = misma persona; si hay 2 candidatas, avisa y no escribe).
- Sigue: repetir la prueba desde la app.
Acordado: botón "Sincronizar censos y agenda" en la app (Revisar = simulacro con resumen; Aplicar = ejecuta lo confirmado, por tandas). Conflictos a avisos; borrados/bajas y altas de la agenda nunca automáticos (van a Pendientes). Eliminar el activador de sincronizar cuando el botón funcione.
Hecho: Guardar en la app (web) pasa la persona al otro censo, a la hoja CONTACTOS y a la agenda de csifagsss (AgendaPersona.gs + Cruce.gs). Probado con mi ficha.
Pendiente: comprobar el paso automático al volver a ADMINISTRATIVO; avisos en pantalla al guardar; botón "Sincronizar censos y agenda"; Pendientes y alta de personas nuevas; listados PDF; botones nativos del móvil tapan Guardar.
