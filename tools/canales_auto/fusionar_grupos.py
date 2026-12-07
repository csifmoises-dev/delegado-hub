import argparse, json
from pathlib import Path
import firebase_admin
from firebase_admin import credentials, firestore

BASE = Path(__file__).parent
CFG = json.loads((BASE / "config.json").read_text(encoding="utf-8"))
FUSIONES = {
    "ENFERMERO/A": ["ENFERMERA"],
    "FARMACEUTICO/A": ["FARMACEUTICA", "FARMACEUTICO"],
    "TRABAJADOR/A SOCIAL": ["TRABAJADOR SOCIAL"],
    "TERAPEUTA OCUPACIONAL": ["TERAP OCUPACIONAL"],
}

ap = argparse.ArgumentParser()
ap.add_argument("--aplicar", action="store_true")
a = ap.parse_args()

firebase_admin.initialize_app(credentials.Certificate(CFG["service_account"]))
db = firestore.client()
col = db.collection(CFG["coleccion_grupos"])
docs = {}
for d in col.stream():
    x = d.to_dict() or {}
    docs[x.get("name", "").strip()] = (d.id, x)

if a.aplicar:
    (BASE / "grupos_backup.json").write_text(
        json.dumps({v[0]: v[1] for v in docs.values()}, ensure_ascii=False, indent=2),
        encoding="utf-8")
    print("Copia guardada en grupos_backup.json")

for keep, rem in FUSIONES.items():
    if keep not in docs:
        print(f"[SALTO] no existe '{keep}'"); continue
    kid, kd = docs[keep]
    cats = list(kd.get("categories", []))
    borrar = []
    for r in rem:
        if r not in docs:
            print(f"[SALTO] no existe '{r}'"); continue
        rid, rd = docs[r]
        if str(rd.get("telegramChatId", "")).strip():
            print(f"[SALTO] '{r}' ya tiene canal, no se borra"); continue
        for c in rd.get("categories", []):
            if c not in cats:
                cats.append(c)
        borrar.append((rid, r))
    print(f"{keep}: categorías = {cats}; borrar {[b[1] for b in borrar]}")
    if a.aplicar:
        col.document(kid).update({"categories": cats})
        for rid, _ in borrar:
            col.document(rid).delete()

print("\nAPLICADO" if a.aplicar else "\nSIMULACRO: no se ha cambiado nada. Añade --aplicar")