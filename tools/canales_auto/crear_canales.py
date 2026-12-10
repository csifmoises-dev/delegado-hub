import json, sys, time, re, unicodedata
import firebase_admin
from firebase_admin import credentials, firestore

APLICAR = '--aplicar' in sys.argv

REALES = [
 'FEA Alergología', 'FEA Anatomía Patológica', 'FEA Anestesiología y Reanimación',
 'FEA Angiología y Cirugía Vascular', 'FEA Aparato Digestivo', 'FEA Cardiología',
 'FEA Cirugía Cardiovascular', 'FEA Cirugía General y Aparato Digestivo',
 'FEA Cirugía Oral y Maxilofacial', 'FEA Cirugía Ortopédica y Traumatología',
 'FEA Cirugía Pediátrica', 'FEA Cirugía Plástica, Estética y Reparadora',
 'FEA Cirugía Torácica', 'FEA Dermatología Médico Quirúrgica y Venerología',
 'FEA Endocrinología y Nutrición', 'FEA Farmacia Hospitalaria',
 'FEA Farmacología Clínica', 'FEA Hematología y Hemoterapia', 'FEA Inmunología',
 'FEA Laboratorio Clínico', 'FEA Medicina Física y Rehabilitación',
 'FEA Medicina Intensiva', 'FEA Medicina Interna', 'FEA Medicina Nuclear',
 'FEA Medicina Preventiva', 'FEA Microbiología y Parasitología', 'FEA Nefrología',
 'FEA Neumología', 'FEA Neurocirugía', 'FEA Neurofisiología Clínica', 'FEA Neurología',
 'FEA Obstetricia y Ginecología', 'FEA Oftalmología', 'FEA Oncología Médica',
 'FEA Oncología Radioterápica', 'FEA Otorrinolaringología', 'FEA Pediatría',
 'FEA Psicología Clínica', 'FEA Psiquiatría', 'FEA Radio Farmacia',
 'FEA Radiodiagnóstico', 'FEA Radiofísica Hospitalaria', 'FEA Reumatología',
 'FEA Urología', 'Medicina de recursos avanzados de cuidados paliativos',
 'Médico/a de Admisión y Documentación Clínica', 'Medico/a del Trabajo',
 'Médico/a Familia', 'Odonto-estomatólogo/a de Atención Primaria',
 'Pediatra de Atención Primaria', 'Epidemiólogo/a Atención Primaria',
 'Farmacéutico Atención Primaria',
 'Técnico/a Superior en Nutrición y Control de Alimentos', 'Veterinario/a',
 'Enfermero/a', 'Enfermero/a Especialista en Enfermería del Trabajo',
 'Enfermero/a Especialista en Enfermería de Salud Mental',
 'Enfermero/a Especialista en Enfermería Obstétrico-Ginecológica (Matrón/a)',
 'Enfermero/a Especialista en Enfermería familiar y comunitaria',
 'Enfermero/a Especialista en Enfermería Pediátrica', 'Fisioterapeuta', 'Logopeda',
 'Podólogo/a', 'Terapeuta Ocupacional', 'Ingeniero/a Superior',
 'Técnico/a Función Administrativa', 'Técnico/a Gestión Documental, Biblioteca y Archivo',
 'Téc. Salud Educación para la Salud y Participación Comunitaria',
 'Téc. Salud Sanidad Ambiental', 'Ingeniero/a Técnico/a',
 'Técnico/a Medio Función Administrativa', 'Técnico/a de Promoción en Donación de Sangre',
 'Técnico/a Superior en Prevención de Riesgos Laborales-Ergonomía y Psicosociología Aplicada',
 'Técnico/a Superior en Prevención de Riesgos Laborales-Higiene Industrial',
 'Técnico/a Superior en Prevención de Riesgos Laborales-Seguridad en el Trabajo',
 'Trabajador/a Social', 'Técnico/a Especialista en Anatomía Patológica',
 'Técnico/a Especialista Dietética y Nutrición',
 'Técnico/a Especialista en Documentación Sanitaria',
 'Técnico/a Especialista en Laboratorio', 'Técnico/a Especialista en Medicina Nuclear',
 'Técnico/a Especialista en Radiodiagnóstico', 'Técnico/a Especialista en Radioterapia',
 'Técnico/a en Cuidados Auxiliares de Enfermería', 'Técnico/a en Farmacia',
 'Administrativo/a', 'Técnico/a Especialista en Informática',
 'Técnico/a Superior en Alojamiento',
 'Técnico/a Especialista en Mantenimiento de Edificios e Instalaciones Industriales',
 'Técnico/a Especialista en Electromedicina',
 'Técnico/a Intermedio/a en Prevención de Riesgos Laborales',
 'Auxiliar Administrativo/a', 'Celador/a Conductor/a', 'Cocinero/a',
 'Personal de Oficio Costurero/a', 'Monitor', 'Personal de oficio Peluquero/a',
 'Telefonista', 'Técnico/a de Mantenimiento Acabados de Construcción',
 'Técnico/a de Mantenimiento de Madera y Mueble',
 'Técnico/a de Mantenimiento Obras de Albañilería', 'Celador/a', 'Limpiador/a',
 'Personal Lavandería - Planchado', 'Peón', 'Pinche',
]

