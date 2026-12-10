import json, firebase_admin
from firebase_admin import credentials, firestore
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
col = firestore.client().collection(C['coleccion_grupos'])
for i in ["6zsnkCUn0ACTIGAD8WoT", "Op44jNrune1GW4Jt6ICf"]:
    col.document(i).delete()
    print("BORRADO", i)
