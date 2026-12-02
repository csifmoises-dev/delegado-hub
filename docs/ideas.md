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