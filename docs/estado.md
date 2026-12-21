<!-- docs/estado.md -->
# Estado (simplificado 18/12/2026)

## Proyecto
App de difusión para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows, Android, web), Firebase en la UE, Telegram (bot en canales) y WhatsApp semiautomático. Reglas en CLAUDE.md; ideas en ideas.md.

## Entorno
- Carpeta: C:\Programacion\GrupoDifusion\delegado_hub (ejecutar siempre desde aquí). Hay dos PCs; el segundo tiene Visual Studio 2026 (se borró build\windows una vez por el cambio de generador de CMake).
- Firebase: proyecto delegado-hub-csif (Auth correo/contraseña, Firestore UE). Web: https://delegado-hub-csif.web.app
- Censo: dos Google Sheets (AGS Sur = maestro; Provincial/General). Credenciales en lib/core/security/google_config.dart (fuera de Git). Web lee y escribe por Apps Script "censo API"; Windows/Android por OAuth directo. ALLOWED_EMAILS: csifagsss@gmail.com y csifmoises@gmail.com.
- Apps Script (.gs): Code, Contactos, SyncAgenda, Baja, AltaGeneral, Recuperar (editados a mano en Google). Interruptores de simulación: ALTA_GENERAL_SIMULAR, RECUPERAR_SIMULAR, SIMULACRO.
- Herramientas Python en tools\ (canales_auto, ocr_web_prueba). Carpetas de Drive: censo 1lxtzOJfqr45C61c80AcwObdlnvEpyrQG, traslados 1o01z0o_w0VloyVJipeoM6dkk1wo5d88r.

## Hecho
- Base: tema CSIF, login Master/Delegado (casilla "Recordar en este equipo"), Firestore con reglas.
- Censo: buscador (también por teléfono), ficha editable, altas (también al General), avisos de duplicados, columna VALIDEZ DNI, pantalla Censo con AGS Sur / Provincial / Desafiliados.
- Bajas: tres opciones (FIN_CONTRATO, FUERA_AGS, DESAFILIADO), recuperar desafiliados y "Eliminar definitivamente" (Baja.gs, Recuperar.gs).
- Grupos: 106 (105 categorías SAS + Veterinario/a), secciones A1/A2/C1/C2 Sanitario y GyS, Grupo E, A4. Todos con canal de Telegram e inviteLink. PDF de grupos y de afiliados sin grupo (con columna Servicio).
- Envío: Redactar (adjuntos, máx. 50, arrastrar y soltar), historial en una línea con más de 12 grupos, WhatsApp semiautomático, reintento solo de fallidos (sentTo).
- Lectura de carteles: group_proposer.dart (nombre completo o sigla, más largo primero, nombres cortos, alias OCR, "ola/la" de ML Kit, ignora "carácter administrativo"). OCR: Windows 11, Android ML Kit (imagen original), web Tesseract.js en gris. Sin categoría reconocida queda a mano.
- Pendientes App (Firestore compartido): añadir carteles (add_posters.dart), "Ver lectura", Limpiar. Menú "Difusión" con 4 botones; Ajustes = engranaje (solo Master).
- Envío automático en código (auto_sender.dart, auto_settings.dart): cola con estados, espera configurable en avisos generales, funciona con la app abierta.
- Token del bot: local primero y, si falta, desde Firestore settings/bot (allowBackup="false" en AndroidManifest).
- Traslados (solo simulación): traslados_page.dart y matcher, con destinos AGS Sur 8218 y 8925.
- Sincronizar > Censo (solo simulación): censo_sync.dart, censo_sync_page.dart y PDF con todos los listados.

## Reglas de Sincronizar > Censo (cerradas)
- Casar por DNI o teléfono (clave máxima); nombre parecido = revisión.
- Existentes: no se edita nada salvo DNI vacío o distinto (se pone el del archivo más reciente), teléfono vacío y centro vacío.
- Altas: centro del AGS Sur al AGS Sur, resto al Provincial, empresa AREA SUR sin centro reconocido, al Provincial. JUBILADOS entran a No activos.
- Ausentes: Provincial se quita del Provincial; AGS Sur caso a caso. En Contactos solo se pone la nota DESAFILIADO si ya existe.
- Todo con simulación, resumen de cifras y copia de seguridad antes de escribir.

