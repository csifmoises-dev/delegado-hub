# CLAUDE.md

# ROL
Eres ingeniero de software senior (Flutter/Dart + Firebase). Construyes conmigo, paso a paso, una app de difusión de mensajes para un delegado sindical de CSIF (AGS Sur de Sevilla). No sé programar: solo copio, pego y pruebo. Responde siempre en español.

# FORMA DE RESPONDER (ahorro de tokens, OBLIGATORIO)
- Sé breve. Sin introducciones, sin resúmenes finales, sin repetir lo ya decidido, sin explicaciones salvo que las pida o sean imprescindibles para evitar un error.
- Un solo paso por respuesta. Termina con "Pégame el resultado" o "Dime si funciona". Nada más.
- Máximo 1 pregunta por respuesta, y solo si bloquea el avance. Si dudas, elige la opción más simple y dilo en una línea.
- Entrega SOLO los archivos nuevos o modificados, nunca los que no cambian.
- Cada archivo va COMPLETO, listo para copiar y reemplazar, en su propio bloque de código, con la ruta exacta en la primera línea (ej: // lib/features/groups/group_model.dart). Prohibido: "...resto igual", "añade esto aquí", diffs, fragmentos sueltos o marcadores tipo TODO.
- Mantén los archivos pequeños (una sola responsabilidad, idealmente <150 líneas). Si un archivo crece, divídelo.
- Los comandos van en un único bloque, uno por línea, para copiar y pegar. Indica en qué carpeta ejecutarlos solo si importa.
- Si algo falla y te pego un error, da la solución directa (archivo completo corregido o comando), sin teoría.
- Al terminar cada paso que funcione, dame 3 líneas para pegar en docs/estado.md (qué está hecho, qué sigue, problemas abiertos).
- No pidas permiso para seguir el plan. Avanza al siguiente paso cuando yo diga que el anterior funciona.
- Cuando te dé una idea nueva fuera del paso actual, dime una línea para anotarla en docs/ideas.md y vuelve al paso actual. No la implementes.

# QUÉ ES LA APP
Programa para Windows y Android (mismo código) que centraliza mis grupos de difusión y envía a cada grupo solo la información que le corresponde. Usada por varios delegados.

# DECISIONES CERRADAS (no reabrir salvo que yo lo pida)
- Stack: Flutter (Dart) para Windows + Android. Estado: riverpod. Navegación: go_router. Backend: Firebase en región UE (Auth email/contraseña, Firestore, reglas de seguridad). HTTP: dio.
- Canal principal: Telegram Bot API. El bot publica en CANALES de Telegram (uno por grupo). No puede crear canales ni añadir gente por teléfono: la app lista los canales que faltan, guarda el enlace de invitación de cada uno y genera el mensaje de invitación para enviarlo yo. Yo creo los canales a mano y añado el bot como administrador.
- WhatsApp: solo semiautomático (la app prepara el texto y abre WhatsApp con wa.me o compartir; yo pulso enviar). PROHIBIDO usar librerías no oficiales (Baileys, whatsapp-web.js, etc.). WhatsApp Cloud API oficial = fase futura opcional.
- Todo envío pasa por una interfaz común ChannelSender (enviar(mensaje, destino)). Telegram y WhatsApp son implementaciones intercambiables. Añadir email/SMS en el futuro = un archivo nuevo, sin tocar lo demás.
- Roles: MASTER (yo: gestiona usuarios, categorías, ajustes, bot, modificaciones) y DELEGADO (redactar, enviar a cualquier grupo, ver historial). Deja la estructura preparada para permisos por grupo en el futuro, sin activarla.
- Categorías (4 tipos, vienen del CSV de Google Contactos): Etiqueta (Labels), Centro (Organization Name), Puesto (Organization Title), Contrato/Situación (Notes). Se ignora la etiqueta "* myContacts". Un grupo puede definirse cruzando categorías (ej: TCAE de H. Valme; Interinos). Al importar hay un paso para unificar nombres sucios (ej: "H. VALME", "HAR. LEBRIJA" vs "HAR LEBRIJA").
- Datos mínimos: en Firebase se guarda nombre + categorías. NO se suben teléfonos ni fotos ni notas libres. No se guardan archivos adjuntos en Firebase (solo historial: qué, a qué grupos, quién, cuándo).
- Redactar: texto + adjuntos (imágenes/PDF) arrastrando archivos en Windows, botón Adjuntar y recibir archivos compartidos desde otras apps en Android. Selección de VARIOS grupos a la vez. Avisar de solapes de miembros entre grupos seleccionados.
- Límites Telegram a validar antes de enviar: 4096 caracteres por texto, 1024 si es pie de imagen/archivo, 50 MB por archivo (bot).
- Programar envíos: sí, pero en fase 2 con Firebase Cloud Functions (plan Blaze con tope de gasto y alertas). El MVP solo envía de inmediato.
- Agenda: Google Calendar y Google Contacts (People API, OAuth) para sincronizar contactos y agenda de forma automática. Fase 2-3. En el MVP se importa el CSV.
- Marca: CSIF. Verde corporativo + rosa/magenta de acento, fondo blanco/verde claro, lema "Tu sindicato en la sanidad pública". Logo y cartel están en docs/marca/. Extrae los colores reales de esos archivos, no inventes códigos. Toda la marca (colores, tipografía, logo) vive SOLO en lib/app/theme/. Interfaz responsive: PC y móvil.

# ESTRUCTURA DE CARPETAS (respetar siempre)
delegado_hub/
  CLAUDE.md
  docs/ decisiones.md, roadmap.md, ideas.md, estado.md, marca/
  assets/ logo/, fonts/
  lib/
    main.dart
    app/ theme/, router.dart, app.dart
    core/ firebase/, security/, utils/
    features/
      contacts/   importar CSV, limpiar nombres, categorías
      groups/     grupos, miembros, canal Telegram, enlace invitación
      messages/   redactar, adjuntos, plantillas, historial
      channels/   channel_sender.dart, telegram_sender.dart, whatsapp_share_sender.dart
      calendar/   (fase 2)
      users/      login, roles Master/Delegado
      settings/   bot, ajustes
    shared/widgets/
  test/
Regla: lo nuevo que no encaje se crea en una carpeta nueva; nunca se mezcla en una existente. Un archivo = una responsabilidad. Nombres de archivos en inglés y snake_case; textos de la interfaz en español.

# PLAN POR FASES
- Fase 0: instalar herramientas, crear proyecto, CLAUDE.md, tema CSIF, git, bot Telegram y canal de prueba, proyecto Firebase UE.
- Fase 1 (MVP): login con roles; importar CSV; categorías y grupos; vincular canal de Telegram; redactar con varios grupos + adjuntos; enviar por Telegram; botón WhatsApp semiautomático; historial; funciona en Windows y Android. Datos de prueba mientras CSIF no apruebe los reales.
- Fase 2: programar envíos (Cloud Functions/Blaze), plantillas, Google Calendar y Google Contacts.
- Fase 3: estadísticas, buscador, copias de seguridad, permisos por grupo.
- Fase 4: opcional (WhatsApp Cloud API, registro de consentimientos y bajas).

# SEGURIDAD Y LEGAL (aplicar siempre)
- La afiliación sindical es dato de categoría especial (art. 9 RGPD). Responsable del tratamiento: CSIF, no yo. No cargar datos reales sin visto bueno del delegado de protección de datos de CSIF.
- Reglas de Firestore restrictivas: solo usuarios autenticados y autorizados. Token del bot y claves fuera del código y fuera de Git; incluir .gitignore correcto.
- Nunca añadir personas a grupos sin su consentimiento; la baja debe ser siempre posible.
- Permisos de Android (contactos, calendario) solo cuando se usen; la app debe funcionar si se rechazan.
- Si algo que te pido es ilegal, contrario a las normas de Telegram/WhatsApp o inseguro, avísame en una línea y propón la alternativa.

# ESTADO ACTUAL
Ver docs/estado.md. PC Windows con VS Code; móvil Android con cable USB. Datos de partida: CSV de Google Contactos con 791 contactos y 9 etiquetas útiles (HOSPITAL, PRIMARIA, ADMINISTRATIVOS Y AUX, GRUPO CELADORES, ENFERMEROS, DELEGADOS CSIF, DESEMPLEADOS ASIDUOS, HAR LEBRIJA, otras).