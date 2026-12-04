# 抓 main() 启动链 [boot] 打点，定位卡死阶段。
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context()
    page = ctx.new_page()
    page.add_init_script(
        "navigator.serviceWorker && navigator.serviceWorker.getRegistrations().then(rs=>rs.forEach(r=>r.unregister())).catch(()=>{});"
    )

    def on_console(m):
        if "[boot]" in m.text or m.type in ("error", "pageerror"):
            print(m.type, "|", m.text[:500])

    page.on("console", on_console)
    page.on("pageerror", lambda e: print("pageerror |", str(e)[:500]))

    page.goto(URL, wait_until="load", timeout=30000)
    page.wait_for_timeout(12000)
    st = page.evaluate("""() => ({boot:!!document.querySelector('#boot'), canvas:document.querySelectorAll('canvas').length, body:document.body.innerText.slice(0,100)})""")
    print("STATE", st)
    b.close()
