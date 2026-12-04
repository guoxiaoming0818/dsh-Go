import json
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"

def run(name, headless, args):
    with sync_playwright() as p:
        b = p.chromium.launch(channel="chrome", headless=headless, args=args)
        ctx = b.new_context()
        pg = ctx.new_page()
        pg.goto(URL, wait_until="load", timeout=30000)
        pg.wait_for_timeout(8000)
        info = pg.evaluate("""() => ({
            sceneHost: document.querySelectorAll('flt-scene-host').length,
            canvas: document.querySelectorAll('canvas').length,
            pane: document.querySelector('flt-glass-pane')?.childElementCount ?? -1,
            boot: !!document.querySelector('#boot'),
            body: document.body.innerText.slice(0, 60),
        })""")
        print(name, json.dumps(info, ensure_ascii=False))
        b.close()

run("default-headless", True, [])
run("swiftshader-angle", True, ["--enable-unsafe-swiftshader", "--use-gl=angle", "--use-angle=swiftshader"])
