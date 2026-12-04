import json, urllib.request, uuid
BASE = "http://127.0.0.1:8233/pocket/api/"
def rpc(method, args):
    body = json.dumps({"type":"client-request","rpcId":uuid.uuid4().hex,"method":method,"payload":{"args":args}}).encode()
    req = urllib.request.Request(BASE+method, data=body, headers={"Content-Type":"application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())

for label, args in [
    ("empty", {"request": {}}),
    ("cwd-eshop", {"request": {"cwd": r"E:\肥鱼工作室"}}),
    ("cwd-docs", {"request": {"cwd": r"C:\Users\Administrator\Documents\deepseek-harness\default-workspace"}}),
]:
    try:
        resp = rpc("session/create", args)
        print(label, "->", json.dumps(resp, ensure_ascii=False)[:300])
    except Exception as e:
        print(label, "ERR", repr(e)[:200])
