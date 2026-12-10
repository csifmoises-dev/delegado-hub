import json, firebase_admin
from firebase_admin import credentials, firestore
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
for d in firestore.client().collection(C['coleccion_grupos']).stream():
    x = d.to_dict()
    print(d.id, '|', x.get('name'), '|', x.get('categories'), '|', x.get('telegramChatId'), '|', x.get('inviteLink'))
