import argparse, json, re, unicodedata
from pathlib import Path
import firebase_admin
from firebase_admin import credentials, firestore

BASE = Path(__file__).parent
CFG = json.loads((BASE / "config.json").read_text(encoding="utf-8"))


def norm(s):
    s = unicodedata.normalize("NFD", str(s).lower().strip())
    return re.sub(r"\s+", " ", "".join(c for c in s if not unicodedata.combining(c)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--aplicar", action="store_true", help="Borra de verdad. Sin esto es simulacro.")
    a = ap.parse_args()
    firebase_admin.initialize_app(credentials.Certificate(CFG["service_account"]))
    db = firestore.client()
    n = 0
    for d in db.collection(CFG["coleccion_grupos"]).stream():
        g = d.to_dict() or {}
        name = g.get("name", "")
        suelto = bool(g.get("areas")) or norm(name) in ("todos", "desempleados", "hospitalaria", "primaria")
        if not suelto:
            continue
        n += 1
        canal = " [TIENE CANAL: bórralo a mano en Telegram]" if str(g.get("telegramChatId", "")).strip() else ""
        print("-", name, canal)
        if a.aplicar:
            d.reference.delete()
    print(f"\n{n} grupos" + (" borrados." if a.aplicar else " se borrarían. Añade --aplicar."))


main()