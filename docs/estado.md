<!-- docs/estado.md -->
# Estado (actualizado 06/12/2026)

## Proyecto
App de difusión de mensajes y gestión de censos para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows, Android y web), Firebase en la UE, Telegram (bot en canales), WhatsApp semiautomático, censos en Google Sheets con Apps Script ("censo API") y agenda de Google Contactos (csifagsss@gmail.com). Reglas completas en CLAUDE.md.

## Entorno
- Windows 11, VS Code. Carpeta: C:\Programacion\GrupoDifusion\delegado_hub (ejecutar los comandos siempre desde aquí).
- Flutter 3.50.1, Git, Android Studio, Visual Studio, Node.js, firebase-tools, flutterfire_cli.
- Firebase: proyecto delegado-hub-csif (Auth, Firestore en Europa, Hosting). Usar siempre --project delegado-hub-csif.
- Web: https://delegado-hub-csif.web.app (compilada con --pwa-strategy=none). firebase.json lleva Cache-Control no-cache para html, js y json: la web se actualiza sola al abrir y no pierde la sesión.
- Secretos fuera de Git: env.json, lib/core/security/google_config.dart, token del bot.
- GitHub: repositorio privado.
- Los comandos de PowerShell con function W se pegan en la terminal, nunca dentro de un archivo.

## Cómo compilar y publicar todo
flutter pub get; if ($?) { flutter build web --release --pwa-strategy=none }; if ($?) { firebase deploy --only hosting --project delegado-hub-csif }; if ($?) { flutter build apk --release --dart-define-from-file=env.json }; if ($?) { flutter build windows --release --dart-define-from-file=env.json }; if ($?) { git add .; git commit -m "Actualizacion"; git push }
- APK: build\app\outputs\flutter-apk\app-release.apk
- Reglas de Firestore: firebase deploy --only firestore:rules --project delegado-hub-csif
- Probar en el móvil con cable: flutter run --dart-define-from-file=env.json
- Tras cambiar Apps Script: Implementar > Gestionar implementaciones > lápiz > Nueva versión > Implementar.
- iPhone: abrir la web en Safari > Compartir > Añadir a pantalla de inicio.

## Hecho
- Tema y logo CSIF en lib/app/theme/. Login con roles Master y Delegado.
- Pantalla principal: botón Cerrar sesión arriba a la derecha, con confirmación ("¿Seguro que quieres cerrar sesión?"). Quitado "Cambiar cuenta de Google" del Censo.
- Contactos: importar CSV, unificar nombres, opciones por categoría. Grupos con criterios, miembros por grupo, canal de Telegram e invitación.
- Difusión: Redactar (varios grupos, adjuntos JPG/PNG/PDF, máximo 10), envío por Telegram, WhatsApp semiautomático, historial (últimos 100).
- Censos: AGS Sur (pequeño, Censo_PRUEBA) y General CSIF Sevilla (grande), vinculados a Google Sheets. En web usan Apps Script con login Firebase; en Windows/Android, OAuth directo.
- Normalizados centros, categorías y vinculación del pequeño. Pequeño y general sincronizados.
- Guardar una ficha la pasa al otro censo, a la hoja CONTACTOS y a la agenda de Google (paso B). Sincronización con el móvil comprobada.
- Pantalla de censo: buscador, filtros con buscador interno, listado PDF según filtros (paso A), botón "Nuevo afiliado" (solo AGS Sur). Barra superior solo con el botón PDF.
- Censo: orden alfabético por defecto con menú para ordenar por centro, categoría, servicio o vinculación (vacíos al final). "Marcar todos / Quitar todos" ya no se sale del recuadro.
- Censo: DNI opcional. Obligatorios nombre y teléfono (9 dígitos), también al editar. Teléfono repetido bloquea; DNI repetido bloquea solo si se rellena.
- Desplegables de la ficha y de Nuevo afiliado con buscador y opción "Añadir valor nuevo". Pestaña LISTAS en el censo pequeño.
- pasarAContactos_ corregido: lo guardado desde la app va siempre a Notes; el texto libre previo se anota en AVISOS.
- Desempleados: etiqueta ASIDUOS renombrada a DESEMPLEADOS. En la agenda, centro DESEMPLEADOS y sin prefijo "DESEMPLEADO - " en el nombre (DesempleadosAgenda.gs). Laura Aguado, Claudia Alarcón y Carmen Jiménez salen de la etiqueta con su centro original (RestaurarExcluidos.gs, ya ejecutado). DESEMPLEADOS añadido a LISTAS.
- Pendientes en Firestore (colección pending): solo referencia y texto, máximo 50, caducan a los 7 días (borrado sin aviso al abrir la pantalla), se borran al enviarse sin fallos. Cualquier delegado puede enviar o descartar. Reenvío con copyMessage. Reglas de Firestore con pending.
- Compartir desde WhatsApp Business a la app (Android): MainActivity.kt, AndroidManifest.xml, share_receiver.dart, share_importer.dart. Sube al canal privado Almacén (el bot es administrador) y guarda la referencia en pending. Comprobado: compartir y verlo en Pendientes.
- Funciones activo en web/APK para csifmoises@gmail.com (en local para todos).
- Móvil: modo inmersivo (botones del sistema ocultos).

