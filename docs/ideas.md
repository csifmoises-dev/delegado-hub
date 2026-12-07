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