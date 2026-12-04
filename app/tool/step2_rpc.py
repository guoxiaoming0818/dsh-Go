# Step2 写入通路后端闭环：新建测试会话 -> 发 ping -> 轮询 session/page 取回复。
# 红线：只新建本脚本自己的会话，绝不向现有会话发消息。
import json, time, urllib.request, uuid

BASE = "http://127.0.0.1:8233/pocket/api/"

def rpc(method, args, timeout=40):
    body = json.dumps({"type": "client-request", "rpcId": uuid.uuid4().hex,
                        "method": method, "payload": {"args": args}}).encode()
    req = urllib.request.Request(BASE + method, data=body,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode())

def unwrap(resp, method):
    res = resp.get("result", {})
    if res.get("ok") is not True:
        raise RuntimeError(f"{method} -> {res.get('error')}")
    return res.get("value")

# 1) 新建会话
created = unwrap(rpc("session/create", {"request": {}}), "session/create")
sid = created.get("sessionId") or created.get("id")
print("NEW SESSION:", sid, "raw:", json.dumps(created, ensure_ascii=False)[:200])

# 2) 发 ping
rid = "r" + uuid.uuid4().hex[:12]
prompt_resp = rpc("session/prompt", {"request": {
    "requestId": rid, "sessionId": sid, "mode": "queue",
    "content": [{"type": "text", "text": "ping"}],
    "reasoningEffort": "off", "clientTimeZone": "Asia/Shanghai"}})
print("PROMPT ok:", prompt_resp.get("result", {}).get("ok"))

# 3) 轮询 page，等 assistant 回复
def asof():
    p = unwrap(rpc("session/projections", {"request": {"sessionId": sid}}), "session/projections")
    return p.get("asOfSeq", 0)

seen = {}
for i in range(60):
    time.sleep(2)
    seq = asof()
    page = unwrap(rpc("session/page", {"request": {
        "address": {"kind": "session", "sessionId": sid},
        "throughSeq": seq, "maxMessages": 200,
        "turnWindow": {"minMessages": 40, "minTurns": 10}}}), "session/page")
    recs = page.get("records", [])
    new = []
    for rec in recs:
        ev = rec.get("event", {})
        s = ev.get("seq")
        if s not in seen:
            seen[s] = ev
            new.append(ev)
    for ev in new:
        d = json.dumps(ev.get("data", {}), ensure_ascii=False)[:140]
        print(f"  t={i*2}s seq={ev.get('seq')} {ev.get('type')} {d}")
    if any(ev.get("type") == "assistant/message" for ev in seen.values()):
        print("=== ASSISTANT REPLY SEEN ===")
        break
else:
    print("=== TIMEOUT: no assistant reply ===")

print("SESSION_ID_FOR_UI:", sid)
