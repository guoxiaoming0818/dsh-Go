# 点进纯「小肥鱼」会话，验证 session/page 历史消息分页与气泡渲染。
import json
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
SHOT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\wave15_chat2.png"

with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context(viewport={"width": 1280, "height": 900})
    pg = ctx.new_page()
    reqs = []
    pg.on("response", lambda r: reqs.append((r.status, r.request.method, r.url)) if "/pocket/" in r.url else None)

    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(6000)  # 等列表 RPC 落地
    before = len(reqs)
    # 纯「小肥鱼」行（今天分组第二行）坐标，1280x900 视口
    pg.mouse.click(60, 300)
    pg.wait_for_timeout(5000)
    pg.screenshot(path=SHOT)

    print("=== 点击后新增 pocket 请求 ===")
    for s, m, u in reqs[before:]:
        print(s, m, u)
    print("\n=== 全部 session/page / projections ===")
    for s, m, u in reqs:
        if "session/page" in u or "session/projections" in u:
            print(s, u)
    b.close()
