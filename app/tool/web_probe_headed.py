import json
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=False, args=["--enable-unsafe-swiftshader"])
    ctx = b.new_context(viewport={"width": 1280, "height": 900})
    pg = ctx.new_page()
    pg.on("console", lambda m: print(m.type, "|", m.text[:200]))
    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(10000)
    info = pg.evaluate("""() => ({
        sceneHost: document.querySelectorAll('flt-scene-host').length,
        canvas: document.querySelectorAll('canvas').length,
        pane: document.querySelector('flt-glass-pane')?.childElementCount ?? -1,
        boot: !!document.querySelector('#boot'),
        body: document.body.innerText.slice(0, 80),
    })""")
    print("HEADED", json.dumps(info, ensure_ascii=False))
    pg.screenshot(path=r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\wave13_headed.png")
    b.close()
