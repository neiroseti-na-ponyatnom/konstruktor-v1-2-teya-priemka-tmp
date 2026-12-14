#!/usr/bin/env python3
# Тесты разработчика к выпуску v1.2 (в архив ученика не входят). Тесты 1–5 — с v1.1.
# Запуск: python3 testy/test_v1_2.py [папка агента]   (по умолчанию ../Агент-конструктор)
# 1) check_site ловит горизонтальную прокрутку как FAIL (на v1.0 этот тест падает: v1.0 давал PASS);
# 2) check_site не ругается на страницу без прокрутки;
# 3) snimki_sayta всегда печатает и сохраняет отчёт, без Traceback (на Windows был ConnectionResetError);
# 4) sloplint с исключениями агента: на чистой странице PASS, исключения названы;
# 5) нет сторонней библиотеки анимации и лицензий кроме MIT/Apache; все 16 живых блоков работают без библиотек.
# 6) установка: отчёт ровно 3 строки, фраза вызова с абсолютным путём, поведение «папки нет»;
# 7) рамка «только папка курса» и запрет пересоздания в установке и инструкции;
# 8) демо на онлайн-бренде, без слов старого офлайн-примера, адреса только example.*;
# 9) все картинки демо и живых блоков на месте и открываются через локальный сервер;
# 10) rulesync: файлы правил совпадают с исходником, ChatGPT и Claude-приложение собраны из него.
# Код выхода: 0 — все прошли, 1 — есть провал, 3 — нет браузера (тесты 1–3 пропущены).
import os, sys, shutil, subprocess, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
AGENT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(os.path.dirname(HERE), "Агент-конструктор")
PY = sys.executable
FX = os.path.join(HERE, "fixtures")
LIB = os.path.join(FX, "biblioteka_onlayn")
env = dict(os.environ, PYTHONIOENCODING="utf-8")
sys.path.insert(0, os.path.join(AGENT, "tools"))
try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass
fails = []
def run(cmd, timeout=400):
    r = subprocess.run(cmd, cwd=AGENT, capture_output=True, text=True, encoding="utf-8", errors="replace", env=env, timeout=timeout)
    return r.returncode, r.stdout, r.stderr
def check(name, ok, info=""):
    print(("PASS  " if ok else "FAIL  ") + name + ("" if ok else "  " + info[-600:]))
    if not ok:
        fails.append(name)
def copy(name):
    d = os.path.join(tempfile.mkdtemp(prefix="t12_"), name)
    shutil.copytree(os.path.join(FX, name), d)
    return d
import snimki_sayta as S
if not S.find_browser():
    print("ПРОПУСК: браузер не найден, тесты 1–3 не запускались")
    browser = False
else:
    browser = True
if browser:
    d = copy("vbok")
    code, out, err = run([PY, "tools/check_site.py", d, LIB])
    check("1. check_site: страница шире экрана телефона = FAIL", code == 1 and "шире экрана" in out, out + err)
    d = copy("bez_vboka")
    code, out, err = run([PY, "tools/check_site.py", d, LIB])
    check("2. check_site: страница без прокрутки = PASS", code == 0 and "шире экрана" not in out and "горизонтальной прокрутки нет" in out, out + err)
    d = copy("vbok")
    code, out, err = run([PY, "tools/snimki_sayta.py", d, "--metka", "test"])
    zam = os.path.join(d, "_снимки", "test_zamery.md")
    check("3a. snimki_sayta: отчёт напечатан и сохранён", code == 0 and "# Снимки сайта" in out and os.path.isfile(zam), out + err)
    check("3b. snimki_sayta: без Traceback и ConnectionResetError", "Traceback" not in err + out and "ConnectionResetError" not in err + out, err)
    check("3c. snimki_sayta: ЕДЕТ ВБОК с названием элемента", "ЕДЕТ ВБОК" in out and "h1 (" in out, out)
