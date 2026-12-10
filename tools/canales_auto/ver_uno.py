import json, firebase_admin
from firebase_admin import credentials, firestore
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
x = firestore.client().collection(C['coleccion_grupos']).document("NH02fM9ceAf1NmNDrFkf").get().to_dict()
print(ascii(x))
