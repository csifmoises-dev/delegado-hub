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
- 21/12/2026: error al REALIZAR SINCRONIZACION: "El censo tarda demasiado" (60 s por llamada) y luego "Hay otra operación en curso" (el script de Google seguía con la tanda cortada y retenía el bloqueo). Llegó hasta la "P" en las altas del Provincial (unas 179 filas); faltan ~130-150 (de la "P" a la "Z"). Repetir es seguro: altasProvincial_ salta a quien ya está.
- 21/12/2026: census_proxy.dart (copia .bak_espera): espera 5 min por llamada; si el script dice "otra operación en curso", espera 30 s y reintenta hasta 6 veces; si se agota el tiempo en syncCenso o bajasGen, espera 1 min y reintenta hasta 2 veces; el resto falla como antes. analyze limpio. Siguiente: tandas de 15 (altas Provincial y DNI) y 10 (bajas) en censo_sync_page.dart; después, espera del bloqueo de 60 s en altasProvincial_ y separar "ya estaba" de "sin hacer" en el resultado.
- 21/12/2026: censo_sync_page.dart (copia .bak_tandas): tandas de 15 en altas del Provincial, 15 en relleno de DNI y 10 en bajas del Provincial (antes 50, 50 y 20). AGS Sur 3 y jubilados 5, igual. analyze limpio y 36 tests en verde.
- 21/12/2026: Apps Script (Alta): espera del bloqueo tryLock de 60 s en altaEscribir_, altasProvincial_, altasJubiladosAgs_ y rellenoDni_ (antes 20 s). Comprobado con gs.ps1 -Pull: 4 con 60000 y 0 con 20000. ALTAS_SYNC_SIMULAR, ALTAS_PROV_SIMULAR y RELLENO_SIMULAR estan en false (escribe de verdad). Pendiente confirmar que se publico la version nueva.
- 21/12/2026: siguiente: separar "ya estaba dada de alta" de "sin hacer" en el resultado final (app); repetir REALIZAR SINCRONIZACION para las altas de la P a la Z; BAJAS_GEN_SIMULAR sigue pendiente de pasar a false.
- 21/12/2026: Apps Script con tryLock de 60 s publicado (version nueva confirmada).
- 21/12/2026: censo_sync_page.dart (copia .bak_yaestaban): el resultado de REALIZAR SINCRONIZACION separa "ya estaban" (avisos "ya esta en el Provincial / AGS Sur") de "sin hacer". Resumen por paso: total · ya estaban · sin hacer. analyze limpio y 36 tests en verde.
- 21/12/2026: siguiente: repetir REALIZAR SINCRONIZACION (altas del Provincial de la P a la Z, DNI y bajas; interruptores de Alta en false, BAJAS_GEN_SIMULAR pendiente). Despues, boton Plantilla AGS Sur de Sevilla y su contenido.
- 21/12/2026: REALIZAR SINCRONIZACION en real: altas AGS Sur 1 sin hacer (CARBALLAR PIÑERO, DAVID, telefono 67031418 de 8 digitos; hay que corregirlo), altas Provincial 91 (todas parados SANIDAD PARADOS, van a la pestaña BAJAS con motivo PARADO), bajas Provincial 93 hechas. Los reintentos duplicaron parados en BAJAS (437 filas, 253 sobrantes, solo difirian en ULTIMA MODIFICACION): limpiados con limpiarDuplicadosBajasGen (LIMPIAR_BAJAS_SIMULAR vuelve a true), quedan 184 DNI. Copia en Drive: "COPIA Provincial antes de limpiar BAJAS".
- 21/12/2026: Apps Script (Alta): altasProvincial_ mira tambien la pestaña BAJAS (var tb = recTab_(..., TAB_BAJAS_GEN); aviso "ya esta en el Provincial (BAJAS)"). Comprobado con gs.ps1 -Pull (1 coincidencia). Pendiente confirmar version publicada y la prueba: REALIZAR SINCRONIZACION debe dar "91 · ya estaban: 91 · sin hacer: 0" y BAJAS seguir en 184.
- 21/12/2026: censo_sync_page.dart (copias .bak_revisar, .bak_revisar2, .bak_pdfrev): tras sincronizar se recalcula el informe con los mismos bytes del Censo Nuevo y se muestra solo lo REVISAR (boton "Ver informe completo"); el PDF sale solo con lo pendiente. Sin confirmar analyze y test de estos cambios.
- 21/12/2026: pendiente: el informe no lee la pestaña BAJAS y sigue proponiendo las 91 altas; BAJAS_GEN_SIMULAR sigue sin pasar a false; resolver los 23 REVISAR (11 desafiliados o traslados, empezando por PASTOR MONTEAGUDO, SOLEDAD, que parece fallo de emparejamiento; 12 altas recientes de la app); despues, boton Plantilla AGS Sur de Sevilla y su contenido.
- 21/12/2026: confirmado: version del script publicada con la correccion de BAJAS y BAJAS en 184 DNI. censo_sync.dart y censo_sync_page.dart (copias .bak_bajasgen): analyzeCensoSync acepta bajasGen (pestaña BAJAS del Provincial) y quita de altasGen a quien ya esta alli (por DNI, o telefono con nombre parecido); la pagina lee bajasGenProvider antes de calcular. analyze limpio y 36 tests en verde. Pendiente probar en pantalla que PROVINCIAL: ALTAS NUEVAS ya no propone las 91.