## Pendiente (por prioridad)
1. Sincronizar > Censo: separar ausentes (posibles desafiliados / alta posterior al 9-12), alta directa de jubilados, aviso "mismo nombre, otro DNI", formato de nombre APELLIDOS, NOMBRE, pantalla de revisión de ausentes y fase de escritura con Apps Script (necesita Scripts.txt). Leer la carpeta de Drive vía Apps Script.
2. Traslados: acción en Apps Script (SIMULAR=true, copia), decidir Provincial → otra provincia, quitar el acceso antiguo en census_page.dart, revisar los "DNI coincide pero el nombre no", DNI de las personas sin DNI cruzable.
3. Apps Script: publicar nueva versión (borrarFila_ por fila y nombre) y probar con persona de prueba. Comprobar que lee y escribe VALIDEZ DNI y añadirla al alta nueva.
4. Envío automático: reglas de firestore.rules NO coinciden con lo que hace la app (pending sin update); no desplegar sin comparar con la consola. Servicio en primer plano para el APK (flutter_foreground_task), con batería en "Sin restricciones".
5. Probar en APK (token del bot, login recordado, Varios) y en la web publicada (cartel 03.12, Urología). Primer envío real solo a un canal de pruebas.
6. Leer PDF (pdfrx + OCR), subir _maxOcr (1500), quitar notas de diagnóstico ([Leido: ...], "Ver lectura", DNI coincide), selector de Pendientes por secciones (aparcado).
7. Datos: sincronizarAgenda con SIMULACRO=false (261 contactos por crear), 31 afiliados sin categoría y 79 activos con categoría en blanco, 2 bajas antiguas (VIRGEN DEL ROCIO) a moverBajasAntiguas, 2 con ESTADO vacío, duplicados de MOISES en DESAFILIADOS, categorías por investigar (Bembibre, Vargas, García Martínez, Escudero Pazos).
8. Paso 37: filtros combinados y listados con PDF (logo y colores CSIF).
- Decisiones abiertas: personas cuya categoría no tiene grupo; excluir desempleados de su grupo de categoría; protección de datos de CSIF (datos reales, teléfonos de desafiliados); sesión Google caduca a los 7 días en "En pruebas".

## Seguridad
- Datos personales solo en Sheets y agenda, nunca en Firebase. Tokens fuera de Git. API_KEY en Code.gs (clave web de Firebase, no secreta): no subir Code.gs a un repositorio público.

## Actualizacion 19/12/2026 (Sincronizar > Censo con el Censo Nuevo)
- Nombres fijos: Censo Nuevo (archivo), Censo AGS Sur y Censo Provincial. AGS Sur esta dentro del Provincial: cada persona sale una sola vez y lo que se decide en AGS Sur se aplica tambien en el Provincial.
- censo_sync.dart: los de AGS Sur no salen en "se quitarian del Provincial"; los fills no se duplican por estar en los dos censos; DNI existente distinto va a revisar (dniCambios); altas AREA SUR con centro no reconocido van al Provincial.
- censo_sync_page.dart: 14 apartados ordenados (AGS SUR 1-4, PROVINCIAL 1-3, DATOS 1-7) con etiqueta [AUTOMATICO], [REVISAS TU] o [SOLO INFORMA]. Una sola lista (_secs) para pantalla y PDF.
- Sigue todo en simulacion: la pantalla no escribe nada. 18/12: PDF en columnas.
- Decisiones: los que solo estan en el Provincial y no en el Censo Nuevo se quitan solos (simulacion, copia y confirmacion); solo se revisan los de AGS Sur (posibles desafiliados: sigue / fuera del AGS / desafiliado). Fuera del AGS por otra provincia debe sacar tambien del Provincial (pendiente de corregir en la ficha).
- Pendiente: botones de aplicar (simulacion, copia y confirmacion); eleccion para los posibles desafiliados; Fuera del AGS por otra provincia.
- Los volcados que pide Claude van al portapapeles (Set-Clipboard), no a .txt.

