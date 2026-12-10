import json, firebase_admin
from firebase_admin import credentials, firestore
M = {
 "5rq1MYrt1awPKcPt1sWx": "Técnico/a Superior en Prevención de Riesgos Laborales-Higiene Industrial",
 "LtQeV2SDOdD2UmqqvGOd": "Técnico/a Superior en Prevención de Riesgos Laborales-Ergonomía y Psicosociología Aplicada",
 "NTSkLPiPZxwYW7316EeR": "Técnico/a Superior en Prevención de Riesgos Laborales-Seguridad en el Trabajo",
 "RxxuUn7uKt8adLwT24bj": "Técnico/a Intermedio/a en Prevención de Riesgos Laborales",
 "95DK1svZDrtiwinnDSQG": "Enfermero/a Especialista en Enfermería Obstétrico-Ginecológica (Matrón/a)",
 "EdoVJUHOJun50d2LAuDs": "Enfermero/a Especialista en Enfermería de Salud Mental",
 "JVx4Wbgsn1sK23N2TXJt": "Enfermero/a Especialista en Enfermería familiar y comunitaria",
 "LufiamwJ5lGv1x73xxLV": "Enfermero/a Especialista en Enfermería Pediátrica",
 "BfTIZOuD5ViNKBkq1Ecy": "Epidemiólogo/a Atención Primaria",
 "Jc5BrBGamrJsiTORlGFm": "Farmacéutico Atención Primaria",
 "NH02fM9ceAf1NmNDrFkf": "Médico/a Familia",
 "PI8clAQIUEhNwXolha7f": "Técnico/a Especialista en Mantenimiento de Edificios e Instalaciones Industriales",
 "2Echd13AnMWtgrY7M0JR": "Personal de oficio Peluquero/a",
}
C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
col = firestore.client().collection(C['coleccion_grupos'])
for i, n in M.items():
    col.document(i).update({"name": n, "categories": [n]})
    print("OK", i, "->", n)