## Actualizacion 21/12/2026 (cierre del dia: sincronizar censo OK)
- Sincronizar > Censo terminado y comprobado: 17 altas AGS Sur, 15 jubilados, 91 altas Provincial (parados, pestaña BAJAS), 93 bajas Provincial, duplicados de BAJAS limpiados (184 DNI). Script publicado con tryLock 60 s y altasProvincial_ mirando BAJAS. App: espera 5 min por llamada con reintentos, tandas 15/15/10, resumen "ya estaban / sin hacer", tras sincronizar se recalcula y se ve solo lo REVISAR (PDF igual), informe lee BAJAS (bajasGen). analyze limpio, 36 tests en verde.
- Pendiente del censo: CARBALLAR PIÑERO, DAVID (telefono de 8 digitos, corregir y dar de alta); 23 REVISAR (11 desafiliados o traslados, empezando por PASTOR MONTEAGUDO, SOLEDAD; 12 altas recientes app, 8 sin DNI); comprobar relleno de DNI (86) y BAJAS_GEN_SIMULAR; titulo "PROVINCIAL: BAJAS"; selector otra provincia por persona; datos antiguos (31 sin categoria, 79 activos con categoria en blanco, 2 bajas VIRGEN DEL ROCIO, 261 contactos agenda).
- NUEVO, en diseño (sin codigo): boton "Plantilla AGS Sur de Sevilla" en el hub del Censo, debajo de Provincial. Fuente: Google Sheet en Drive (id 1VJxunjoyA07ZwhwEKFDM-71PFcaq_BGdQx6lyhloZ6E), se actualiza con archivos nuevos como el Censo Nuevo. Columnas del archivo: ENTIDAD GESTION, NOMBRE, DNI (enmascarado ***0772**), CATEGORIA RETR. UNIF., ESPECIALIDAD, VINCULACION 2, CENTRO / CENTRO USUAL, N PROF NET (jornada: 67%, 100%...), Total. Las filas de entidad (ej. H.U. VALME) son cabeceras con total.
- Plantilla, lo que se quiere: fichas con nombre y apellidos, DNI codificado, centro, vinculacion y porcentaje de jornada. Destacar si es afiliado: verde si afiliado, gris si no (como las bajas en rosa), en armonia con el resto. Si es afiliado, opcion de ir a su ficha completa. Sincronizada con los dos censos (AGS Sur y Provincial). Boton propio dentro de Sincronizar, entre Censo y Traslados, con el mismo funcionamiento que Sincronizar Censo (carpeta de Drive, informe, simulacion, copia, confirmacion).
- Plantilla, idea de cruce: reutilizar el criterio de traslados (nombre parecido Y 4 digitos centrales del DNI) para decidir si es afiliado.

## Mapa de carpetas de Drive (21/12/2026, manda sobre lo anterior)
- Carpeta principal (solo contenedor: censos, contactos, plantilla y script): 1UL9MFBbRrUUV7giib5FUU3FiBZ13nADI. No se lee desde la app.
- Archivo base de la plantilla AGS Sur (el que se va actualizando): hoja 1VJxunjoyA07ZwhwEKFDM-71PFcaq_BGdQx6lyhloZ6E.
- Subcarpetas donde se sueltan los archivos nuevos (CARPETAS_SYNC en Codigo.gs): censo 1lxtzOJfqr45C61c80AcwObdlnvEpyrQG; traslados 1o01z0o_w0VloyVJipeoM6dkk1wo5d88r; plantilla 184RsaKNuqWuXWqaaNTZM92tO_it7D5NB; opes 1IIg_F8JQVyEcdPzofIOP7HmuLpt3nqTB (futuro); acoplamientos 1IdePESJegIi56FdZYsVVbRvlBIkmR2tw (futuro).
- Hecho: plantilla, opes y acoplamientos añadidos a CARPETAS_SYNC (comprobado con -Pull). Pendiente confirmar version publicada. Error corregido: la clave plantilla NO es la carpeta principal 1UL9MFBb.
- Plantilla AGS Sur, decisiones: afiliado = activo en AGS Sur o Provincial (verde); no afiliado o desafiliado = gris. Quien esta en la plantilla pasa al AGS Sur si estaba en el Provincial, como parado o como otra provincia; jubilados se ignoran sin mirarlos. Jornada = % de contrato (destacar <100%). Cruce como Traslados (nameMatch + 4 digitos centrales del DNI). Boton PLANTILLA AGS SUR DE SEVILLA debajo de Provincial en el hub del Censo, y entrada en Sincronizar entre Censo y Traslados. Orden: (1) pantalla de solo lectura con fichas y boton a la ficha completa, (2) boton en Sincronizar con informe y simulacion, (3) escritura real con copia y confirmacion.
- 21/12/2026: version del script con clave plantilla publicada. Plantilla paso 1 (en prueba): plantilla_page.dart (lee el archivo mas reciente de la carpeta plantilla, cruza con AGS Sur y Provincial solo activos con nameMatch y ventana del DNI, fichas verde/gris, Jornada, filtro y buscador, boton Ver ficha) y boton PLANTILLA AGS SUR DE SEVILLA en census_hub_page.dart (copia .bak_plantilla). Pendiente: probar, paso 2 (entrada en Sincronizar entre Censo y Traslados con informe y simulacion) y paso 3 (altas reales al AGS Sur con copia y confirmacion).