# nombre de la lista oficial -> nombre con el que está hoy en Firestore
ALIAS = {
 'Epidemiólogo/a Atención Primaria': 'Epidemiólogo/a de Atención Primaria',
 'Técnico/a en Cuidados Auxiliares de Enfermería': 'TCAE',
 'Técnico/a Especialista en Mantenimiento de Edificios e Instalaciones Industriales': 'TMEI',
 'Médico/a Familia': 'Médico/a de Familia',
 'Farmacéutico Atención Primaria': 'Farmacéutico/a de Atención Primaria',
 'Enfermero/a Especialista en Enfermería de Salud Mental': 'Enfermero/a Especialista en Salud Mental',
 'Enfermero/a Especialista en Enfermería Obstétrico-Ginecológica (Matrón/a)': 'Enfermero/a Especialista Obstétrico-Ginecológica (Matrón/a)',
 'Enfermero/a Especialista en Enfermería familiar y comunitaria': 'Enfermero/a Especialista Familiar y Comunitaria',
 'Enfermero/a Especialista en Enfermería Pediátrica': 'Enfermero/a Especialista Pediátrica',
 'Técnico/a Superior en Prevención de Riesgos Laborales-Ergonomía y Psicosociología Aplicada': 'Técnico/a Superior PRL - Ergonomía y Psicosociología Aplicada',
 'Técnico/a Superior en Prevención de Riesgos Laborales-Higiene Industrial': 'Técnico/a Superior PRL - Higiene Industrial',
 'Técnico/a Superior en Prevención de Riesgos Laborales-Seguridad en el Trabajo': 'Técnico/a Superior PRL - Seguridad en el Trabajo',
 'Técnico/a Intermedio/a en Prevención de Riesgos Laborales': 'Técnico/a Intermedio/a en PRL',
}

def norm(s):
    s = unicodedata.normalize('NFKD', s or '')
    s = ''.join(c for c in s if not unicodedata.combining(c)).lower()
    return re.sub(r'[^a-z0-9]+', ' ', s).strip()

C = json.load(open('config.json', encoding='utf-8'))
firebase_admin.initialize_app(credentials.Certificate(C['service_account']))
col = firestore.client().collection(C['coleccion_grupos'])

por_clave = {}
for d in col.stream():
    por_clave.setdefault(norm(d.to_dict().get('name')), []).append(d)

propagar, crear = [], []   # crear: (nombre_real, [docs existentes])
for r in REALES:
    lista = por_clave.get(norm(ALIAS.get(r, r)), [])
    con = next((d for d in lista if d.to_dict().get('telegramChatId')), None)
    if con:
        for d in lista:
            if not d.to_dict().get('telegramChatId'):
                propagar.append((r, con.to_dict(), d))
    else:
        crear.append((r, lista))

print('A propagar (documentos):', len(propagar))
for r, _, d in propagar:
    print('  PROPAGAR', r, '->', d.id)
print('Canales a crear:', len(crear))
for r, lista in crear:
    print('  CREAR', r, '| docs existentes:', len(lista) if lista else '0 (se creará documento nuevo)')

usadas = {norm(ALIAS.get(r, r)) for r in REALES}
obsoletos = sorted({d.to_dict().get('name') for k, l in por_clave.items() if k not in usadas for d in l})
print('Nombres en Firestore que NO están en la lista oficial (no se tocan):', len(obsoletos))
print('  ' + ' | '.join(str(x) for x in obsoletos))

if not APLICAR:
    print('\nSIMULACION. Para ejecutar de verdad: python crear_canales.py --aplicar')
    sys.exit(0)

for r, src, d in propagar:
    d.reference.update({'telegramChatId': src['telegramChatId'],
                        'inviteLink': src.get('inviteLink', '')})
print('Propagación hecha.')

from telethon.sync import TelegramClient
from telethon.errors import FloodWaitError
from telethon.tl.functions.channels import CreateChannelRequest
from telethon.tl.functions.messages import ExportChatInviteRequest

with TelegramClient('sesion', C['api_id'], C['api_hash']) as tg:
    bot = tg.get_entity(C['bot_username'])
    for r, lista in crear:
        while True:
            try:
                res = tg(CreateChannelRequest(title=r, about='', broadcast=True))
                canal = res.chats[0]
                tg.edit_admin(canal, bot, is_admin=True, post_messages=True,
                              edit_messages=True, delete_messages=True)
                enlace = tg(ExportChatInviteRequest(canal)).link
                chat_id = '-100' + str(canal.id)
                if lista:
                    for d in lista:
                        d.reference.update({'telegramChatId': chat_id, 'inviteLink': enlace})
                else:
                    col.add({'name': r, 'categories': [r], 'telegramChatId': chat_id,
                             'inviteLink': enlace, 'centers': [], 'areas': [], 'links': []})
                print('CREADO', r, chat_id, enlace)
                time.sleep(45)
                break
            except FloodWaitError as e:
                print('FloodWait: espero', e.seconds, 's')
                time.sleep(e.seconds + 5)

