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
        cats = re.findall(r"'([^']+)'", m.group(2)) or [m.group(1)]
        out[norm(m.group(1))] = {norm(c) for c in cats}
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--aplicar", action="store_true", help="Borra de verdad. Sin esto es simulacro.")
    a = ap.parse_args()
    firebase_admin.initialize_app(credentials.Certificate(CFG["service_account"]))
    db = firestore.client()
    des = deseados()
    borrar, quedan, con_canal = [], [], []
    for d in db.collection(CFG["coleccion_grupos"]).stream():
        g = d.to_dict() or {}
        name = g.get("name", "")
        if norm(name) in des or g.get("areas") or g.get("centers") or g.get("links"):
            continue
        cats = {norm(c) for c in g.get("categories") or []}
        if not cats:
            continue
        if any(cats <= dc for dc in des.values()):
            if str(g.get("telegramChatId", "")).strip():
                con_canal.append(name)
            else:
                borrar.append((d, name))
        else:
            quedan.append(name)
    print("DUPLICADOS A BORRAR:")
    for _, n in borrar:
        print("  -", n)
    print("\nDUPLICADOS CON CANAL (no se borran, decídelo tú):", con_canal)
    print("\nSIN EQUIVALENTE EN TU LISTA (se mantienen):", quedan)
    if a.aplicar:
        for d, _ in borrar:
            d.reference.delete()
        print(f"\n{len(borrar)} grupos borrados.")
    else:
        print(f"\n{len(borrar)} se borrarían. Añade --aplicar.")


main()