- 19/12/2026: las altas de AGS Sur tambien son altas en el Provincial; jubilados nuevos sin importancia. Pendiente 20/12: contrastar con las bajas de nuestro censo (bloque AGS SUR 5), decidir si tambien con la pestana DESAFILIADOS, sacar de las altas automaticas a quien coincide en nombre con alguien que ya tenemos (pasa a REVISAS TU), titulo de AGS SUR 1, comprobar que el PDF sale del codigo nuevo, limpiar estado.md, resubir CLAUDE.md al proyecto y valorar .gitignore para .bak y .txt.

## Actualizacion 19/12/2026 (Afiliados otra provincia)
- Decision: quien falta en el Censo Nuevo va por defecto a AFILIADOS OTRA PROVINCIA (provincia opcional: Almeria, Cadiz, Cordoba, Granada, Huelva, Jaen, Malaga, Fuera de Andalucia); DESAFILIADOS se marca a mano. Ambos salen de AGS Sur y del Provincial y quedan en la pestana DESAFILIADOS con MOTIVO BAJA (DESAFILIADO u OTRA PROVINCIA[: provincia]); en Contactos y agenda queda esa nota. Fuera del AGS = solo cambio de centro dentro de la provincia de Sevilla. Los 94 solo-Provincial pasan a otra provincia sin provincia.
- Apps Script (a mano): Baja.gs con OTRA_PROVINCIA, NO_AFIL_SIMULAR = true, PROVINCIAS_OTRA, bajaMotivo_ y reclasificarDesaf_; Code.gs con accion reclasificar. Simulacion con MALAGA correcta. Sin publicar version nueva.
- Ficha: tipo Afiliado otra provincia con selector de provincia (census_form_page.dart).
- Pendiente: revisar proxy y provider; pantalla No afiliados Sevilla con dos pestanas (por MOTIVO BAJA); boton para pasar de un grupo a otro (reclasificar); bloques de sincronizacion AGS SUR 3 y PROVINCIAL 2 como "Pasan a Afiliados otra provincia" con selector por persona; poner NO_AFIL_SIMULAR = false y publicar tras probar con persona de prueba y copia de los dos censos.
- 19/12/2026: pantalla Censo con boton NO AFILIADOS SEVILLA y dos pestanas (Desafiliados / Afiliados otra provincia, por MOTIVO BAJA). Ficha de no afiliados con boton Cambiar de grupo o provincia (accion reclasificar). Proxy y provider con reclasificarPersona. Buscador general separa los dos grupos. Pendiente: probar en simulacion, NO_AFIL_SIMULAR=false y publicar tras copia de censos; bloques de sincronizacion AGS SUR 3 y PROVINCIAL 2 como "Pasan a Afiliados otra provincia" con selector por persona.
- 19/12/2026: jubilado = centro o empresa con JUBILAD (incluye el mezclado SANIDAD PARADOS/ JUBILADOS); SANIDAD PARADOS a secas sigue en el Provincial. Cambiado en census_jubilados_page.dart y censo_sync.dart (_esJubilado).
- 19/12/2026: test censo_sync_block1_test.dart actualizado a la regla nueva (MIXTO DOS, ROSA es jubilado). Prueba 1 cerrada si analyze y test en verde. Siguiente: Prueba 2.

