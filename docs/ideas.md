<!-- docs/ideas.md -->
# Ideas (no implementar hasta que se pidan)

## Difusión
- Bot de Telegram creado. Chat ID de pruebas: 9268684557 (usuario Moises_Csif). El token NO se guarda aquí ni en Git.
- Recibir JPG/PDF desde WhatsApp: vía Compartir de Android y, opcional, biblioteca local de archivos. Sin librerías no oficiales.
- Bandeja de cartelería: compartir desde WhatsApp al bot, Pendientes, hashtags por grupo y selecciones guardadas, confirmación antes de enviar. OCR al final.
- Etiquetas de envío (un hashtag -> varios grupos). Confirmación por botones del bot desde el móvil (fase 2, Cloud Functions).
- Lectura automática de carteles (recuadro de categoría + título). Ejemplo: Concurso de traslados, Técnico/a en Salud Sanidad Ambiental. Sinónimos por grupo; sin coincidencia = Pendientes manual. IA solo si el cartel no lleva datos personales.
- Programar envíos (fase 2, Cloud Functions con plan Blaze y tope de gasto), plantillas.
- Botón "He olvidado mi contraseña" en el login.
- Web: guardar el token del bot cifrado en Firestore (ahora se guarda por navegador).

## Censo y contactos
- Fuente maestra: censo pequeño (AGS Sur). Datos personales solo en Google Sheets y agenda, nunca en Firebase. Aviso RGPD pendiente del visto bueno de protección de datos de CSIF.
- Altas y bajas: rellenar ESTADO, FECHA ALTA/BAJA, MOTIVO BAJA y ULTIMA MODIFICACION.
- Alta automática general -> pequeño: solo si coinciden centro Y categoría; si no, a lista de revisión.
- Sync censo ↔ Google Contactos: clave teléfono normalizado, gana la última modificación campo a campo, bajas y borrados nunca automáticos, registro de cambios, modo simulación, pestaña "Pendientes de revisar".
- Pantalla Contactos: buscador/ficha, "Sincronizar ahora" (Master), estado de la última sync, pendientes, simulación.
- Listas de personas (Contactos y censos): botones directos de Llamar, WhatsApp Business y Telegram junto a cada persona, sin abrir la ficha.
- Listados PDF: añadir logo y colores CSIF; filtros por centro/categoría/vinculación ya funcionan.
- Seguridad: Apps Script admite solo el email de la cuenta conjunta (ALLOWED_EMAILS); si cada delegado usa email propio, ampliar la lista.
- Listas cerradas ya aplicadas en el pequeño:
  - VINCULACION (10): FIJO, INTERINO, INTERINO VACANTE, INTERINO VACANTE PI, INTERINO SUSTITUTO, INTERINO SUSTITUTO PI, EVENTUAL, EVENTUAL IT, DESEMPLEADO, COMISION DE SERVICIOS. PI = promoción interna. EVENTUAL IT = sustituto por incapacidad temporal.
  - CATEGORIA: 76 valores (TCAE, CELADOR CONDUCTOR, ENFERMERO/A...). DESCONOCIDO para CELADOR-PINCHE y TECNICO.
  - CENTRO TRABAJO: formato "C.S. NOMBRE (MUNICIPIO)" para Dos Hermanas y Los Palacios. C.E. MORON = C.P.E. MORON. Dos Hermanas sin concretar = DESCONOCIDO.
  - Los valores nuevos se guardan en la pestaña LISTAS.
  - Pendientes: hasta 50, caducan a los 7 días (borrado sin aviso), se borran al enviarse; entrada por Compartir a la app en Android; solo file_id en Firestore.
  Para anotar en docs/ideas.md:
- Auto-envío: aviso general = 1 solo canal (TODOS o ACTIVOS), sin repetir en canales de categoría. Con categorías = canales nombrados, sin repetir destino. Colectivos A1/A2/C1/C2/Gestión y Servicios = tabla de categorías (propuesta pendiente de corregir).
## Reglas de interpretación de carteles (11/12/2026)
- Coincidir por nombre completo o alias, probando primero el más largo, y quitar del texto lo ya reconocido. Así "Celador/a Conductor/a" no activa también "Celador/a". Regla general para cualquier categoría contenida en otra.
- Tabla de alias para las variantes del texto: "Epidemiólogo/a de Atención Primaria" = Epidemiólogo/a Atención Primaria; "Técnico/a de Salud en Sanidad Ambiental" = Téc. Salud Sanidad Ambiental; "de" y "en" opcionales.
- No puntuar por palabras sueltas ("Enfermero/a", "Especialista").
- Caso de prueba (cartel 09.12.26, concurso de traslados): debe proponer solo Epidemiólogo/a Atención Primaria, Enfermero/a Especialista en Enfermería del Trabajo, Enfermero/a Especialista en Enfermería de Salud Mental y Téc. Salud Sanidad Ambiental.
- Pendientes: poder abrir la imagen del pendiente al tocarla.
- Siglas del proposer: tabla _aliases en group_proposer.dart (TCAE, TFA, TFAD, TMFA, TMEI). Para añadir otra, se escribe la clave con el nombre del grupo sin tildes y en minúsculas.

## Reglas y decisiones (13/12/2026)
- Aviso general = todas las categorias con canal, sin canal general TODOS, sin repetir canal, siempre con confirmacion. Cartel con categorias = solo esos canales. Cartel sin categoria reconocida: nada se marca, queda a mano.
- Automatizacion de carteles de WhatsApp: sincronizar la carpeta de imagenes del movil al PC (FolderSync o Syncthing) y anadir con "Anadir carteles". WhatsApp no ofrece via oficial para leer chats. Nivel A = revisar y pulsar Enviar (actual). Nivel B = enviar solo lo claro (pendiente). No se recomienda envio totalmente automatico.
- PDF: leer texto directo o rasterizar con printing y pasar por OCR (pendiente).
- Web con OCR: descargar el cartel por file_id y leerlo en el primer dispositivo con OCR (pendiente).
- Boton "He olvidado mi contrasena" en el login sigue pendiente.
## Sincronizar traslados (16/12/2026, en diseño)
- Botón "+" arriba a la derecha en Censo AGS Sur. Se adjunta un Excel de traslados por grupo profesional (una pestaña por categoría; columnas DNI parcial ***1234**, APELLIDOS, NOMBRE y DESTINO ADJUDICADO con código de 4 cifras).
- Coincidencia: nombre normalizado parecido Y 4 dígitos centrales iguales; si falla uno, no cuenta. Se aplica todo, sin atender denegadas ni condicionadas.
- AGS Sur a otro centro de Sevilla: sale del AGS Sur y cambia el centro en el provincial. Provincial a AGS Sur: alta. Provincial a otra provincia: desaparece del provincial. Mismo centro: se ignora.
- Hace falta tabla código de destino a centro de nuestro censo (8925 = H. VALME, 8218 = Dispositivo Apoyo Sevilla Sur; los de Sevilla empiezan por 8).
- Siempre simulación, copia previa y confirmación antes de aplicar.
- Aparcado: personas que no están en ningún censo y vienen a Valme (sin certeza, no se guardan datos).