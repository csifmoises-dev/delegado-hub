- Paso A: listados PDF desde el censo (filtros + descarga/compartir).
- Paso B: sincronización censo → Google Contactos (People API, OAuth con csifagsss@gmail.com).

# ESTADO ACTUAL
Ver docs/estado.md. PC Windows con VS Code; la app corre en Windows, Android (APK) y web (https://delegado-hub-csif.web.app). El censo vive en Google Sheets (Apps Script "censo API") y se refleja en la hoja CONTACTOS y en la agenda de csifagsss@gmail.com; nada de eso en Firebase. Fase actual: Funciones (difusión). El botón Funciones solo está activo con flutter run. Datos de prueba mientras CSIF no apruebe los reales.

- Censo: Google Sheets como fuente (pequeño = AGS Sur es el maestro; general = provincia). En web se accede por Apps Script con login Firebase. Nunca datos personales del censo en Firebase. Al pegar código en el chat, quitar siempre la API_KEY.