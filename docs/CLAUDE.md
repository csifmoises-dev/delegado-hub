# Reglas de trabajo (delegado_hub)

## Cómo trabajar
- Responder en español, corto, una pregunta a la vez.
- Claude mantiene la memoria del proyecto: al acabar cada tarea da el texto para añadir a docs\estado.md (y a docs\ideas.md si hay reglas nuevas). El usuario no tiene que recordarlo.
- No suponer el contenido de archivos que no se han visto: pedir el comando que los vuelque.
- Si hace falta probar o ajustar algo (por ejemplo la lectura de carteles), Claude pide por su cuenta las muestras que necesite: carteles, capturas, salidas de comandos.
- No pasar a la siguiente fase sin el visto bueno del usuario.
- No tocar Grupos, Funciones ni Censo salvo que se pida.

## Entrega de código
- Un único bloque PowerShell, ejecutado desde C:\Programacion\GrupoDifusion\delegado_hub.
- Siempre que se entregue un archivo completo, incluir el comando para crearlo o sobrescribirlo.
- Antes de cambiar un archivo: copia .bak y comprobar que el texto esperado existe; si no, no tocar nada.
- Escribir en UTF8 sin BOM.
- Ejecutar flutter analyze (y flutter test si hay pruebas) al final.

## Compilación completa
Cuando Claude lo vea necesario (cambios que hay que probar en web, móvil o Windows), incluye este comando al final del bloque:

flutter pub get; if ($?) { flutter build web --release --pwa-strategy=none }; if ($?) { firebase deploy --only hosting --project delegado-hub-csif }; if ($?) { flutter build apk --release --dart-define-from-file=env.json }; if ($?) { flutter build windows --release --dart-define-from-file=env.json }; if ($?) { git add .; git commit -m "Actualizacion"; git push }

Solo se lanza con analyze y test en verde, y con el visto bueno del usuario si la fase es nueva.

## Apps Script
- Máximo 3 archivos .gs (Code.gs, Contactos.gs, SyncAgenda.gs). No crear archivos nuevos: añadir funciones al final de uno de ellos.
- Funciones que escriben: con SIMULACRO = true por defecto y copia de seguridad antes de escribir.

## Datos y seguridad
- Datos personales solo en Google Sheets y agenda, nunca en Firebase.
- Tokens y claves fuera del código y de Git; tapar tokens en cualquier volcado.
- No ejecutar borrados masivos sin simulación previa y confirmación.

## Reglas de negocio
- Aviso general = se envía a todas las categorías con canal (sin canal general TODOS, sin repetir canal) y siempre con confirmación antes de enviar. Si fallan algunos, solo se reintentan los fallidos. El historial lo agrupa en una línea.
- Cartel con categorías = solo esos canales, sin repetir destino.
- Cartel sin categoría ni colectivo claro: nunca se manda a todas; queda en Pendientes para revisar.
- Aviso general = se envía a todas las categorías con canal (sin canal general TODOS, sin repetir canal) y siempre con confirmación antes de enviar. Si fallan algunos, solo se reintentan los fallidos. El historial lo agrupa en una línea. Cartel con categorías = solo esos canales, sin repetir destino. Cartel sin categoría ni colectivo claro: no se propone nada; queda en Pendientes para elegir a mano.