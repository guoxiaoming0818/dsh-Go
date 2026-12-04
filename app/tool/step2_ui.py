# Step2 UI 验收：新对话 -> 发 ping -> 等回复增量渲染。只新建自己的会话。
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
SHOT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\wave16_step2.png"

with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context(viewport={"width": 1280, "height": 900})
    pg = ctx.new_page()
    reqs = []
    errs = []
    pg.on("response", lambda r: reqs.append((r.status, r.request.method, r.url)) if "/pocket/" in r.url else None)
    pg.on("console", lambda m: errs.append((m.type, m.text[:240])) if m.type == "error" else None)

    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(6000)

    def snap(tag):
        pg.screenshot(path=SHOT if tag == "final" else SHOT.replace(".png", f"_{tag}.png"))

    # 点「新对话」
    pg.mouse.click(250, 33)
    pg.wait_for_timeout(1500)
    # 聚焦输入框并输入
    pg.mouse.click(600, 870)
    pg.wait_for_timeout(300)
    pg.keyboard.type("ping", delay=60)
    pg.wait_for_timeout(400)
    snap("typed")
    # 点发送
    pg.mouse.click(1178, 870)

    for i in range(10):
        pg.wait_for_timeout(2000)
        if any("session/prompt" in u for _, _, u in reqs):
            # 已发出，再等回复落一帧
            pass
    pg.wait_for_timeout(4000)
    snap("final")

    print("=== create / prompt / page / projections ===")
    for s, m, u in reqs:
        if any(k in u for k in ("session/create", "session/prompt", "session/page", "session/projections")):
            print(s, m, u)
    print("=== console errors ===")
    for t, x in errs:
        print(x)
    b.close()
