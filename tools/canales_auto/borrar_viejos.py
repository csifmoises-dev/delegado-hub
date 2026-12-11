import json, firebase_admin
from firebase_admin import credentials, firestore
VIEJOS = ["TCAE","TMEI","Técnico/a Intermedio/a en PRL","Técnico/a Superior PRL - Ergonomía y Psicosociología Aplicada","Técnico/a Superior PRL - Higiene Industrial","Técnico/a Superior PRL - Seguridad en el Trabajo","Enfermero/a Especialista en Salud Mental","Enfermero/a Especialista Familiar y Comunitaria","Enfermero/a Especialista Obstétrico-Ginecológica (Matrón/a)","Enfermero/a Especialista Pediátrica","Epidemiólogo/a de Atención Primaria","Farmacéutico/a de Atención Primaria","Médico/a de Familia","Médico/a de Familia en Unidades de Urgencia Hospitalaria / Servicios de Cuidados Críticos y Urgencias (SCCU)"]
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
col = firestore.client().collection(C['coleccion_grupos'])
for d in list(col.stream()):
    x = d.to_dict()
    if x.get('name') in VIEJOS:
        if x.get('telegramChatId'):
            print("SALTO (tiene canal):", d.id, x.get('name'))
        else:
            d.reference.delete()
            print("BORRADO:", d.id, x.get('name'))
print("TOTAL ahora:", len(list(col.stream())))
