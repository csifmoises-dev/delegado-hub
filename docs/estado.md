# Estado

## Proyecto
App de difusión de mensajes para delegados de CSIF (AGS Sur de Sevilla). Flutter (Windows + Android), Firebase en la UE, Telegram (bot en canales) y WhatsApp semiautomático. Reglas completas en CLAUDE.md.

## Entorno
- Windows 11, VS Code, carpeta del proyecto: C:\Programacion\GrupoDifusion\delegado_hub
- Instalados: Git, Flutter 3.50.1, Android Studio, Visual Studio, Node.js, firebase-tools, flutterfire_cli.
- Modo desarrollador de Windows activado.
- Firebase: proyecto delegado-hub-csif (Auth correo/contraseña y Firestore en Europa). Segunda cuenta añadida como Propietario.
- Bot de Telegram creado (token fuera del código y de Git). Chat ID de pruebas en docs/ideas.md.

## Hecho
- Tema y logo CSIF (verde #085828, verde logo #187040, magenta #DE0C7E, fondo #EAF4EE), en lib/app/theme/.
- Firebase conectado en Windows (lib/core/firebase/).
- Reglas de Firestore publicadas (users, categories, contacts, groups, history).
- Login con roles Master y Delegado (lib/features/users/), con pantalla de entrada según rol.
- Usuario Master creado y funcionando (documento en users/{uid} con role, name, email).
- Commits en Git hasta "Login con roles Master y Delegado".

## Siguiente paso
Paso 18: detectar nombres duplicados en centros, puestos, etiquetas y situaciones (H. VALME / HAR. LEBRIJA...) y unificarlos. Después: crear grupos y subir a Firebase solo datos de prueba.
Hecho paso 17: importar CSV en local funciona (11 etiquetas, 82 centros, 106 puestos, 31 situaciones).

## Estructura de archivos creados
- lib/main.dart, lib/app/ (app.dart, auth_gate.dart, home_page.dart, theme/)
- lib/core/firebase/ (firebase_init.dart, firebase_options.dart)
- lib/features/users/ (user_role, app_user, auth_repository, auth_providers, login_page)
- firebase.json y firestore.rules en la raíz

## Pendiente / ideas
- Botón "He olvidado mi contraseña" en el login.
- Probar en Android (móvil con cable USB).
- Datos reales solo cuando el delegado de protección de datos de CSIF dé el visto bueno.
- Fase 2: programar envíos (Cloud Functions, plan Blaze con tope de gasto).

## Cómo retomar en otra sesión
Pega este archivo al principio de la conversación nueva y di: "Continuamos".