node = shutil.which("node")
if node and subprocess.run([node, "--version"], capture_output=True).returncode == 0:
    d = copy("bez_vboka")
    code, out, err = run([node, "tools/sloplint_agenta.mjs", d])
    check("4a. sloplint_agenta: чистая страница = PASS, исключения названы", code == 0 and "Исключения" in out and "shtamp-20" in out, out + err)
    d = copy("vbok")
    code, out, err = run([node, "tools/sloplint_agenta.mjs", d])
    check("4b. sloplint_agenta: настоящие FAIL страницы не снимаются", code == 1 and "[34]" in out, out + err)
else:
    print("ПРОПУСК: Node не найден, тест 4 не запускался")
# 5a. в папке агента нет следов сторонней библиотеки анимации; код только под MIT/Apache, OFL 1.1 только для файлов шрифтов
import re as _re
bad_hits, lic_bad, lic_n, ofl_fam = [], [], 0, set()
font_fam = set()
for dp, dn, fn in os.walk(AGENT):
    dn[:] = [x for x in dn if x not in ("__pycache__", "_снимки")]
    for n in dn + fn:
        if _re.search(r"gsap|scrolltrigger|splittext|drawsvg", n, _re.I):
            bad_hits.append(os.path.relpath(os.path.join(dp, n), AGENT))
    for n in fn:
        pth = os.path.join(dp, n)
        if n.lower().endswith((".woff2", ".woff", ".ttf", ".otf")):
            font_fam.add(os.path.splitext(n)[0].lower().replace("_", "").replace("-", ""))
        if n.lower().endswith((".md", ".txt", ".html", ".css", ".js", ".mjs", ".py", ".json")):
            t = open(pth, encoding="utf-8", errors="ignore").read()
            if _re.search(r"gsap|scrolltrigger|splittext|drawsvg", t, _re.I):
                bad_hits.append(os.path.relpath(pth, AGENT))
        if _re.match(r"(?i)^(license|licence|copying|ofl)", n) or os.path.basename(dp) == "LICENSES":
            lic_n += 1
            t = open(pth, encoding="utf-8", errors="ignore").read()
            rel = os.path.relpath(pth, AGENT)
            if _re.search(r"GNU (Affero |Lesser )?General Public|No Charge|Webflow|Creative Commons", t):
                lic_bad.append(rel); continue
            if "SIL OPEN FONT LICENSE Version 1.1" in t:
                m = _re.match(r"OFL-1\.1-([A-Za-z]+)\.txt$", n)
                if os.path.basename(dp) != "LICENSES" or not m:
                    lic_bad.append(rel + " (OFL не для шрифта)")
                else:
                    ofl_fam.add(m.group(1).lower())
                continue
            if not ("MIT License" in t or "Permission is hereby granted, free of charge" in t or "Apache License" in t):
                lic_bad.append(rel)
for f in sorted(ofl_fam - font_fam):
    lic_bad.append("OFL-1.1-%s без файлов шрифта" % f)
for f in sorted(font_fam - ofl_fam):
    lic_bad.append("шрифт %s без текста OFL в LICENSES" % f)
