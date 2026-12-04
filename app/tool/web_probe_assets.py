from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context()
    pg = ctx.new_page()
    resp = []
    pg.on("response", lambda r: resp.append((r.status, r.request.method, r.url)))
    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(10000)
    bad = [x for x in resp if x[0] >= 400]
    print("TOTAL", len(resp), "BAD", len(bad))
    for s, m, u in bad:
        print("BAD", s, u)
    print("--- asset-ish ---")
    for s, m, u in resp:
        if any(k in u for k in (".js", ".wasm", ".wasm", "canvaskit", ".html", "flutter")):
            print(s, u)
    b.close()
