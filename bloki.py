import sys, os
from pathlib import Path
from playwright.sync_api import sync_playwright
import threading, functools, http.server
d = Path(sys.argv[1]).resolve()
_h = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(d))
_srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), _h); threading.Thread(target=_srv.serve_forever, daemon=True).start()
url = 'http://127.0.0.1:%d/index.html' % _srv.server_address[1]
MEASURE = """() => { const blocks=[...document.querySelectorAll('[data-zhivoy]')].map(e=>{ const hidden=[...e.querySelectorAll('*')].filter(x=>parseFloat(getComputedStyle(x).opacity)<0.05 && x.getBoundingClientRect().height>0).length; return {id:e.getAttribute('data-zhivoy'),gotov:e.getAttribute('data-zhivoy-gotov')==='1',h:Math.round(e.offsetHeight),text:(e.textContent||'').trim().length,hiddenKids:hidden};}); return {blocks, sw:document.documentElement.scrollWidth, cw:document.documentElement.clientWidth, errs:window.__errs||[]}; }"""
def scroll_all(p):
    H = p.evaluate("document.documentElement.scrollHeight")
    for y in range(0, H, 300): p.evaluate(f"window.scrollTo(0,{y})"); p.wait_for_timeout(120)
    p.evaluate("window.scrollTo(0,document.documentElement.scrollHeight)"); p.wait_for_timeout(600)
    for y in range(H, 0, -600): p.evaluate(f"window.scrollTo(0,{y})"); p.wait_for_timeout(60)
    p.evaluate("window.scrollTo(0,document.documentElement.scrollHeight)"); p.wait_for_timeout(600)
with sync_playwright() as pw:
    engines = [('Chrome', lambda: pw.chromium.launch(channel='chrome')),
               ('Edge', lambda: pw.chromium.launch(channel='msedge')),
               ('WebKit', lambda: pw.webkit.launch())]
    for name, launch in engines:
        try: b = launch()
        except Exception as e: print('НЕ ЗАПУЩЕН', name, str(e).splitlines()[0]); continue
        for mode in ['обычный', 'reduced-motion', 'без JS', 'без сети']:
            ctx = b.new_context(viewport={'width':1280,'height':800}, reduced_motion='reduce' if mode=='reduced-motion' else 'no-preference', java_script_enabled=mode!='без JS')
            net = []
            if mode=='без сети':
                ctx.route(lambda u: u.startswith('http') and '127.0.0.1' not in u, lambda r: (net.append(r.request.url), r.abort()))
            p = ctx.new_page(); perr=[]; p.on('pageerror', lambda e: perr.append(str(e)))
            p.goto(url); p.wait_for_timeout(500)
            if mode!='без JS': scroll_all(p)
            m = p.evaluate(MEASURE); n=len(m['blocks'])
            gotov = sum(x['gotov'] for x in m['blocks'])
            empty = [x['id'] for x in m['blocks'] if x['h']<=40 or x['text']==0]
            print(f"{name} · {mode} · блоков {n} · gotov {'—' if mode=='без JS' else gotov} · пустых {','.join(empty) or 0} · ширина {m['sw']}/{m['cw']} · ошибки JS {' | '.join(perr+m['errs']) or 0}" + (f" · запросов в сеть {len(net)} {' '.join(net)}" if mode=='без сети' else ''))
            ctx.close()
        ctx = b.new_context(viewport={'width':390,'height':844}); p = ctx.new_page(); p.goto(url); scroll_all(p); m = p.evaluate(MEASURE)
        print(f"{name} · телефон 390 · блоков {len(m['blocks'])} · gotov {sum(x['gotov'] for x in m['blocks'])} · ширина {m['sw']}/{m['cw']} · " + ('ЕДЕТ ВБОК' if m['sw']>m['cw'] else 'вбок не едет'))
        ctx.close(); b.close()
