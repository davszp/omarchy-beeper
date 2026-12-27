#!/usr/bin/python3 -I
# Stands in for Beeper's interface, with invented people. Orders for the tests
# come in on /test/...; what it was asked is written to the file given.
import base64, hashlib, json, queue, struct, sys, time, urllib.parse
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOG, FACES = sys.argv[1], sys.argv[2]
PEOPLE = {"!maya:x": ("Maya", "Signal", "maya"), "!tom:x": ("Tom", "WhatsApp", "tom"), "!priya:x": ("Priya", "Telegram", "priya")}
chats = {i: {"id": i, "title": t, "network": n, "type": "single", "imgURL": f"file://{FACES}/{f}.png", "participants": {"items": []}} for i, (t, n, f) in PEOPLE.items()}
messages, sockets, state = {}, [], {"answer": "yes", "keys": set(), "codes": {}, "fail": "", "n": int(time.time())}

def note(line):
    with open(LOG, "a") as file: file.write(line + "\n")

def publish(event):
    for box in sockets: box.put(event)

class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): pass
    def reply(self, code, data):
        body = json.dumps(data).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_GET(self): self.handle_it({})
    def do_POST(self):
        raw = self.rfile.read(int(self.headers.get("Content-Length") or 0)); self.handle_it(json.loads(raw or b"{}"))
    def handle_it(self, body):
        parts = [urllib.parse.unquote(p) for p in self.path.split("/")[1:]]
        if parts[0] == "test": return self.test(parts[1], body)
        if self.path == "/v1/info": return self.reply(200, {})
        if parts[0] == "oauth": return self.oauth(parts[1], body)
        if self.headers.get("Authorization", "")[7:] not in state["keys"]: return self.reply(401, {"error": "invalid"})
        if self.path == "/v1/ws": return self.events()
        if parts[1] == "focus": note("focus " + json.dumps(body)); return self.reply(200, {})
        chat = parts[2]
        if len(parts) == 3: return self.reply(200, chats[chat])
        if parts[3] == "read": note("read " + chat + " " + body.get("messageID", "all")); return self.reply(200, {})
        if self.command == "GET" and len(parts) == 4: return self.reply(200, {"items": [m for m in messages.values() if m.get("chatID") == chat][::-1]})
        if len(parts) == 5: return self.reply(200, messages[parts[4]])
        note(f"send {chat} {json.dumps(body['text'])}")
        if state["fail"] == "refuse": return self.reply(400, {"message": "Too long for this network"})
        state["n"] += 1; name = f"p{state['n']}"
        messages[name] = {"sendStatus": {"status": "FAIL_PERMANENT" if state["fail"] == "network" else "SUCCESS"}}
        self.reply(200, {"chatID": chat, "pendingMessageID": name})
    def oauth(self, what, body):
        note("oauth " + what)
        if what == "register": return self.reply(201, {"client_id": "c1"})
        if self.path.endswith("callback"):
            if state["answer"] == "no": return self.reply(200, {"error": "access_denied", "state": body["state"]})
            state["codes"]["code"] = body["codeChallenge"]; return self.reply(200, {"code": "code", "state": body["state"]})
        if what == "token":
            proof = base64.urlsafe_b64encode(hashlib.sha256(body["code_verifier"].encode()).digest()).rstrip(b"=").decode()
            if state["codes"].pop(body["code"], None) != proof: return self.reply(400, {"error": "invalid_grant"})
            state["n"] += 1; key = f"SECRET{state['n']}"; state["keys"].add(key); return self.reply(200, {"access_token": key})
        if what == "revoke": state["keys"].discard(body["token"]); return self.reply(200, {})
    def test(self, what, body):
        if what == "set": state.update(body)
        if what == "key": state["keys"].add(body["key"])
        if what == "chat": chats.setdefault(body["id"], {"id": body["id"], "participants": {"items": []}}).update(body)
        if what == "forget": state["keys"].clear(); [box.put(None) for box in sockets]
        if what == "hangup": [box.put(None) for box in sockets]
        if what == "looked": messages[body["id"]]["isUnread"] = False; publish({"type": "chat.upserted", "chatID": body["chatID"], "ids": [body["chatID"]]})
        if what == "message":
            state["n"] += 1; old = body.pop("age", 0)
            m = {"id": f"m{state['n']}", "timestamp": (datetime.now(timezone.utc) - timedelta(seconds=old)).isoformat().replace("+00:00", "Z"), "type": "TEXT", "isSender": False, "isUnread": True, "senderName": chats[body["chatID"]].get("title"), **body}
            messages[m["id"]] = m; event = {"type": "message.upserted", "seq": 1, "ts": m["timestamp"], "chatID": m["chatID"], "ids": [m["id"]], "entries": [m]}
            publish(event); return self.reply(200, {"id": m["id"]})
        self.reply(200, {"keys": len(state["keys"]), "sockets": len(sockets)})
    def events(self):
        accept = base64.b64encode(hashlib.sha1((self.headers["Sec-WebSocket-Key"] + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()).decode()
        self.wfile.write(f"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: {accept}\r\n\r\n".encode())
        def out(kind, data):
            n = len(data); size = bytes([n]) if n < 126 else b"\x7e" + struct.pack("!H", n) if n < 65536 else b"\x7f" + struct.pack("!Q", n)
            self.wfile.write(bytes([kind]) + size + data); self.wfile.flush()
        out(0x81, b'{"type":"ready","version":1,"chatIDs":[]}'); out(0x89, b"hi")
        first = self.rfile.read(2); mask = self.rfile.read(4 + (first[1] & 127)); n = first[1] & 127
        pong = bytes(b ^ mask[i % 4] for i, b in enumerate(mask[4:4 + n]))
        a = self.rfile.read(2); k = self.rfile.read(4); d = self.rfile.read(a[1] & 127); d = bytes(b ^ k[i % 4] for i, b in enumerate(d))
        note("events " + " ".join(sorted([pong.decode(), d.decode()])))
        out(0x81, b'{"type":"subscriptions.updated","chatIDs":["*"]}')
        box = queue.Queue(); sockets.append(box)
        while (event := box.get()) is not None:
            data = json.dumps(event).encode(); half = len(data) // 2
            out(0x01, data[:half]); out(0x80, data[half:])   # in two pieces, as allowed
        sockets.remove(box); self.close_connection = True

ThreadingHTTPServer(("127.0.0.1", 23373), Handler).serve_forever()