## Plantilla AGS Sur de Sevilla (21/12/2026, manda sobre lo anterior)
- Hecho (analyze y 36 tests en verde): plantilla_page.dart (pantalla de consulta: lee el archivo mas reciente de la carpeta plantilla, cruce nameMatch + ventana DNI con AGS Sur y Provincial solo activos, fichas verde/gris, Jornada, filtros, Ver ficha) y boton en el hub del Censo debajo de Provincial. Prueba con copia del archivo base en la subcarpeta PLANTILLA AGS NUEVA.
- Dato de la prueba: AGS Sur 719 en el censo, 523 en la plantilla. Hay que explicar la diferencia (la plantilla incluye a todos los trabajadores del area).
- Regla: todo activo del AGS Sur debe estar en la plantilla; si no, REVISAR (fin de contrato, traslado de provincia o de censo, o fallo del cruce). Quien esta en la plantilla y solo en el Provincial (activo, parado u otra provincia) pasa AUTOMATICAMENTE al AGS Sur. Jubilados no se miran.
- Pendiente, en orden: (1) filtro "AGS Sur sin plantilla" en la pantalla de consulta con recuento por centro y vinculacion, y filas de plantilla sin DNI legible; (2) entrada "Plantilla AGS Sur de Sevilla" en el menu Sincronizar entre Censo y Traslados (hoy falta); (3) informe de sincronizacion: AUTOMATICO pasan al AGS Sur; REVISAR AGS Sur sin plantilla con motivo (nombre parecido y DNI distinto / DNI igual y nombre distinto / nada coincide); SOLO INFORMA filas sin DNI; (4) escritura real con simulacion, copia y confirmacion. Decision abierta: sacar desempleados del AGS Sur del REVISAR.


## Actualizacion 21/12/2026 (tarde: buscador principal y plantilla)
- Hecho (copias .bak_buscador; falta probar con flutter run): el buscador principal del hub del Censo busca ahora en todos los listados: AGS Sur, Provincial, Provincial No activos (pestaña BAJAS, abre CensusBajaGenPage), Desafiliados, Afiliados otra provincia y Plantilla solo NO afiliados (para no duplicar con AGS Sur y Provincial). Jubilados ya salen dentro de AGS Sur y Provincial (la pantalla Jubilados filtra esas mismas listas). Texto del buscador: "Buscar en todos los listados".
- plantilla_page.dart reescrito: plantillaProvider compartido (se lee y cruza una vez; espera a que carguen los censos), PlantillaItem, PlantillaData y PlantillaTile publicos, plantillaMatches (todas las palabras en cualquier orden sobre nombre, centro, categoria, vinculacion y DNI enmascarado). La pantalla Plantilla mantiene buscador y filtros Todos / Afiliados / No afiliados, con contador y boton Reintentar.
- Si la plantilla falla se queda cacheado el error hasta pulsar Reintentar (pantalla Plantilla o aviso en el buscador del hub). Si se edita una ficha del censo, el cruce de la plantilla no se recalcula hasta reiniciar la app (mejora posible: invalidar plantillaProvider al guardar).
- Sin commit todavia: plantilla_page.dart y census_hub_page.dart.
- Siguiente, en orden: (1) probar el buscador (por ejemplo apellidos en otro orden, un no afiliado de plantilla, un No activo del Provincial); (2) diferencia entre censos (AGS Sur 719 en el censo, 523 en la plantilla): filtro "AGS Sur sin plantilla" con recuento por centro y vinculacion y filas de plantilla sin DNI legible; (3) entrada "Plantilla AGS Sur de Sevilla" en el menu Sincronizar entre Censo y Traslados; (4) informe de sincronizacion (AUTOMATICO pasan al AGS Sur; REVISAR AGS Sur sin plantilla con motivo; SOLO INFORMA filas sin DNI); (5) escritura real con simulacion, copia y confirmacion. Decision abierta: sacar desempleados del AGS Sur del REVISAR.
- Pendiente general: limpiar el inicio desfasado de estado.md (Pendiente por prioridad, Entorno con Scripts.txt, Reglas "solo simulacion"), resubir CLAUDE.md al proyecto, CARBALLAR PIÑERO (telefono de 8 digitos), 23 REVISAR, BAJAS_GEN_SIMULAR a false.
- 21/12/2026 (buscador, jubilados): en el buscador principal del hub los jubilados ya no salen dentro de AGS Sur ni de Provincial: tienen sus propias secciones "Jubilados · AGS Sur" y "Jubilados · Provincia" (copias .bak_jubilados). census_tile.dart: etiqueta naranja JUBILADO (esJubilado) que sustituye a BAJA; tambien se ve en la pantalla Jubilados. Plantilla (solo no afiliados) confirmada por el usuario como correcta. Pendiente de probar con flutter run.

