<!-- docs/decisiones.md -->
# Decisiones cerradas
- Flutter (Windows + Android), riverpod, go_router, dio.
- Firebase en la UE (Auth, Firestore, reglas). Solo nombre y categorías; sin teléfonos ni adjuntos.
- Telegram con bot en canales; WhatsApp semiautomático.
- Envíos mediante la interfaz ChannelSender.
- Roles: MASTER y DELEGADO.
- Categorías: Etiqueta, Centro, Puesto, Contrato/Situación.
- Programar envíos en fase 2 con plan Blaze y tope de gasto.
- Datos reales solo con visto bueno del delegado de protección de datos de CSIF.
- Fuente de contactos (teléfonos incluidos): Google Contactos de csifagsss@gmail.com. La app guarda solo nombre y categorías en Firebase. Fase 2: sincronización automática con esa cuenta (People API).
- Copia de seguridad del CSV de contactos (acceso restringido, solo cuentas autorizadas de CSIF): https://drive.google.com/file/d/11yGfQCkvDueAS7hSsm_aXlBXG7sJ-WRe/view?usp=drive_link