# Step1 列表验收：等真实会话名出现（不固定 sleep），采集 session/list 状态与截图。
import json
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
SHOT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\wave14_list.png"

def probe(page):
    return page.evaluate("""() => {
      const pane = document.querySelector('flt-glass-pane');
      const sr = pane ? pane.shadowRoot : null;
      return {
        sceneHost: sr ? sr.querySelectorAll('flt-scene-host').length : -1,
        canvas: sr ? sr.querySelectorAll('canvas').length : -1,
        body: document.body.innerText,
      };
    }""")

with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context(viewport={"width": 1280, "height": 900})
    pg = ctx.new_page()
    reqs = []
    errs = []
    pg.on("response", lambda r: reqs.append((r.status, r.request.method, r.url)) if "/pocket/" in r.url else None)
    pg.on("console", lambda m: errs.append((m.type, m.text[:200])) if m.type == "error" else None)

    pg.goto(URL, wait_until="load", timeout=30000)
    saw_title = False
    for i in range(20):
        pg.wait_for_timeout(1000)
        st = probe(pg)
        if "小肥鱼" in st["body"] or "ComfyUI" in st["body"]:
            saw_title = True
            print(f"t={i+1}s 会话标题已出现")
            break
    st = probe(pg)
    pg.screenshot(path=SHOT)
    print("=== pocket reqs ===")
    for s, m, u in reqs:
        print(s, m, u)
    print("=== errors ===")
    for t, x in errs:
        print(x)
    print("=== body head ===")
    print(st["body"][:400])
    print("SAW_TITLE", saw_title)
    b.close()
