# 对照实验：同环境下 python 反代 8233 vs caddy 8450，判定以截图为准。
import json
from playwright.sync_api import sync_playwright

REPORT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots"
TARGETS = [
    ("py8233", "http://127.0.0.1:8233/", False),
    ("caddy8450", "https://guoming.vip:8450/", True),
]

def probe(page):
    return page.evaluate("""() => {
      const pane = document.querySelector('flt-glass-pane');
      const sr = pane ? pane.shadowRoot : null;
      return {
        boot: !!document.querySelector('#boot'),
        paneChildren: pane ? pane.childElementCount : -1,
        sceneHost: sr ? sr.querySelectorAll('flt-scene-host').length : -1,
        canvas: sr ? sr.querySelectorAll('canvas').length : -1,
        bodyHead: document.body.innerText.slice(0, 80),
      };
    }""")

with sync_playwright() as p:
    b = p.chromium.launch(
        channel="chrome",
        headless=True,
        args=["--host-resolver-rules=MAP guoming.vip:8450 127.0.0.1:8450"],
    )
    for name, url, https in TARGETS:
        ctx = b.new_context(ignore_https_errors=https, viewport={"width": 1280, "height": 900})
        pg = ctx.new_page()
        errs = []
        pg.on("console", lambda m: errs.append((m.type, m.text[:200])) if m.type == "error" else None)
        pg.goto(url, wait_until="load", timeout=30000)
        # 轮询最多 15s，等 shadowRoot 出现 scene-host/canvas
        ready = False
        for i in range(15):
            pg.wait_for_timeout(1000)
            st = probe(pg)
            if st["sceneHost"] > 0 or st["canvas"] > 0:
                ready = True
                break
        st = probe(pg)
        pg.screenshot(path=f"{REPORT}\\compare_{name}.png")
        print(f"=== {name} {url} ready={ready}")
        print(json.dumps(st, ensure_ascii=False))
        for t, x in errs[:6]:
            print("  err", x)
        ctx.close()
    b.close()
