import argparse, json, re, unicodedata
from pathlib import Path
import firebase_admin
from firebase_admin import credentials, firestore

BASE = Path(__file__).parent
CFG = json.loads((BASE / "config.json").read_text(encoding="utf-8"))
DART = BASE.parent.parent / "lib" / "features" / "groups" / "desired_groups.dart"


def norm(s):
    s = unicodedata.normalize("NFD", str(s).lower().strip())
    return re.sub(r"\s+", " ", "".join(c for c in s if not unicodedata.combining(c)))


def deseados():
    txt = DART.read_text(encoding="utf-8")
    out = {}
    for m in re.finditer(r"'([^']+)':\s*\[(.*?)\]", txt, re.S):
        cats = re.findall(r"'([^']+)'", m.group(2))
        if cats:
            out[m.group(1)] = {norm(c) for c in cats}
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--aplicar", action="store_true", help="Renombra de verdad. Sin esto es simulacro.")
    a = ap.parse_args()
    firebase_admin.initialize_app(credentials.Certificate(CFG["service_account"]))
    db = firestore.client()
    col = CFG["coleccion_grupos"]
    des = deseados()
    n = 0
    for d in db.collection(col).stream():
        g = d.to_dict() or {}
        if g.get("areas") or g.get("centers") or g.get("links"):
            continue
        cats = {norm(c) for c in (g.get("categories") or [])}
        if not cats:
            continue
        for nombre, dc in des.items():
            if cats == dc and g.get("name") != nombre:
                n += 1
                print(f"{g.get('name')}  ->  {nombre}")
                if a.aplicar:
                    d.reference.update({"name": nombre})
                break
    print(f"\n{n} grupos" + (" renombrados." if a.aplicar else " se renombrarían. Añade --aplicar."))


main()