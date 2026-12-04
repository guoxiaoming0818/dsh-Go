import json
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
SHOT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\probe_home_afterbanner.png"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context(viewport={"width": 1280, "height": 900})
    pg = ctx.new_page()
    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(6000)
    pg.mouse.click(1210, 858)  # 关闭统计 banner
    pg.wait_for_timeout(800)
    info = pg.evaluate("""() => {
      const out = [];
      for (const el of document.querySelectorAll('input, textarea, [contenteditable="true"], [role="textbox"]')) {
        const r = el.getBoundingClientRect();
        out.push({tag: el.tagName, type: el.type||'', x: Math.round(r.x), y: Math.round(r.y), w: Math.round(r.width), h: Math.round(r.height)});
      }
      return {els: out, active: document.activeElement? document.activeElement.tagName:null};
    }""")
    print(json.dumps(info, ensure_ascii=False))
    pg.screenshot(path=SHOT)
    b.close()
