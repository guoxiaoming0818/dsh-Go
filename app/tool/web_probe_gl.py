from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    ctx = b.new_context()
    pg = ctx.new_page()
    pg.on("console", lambda m: print(m.type, "|", m.text[:200]))
    pg.goto(URL, wait_until="load", timeout=30000)
    pg.wait_for_timeout(8000)
    info = pg.evaluate("""() => {
      const c = document.createElement('canvas');
      const gl2 = c.getContext('webgl2');
      const gl1 = c.getContext('webgl');
      return {
        webgl2: !!gl2,
        webgl1: !!gl1,
        canvasKit: typeof window.flutterCanvasKit,
        canvasKitLoaded: window.flutterCanvasKitLoaded ? 'pending/promise' : 'none',
        wasmGC: typeof WebAssembly !== 'undefined' && typeof WebAssembly.instantiateStreaming === 'function',
        flutter: Object.keys(window._flutter||{}),
        sceneHost: document.querySelectorAll('flt-scene-host').length,
      };
    }""")
    import json
    print(json.dumps(info, ensure_ascii=False, indent=2))
    b.close()