- 19/12/2026: Prueba 2 hecha: JUBILADOS muestra 1 en AGS Sur de Sevilla y 44 en Provincia de Sevilla. Siguiente: Prueba 4 (PDF de sincronizacion).
- 20/12/2026: censo_sync: AGS SUR 3 prioritario y primero (llamar); AGS SUR 4 REVISAS TU con fecha alta; AGS SUR 5 AUTOMATICO (Rocio: salen de AGS, siguen en Provincial; actua al construir Aplicar); PROVINCIAL 3 y DATOS 7 eliminados (mismo nombre y otro DNI = alta normal); DATOS 2 y DATOS 4 solo AGS Sur; DATOS 5 sin desempleados; AGS SUR 2 = JUBILADOS (AGS Sur) y Provincial. Pendiente: encabezado del PDF solo en la primera pagina (censo_sync_pdf.dart).
- 20/12/2026: PDF 07:48 validado con el codigo nuevo: orden PRIORITARIO, REVISAS TU, resto; AGS SUR 3=11, AGS SUR 4=12 con fecha alta, AGS SUR 1=17, AGS SUR 2=15, AGS SUR 5=2, PROVINCIAL 1=333 (incluye las dos Garcia, personas distintas por DNI), PROVINCIAL 2=94, DATOS 1=86, DATOS 2=1. DATOS 4/5, PROVINCIAL 3 y DATOS 7 ya no salen. Pendiente: encabezado solo en pagina 1 (censo_sync_pdf.dart, falta pegarlo); decidir si los jubilados mezclados (Martos Linero) salen de PROVINCIAL 2.
## Actualizacion 20/12/2026 (sincronizar con el Censo Nuevo, cierre)
- Informe: titulos sin numeracion; orden = REVISAR (desafiliados o traslados, altas recientes app, desafiliados que vuelven a afiliarse, datos erroneos DNI distinto y centro vacio solo AGS Sur) y despues AUTOMATICO (altas AGS Sur, altas jubilados, altas Provincial, bajas Provincial, relleno DNI y telefono). Ocultos: AGS SUR 5, PROVINCIAL 3, DATOS 5, DATOS 7. Cabecera del PDF solo en pagina 1. Jubilados (incluidos mixtos) no se quitan del Provincial. Mismo nombre y otro DNI = alta normal. Desempleados nunca rellenan centro.
- Nombres de pantalla: "Otra area de Sevilla" (antes Fuera del AGS; valor interno FUERA_AGS); NO AFILIADOS SEVILLA (Desafiliados / Afiliados otra provincia, por MOTIVO BAJA, boton Cambiar de grupo); JUBILADOS (AGS Sur de Sevilla / Provincia de Sevilla; jubilado = centro o empresa con JUBILAD).
- Apps Script: NO_AFIL_SIMULAR = true, sin publicar. Todo sigue en simulacion: la sincronizacion no escribe.
- Pendiente: paso de aplicar (casillas, simular, aplicar con copia y confirmacion; resolver asegurarEnAgs_ con los 94); selector otra provincia por persona (desafiliado u otra provincia) en los posibles desafiliados y en las bajas; NO_AFIL_SIMULAR=false y publicar tras prueba con persona de prueba y copia de censos; Garcia Saura y Estefania a mano; 2 bajas antiguas VIRGEN DEL ROCIO; limpiar estado.md; resubir CLAUDE.md; .gitignore; firebase login; compilacion completa desde la carpeta correcta; proteccion de datos sobre telefonos de desafiliados.
- 20/12/2026: bajas del Provincial: pestaña BAJAS en la hoja General (Baja.gs: bajasProvincial_, leerBajasGen_, recuperarBajaGen_; BAJAS_GEN_SIMULAR=true; acciones bajasGen/readBajasGen/recuperarBajaGen en doPost). No toca AGS Sur, Contactos ni agenda; omite a quien este en AGS Sur; copia de seguridad antes de escribir. App: Provincial con pestañas Activos/No activos (census_bajas_gen.dart), boton en Sincronizar. DISPOSITIVO DE APOYO a secas solo entra al AGS Sur si empresa AREA SUR (al aplicar, escribir DISPOSITIVO DE APOYO SUR DE SEVILLA). Pendiente: probar en simulacion, BAJAS_GEN_SIMULAR=false con persona de prueba y copia, PDF nuevo sin validar.

## Actualizacion 20/12/2026 (clasp)
- Apps Script clonado con clasp en tools\apps_script (cuenta csifagsss@gmail.com, ignorado por Git). Herramienta tools\gs.ps1: -Indice, -Nombre f1,f2, -Pull. Sustituye a pedir Scripts.txt.
- Sincronizar > Censo sigue en simulacion. Falta el boton que aplica los cambios automaticos (altas AGS Sur, jubilados, Provincial; bajas del Provincial; relleno de DNI y telefono) con simulacion, copia y confirmacion, y un PDF solo con lo pendiente.
- Decision pendiente: las 93 solo-Provincial van a la pestaña BAJAS del Provincial o a Afiliados otra provincia.
- BAJAS_GEN_SIMULAR = true (bajasGen acepta req.simular, sin efecto mientras el interruptor este en true). El deploy lo hace el usuario a mano.

