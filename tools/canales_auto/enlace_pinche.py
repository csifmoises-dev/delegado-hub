import json, firebase_admin
from firebase_admin import credentials, firestore
from telethon.sync import TelegramClient
from telethon.tl.functions.messages import ExportChatInviteRequest
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
r = firestore.client().collection(C['coleccion_grupos']).document("6b1VtJ1LXAcaA7sPraV8")
chat = int(r.get().to_dict()['telegramChatId'])
with TelegramClient('sesion', C['api_id'], C['api_hash']) as tg:
    tg.get_dialogs()
    ent = tg.get_entity(chat)
    enlace = tg(ExportChatInviteRequest(ent)).link
r.update({"inviteLink": enlace})
print(r.get().to_dict())