check("5a. нет файлов и упоминаний сторонней библиотеки анимации; код только MIT/Apache, OFL 1.1 только у шрифтов (%d файлов, шрифтов %d)" % (lic_n, len(font_fam)), not bad_hits and not lic_bad and lic_n >= 2, "следы: %s; лицензии: %s" % (bad_hits[:6], lic_bad))
# 5b. все 16 живых блоков работают без библиотек: отрабатывают, сцена идёт по прокрутке, «уменьшить движение» = конечный вид
if browser:
    d = copy("vse_bloki")
    for f in ("zhivye-bloki.js", "zhivye-bloki.css"):
        shutil.copy(os.path.join(AGENT, "priemy", "zhivye_bloki", f), d)
    import json as _json, time as _time
    srv = p = prof = None
    try:
        srv = S.start_server(d); url = "http://127.0.0.1:%d/index.html" % srv.server_address[1]
        p, prof, port = S.launch(S.find_browser()); ws = S.WS(S.page_ws(port)); ws.call("Page.enable")
        def nav(reduce):
            ws.call("Emulation.setDeviceMetricsOverride", {"width": 1280, "height": 800, "deviceScaleFactor": 1, "mobile": False})
            ws.call("Emulation.setEmulatedMedia", {"features": [{"name": "prefers-reduced-motion", "value": "reduce" if reduce else "no-preference"}]})
            ws.call("Page.navigate", {"url": url}); _time.sleep(1.5)
        nav(False)
        S.evaluate(ws, "(function(){var e=document.querySelector('[data-zhivoy=process-scroll]');scrollTo(0,e.getBoundingClientRect().top+scrollY+(e.offsetHeight-innerHeight)*0.5);return 1})()"); _time.sleep(1.5)
        mid = S.evaluate(ws, "document.querySelectorAll('[data-zhivoy=process-scroll] [data-step].is-on').length")
        S.evaluate(ws, "(function(){scrollTo(0,document.querySelector('[data-zhivoy=cifry]').getBoundingClientRect().top+scrollY-innerHeight*0.4);return 1})()"); _time.sleep(1.8)
        res = _json.loads(S.evaluate(ws, "JSON.stringify({g:document.querySelectorAll('[data-zhivoy-gotov]').length,n:document.querySelectorAll('[data-zhivoy]').length,err:window.__errs||[],c:[].map.call(document.querySelectorAll('[data-zhivoy=cifry] [data-count]'),function(x){return x.textContent})})"))
        nav(True)
        red = _json.loads(S.evaluate(ws, "JSON.stringify({on:document.querySelectorAll('[data-zhivoy=process-scroll] [data-step].is-on').length,all:document.querySelectorAll('[data-zhivoy=process-scroll] [data-step]').length,tr:[].map.call(document.querySelectorAll('[data-zhivoy=shema-sborka] [data-uzel]'),function(n){return n.style.transform}).filter(function(t){return t&&t.indexOf('translate(0px, 0px)')<0}).length})"))
        info = "сцена на 50%%: %s этапа; блоки %s/%s; ошибки %s; цифры %s; reduce: %s" % (mid, res["g"], res["n"], res["err"], res["c"], red)
        check("5b. 16 живых блоков без библиотек: отработали, сцена по прокрутке, «уменьшить движение» = конечный вид", res["n"] == 16 and res["g"] == 16 and not res["err"] and mid == 2 and "с 2 012" in res["c"] and red["on"] == red["all"] and red["tr"] == 0, info)
        print("   " + info)
    except Exception as e:
        check("5b. 16 живых блоков без библиотек", False, repr(e))
    finally:
        try: S.stop(p, prof)
        except Exception: pass
        try: S.stop_server(srv)
        except Exception: pass

# ===== v1.2 =====
import re as _re2, glob as _glob, urllib.request as _ur
def _txt(p):
    return open(p, encoding="utf-8-sig", errors="ignore").read()
