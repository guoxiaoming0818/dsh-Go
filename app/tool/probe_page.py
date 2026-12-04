import json, urllib.request

BASE = "http://127.0.0.1:8233/pocket/api/"
SID = "session-fac3f5ec-7dfc-441e-b1eb-2fe8856c8b50"
ASOF = 95667

def rpc(method, args):
    body = json.dumps({"type": "client-request", "rpcId": "probe", "method": method, "payload": {"args": args}}).encode()
    req = urllib.request.Request(BASE + method, data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=40) as r:
        return json.loads(r.read().decode())

proj = rpc("session/projections", {"request": {"sessionId": SID}})
print("=== projections ===")
print(json.dumps(proj, ensure_ascii=False)[:1200])

page = rpc("session/page", {"request": {
    "address": {"kind": "session", "sessionId": SID},
    "throughSeq": ASOF, "maxMessages": 200,
    "turnWindow": {"minMessages": 40, "minTurns": 10}}})
val = page.get("result", {}).get("value")
print("\n=== page top-level keys ===", list(val.keys()) if isinstance(val, dict) else type(val))
if isinstance(val, dict):
    recs = val.get("records", [])
    print("hasMore:", val.get("hasMore"), "records:", len(recs))
    for rec in recs[:6]:
        ev = rec.get("event", {})
        d = ev.get("data", {})
        snippet = json.dumps(d, ensure_ascii=False)[:160]
        print(" -", ev.get("type"), "seq=", ev.get("seq"), snippet)
    if recs:
        print("last seq:", recs[-1].get("event", {}).get("seq"))
