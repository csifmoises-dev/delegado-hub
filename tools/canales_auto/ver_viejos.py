import json, firebase_admin
from firebase_admin import credentials, firestore
VIEJOS = ["TCAE","TMEI","Técnico/a Intermedio/a en PRL","Técnico/a Superior PRL - Ergonomía y Psicosociología Aplicada","Técnico/a Superior PRL - Higiene Industrial","Técnico/a Superior PRL - Seguridad en el Trabajo","Enfermero/a Especialista en Salud Mental","Enfermero/a Especialista Familiar y Comunitaria","Enfermero/a Especialista Obstétrico-Ginecológica (Matrón/a)","Enfermero/a Especialista Pediátrica","Epidemiólogo/a de Atención Primaria","Farmacéutico/a de Atención Primaria","Médico/a de Familia","Médico/a de Familia en Unidades de Urgencia Hospitalaria / Servicios de Cuidados Críticos y Urgencias (SCCU)"]
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
docs = list(firestore.client().collection(C['coleccion_grupos']).stream())
print("TOTAL en Firestore:", len(docs))
for d in docs:
    n = d.to_dict().get('name')
    if n in VIEJOS: print("SIGUE EXISTIENDO:", d.id, n)