# 6. Установка: отчёт ровно 3 строки, фраза вызова с абсолютным путём; поведение «папки нет» (macOS/Linux — ustanovit.sh; Windows проверяет proverka_windows.ps1)
if os.name != "nt" and shutil.which("bash"):
    _UNP = os.path.join(tempfile.mkdtemp(prefix="t12unp_"), "Агент-конструктор")  # как распакованный архив: установщик не внутри папки курса
    shutil.copytree(AGENT, _UNP, ignore=shutil.ignore_patterns("__pycache__", "_снимки", "FRAZA_VYZOVA.txt"))
    def _inst(home_setup, answer):
        h = tempfile.mkdtemp(prefix="t12home_")
        for d in ("Desktop", "Documents", "Downloads"):
            os.makedirs(os.path.join(h, d))
        open(os.path.join(h, "Downloads", "urok_3_1_agent.txt"), "w").write("чужой файл")
        home_setup(h)
        e = dict(env, HOME=h)
        r = subprocess.run(["bash", os.path.join(_UNP, "tools", "ustanovit.sh")], input=answer + "\n", capture_output=True, text=True, encoding="utf-8", errors="replace", env=e, timeout=120)
        return h, r.returncode, r.stdout + r.stderr
    h, code, out = _inst(lambda h: os.makedirs(os.path.join(h, "Documents", "Обучение нейросети")), "да")
    tail = out.split("ГОТОВО", 1)[-1].strip().split("\n")
    tail = [x for x in tail if x.strip() and not set(x.strip()) <= set("=") and "warning: setlocale" not in x]
    dst = os.path.join(h, "Documents", "Обучение нейросети", "Проекты", "Агент-конструктор")
    fraza_ok = len(tail) == 3 and tail[0] == "Агент лежит: " + dst and tail[1].startswith("Фраза вызова: Агент-конструктор: открой файл «" + dst + "/INSTRUKTSIYA_AGENTA.md»") and "агента заново не создавай" in tail[1] and tail[2].startswith("Дальше:")
    check("6a. установка: отчёт ровно 3 строки, фраза вызова с абсолютным путём", code == 0 and fraza_ok and os.path.isabs(dst), out[-900:])
    fz = os.path.join(dst, "FRAZA_VYZOVA.txt")
    check("6b. установка: фраза вызова сохранена в FRAZA_VYZOVA.txt, путь из фразы открывается", os.path.isfile(fz) and _txt(fz).strip() == tail[1][len("Фраза вызова: "):] and os.path.isfile(os.path.join(dst, "INSTRUKTSIYA_AGENTA.md")), out[-400:])
    check("6c. установка: «Загрузки» не тронуты, лишнего в домашней папке не появилось", sorted(os.listdir(os.path.join(h, "Downloads"))) == ["urok_3_1_agent.txt"] and sorted(os.listdir(h)) == ["Desktop", "Documents", "Downloads"], str(os.listdir(h)))
    h, code, out = _inst(lambda h: None, "")
    check("6d. папки «Обучение нейросети» нет, ответа нет: стоп, ничего не создано", code == 1 and "ЖДУ ВАШЕГО ОТВЕТА" in out and "создать её на Рабочем столе: " + os.path.join(h, "Desktop", "Обучение нейросети") in out and not os.listdir(os.path.join(h, "Desktop")), out[-600:])
    h, code, out = _inst(lambda h: None, "1")
    check("6e. папки нет, ответ 1: создана на Рабочем столе, агент там", code == 0 and os.path.isfile(os.path.join(h, "Desktop", "Обучение нейросети", "Проекты", "Агент-конструктор", "INSTRUKTSIYA_AGENTA.md")), out[-600:])
    h, code, out = _inst(lambda h: [os.makedirs(os.path.join(h, d, "Обучение нейросети")) for d in ("Desktop", "Documents")], "")
    check("6f. две папки курса: спрашивает номер, без ответа ничего не копирует", code == 1 and "нашла несколько папок" in out and not os.path.exists(os.path.join(h, "Desktop", "Обучение нейросети", "Проекты")) and not os.path.exists(os.path.join(h, "Documents", "Обучение нейросети", "Проекты")), out[-600:])
    # установщик, запущенный из Проекты/, ничего не копирует и говорит, что файл можно удалить
    h, code, out = _inst(lambda h: os.makedirs(os.path.join(h, "Documents", "Обучение нейросети")), "да")
    pr = os.path.join(h, "Documents", "Обучение нейросети", "Проекты")
    r = subprocess.run(["bash", os.path.join(pr, "Агент-конструктор", "tools", "ustanovit.sh")], input="", capture_output=True, text=True, encoding="utf-8", errors="replace", env=dict(env, HOME=h), timeout=60)
    check("6g. установщик из папки «Проекты»: «уже установлен», файл можно удалить", r.returncode == 0 and "АГЕНТ УЖЕ УСТАНОВЛЕН" in r.stdout and "можно удалить" in r.stdout, r.stdout[-400:])
else:
    print("ПРОПУСК: тесты 6 (установщик для Mac) на Windows проверяет proverka_windows.ps1")