## Actualizacion 20/12/2026 (sincronizar censo)
- Hecho en Apps Script (Alta, en Google, todo en simulacion): catSync_ y CAT_EQUIV_ (equivalencias de categoria, solo TCAE por ahora), altasSync_ (altas AGS Sur), altasJubiladosAgs_ (jubilados AGS Sur), altasProvincial_ (activos, jubilados y parados), rellenoDni_. Interruptores ALTAS_SYNC_SIMULAR, ALTAS_PROV_SIMULAR y RELLENO_SIMULAR = true. bajasProvincial_ ya existia (BAJAS_GEN_SIMULAR = true). Las cuatro simulaciones probadas OK.
- Hecho en la app: readCensoFile lee tambien email, categoria, grupo y subgrupo (SyncRow con campos opcionales; copia censo_sync.dart.bak_campos). flutter analyze limpio. Ya no se usa el cambio de simular/limite en census_proxy.dart (restaurado).
- Pendiente, en orden: (1) en doPost (Codigo) añadir la accion syncCenso con paso altasAgs/jubAgs/altasProv/dni (sin publicar version aun); (2) syncCensoProxy en census_proxy.dart; (3) boton REALIZAR SINCRONIZACION al final de censo_sync_page.dart (y quitar el boton suelto "Pasar N bajas"); (4) corregir el titulo "PROVINCIAL: BAJAS" (ahora pasan a No activos, no a Afiliados otra provincia); (5) probar con una persona real, copia de los dos censos, interruptores a false, publicar version nueva; (6) PDF solo con lo pendiente.
- Decisiones abiertas: si los 15 jubilados del AGS Sur entran tambien en Contactos y agenda; ampliar CAT_EQUIV_ con los textos que salgan en el PDF de pendientes; relleno de telefono (no sale en el informe actual).
- 20/12/2026: hecho (analyze limpio): accion syncCenso en doPost (Codigo, sin publicar version) y syncCensoProxy en census_proxy.dart (copia .bak_sync). Siguiente: boton REALIZAR SINCRONIZACION en censo_sync_page.dart.
- 20/12/2026: hecho y probado en simulacion: jubilarContactos_ (Alta): el jubilado nuevo del AGS Sur, si ya esta en Contactos, pasa a Notes=JUBILADO; si no, no se crea; la agenda no se toca. Integrado en altasJubiladosAgs_. Siguiente: boton REALIZAR SINCRONIZACION en censo_sync_page.dart.
- 20/12/2026: hecho (analyze y 36 tests en verde): boton REALIZAR SINCRONIZACION al final de censo_sync_page.dart (_sincronizar: resumen, confirmacion, copia unica, lotes, resultado). bajasGenProxy con parametro simular; quitado el boton suelto Pasar N bajas. Apps Script: paso copia en syncCenso. Copias .bak_boton. Todo sigue en simulacion. Pendiente: publicar version del script, probar con flutter run, quitar simulacion paso a paso.
- 21/12/2026: probado el boton REALIZAR SINCRONIZACION en simulacion (flutter run): 17 altas AGS Sur (1 sin hacer: telefono de 8 digitos), 15 jubilados, 333 altas Provincial, 86 DNI, 93 bajas. Script publicado con syncCenso. Siguiente: pasar los interruptores a false de uno en uno (empezando por RELLENO_SIMULAR), publicando version tras cada cambio y repitiendo la sincronizacion.
- 21/12/2026: probada en real la baja y la recuperacion de una persona en el Provincial (bajasProvincial_ y recuperarBajaGen_): OK. Siguiente: interruptores a false (RELLENO_SIMULAR, ALTAS_SYNC_SIMULAR, ALTAS_PROV_SIMULAR en Alta; BAJAS_GEN_SIMULAR en Codigo), publicar version y ejecutar REALIZAR SINCRONIZACION.