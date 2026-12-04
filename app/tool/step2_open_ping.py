# 进入后端脚本建好的 Ping request 会话，UI 渲染双向气泡（复用列表点击通路）。
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
SHOT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\wave16_ping_session.png"

with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context(viewport={"width": 1280, "height": 900})
    pg = ctx.new_page()
    reqs = []
    pg.on("response", lambda r: reqs.append((r.status, r.url)) if "/pocket/" in r.url else None)
    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(6000)
    before = len(reqs)
    # Ping request 是「今天」分组第一行（原图 y≈257）
    pg.mouse.click(60, 257)
    pg.wait_for_timeout(5000)
    pg.screenshot(path=SHOT)
    print("=== 点击后 pocket 请求 ===")
    for s, u in reqs[before:]:
        print(s, u)
    b.close()
