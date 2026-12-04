# 点进第一个会话，验证 session/page 历史消息分页与气泡渲染。
import json
from playwright.sync_api import sync_playwright

URL = "http://127.0.0.1:8233/"
SHOT = r"C:\Users\Administrator\Doubao\chats\2026-11-28\new-chat-39\screenshots\wave9_chat.png"

console = []
reqs = []

with sync_playwright() as p:
    browser = p.chromium.launch(channel="chrome", headless=True)
    page = browser.new_page(viewport={"width": 1280, "height": 900})

    def on_console(msg):
        if msg.type in ("error", "warning"):
            console.append((msg.type, msg.text[:400]))

    def on_pageerror(err):
        console.append(("pageerror", str(err)[:400]))

    def on_response(resp):
        if "/pocket/" in resp.url:
            reqs.append({"method": resp.request.method, "url": resp.url, "status": resp.status})

    page.on("console", on_console)
    page.on("pageerror", on_pageerror)
    page.on("response", on_response)

    page.goto(URL, wait_until="networkidle", timeout=30000)
    page.wait_for_timeout(6000)

    first = page.locator("text=小肥鱼").first
    first.click()
    page.wait_for_timeout(3500)
    page.screenshot(path=SHOT, full_page=False)
    body = page.inner_text("body")

    print("=== POCKET REQUESTS ===")
    for r in reqs:
        print(json.dumps(r, ensure_ascii=False))
    print("=== CONSOLE ===")
    for kind, text in console:
        print(kind, text)
    print("=== BODY TEXT (head) ===")
    print(body[:1800])
    browser.close()
