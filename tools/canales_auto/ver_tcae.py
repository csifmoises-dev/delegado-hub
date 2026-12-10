import json, firebase_admin
from firebase_admin import credentials, firestore
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
for d in firestore.client().collection(C['coleccion_grupos']).stream():
    x = d.to_dict()
    if 'tcae' in str(x.get('name', '')).lower() or 'auxiliar' in str(x.get('name', '')).lower():
        print(d.id, json.dumps(x, ensure_ascii=False, default=str))
