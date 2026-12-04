from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context()
    pg = ctx.new_page()
    pg.add_init_script("""
      window.addEventListener('error', e => { console.log('JSERROR', e.message, e.filename, e.lineno); });
      window.addEventListener('unhandledrejection', e => { console.log('REJECTION', String(e.reason)); });
      navigator.serviceWorker && navigator.serviceWorker.getRegistrations().then(rs=>rs.forEach(r=>r.unregister())).catch(()=>{});
    """)
    pg.on("console", lambda m: print(m.type, "|", m.text[:600]))
    pg.on("pageerror", lambda e: print("pageerror |", str(e)[:600]))
    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(10000)
    print("STATE", pg.evaluate("""() => ({boot:!!document.querySelector('#boot'), canvas:document.querySelectorAll('canvas').length})"""))
    b.close()