# 7. Рамка «только папка курса» и запрет пересоздания — в установке и в инструкции агента
pr_txt = _txt(os.path.join(AGENT, "PROMT_USTANOVKI.txt"))
need_pr = ["абсолютн", "папка сессии", "НЕ папка курса", "Не ищи по всему компьютеру", "ровно 3 строки", "Агент лежит:", "Фраза вызова:", "Дальше:", "агента заново не создавай и по компьютеру не ищи", "НЕ копируй", "создать её на Рабочем столе", "Создаёшь папку только после ответа «1»"]
bad_pr = ["mdfind", "find ~", "-Recurse", "по всем дискам"]
check("7a. промпт установки: абсолютный путь, не папка сессии, 3 строки, без поиска по диску", all(x in pr_txt for x in need_pr) and not any(x in pr_txt for x in bad_pr), str([x for x in need_pr if x not in pr_txt] + [x for x in bad_pr if x in pr_txt]))
ins = _txt(os.path.join(AGENT, "INSTRUKTSIYA_AGENTA.md"))
need_in = ["## 2а.", "Агента заново не создаёшь никогда", "Не ищешь по компьютеру", "Без согласия человека ничего не смотришь за пределами папки курса", "Можно открыть <точный путь>?", "папка сессии"]
check("7b. инструкция агента: запрет пересоздания, поиска по диску и чтения вне папки курса без согласия", all(x in ins for x in need_in), str([x for x in need_in if x not in ins]))
files7 = ["AGENTS.md", "CLAUDE.md", "agent-profile/agent-konstruktor.md", ".claude/skills/agent-konstruktor/SKILL.md", ".agents/skills/agent-konstruktor/SKILL.md"]
check("7c. AGENTS.md, CLAUDE.md, профиль и навыки несут рамку", all("агента заново не создаёшь" in _txt(os.path.join(AGENT, f)) and "за пределами папки курса" in _txt(os.path.join(AGENT, f)) for f in files7), str([f for f in files7 if "агента заново не создаёшь" not in _txt(os.path.join(AGENT, f))]))
esli = _txt(os.path.join(AGENT, "ESLI_CHTO_TO_POSHLO_NE_TAK.md"))
check("7d. «Если что-то пошло не так»: папка сессии, файл вне папки курса, папки курса нет", "своей скрытой папке сессии" in esli and "Нужен файл вне папки курса" in esli and "Папки «Обучение нейросети» нет" in esli, "")
ust = _txt(os.path.join(AGENT, "tools", "ustanovit.sh")) + _txt(os.path.join(AGENT, "tools", "ustanovit.ps1"))
check("7e. установщики не смотрят в «Загрузки» и не ищут по диску", "Downloads" not in ust and "Загрузки" not in ust and "-Recurse" not in ust and "find " not in ust, "")
# 8. Демо и образец: онлайн-бренд, без слов старого офлайн-примера, адреса только example.*
_STOP = ['лсерк', 'лебем', 'домок', 'тнаврес', ']еяь[лутс', 'рватсер', 'ксретсам', 'веред', 'нопш', 'катсрев', 'токолдоп', 'рялотс', 'терубат', 'елед в овереД', 'воморГ', 'olserk', 'domok', 'katsrev', 'tokoldop', 'lebem', 'overed']  # слова старого офлайн-примера, записаны задом наперёд, чтобы поиск по папке не находил сам тест
FURN = _re2.compile("|".join(w[::-1] for w in _STOP), _re2.I)
hits, names = [], []
for dp, dn, fn in os.walk(AGENT):
    for n in dn + fn:
        if FURN.search(n):
            names.append(os.path.relpath(os.path.join(dp, n), AGENT))
    if os.sep + "vendor" in dp:
        continue
    for n in fn:
        if n.lower().endswith((".md", ".txt", ".html", ".css", ".js", ".mjs", ".py", ".json", ".ps1", ".sh")):
            if FURN.search(_txt(os.path.join(dp, n))):
                hits.append(os.path.relpath(os.path.join(dp, n), AGENT))
check("8a. нигде нет слов старого офлайн-примера: ни в текстах, ни в alt, ни в именах файлов", not hits and not names, str(hits[:8] + names[:8]))
url_bad = []
for root in ("priemy", "stili", "библиотека-образец"):
    for p in _glob.glob(os.path.join(AGENT, root, "**", "*"), recursive=True):
        if os.path.isfile(p) and p.endswith((".html", ".md", ".css", ".js")):
            for u in _re2.findall(r"https?://([A-Za-z0-9.-]+)", _txt(p)):
                if not _re2.search(r"(^|\.)example\.(com|org|net)$|^127\.0\.0\.1$|^www\.w3\.org$", u):
                    url_bad.append(os.path.relpath(p, AGENT) + " → " + u)
            if _re2.search(r"t\.me/|instagram\.com|vk\.com|@[a-z0-9_]{4,}_(nn|official)", _txt(p)):
                url_bad.append(os.path.relpath(p, AGENT) + " → соцсеть")
