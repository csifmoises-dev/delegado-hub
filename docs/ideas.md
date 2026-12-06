<!-- docs/ideas.md -->
# Ideas (no implementar hasta que se pidan)

- Bot de Telegram creado. Chat ID de pruebas: 9268684557 (usuario Moises_Csif). El token NO se guarda aquí ni en Git.
Recibir JPG/PDF desde WhatsApp: vía Compartir de Android (paso Android) y, opcional, biblioteca local de archivos. Sin librerías no oficiales.
Bandeja de cartelería: compartir desde WhatsApp al bot, Pendientes, hashtags por grupo y selecciones guardadas, confirmación antes de enviar. OCR al final.
Etiquetas de envío (un hashtag -> varios grupos). Reenvío con copyMessage sin descargar archivos. Confirmación por botones del bot desde el móvil (fase 2, Cloud Functions). Detectar grupo por palabras del pie/nombre de archivo (opcional).
Lectura automática de carteles (recuadro de categoría + título). Ejemplo: Concurso de traslados, Técnico/a en Salud Sanidad Ambiental. Sinónimos por grupo; sin coincidencia = Pendientes manual. IA solo si el cartel no lleva datos personales.
CENSO: cargar Excel (nombre, teléfono, puesto, hospital...), actualizable. Solo en local, nunca en Firebase. Requiere visto bueno de protección de datos de CSIF.
"Censo = Google Sheets vivo (OAuth), altas/ediciones/bajas con motivo y fecha, nada en Firebase."
"Censo: hoja Google Censo_PRUEBA con columnas DNI, NOMBRE COMPLETO, CATEGORÍA, VINCULACION, CENTRO TRABAJO, SERVICIO, TELEFONO, EMAIL, ESTADO, FECHA BAJA, MOTIVO BAJA."
- Censo vivo: unificar censo (Google Sheets, con DNI/teléfono/email), Contactos CSV y el otro censo en una sola fuente; altas/bajas con fecha y motivo. Pendiente de decidir dónde viven los datos personales (aviso RGPD) y cuál es la fuente maestra.puedes compilar una app para pasar al movil

- Web: el censo de Google Drive no funciona en navegador (auth_io + client secret). Rehacer el acceso a Google para web, o dejarlo solo en Windows/Android.
- Sincronización: que un cambio en el censo se refleje en el CSV de contactos y en la agenda (Google Contacts/Calendar). El censo pequeño es la fuente maestra.
- Altas y bajas: al añadir o dar de baja a alguien, rellenar ESTADO, FECHA ALTA/BAJA, MOTIVO BAJA y ULTIMA MODIFICACION.
- Detectar duplicados y personas que faltan comparando el censo pequeño con el general y con el CSV (por DNI y teléfono).
- Web: la sesión de Firebase y el token del bot se guardan por navegador; valorar guardar el token cifrado en Firestore.
- Seguridad: en Apps Script el censo solo admite el email de la cuenta conjunta; si cada delegado tiene email propio, ampliar la lista ALLOWED_EMAILS.
- Enlace de 3 fuentes: pequeño (maestro) <-> general, datos, altas y bajas recíprocos, gana el pequeño; CSV de contactos enlazado por teléfono y luego Google Contacts (People API). Nada de esto en Firebase.
- Alta automática general -> pequeño: solo si coinciden centro Y categoría con los del pequeño; si no, a lista de revisión. Requiere normalizar antes.
- VINCULACION: lista cerrada de 10 opciones: FIJO, INTERINO, INTERINO VACANTE, INTERINO VACANTE PI, INTERINO SUSTITUTO, INTERINO SUSTITUTO PI, EVENTUAL, EVENTUAL IT, DESEMPLEADO, COMISION DE SERVICIOS. PI = promoción interna. EVENTUAL IT = sustituto por incapacidad temporal. EVENTUAL = corta duración, a mano. Pendiente: distinguir corta/larga duración.
- CATEGORIA: lista cerrada a partir de los 76 valores del pequeño (TCAE, CELADOR CONDUCTOR, ENFERMERO/A, TEC. LABORATORIO, TECNICO MEDIO EN FUNCION ADMINISTRATIVA, TEC. MANTENIMIENTO...). DESCONOCIDO para CELADOR-PINCHE y TECNICO. MIR con especialidad.
- CENTRO TRABAJO: formato "C.S. NOMBRE (MUNICIPIO)" para centros de salud de Dos Hermanas y Los Palacios. C.E. MORON = C.P.E. MORON. Dos Hermanas sin concretar = DESCONOCIDO.
- Desplegables de la ficha de la app: usar las listas cerradas de VINCULACION, CATEGORIA y CENTRO TRABAJO.
- Listados PDF del censo (filtrados por centro/categoría/vinculación), con logo y colores CSIF.
- Sincronizar censo ↔ Google Contactos (csifagsss@gmail.com) con People API: altas/bajas del censo se reflejan en la agenda.
- Listados PDF del censo (filtrados por centro/categoría), con logo y colores CSIF.
- Sync censo pequeño ↔ Google Contactos (csifagsss@gmail.com): clave teléfono normalizado, gana la última modificación campo a campo, bajas y borrados nunca automáticos, registro de cambios, modo simulación, pestaña "Pendientes de revisar".
- Pantalla Contactos: buscador/ficha, "Sincronizar ahora" (Master), estado de última sync, pendientes, simulación.
- Listas de personas (Contactos y censos): botones directos de Llamar, WhatsApp Business y Telegram junto a cada persona, sin abrir la ficha.