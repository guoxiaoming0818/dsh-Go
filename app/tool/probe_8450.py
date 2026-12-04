# 打通 8450 在 Playwright 里的连通性：绕开系统代理、域名指回本机、忽略证书。
from playwright.sync_api import sync_playwright

URL = "https://guoming.vip:8450/"
SHOT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\probe_8450.png"

with sync_playwright() as p:
    b = p.chromium.launch(
        channel="chrome",
        headless=True,
        args=[
            "--no-proxy-server",
            "--ignore-certificate-errors",
            "--host-resolver-rules=MAP guoming.vip 127.0.0.1",
        ],
    )
    ctx = b.new_context(viewport={"width": 1280, "height": 900})
    pg = ctx.new_page()
    status = None
    try:
        resp = pg.goto(URL, wait_until="load", timeout=30000)
        status = resp.status if resp else None
        pg.wait_for_timeout(3000)
        health = pg.evaluate("""async () => {
          const r = await fetch('/pocket/health', {cache: 'no-store'});
          return {status: r.status, body: await r.text()};
        }""")
        print("root status:", status)
        print("health:", health)
        pg.screenshot(path=SHOT)
    except Exception as e:
        print("GOTO FAIL:", repr(e))
    b.close()
