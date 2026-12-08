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
        out[m.group(1)] = cats or [m.group(1)]
    return out


def vacio(v):
    if isinstance(v, list):
        return []
    if isinstance(v, bool):
        return False
    if isinstance(v, (int, float)):
        return 0
    if isinstance(v, str):
        return ""
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--aplicar", action="store_true", help="Crea de verdad. Sin esto es simulacro.")
    a = ap.parse_args()
    firebase_admin.initialize_app(credentials.Certificate(CFG["service_account"]))
    db = firestore.client()
    col = db.collection(CFG["coleccion_grupos"])
    docs = [d.to_dict() or {} for d in col.stream()]
    nombres = {norm(g.get("name", "")) for g in docs}
    criterios = {
        frozenset(norm(c) for c in g.get("categories") or [])
        for g in docs
        if not (g.get("areas") or g.get("centers") or g.get("links")) and g.get("categories")
    }
    plantilla = next((g for g in docs if g.get("categories")), docs[0] if docs else {})
    base = {k: vacio(v) for k, v in plantilla.items()}
    n = 0
    for nombre, cats in deseados().items():
        if norm(nombre) in nombres or frozenset(norm(c) for c in cats) in criterios:
            continue
        n += 1
        print(f"+ {nombre}   {cats if cats != [nombre] else ''}")
        if a.aplicar:
            g = dict(base)
            g["name"] = nombre
            g["categories"] = cats
            g["telegramChatId"] = ""
            g["inviteLink"] = ""
            col.add(g)
    print(f"\n{n} grupos" + (" creados." if a.aplicar else " se crearían. Añade --aplicar."))


main()