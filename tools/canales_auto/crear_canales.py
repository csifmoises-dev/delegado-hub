import argparse, json, random, sys, time
from pathlib import Path
import firebase_admin
from firebase_admin import credentials, firestore

BASE = Path(__file__).parent
CFG = json.loads((BASE / "config.json").read_text(encoding="utf-8"))
PROG = BASE / "progreso.json"


def load_progress():
    return json.loads(PROG.read_text(encoding="utf-8")) if PROG.exists() else {}


def save_progress(p):
    PROG.write_text(json.dumps(p, ensure_ascii=False, indent=2), encoding="utf-8")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--crear", action="store_true", help="Crea de verdad. Sin esto es simulacro.")
    ap.add_argument("--max", type=int, default=3, help="Máximo de canales a crear en esta ejecución.")
    ap.add_argument("--solo", default="", help="Solo grupos cuyo nombre contenga este texto.")
    ap.add_argument("--excluir", default="", help="Grupos a excluir, separados por ;")
    a = ap.parse_args()

    firebase_admin.initialize_app(credentials.Certificate(CFG["service_account"]))
    db = firestore.client()
    col = CFG["coleccion_grupos"]
    docs = list(db.collection(col).stream())
    print(f"Grupos leídos en '{col}': {len(docs)}")

    pend = []
    for d in docs:
        data = d.to_dict() or {}
        name = (data.get("name") or "").strip()
        if not name or str(data.get("telegramChatId", "")).strip():
            continue
        if a.solo and a.solo.lower() not in name.lower():
            continue
        if any(x.strip().lower() == name.lower() for x in a.excluir.split(";") if x.strip()):
            continue
        pend.append((d.id, name))
    print(f"Sin canal: {len(pend)}")
    pend = pend[: a.max]

    if not a.crear:
        print("\nSIMULACRO. Crearía estos canales:")
        for gid, name in pend:
            print(f"  - {name}")
        print("\nNo se ha creado nada. Para crear de verdad añade --crear")
        return

    from telethon.sync import TelegramClient
    from telethon import utils
    from telethon.tl.functions.channels import CreateChannelRequest, EditAdminRequest
    from telethon.tl.functions.messages import ExportChatInviteRequest
    from telethon.tl.types import ChatAdminRights
    from telethon.errors import FloodWaitError

    if not CFG["api_id"] or not CFG["api_hash"] or not CFG["bot_username"].strip("@"):
        sys.exit("Rellena api_id, api_hash y bot_username en config.json")

    prog = load_progress()
    with TelegramClient(str(BASE / "sesion"), CFG["api_id"], CFG["api_hash"]) as client:
        bot = client.get_entity(CFG["bot_username"])
        for n, (gid, name) in enumerate(pend):
            try:
                info = prog.get(gid)
                created = False
                if not info:
                    res = client(CreateChannelRequest(
                        title=name[:128], about="Canal de difusión CSIF",
                        broadcast=True, megagroup=False))
                    ch = res.chats[0]
                    link = client(ExportChatInviteRequest(ch)).link
                    info = {"chat_id": str(utils.get_peer_id(ch)), "link": link,
                            "bot_ok": False, "name": name}
                    prog[gid] = info
                    save_progress(prog)
                    created = True
                    print(f"[creado] {name} -> {info['chat_id']}")
                if not info["bot_ok"]:
                    ch = client.get_entity(int(info["chat_id"]))
                    rights = ChatAdminRights(post_messages=True, edit_messages=True,
                                             delete_messages=True)
                    client(EditAdminRequest(ch, bot, rights, rank="Bot"))
                    info["bot_ok"] = True
                    save_progress(prog)
                    print(f"[bot admin] {name}")
                db.collection(col).document(gid).update({
                    "telegramChatId": info["chat_id"],
                    "inviteLink": info["link"],
                })
                print(f"[guardado en la app] {name}")
                if created and n < len(pend) - 1:
                    time.sleep(random.randint(30, 60))
            except FloodWaitError as e:
                print(f"\nTelegram pide esperar {e.seconds} s. Paro. Vuelve a ejecutar más tarde: retoma sin duplicar.")
                break
            except Exception as e:
                print(f"[ERROR] {name}: {e}\nParo. Revisa y vuelve a ejecutar: retoma sin duplicar.")
                break


main()