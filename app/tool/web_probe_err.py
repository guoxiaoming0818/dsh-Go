from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context()
    pg = ctx.new_page()
    pg.add_init_script("navigator.serviceWorker && navigator.serviceWorker.getRegistrations().then(rs=>rs.forEach(r=>r.unregister())).catch(()=>{});")

    def on_console(m):
        print(m.type, "|", m.text[:600])

    pg.on("console", on_console)
    pg.on("pageerror", lambda e: print("pageerror |", str(e)[:600]))

    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(12000)
    print("STATE", pg.evaluate("""() => ({boot:!!document.querySelector('#boot'), canvas:document.querySelectorAll('canvas').length, body:document.body.innerText.slice(0,120)})"""))
    b.close()