## Actualizacion 21/12/2026 (aviso de version nueva: web y Android)
- Hecho (falta probar; copias .bak_version de app.dart y firebase.json): lib\app\update_gate.dart (UpdateGate, envuelve la app en app.dart), lib\app\build_info.dart (kBuildNumber), web\app_version.json ({build, apkUrl}) y tools\subir_version.ps1. firebase.json: no-cache tambien para .bin (ya lo tenia para html, js y json).
- Funcionamiento: web y Android consultan app_version.json al arrancar, cada 5 min y al volver a la app. Si build > kBuildNumber sale una barra arriba. Web: "Actualizar" recarga; recarga sola tras 10 min sin tocar nada. Android: "Descargar" abre el APK de Drive (uc?export=download&id=1enALjm3R3TXWRPozj2ERZrLVE1MbwGZ8). Windows queda fuera. Android lee https://delegado-hub-csif.web.app/app_version.json.
- Procedimiento de publicacion: git pull; .\tools\subir_version.ps1 (sube +1 en pubspec, build_info y app_version.json); compilar APK; subirlo a Drive con Administrar versiones (el enlace no cambia); compilar web y desplegar AL FINAL; git add, commit, push. En el portatil igual (git pull antes para no pisar el numero).
- Los moviles con el APK antiguo no tienen el aviso: hay que instalar a mano una vez la primera version con UpdateGate (build 1). La siguiente publicacion ya avisa.
- 21/12/2026: aviso de version nueva probado en web (Chrome, simulando build 2): sale la barra "Hay una version nueva". En flutter run -d chrome salen dos avisos de debug (RenderBox was not laid out, didChangeViewFocus) solo al arrancar, sin efecto visible. app_version.json devuelto a build 1. Pendiente: probar en el APK (instalar a mano la primera version con UpdateGate) y en la web publicada.
## Actualizacion 21/12/2026 (name_match)
- Hecho: lib\features\census\name_match.dart (nameLevel: NO / DUDOSO / PROBABLE / IGUAL; nameMatch 0/1/2 con dudoso = 0; nameWords, nameTokens) y test\name_match_test.dart. traslados_matcher.dart (copia .bak_namematch) ya no define nameMatch ni nameTokens: los reexporta, así que censo_sync.dart y plantilla_page.dart no cambian. 43 tests en verde.
- Reglas: partículas fuera (DE, DEL, LA, LAS, LOS, EL, Y, E, I, DA, DAS, DO, DOS, VAN, VON; SAN, SANTA y SANTOS se mantienen); orden indiferente; M/MA = MARIA si hay otra palabra; FCO/FRAN/PACO/CURRO = FRANCISCO y otros diminutivos; Mohamed y variantes. Erratas solo en palabras de 5 letras o más (Levenshtein ≤1 en 5-8 y ≤2 en 9 o más, y Jaro-Winkler ≥ 0,92). No son erratas: MARIA/MARTA/MARINA/MARISA ni el cambio de A/O final (MANUEL/MANUELA).
- Decisión con DNI4 coincidente: IGUAL y PROBABLE actúan solos (en Traslados PROBABLE sigue como partial); IGUAL gana al PROBABLE; empate de nivel = ambigua, a revisar. DUDOSO no casa (aún sin pista en pantalla). Sin DNI4 coincidente, nunca hay emparejamiento.
- Pendiente: medir con Censo_Provincial_17_12_2026.xlsx y Plantilla_AGS_Sur_de_Sevilla.xlsx (casan / dudosos / ambiguos); pista "¿es esta fila?" para los DUDOSO; decidir si Plantilla y Sincronizar usan nameLevel (hoy usan nameMatch).
Con el cambio de name_match hemos pasado de 523 afiliados a 581. Pero nose cuales si hay dudosos deberian aparecer en algun sitio para verificarlos y sacar listado. 
A parte otro punto de verificacion, es la categorias, e incluso el servicio.
## Actualizacion 21/12/2026 (name_match: algoritmo por apellidos y nombres de pila)
- Hecho (analyze y test en verde): lib\features\census\name_match.dart reescrito (copias .bak_algoritmo2 de name_match.dart, test\name_match_test.dart y plantilla_page.dart; .bak_export de traslados_matcher.dart). nameLevel(a, b, {aRecortado, bRecortado}) y nameMatch (0/1/2, dudoso = 0). traslados_matcher.dart los reexporta, incluido el contador nameMatchSinComa. plantilla_page.dart llama a nameMatch(p.name, r.name, bRecortado: true).
- Reglas: formato APELLIDOS, NOMBRE (se corta por la primera coma). Particulas (DE, DEL, LA, LAS, LOS, EL, Y, E, I, DA, DAS, DO, DOS, VAN, VON) ignoradas en cualquier posicion; SAN, SANTA y SANTOS no. Apellidos: en orden (1 con 1, 2 con 2), sin fundir repetidos (AGUILAR AGUILAR = dos); otro orden o un apellido sin pareja = NO; un solo apellido de verdad o errata dudosa (GILAVER/GILABERT) = DUDOSO. Nombres de pila: mismos y en orden = IGUAL; un nombre de menos, inicial (CARMEN V), errata clara, recorte o MARIA inicial ausente (ELENA / MARIA ELENA, M CARMEN / CARMEN) = PROBABLE; mismos nombres en otro orden (ELENA MARIA / MARIA ELENA) = DUDOSO; un nombre sin pareja (OLGA / MARIA ELENA) = NO. Erratas solo en palabras de 5 letras o mas (Levenshtein <=1 en 5-8 y <=2 en 9 o mas, Jaro-Winkler >=0,92); MARIA/MARTA/MARINA/MARISA y el cambio de A/O final (MANUEL/MANUELA) no son erratas. Diminutivos y abreviaturas: FCO, FRAN, PACO, CURRO, PEPE, LOLA, NACHO, CHARO, CONCHI, MANOLO, M/MA = MARIA, Mohamed y variantes.
- Recorte: la plantilla trae el campo del nombre de pila cortado a 10 caracteres (MARIA ISAB, JOSE ANTON). Solo se aplica al lado marcado como recortado (la plantilla), solo al ultimo nombre y solo si el campo mide 10: PROBABLE. Si la palabra cortada es un nombre completo corriente (MAR, JOSE, ANA...; lista _completos) = DUDOSO.
- Decision con DNI4 coincidente: IGUAL y PROBABLE actuan solos (en Traslados PROBABLE sigue como partial); IGUAL gana al PROBABLE; empate de nivel = ambigua, a revisar; DUDOSO no casa. Sin DNI4 coincidente nunca hay emparejamiento. DNI4 siempre en los caracteres 4 a 7 (plantilla ***9999**; censo DNI y NIE), nunca se cruzan posiciones.
- Datos: todos los nombres del censo (6.301) y de la plantilla (6.043) llevan coma. Un nombre sin coma usa el metodo antiguo y suma a nameMatchSinComa (todavia no se muestra en pantalla).
- Medicion con Censo_Provincial_17_12_2026.xlsx y Plantilla_AGS_Sur_de_Sevilla.xlsx (en Python, mismas reglas): 2.908 sin candidato DNI4, 2.551 NO, 534 IGUAL, 48 PROBABLE, 3 DUDOSO (GONZALEZ GOMEZ Encarnacion Pilar / Pilar Encarnacion; RUEDA GILAVER / GILABERT Elisa; DURAN HIDALGO Isabel Mar / Maria), 0 ambiguas. El nameMatch antiguo daba 517 coincidencias; ahora 582.
- Efecto: Plantilla, Traslados y Sincronizar > Censo (censo_sync.dart, lineas 263 y 429) usan nameMatch. Sincronizar > Censo lo usa sin DNI4: comprobar que sus cifras de REVISAR no cambian de forma rara. Los DUDOSO no se ven en pantalla (en Plantilla salen como no afiliado).
- Siguiente: (1) ver los dudosos en la app: filtro "A revisar" en la pantalla Plantilla con la persona de la plantilla y el candidato del censo lado a lado y boton Ver ficha (propuesta, sin confirmar; necesita volcar plantilla_page.dart); (2) aviso en pantalla si nameMatchSinComa > 0; (3) lo anterior de Plantilla: filtro "AGS Sur sin plantilla", entrada en Sincronizar, informe y escritura real.
- Para seguir en otro chat: pedir primero el comando de contexto del inicio de chat.
## Actualizacion 22/12/2026 (plantilla: A revisar)
- Bloque A revisar: plantilla_revisar_page.dart existe=True; boton enlazado en plantilla_page.dart=True. Marcar Si/No y Confirmar, todavia sin guardar. El usuario no ve el boton (en revision).
- Pedido: PDF del listado en Plantilla (como en los censos) y entrada de Plantilla en Sincronizar para actualizar con un archivo nuevo.
- Pendiente despues: guardar decisiones en pestana REVISION PLANTILLA (hoja AGS Sur) con Apps Script.

