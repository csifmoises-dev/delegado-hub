import json
from pathlib import Path
import firebase_admin
from firebase_admin import credentials, firestore

BASE = Path(__file__).parent
CFG = json.loads((BASE / "config.json").read_text(encoding="utf-8"))
firebase_admin.initialize_app(credentials.Certificate(CFG["service_account"]))
db = firestore.client()
rows = []
for d in db.collection(CFG["coleccion_grupos"]).stream():
    x = d.to_dict() or {}
    rows.append((x.get("name", ""), x.get("areas", []), x.get("centers", []),
                 x.get("categories", []), x.get("links", []),
                 "CANAL" if x.get("telegramChatId") else "-"))
rows.sort(key=lambda r: r[0].lower())
out = []
for n, a, c, k, l, ch in rows:
    out.append(f"{n} | {ch} | ámbito={a} centros={c} categorías={k} vinculación={l}")
txt = "\n".join(out)
Path(BASE / "grupos.txt").write_text(txt, encoding="utf-8")
print(txt)