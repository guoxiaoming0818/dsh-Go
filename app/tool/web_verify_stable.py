# 三轮加载稳定性验证：全新 context、清 SW/cache、按稳定条件等待而非固定 sleep。
# 用法: E:\Python312\python.exe web_verify_stable.py
import json
import time
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
ROUNDS = 3


def probe(page):
    return page.evaluate(
        """() => ({
            boot: !!document.querySelector('#boot'),
            bootText: document.querySelector('#boot')?.textContent ?? null,
            canvas: document.querySelectorAll('canvas').length,
            panes: document.querySelectorAll('flt-glass-pane').length,
            hasList: document.body.innerText.includes('小肥鱼'),
            bodyHead: document.body.innerText.slice(0, 120),
        })"""
    )


with sync_playwright() as p:
    browser = p.chromium.launch(channel="chrome", headless=True)
    for r in range(1, ROUNDS + 1):
        ctx = browser.new_context()
        page = ctx.new_page()
        console, reqs = [], []

        page.add_init_script(
            """
            navigator.serviceWorker && navigator.serviceWorker.getRegistrations()
                .then(rs => rs.forEach(r => r.unregister())).catch(() => {});
            if (window.caches) caches.keys().then(ks => Promise.all(ks.map(k => caches.delete(k)))).catch(() => {});
            """
        )

        def on_console(m):
            if m.type in ("error", "warning"):
                console.append((m.type, m.text[:300]))

        def on_resp(resp):
            if "/pocket/" in resp.url:
                reqs.append((resp.status, resp.request.method, resp.url))

        page.on("console", on_console)
        page.on("response", on_resp)

        print(f"\n===== ROUND {r} =====")
        page.goto(URL, wait_until="load", timeout=30000)
        # 等稳定：最多 20s，轮询首帧或列表文本出现
        ready = False
        for i in range(20):
            time.sleep(1)
            st = probe(page)
            if st["canvas"] > 0 or st["hasList"]:
                ready = True
                print(f"  t={i+1}s READY", json.dumps(st, ensure_ascii=False))
                break
            if i in (2, 5, 10, 19):
                print(f"  t={i+1}s", json.dumps(st, ensure_ascii=False))
        if not ready:
            print("  STILL NOT READY after 20s")
        print("  POCKET REQS:", len(reqs))
        for status, method, url in reqs:
            if status >= 400:
                print("   BAD", status, url)
        errs = [t for k, t in console if k == "error"]
        print("  CONSOLE ERRORS:", len(errs))
        for t in errs:
            print("   ", t)
        ctx.close()
    browser.close()
