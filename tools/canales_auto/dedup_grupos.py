import json, sys, datetime, argparse
import firebase_admin
from firebase_admin import credentials, firestore
ap = argparse.ArgumentParser()
ap.add_argument("--cred", required=True)
ap.add_argument("--col", default="groups")
ap.add_argument("--aplicar", action="store_true")
a = ap.parse_args()
firebase_admin.initialize_app(credentials.Certificate(a.cred))
db = firestore.client()
docs = {d.id: d.to_dict() for d in db.collection(a.col).stream()}
bk = "grupos_backup_dedup_%s.json" % datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
json.dump(docs, open(bk, "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=str)
print("Backup:", bk, "| grupos:", len(docs))
PSI, TFA = "EOC6LJ2OP0GQoF8W5m27", "UpTBrvDjcIrYWGeTH4Lo"
por = {}
for i, d in docs.items():
    c = str(d.get("telegramChatId") or "").strip()
    if c: por.setdefault(c, []).append(i)
borrar, conflictos, avisos = [], [], []
for c, ids in por.items():
    if len(ids) < 2: continue
    ids.sort()
    if len({str(docs[i].get("name")).strip().lower() for i in ids}) > 1:
        conflictos.append((c, ids)); continue
    keep = PSI if PSI in ids else ids[0]
    if len({json.dumps(docs[i].get("filters"), sort_keys=True, default=str) for i in ids}) > 1:
        avisos.append((docs[keep].get("name"), "filtros distintos, se conserva " + keep))
    borrar += [i for i in ids if i != keep]
t = docs.get(TFA)
if t is not None and not t.get("telegramChatId"):
    if any(str(d.get("name")).strip().lower() == "técnico/a función administrativa" for i, d in docs.items() if i != TFA):
        borrar.append(TFA)
sin = [i for i, d in docs.items() if not d.get("telegramChatId")]
print("A eliminar:", len(borrar), "| quedarían:", len(docs) - len(borrar))
for i in borrar: print("  DEL", i, docs[i].get("name"))
for c, ids in conflictos: print("CONFLICTO", c, ids)
for x in avisos: print("AVISO", x)
for c in por:
    if c.endswith("00000"): print("CANAL SOSPECHOSO", c, [docs[i].get("name") for i in por[c]][:1])
print("Sin canal (no tocados):", [(i, docs[i].get("name")) for i in sin if i not in borrar])
if not a.aplicar:
    print("SIMULACRO: no se ha borrado nada"); sys.exit()
if input('Escribe BORRAR: ') != "BORRAR": sys.exit("Cancelado")
for k in range(0, len(borrar), 400):
    b = db.batch()
    for i in borrar[k:k+400]: b.delete(db.collection(a.col).document(i))
    b.commit()
print("Borrados:", len(borrar))