- 22/12/2026: boton A revisar en blanco (antes no se veia sobre la cabecera). Listado PDF en Plantilla (respeta filtro y busqueda) y en A revisar (plantilla_pdf.dart). Pendiente de probar. Siguiente: entrada Plantilla en Sincronizar.

- 22/12/2026: el boton A revisar pasa a llamarse Revisar (tambien el titulo de su pantalla y del PDF).

- 22/12/2026: Revisar mostraba 182 casos con gente sin relacion. Criterio corregido: solo mismo DNI con nombre dudoso, mas afiliados por nombre probable (quitados 'algun apellido' y 'DNI distinto'). Pendiente comprobar la cifra.

- 22/12/2026: Revisar comprobado por el usuario: coinciden todos salvo dos (marcar No). Anadido boton Marcar todos. Siguiente: guardar las decisiones en la pestana REVISION PLANTILLA y que cuenten como afiliado / no afiliado.

## Resumen 22/12/2026 (Plantilla AGS Sur, manda sobre lo anterior)
- Pantalla Plantilla: 588 afiliados (dato del usuario). Boton Revisar en blanco (casos con mismo DNI: nombre dudoso y afiliados por nombre probable), Ver ficha, Es afiliado / No es afiliado, Marcar todos y Confirmar. Listado PDF en Plantilla y en Revisar.
- Confirmar TODAVIA NO GUARDA: solo informa. Las marcas se pierden al salir.
- Fallo visto: dos dudosos sin relacion (una sola palabra comun). Algunos nombres del censo vienen sin coma y name_match usa el metodo antiguo (bolsa de palabras), sin exigir orden de apellidos; afecta tambien al cruce de afiliados. En Revisar se exigen ahora 2 palabras comunes en esos casos (filtro aplicado en esta ejecucion: True).
- Pendiente, en orden: (1) comprobar Revisar; (2) guardar decisiones en la pestana REVISION PLANTILLA (hoja AGS Sur) con Apps Script (accion nueva en doPost, simulacion y copia) y que cuenten como afiliado / no afiliado; (3) paso al AGS Sur de quien solo esta en el Provincial, con simulacion, copia y confirmacion; (4) entrada Plantilla en Sincronizar, entre Censo y Traslados, con informe y PDF; (5) contar cuantos nombres de nuestros censos no tienen coma y decidir como compararlos; (6) AGS Sur sin plantilla.
- Sin commit: name_match.dart, su test y los cambios de plantilla de hoy.

