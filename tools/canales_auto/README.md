# canales_auto
Crea un canal de Telegram por grupo (mismo nombre), añade el bot como admin y guarda
telegramChatId e inviteLink en Firestore. Solo toca esos dos campos.

## Uso (desde esta carpeta)
pip install -r requirements.txt
python crear_canales.py --max 100                      # simulacro
python crear_canales.py --crear --solo "NOMBRE" --max 1 # prueba con uno
python crear_canales.py --crear --max 10                # tandas de 10

## Archivos
- config.json: api_id, api_hash, bot_username, service_account, coleccion_grupos (fuera de Git)
- secrets/: poner aquí el JSON de cuenta de servicio de Firebase (fuera de Git)
- sesion.session: equivale a una contraseña de Telegram (fuera de Git)
- progreso.json: lo ya creado, permite retomar sin duplicar (fuera de Git)