check("8b. в демо и образце адреса только example.com/.org/.net", not url_bad, str(url_bad[:8]))
lib = os.path.join(AGENT, "библиотека-образец")
code, out, err = run([PY, "tools/check_library.py", lib])
check("8c. библиотека-образец онлайн-бренда проходит check_library", code == 0 and "PASS" in out and "Запуск без суеты" in _txt(os.path.join(lib, "01-smysl-i-tip-sayta.md")), out[-500:] + err[-300:])
# 9. Картинки: все, на которые ссылаются демо и разметка живых блоков, лежат на месте и отдаются локальным сервером
def _refs(html_path):
    t = _txt(html_path)
    r = set(_re2.findall(r"""(?:src|data-img)=["']([^"'+]+\.(?:webp|jpg|jpeg|png|svg))["']""", t)) | set(_re2.findall(r"""url\(["']?([^"')+]+\.(?:webp|jpg|jpeg|png))["']?\)""", t))
    return [x for x in r if not x.startswith(("http:", "https:", "data:"))]
missing = []
for p in _glob.glob(os.path.join(AGENT, "priemy", "**", "*.html"), recursive=True) + _glob.glob(os.path.join(AGENT, "stili", "*", "*.html")) + [os.path.join(lib, "komponovka_varianty.html")]:
    for ref in _refs(p):
        if not os.path.isfile(os.path.join(os.path.dirname(p), ref)):
            missing.append(os.path.relpath(p, AGENT) + " → " + ref)
zb_readme = _txt(os.path.join(AGENT, "priemy", "zhivye_bloki", "README.md"))
zb_refs = sorted(set(_re2.findall(r"""(?:src=|url\()["']?(img/[^"')\s]+\.webp)""", zb_readme)))
for ref in zb_refs:
    if not os.path.isfile(os.path.join(AGENT, "priemy", "zhivye_bloki", ref)):
        missing.append("zhivye_bloki/README.md → " + ref)
check("9a. все картинки демо и разметки живых блоков на месте (в т. ч. «В работе» img/v-rabote.webp)", not missing and "img/v-rabote.webp" in zb_refs, str(missing[:10]))
srv = None
try:
    d = copy("vse_bloki")
    shutil.copytree(os.path.join(AGENT, "priemy", "zhivye_bloki", "img"), os.path.join(d, "img"), dirs_exist_ok=True)
    srv = S.start_server(d); base = "http://127.0.0.1:%d/" % srv.server_address[1]
    bad = []
    for ref in sorted(set(_refs(os.path.join(d, "index.html")) + zb_refs)):
        try:
            with _ur.urlopen(base + _ur.quote(ref), timeout=10) as resp:
                body = resp.read(16)
                if resp.status != 200 or not body.startswith(b"RIFF"):
                    bad.append(ref)
        except Exception as e:
            bad.append(ref + " " + repr(e)[:60])
    check("9b. картинки живых блоков открываются через локальный сервер (HTTP 200, webp)", not bad, str(bad))
except Exception as e:
    check("9b. картинки живых блоков открываются через локальный сервер", False, repr(e))
finally:
    try: S.stop_server(srv)
    except Exception: pass
if browser:
    p = prof = None
    try:
        d = copy("vse_bloki")
        srv = S.start_server(d); url = "http://127.0.0.1:%d/index.html" % srv.server_address[1]
        p, prof, port = S.launch(S.find_browser()); ws = S.WS(S.page_ws(port)); ws.call("Page.enable")
        ws.call("Page.navigate", {"url": url}); import time as _t; _t.sleep(2)
        S.evaluate(ws, "(function(){document.querySelectorAll('img').forEach(function(i){i.loading='eager'});return 1})()"); _t.sleep(1.5)
        broken = S.evaluate(ws, "JSON.stringify([].filter.call(document.images,function(i){return !(i.complete&&i.naturalWidth>0)}).map(function(i){return i.getAttribute('src')}))")
        check("9c. в браузере все картинки живых блоков загрузились (naturalWidth > 0)", broken == "[]", str(broken))
    except Exception as e:
        check("9c. в браузере все картинки живых блоков загрузились", False, repr(e))
    finally:
        try: S.stop(p, prof)
        except Exception: pass
        try: S.stop_server(srv)
        except Exception: pass


