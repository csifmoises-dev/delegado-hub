import json, firebase_admin
from firebase_admin import credentials, firestore
NUEVO = "Técnico/a en Cuidados Auxiliares de Enfermería"
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
r = firestore.client().collection(C['coleccion_grupos']).document("Op44jNrune1GW4Jt6ICf")
r.update({"name": NUEVO, "categories": [NUEVO]})
print(r.get().to_dict())