- 22/12/2026: guardado de Revisar, paso 1 (Apps Script): funciones en Recuperar.gs=True; acciones en doPost=True (pestana REVISION PLANTILLA, simulacion por defecto y copia antes de escribir). Falta confirmar version publicada. Siguiente: la app guarda con Confirmar y lee las decisiones (Si = verde con Ver ficha).

- 22/12/2026: guardado de Revisar, paso 2 (app): Confirmar guarda en REVISION PLANTILLA y el cruce aplica las decisiones (SI = afiliado con ficha, NO = no afiliado, no se vuelven a preguntar). Pendiente probar.
- Al cambiar el archivo de plantilla: la lista ya se actualiza sola. Sin hacer: pasar al AGS Sur los que solo estan en el Provincial, y los de AGS Sur que ya no esten en la plantilla. Decision abierta: confirmarlos uno a uno (recomendado) o automatico.

- 22/12/2026 (regla, manda sobre 'desafiliados solo aviso'): los desafiliados que salgan en la Plantilla se ignoran (no se recuperan, no se cuentan, no se avisan); solo se comprueban para no crear ficha nueva.

## Cierre 22/12/2026 (Plantilla)
- Apps Script paso al AGS Sur: activarAgs_ en Recuperar.gs=True; accion activarAgs en doPost=True. ACTIVAR_SIMULAR = true (solo simula). Falta confirmar version publicada.
- Hace: reactiva bajas y desempleados del AGS Sur y pasa al AGS Sur a quien solo esta en el Provincial; centro de la plantilla. Desafiliados y jubilados se ignoran. A revisar: centro no reconocido, otra provincia, No activos del Provincial, no encontrado.
- Siguiente: (1) app: Sincronizar > Plantilla (entre Censo y Traslados) que envie los afiliados a activarAgs en simulacion, cruzando tambien con los inactivos; (2) tabla de equivalencias de centros con lo que salga sin reconocer; (3) recuperar de No activos del Provincial; (4) probar guardado de Revisar y nombres cambiados si no se ha hecho; (5) AGS Sur que ya no esta en la plantilla; (6) Sincronizar Censo: freno de bajas y recuperar a quien reaparece.

- 22/12/2026: boton Copiar centros en Plantilla (centros de la plantilla, personas y coincidencia, mas nuestra lista) para hacer la tabla de equivalencias. Siguiente: tabla de centros y Sincronizar > Plantilla.

- 22/12/2026: boton Sin plantilla en Censo AGS Sur (plantilla_faltan_page.dart): activos que no casan con ningun afiliado de la plantilla, con PDF. Solo consulta. Pendiente de probar.

- 22/12/2026: el boton Sin plantilla pasa a llamarse No en Plantilla (tambien el titulo de la pantalla y del PDF).