# 10. rulesync: файлы правил для Claude Code, Codex, Kimi Code, Cursor, Gemini CLI и AGENTS.md совпадают с исходником; инструкции ChatGPT собраны из AGENTS.md
import filecmp as _fc, importlib.util as _ilu
RS_SRC = next((p for p in (os.path.join(os.path.dirname(HERE), "docs", "rulesync"), os.path.join(os.path.dirname(HERE), "rulesync")) if os.path.isdir(os.path.join(p, ".rulesync"))), None)
RS_JS = os.environ.get("RULESYNC_JS") or next((p for p in (os.path.join(os.path.dirname(HERE), "node_modules", "rulesync", "dist", "cli", "index.js"),) if os.path.isfile(p)), None)
RS_FILES = ["AGENTS.md", "CLAUDE.md", ".cursor/rules/agent-konstruktor.mdc", ".kimi-code/AGENTS.md", ".claude/skills/agent-konstruktor/SKILL.md", ".agents/skills/agent-konstruktor/SKILL.md", ".cursor/skills/agent-konstruktor/SKILL.md", ".kimi-code/skills/agent-konstruktor/SKILL.md"]
check("10a. GEMINI.md = AGENTS.md (Gemini CLI читает тот же исходник)", os.path.isfile(os.path.join(AGENT, "GEMINI.md")) and _txt(os.path.join(AGENT, "GEMINI.md")) == _txt(os.path.join(AGENT, "AGENTS.md")), "")
if RS_SRC and RS_JS and shutil.which("node"):
    outd = tempfile.mkdtemp(prefix="t12rs_")
    r = subprocess.run([shutil.which("node"), RS_JS, "generate", "-t", "claudecode,codexcli,kimi-code,cursor,antigravity-cli", "-f", "rules,skills", "-o", outd, "-s"], cwd=RS_SRC, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
    diff = [f for f in RS_FILES if not (os.path.isfile(os.path.join(outd, f)) and open(os.path.join(outd, f), "rb").read().replace(b"\r\n", b"\n") == open(os.path.join(AGENT, f), "rb").read().replace(b"\r\n", b"\n"))]
    check("10b. rulesync: 8 файлов правил и навыков в агенте совпадают с новой генерацией из исходника", r.returncode == 0 and not diff, str(diff) + r.stderr[-300:])
else:
    print("ПРОПУСК 10b: нет исходника rulesync или самого rulesync (тест сборщика; в Actions он ставится)")
if RS_SRC:
    spec = _ilu.spec_from_file_location("sobrat_chatgpt", os.path.join(RS_SRC, "sobrat_chatgpt.py")); mod = _ilu.module_from_spec(spec); spec.loader.exec_module(mod)
    gpt = _txt(os.path.join(AGENT, "dlya_prilozheniy", "CHATGPT_INSTRUKTSII_PROEKTA.txt")).replace("\r\n", "\n")
    check("10c. инструкции проекта ChatGPT собраны из AGENTS.md и не длиннее 8000 знаков", gpt == mod.build(AGENT) and len(gpt) <= 8000 and "бизнес-тарифах" in gpt, str(len(gpt)))
import zipfile as _zf
zp = os.path.join(AGENT, "dlya_prilozheniy", "agent-konstruktor-claude-desktop.zip")
try:
    zs = _zf.ZipFile(zp).read("agent-konstruktor/SKILL.md").decode("utf-8")
    check("10d. навык для приложения Claude: ZIP с agent-konstruktor/SKILL.md, рамка на месте", "агента заново не создаёшь" in zs and len(zs.splitlines()) <= 500, "")
except Exception as e:
    check("10d. навык для приложения Claude: ZIP с agent-konstruktor/SKILL.md", False, repr(e))

print("ИТОГ: " + ("PASS" if not fails else "FAIL (%d)" % len(fails)))
sys.exit(1 if fails else (0 if browser else 3))