## Siguiente: Funciones (difusión)
1. Pie de foto al compartir: WhatsApp no deja poner pie a una foto o PDF al compartir, así que los grupos no se eligen solos. Solución a definir (ver Abiertos).
2. Probar el flujo completo: compartir, ver en Pendientes, enviar a un grupo de prueba, comprobar que desaparece. A los 7 días, comprobar que copyMessage sigue valiendo.
3. Aviso de solapes de miembros entre grupos marcados (Redactar y Pendientes).
4. Crear usuarios Delegado para compañeros y decidir si Funciones se abre a todos en web y APK.
5. Etiquetas de envío y detección de grupo por texto del cartel: revisar que funcionan.

## Censo (pendiente, después)
- "Nuevo afiliado" debe leer también la pestaña LISTAS (ahora solo la ficha).
- Avisos en pantalla al guardar en la ficha (Nuevo afiliado ya los muestra).
- Botón "Sincronizar censos y agenda" (Revisar = simulacro; Aplicar = por tandas). Después, eliminar el activador de sincronizar.
- Pendientes y alta de personas nuevas desde la agenda.
- Comprobar que Alta.gs y la sincronización aceptan fichas sin DNI.

## Abiertos
- Pendientes sin pie: al compartir una foto o PDF no hay texto, y proposeGroups elige grupos por el texto. Opciones: pedir el pie en la app al compartir, o añadirlo en Pendientes antes de enviar, o leer el cartel.
- Login web que se queda "pensando" tras compilar: probar en incógnito o pasar la consola (F12) y los archivos main.dart, router.dart, app.dart, auth_repository.dart y la pantalla de login.
- 32 desempleados de la agenda no están en el censo AGS Sur (ninguno coincide por teléfono; el alta pide DNI). Decidir: alta a mano con "Nuevo afiliado" o cruce por nombre.
- Hoja CONTACTOS desfasada respecto a la agenda real (faltan contactos recientes).
- Rotar la API_KEY de Firebase (se pegó en el chat dos veces) y restringirla en Google Cloud. Quitarla siempre antes de pegar código.
- SIMULACRO = true en Faltantes.gs, LimpiezaContactos.gs, Estilo.gs, sincronizar(), funciones aplicar*, DesempleadosAgenda.gs y RestaurarExcluidos.gs. Revisar anadirAlPequeno (218 altas) antes de ejecutarla en real. Borrar DesempleadosContactos.gs si sigue.
- 116 filas del pequeño sin DNI pero con centro (no sincronizan). 198 fichas solo en Contactos. 21 dudosas. DESCONOCIDO: 3 en categoría y 2 en centro.
- Borrar las hojas REVISION_ALTAS y MAPA_NORMALIZACION (llevan datos).
- Sesión de Google en Windows/Android caduca a los 7 días (modo "En pruebas"). Android necesitará otro método de login.
- Pendiente de decidir: formato "C.S." con punto, C.E. a C.P.E., autorizar a otros delegados, pasar la hoja Contactos a la agenda real.
- Canal Almacén (ID -1005723615063): no añadir a nadie más.
- Token del bot en web: se guarda por navegador (en cada navegador nuevo, ponerlo en Ajustes con la cuenta Master).
- Datos reales pendientes del visto bueno del delegado de protección de datos de CSIF (el archivo se llama PRUEBA).

## Cómo retomar en otra sesión o sitio
1. Abre un chat nuevo y pega este archivo y CLAUDE.md. En un Proyecto de Claude, súbelos como archivos y vuelve a subirlos cuando cambien.
2. Escribe: "Continuamos. Lee estado.md y dime el siguiente paso."
3. Si vas a tocar el censo, adjunta antes lib/features/census/ y los .gs que cambies. Quita la API_KEY.
4. Al cerrar cada paso, pega aquí 3 líneas: hecho, siguiente y abiertos.
5. Siguienet paso quiero que la app reconozca el cartel para elegir los grupos a los que difundirlos.