- 22/12/2026: el PDF de No en Plantilla lleva la columna Nueva ubicacion (vacia) en vez de Estado.

- 22/12/2026: Sincronizar > Plantilla (plantilla_sync_page.dart, activarAgsProxy): marcar/desmarcar, simulacion, confirmacion y PDF de lo que revisar. Script con ACTIVAR_SIMULAR = true. Pendiente de probar.

- 22/12/2026: tabla de equivalencias de centros (plantilla_centros.dart) aplicada en Sincronizar > Plantilla; quitado el boton Copiar centros. Siguiente: probar cifras en simulacion, ACTIVAR_SIMULAR = false con una persona, y recuperar de No activos del Provincial.

- 22/12/2026: Revisar > Confirmar guarda y pasa al AGS Sur (plantilla_pasar.dart), con Desmarcar todos. Quitado Sincronizar > Plantilla hasta hacerlo con seleccion de archivo. Script en ACTIVAR_SIMULAR = true. Pendiente probar.

- 22/12/2026: Revisar muestra el listado de quienes pasan al AGS Sur (situacion y centro actual -> plantilla) con PDF. Pendiente comprobar los 64.

## REGLA MUY IMPORTANTE (22/12/2026, Plantilla)
- Quien esta en la Plantilla y solo en el Provincial, y cumple las MISMAS condiciones de cruce que los de Plantilla con AGS Sur (4 digitos del DNI y nombre igual o probable; dudoso solo si se confirma en Revisar), TIENE QUE PASAR AL AGS SUR.
- Antes de pasarlo se comprueba que no este ya en AGS Sur (DNI o telefono). Desafiliados y jubilados se ignoran.
- Pendiente: comprobar con la simulacion que los 64 cumplen la regla.

- 22/12/2026: Revisar junta dudas y los que pasan al AGS Sur en tarjetas iguales (Ver ficha, Es/No afiliado), numero y PDF conjuntos. Script aun en simulacion. Siguiente: probar, cambios de centro y escritura real.

- 22/12/2026: Revisar: nada marcado por defecto, Marcar/Desmarcar todos sobre todas las tarjetas y solo pasan al AGS Sur los marcados como afiliado. Pendiente probar.

- 22/12/2026: regla: quien esta en la Plantilla entra en AGS Sur aunque el centro no se reconozca (activarAgs_ usa el nombre de la plantilla). Servicios centrales = SERV. CENTRALES. Simulacion previa: 64 candidatos, 62 del Provincial, 1 reactivado, 1 a revisar.

- 22/12/2026: Sincronizar > Plantilla repuesto: lista la carpeta de Drive, compara con el archivo anterior (entran, ya no estan, cambian), PDF y Actualizar plantilla. Probado el paso real al AGS Sur con 1 persona (ALCAIDE). Pendiente probar esta pantalla.

## Actualizacion 22/12/2026 (plantilla: hoja base y fluidez)
- Hoja base de la plantilla: 1VJxunjoyA07ZwhwEKFDM-71PFcaq_BGdQx6lyhloZ6E. Sincronizar > Plantilla compara el archivo de Drive contra ella y "Actualizar plantilla" la sobrescribe (sin copia; lo de Revisar no se pierde).
- Apps Script: plantillaBase_ y actualizarPlantillaBase_ en Codigo.gs, acciones plantillaBase y actualizarPlantilla en doPost. Simulacion correcta (6057 filas).
- App: lee la plantilla de la hoja base; censos en paralelo, refresco cada 5 min, cruce por tandas; ante unauthorized_client borra la sesion y la vuelve a pedir, y muestra los dos errores.
- Probado en Windows: parece ir bien, en seguimiento. Sincronizar > Plantilla muestra 0/0/0 con la copia de la base (correcto).
- Pendiente: probar "Actualizar plantilla" con un archivo que tenga cambios y que Revisar no vuelva a pedir lo ya guardado.
- 22/12/2026: prueba de Actualizar plantilla con 5 filas inventadas (nombres PRUEBA ...). Quitarlas del archivo y volver a actualizar al terminar.
- 22/12/2026: prueba de Actualizar plantilla con 5 filas inventadas (nombres PRUEBA ...). Quitarlas del archivo y volver a actualizar al terminar.
- 22/12/2026: Sincronizar > Plantilla probado y correcto. El usuario pide paso al AGS Sur real y automatico, sin simulacro. Siguiente: revisar activarAgs_ y plantilla_pasar.dart.
- 22/12/2026: regla nueva: Actualizar plantilla pasa solo al AGS Sur a los que casan con seguridad (sin marcar ni simulacion); dudosos en Revisar. App cambiada (copias .bak_auto). Siguiente: ACTIVAR_SIMULAR = false en Recuperar.gs, publicar version y ejecutar.
- 22/12/2026: ACTIVAR_SIMULAR = false y version del script publicada: el paso al AGS Sur ya escribe de verdad. Siguiente: ejecutar Actualizar plantilla y revisar el resultado.
- 22/12/2026: nueva tarea: (1) confirmar que Traslados usa el mismo cruce de nombres que Plantilla; (2) implantar OPE con el mismo sistema que Traslados (carpeta opes 1IIg_F8JQVyEcdPzofIOP7HmuLpt3nqTB). Plantilla funciona distinto.
- 22/12/2026: comprobado que Traslados usa el mismo cruce (name_match) que Plantilla. Falta poder confirmar los dudosos (propuesta: apartado Revisar para Traslados y OPE). Siguiente: ver un archivo de ejemplo de OPE y disenar.
- 22/12/2026: OPE: ope_reader.dart y TrasladosPage(ope: true), carpeta opes, mismo cruce y grupos que Traslados, sin escribir. Columnas DNI/NIE, Candidato, Centro (destino adjudicado). Siguiente: boton OPE en Sincronizar.
- 22/12/2026: correccion: el primer bloque OPE no cambio traslados_page.dart (nombre de funcion 'R' en conflicto con PowerShell). Aplicado ahora. Siguiente: boton OPE en Sincronizar.
- 22/12/2026: OPEs activado en el menu Sincronizar (solo consulta). Siguiente: probar con un archivo de la carpeta opes y revisar centros sin reconocer.
- 22/12/2026: regla: en OPE y Traslados solo se muestran como dudosos los de mismo DNI (4 cifras) y los dos apellidos iguales. En OPE se ocultan destinos de otra provincia.

