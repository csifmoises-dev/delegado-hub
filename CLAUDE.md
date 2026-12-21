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
- Los volcados de código, contexto o salidas que Claude pida (incluido el comando de contexto del inicio de cada chat) se copian al portapapeles con Set-Clipboard para pegarlos en el chat. No crear archivos .txt. Antes de pegar, tapar tokens y claves.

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

## Ajustes 20/12/2026 (mandan sobre lo anterior si hay conflicto)
- Volcados: Claude los pide con comandos que copian al portapapeles (Set-Clipboard). No crear .txt; si hiciera falta uno, dentro de la carpeta contextos.
- Apps Script con clasp: proyecto clonado en tools\apps_script (ignorado por Git: Code lleva la API_KEY). Para ver codigo se usa tools\gs.ps1: -Indice (lista de funciones y constantes), -Nombre f1,f2 (solo esas funciones, al portapapeles, claves tapadas) y -Pull (baja lo editado a mano en Google). Claude pide solo las funciones que necesita; no se copian archivos enteros a mano.
- Los cambios de Apps Script se siguen pegando a mano en Google; despues el usuario ejecuta -Pull.
- Compilacion completa: NO incluirla ni hacer deploy salvo que el usuario lo pida. El prueba con flutter run -d windows --dart-define-from-file=env.json y compila a mano cuando da el cambio por bueno. Los bloques acaban en flutter analyze (y flutter test).
- Apps Script: ya no son 3 archivos (hay 25). No crear archivos nuevos sin avisar; las funciones van al final del archivo de su tema (Baja, Recuperar, Contactos...). Funciones que escriben: simulacion por defecto y copia antes de escribir.
- Un solo paso cada vez; esperar el resultado antes del siguiente.

## Reglas de Sincronizar > Censo (20/12/2026)
- Boton unico REALIZAR SINCRONIZACION al final de los listados de Sincronizar > Censo: simula, muestra cifras, pide confirmacion, copia de los dos censos, aplica por lotes, resultado y PDF solo con lo pendiente. Lo REVISAR no se toca.
- Altas AGS Sur: a AGS Sur, Provincial, Contactos y agenda. Categoria del Censo Nuevo (apoyo: GRUPO y SUBGRUPO SECTOR); lo no reconocido queda vacio y se lista para revisar. Vinculacion siempre vacia y opcional.
- Todo jubilado (JUBILAD en centro o empresa, aunque venga mezclado con PARADOS) va solo al boton Jubilados: centro JUBILADOS y motivo JUBILADO, nunca Activos. AGS Sur: a AGS Sur y General. Provincial: a General. No aparece en los botones Censo AGS Sur ni Censo General; si esta en la pestaña AGS Sur no sale en la de Provincia.
- Altas Provincial: a Activos, salvo parados (empresa PARADOS) que van a la pestaña BAJAS (No activos) del Provincial con motivo PARADO.
- Bajas Provincial (solo-Provincial): a la pestaña BAJAS (No activos). No se toca AGS Sur, Contactos ni agenda.
- Relleno de DNI y telefono: solo en la hoja, sin tocar Contactos ni agenda. Telefono solo Provincial; si es del AGS Sur, a pendientes.
- Telefono de menos de 9 digitos: no se da de alta, va a pendientes.