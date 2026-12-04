from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context()
    pg = ctx.new_page()
    pg.on("console", lambda m: print(m.type, "|", m.text[:300]))
    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(8000)
    dump = pg.evaluate("""() => {
      const v = document.querySelector('flutter-view');
      const pane = document.querySelector('flt-glass-pane');
      return {
        viewHTML: v ? v.outerHTML.slice(0, 1500) : null,
        paneHTML: pane ? pane.outerHTML.slice(0, 1500) : null,
        viewChildCount: v ? v.childElementCount : -1,
        paneChildCount: pane ? pane.childElementCount : -1,
        canvases: document.querySelectorAll('canvas').length,
        host: document.getElementById('flutter-view') ? getComputedStyle(document.getElementById('flutter-view')).cssText : null,
      };
    }""")
    import json
    print(json.dumps(dump, ensure_ascii=False, indent=2))
    b.close()