- 22/12/2026: boton REALIZAR SINCRONIZACION en Traslados y OPE (traslados_aplicar.dart, trasladosAplicar_ en Recuperar.gs, paso 'traslados' de syncCenso): simula, confirma, copia y aplica; parciales, desempleados y centros sin tabla quedan pendientes. Sin probar.
- 22/12/2026: en Traslados y OPE el boton REALIZAR SINCRONIZACION va al final, debajo de todos los apartados.
- 22/12/2026: marca de listado sincronizado en Traslados y OPE (marcaSync_ y marcasSync_ en el script): check verde, fecha, pendientes y aviso antes de repetir. Sin probar.
- 22/12/2026: los pendientes de Traslados y OPE muestran tipo de cambio, centro de origen y destino y vinculacion.
- 22/12/2026: en Traslados y OPE los pendientes (parcial, dudoso, desempleado, dos destinos, centro sin tabla) tienen 'Resolver y aplicar' persona a persona. Sin probar.

- 22/12/2026: boton Actualizar junto a cerrar sesion (app_reload.dart): web recarga la pagina, APK y Windows vuelven a leer los datos sin cerrar sesion. Web: si al abrir hay version nueva se recarga sola (una vez por version); quitada la recarga por inactividad. firebase.json: no-cache para todo. Copias .bak_actualizar. Pendiente probar. Despues: guardado en segundo plano, en cola, escribiendo solo los campos cambiados.

- 22/12/2026: boton Actualizar probado OK en Windows (dato nuevo sin cerrar sesion). Pendiente comprobar la recarga de la web al publicar. Siguiente: disenar guardado en cola, solo campos cambiados.

- 22/12/2026: Guardar cambios en cola en segundo plano (save_queue.dart, save_alert.dart): la ficha se cierra al momento, sin indicador; si falla, pop up con Ir a la ficha y los cambios puestos. Sin DNI se comprueba nombre y telefono antes de escribir. Copias .bak_cola. Pendiente probar. La barra de version nueva aun no espera a la cola.

- 22/12/2026: guardado en cola probado OK en Windows (guardar, fallo sin internet, pop up, Ir a la ficha y reintento). Pendiente: que la barra de version nueva espere a la cola; commit.

- 22/12/2026: Difusion aparcada. Siguiente: listados PDF con logo y colores CSIF.

- 22/12/2026: PDF con logo y colores CSIF (pdf_style.dart) en censos, Plantilla, Sincronizar censo y Grupos. Copias .bak_pdfcsif. Pendiente ver un PDF.

- 22/12/2026: Android: ventana 'Hay una nueva version' con descarga e instalacion (ota_update). La barra web espera a la cola. Copias .bak_ota. Pendiente: comparar debug.keystore entre los dos PCs, compilar APK y probar.

- 22/12/2026: build.gradle.kts con core library desugaring (lo pide ota_update). Copia .bak_desugar.

- 22/12/2026: enlace del APK cambiado al archivo 1a_KLw-ZKtXfxtHGoXqHqCgexv_kpu5Zl. Nuevo tools\publicar.ps1 (version, APK, Drive, comprobacion, web, Windows y Git). Pendiente probar.

- 22/12/2026: CLAUDE.md: la compilacion completa es .\tools\publicar.ps1 (sustituye al comando largo).

- 23/12/2026: publicar.ps1 copia el APK a la unidad de Drive (H:\Mi unidad\Agsss App\app-release.apk) y Drive lo sube solo (copia .bak_drive). Pendiente probar en la proxima publicacion.
