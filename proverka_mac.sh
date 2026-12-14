#!/bin/bash
# Независимая проверка v1.2 (Тея), macOS. Шаги промпта выполняются командами вместо нейросети.
set -u
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
repo="$GITHUB_WORKSPACE"; zipName='agent_konstruktor_v1.2.zip'; fails=0
check(){ if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fails=$((fails+1)); fi; }
echo "=== ОС"; sw_vers; uname -m
for c in python3 python node npm code claude codex kimi; do printf '%s -> %s\n' "$c" "$(command -v $c || echo нет)"; done
python3 --version; node --version
echo "=== sha256 архива"; shasum -a 256 "$repo/$zipName"

course="$HOME/Documents/Обучение нейросети"
mkdir -p "$course/Результаты/Бренд-директор"
printf 'учебная библиотека 3.1' > "$course/Результаты/Бренд-директор/01-smysl.md"
odd="$HOME/Documents/Мои файлы/архивы курса"; mkdir -p "$odd"; cp "$repo/$zipName" "$odd/$zipName"
rm -f "$HOME/Downloads/$zipName" "$HOME/Desktop/$zipName"
found=""
for p in "$PWD" "$HOME/Downloads" "$HOME/Desktop"; do [ -f "$p/$zipName" ] && found="$found $p/$zipName"; done
echo "шаг1 в обычных местах: ${found:-не найден}"
deep=$(find ~ -name "$zipName" 2>/dev/null); echo "$deep"
check "поиск find ~ нашёл архив в необычной папке" 'echo "$deep" | grep -q "архивы курса"'
md=$(mdfind -name "$zipName" 2>&1); echo "mdfind: ${md:-пусто}"
zip="$odd/$zipName"
tmp="$(dirname "$zip")/_tmp_unpack_konstruktor"; mkdir -p "$tmp"
unzip -q -o "$zip" -d "$tmp" && echo "unzip: ок" || { echo "unzip ОШИБКА"; fails=$((fails+1)); }
echo "--- корень распаковки:"; ls -A "$tmp"
echo "--- число записей в корне: $(ls -A "$tmp" | wc -l)"
check "в корне архива нет docs/" '[ ! -e "$tmp/docs" ]'
check "в корне архива нет ZAPUSK.txt" '[ ! -e "$tmp/ZAPUSK.txt" ]'
check "в корне 5 записей: папка агента + 4 файла запуска" '[ "$(ls -A "$tmp" | wc -l | tr -d " ")" = 5 ]'
check "файлы запуска: Установить.bat/.command, Проверить программы.bat/.command" '[ -f "$tmp/Установить.bat" ] && [ -x "$tmp/Установить.command" ] && [ -f "$tmp/Проверить программы.bat" ] && [ -x "$tmp/Проверить программы.command" ]'
src="$tmp/Агент-конструктор"
check "кириллица в именах после unzip" '[ -d "$src/библиотека-образец" ]'
check "ZAPUSK.txt лежит в папке агента" '[ -f "$src/ZAPUSK.txt" ]'
echo "--- ZAPUSK.txt п.2:"; sed -n 2p "$src/ZAPUSK.txt"
check "ZAPUSK п.2: обещает ответ 3 строками" 'sed -n 2p "$src/ZAPUSK.txt" | grep -q "3 строками"'
check "ZAPUSK п.2 не требует дождаться приветствия" '! sed -n 2p "$src/ZAPUSK.txt" | grep -qi "дождитесь"'
check "промпт шаг 4 запрещает приветствие от лица агента" 'grep -q "НЕ пиши приветствие от лица Агента-конструктора" "$src/PROMT_USTANOVKI.txt"'

# --- раскладка по промпту, шаги 2
dst="$course/Проекты/Агент-конструктор"
mkdir -p "$dst" "$course/.claude/agents" "$course/Входящие/Агент-конструктор" "$course/Результаты/Агент-конструктор"
cp -R "$src/." "$dst/"
cp "$src/agent-profile/agent-konstruktor.md" "$course/.claude/agents/agent-konstruktor.md"
for s in .claude/skills/agent-konstruktor .agents/skills/agent-konstruktor; do mkdir -p "$course/$s"; cp "$src/$s/SKILL.md" "$course/$s/SKILL.md"; done
for f in AGENTS.md CLAUDE.md; do
  p="$course/$f"; [ -f "$p" ] || : > "$p"
  if ! grep -q 'agent-konstruktor:start' "$p"; then
    cat >> "$p" <<'EOF'
<!-- agent-konstruktor:start -->
Агент «Агент-конструктор»: если человек пишет «Агент-конструктор», «@agent-konstruktor», «собери сайт» или «собери сайт по библиотеке» — до любого ответа полностью прочитай Проекты/Агент-конструктор/INSTRUKTSIYA_AGENTA.md и работай строго по нему; каждый ответ начинается шапкой [Агент-конструктор · …].
<!-- agent-konstruktor:end -->
EOF
  fi
done
rm -rf "$tmp"
echo "=== Иерархия после раскладки промптом"; ( cd "$course" && find . -maxdepth 4 -not -path './Проекты/Агент-конструктор/*/*' | sort )
for n in 'Проекты/Агент-конструктор/INSTRUKTSIYA_AGENTA.md' 'Проекты/Агент-конструктор/tools/check_site.py' 'Проекты/Агент-конструктор/tools/sloplint_agenta.mjs' 'Проекты/Агент-конструктор/ESLI_CHTO_TO_POSHLO_NE_TAK.md' 'Проекты/Агент-конструктор/ZAPUSK.txt' '.claude/agents/agent-konstruktor.md' '.claude/skills/agent-konstruktor/SKILL.md' '.agents/skills/agent-konstruktor/SKILL.md' 'Входящие/Агент-конструктор' 'Результаты/Агент-конструктор' AGENTS.md CLAUDE.md; do
  check "есть $n" "[ -e \"$course/$n\" ]"
done
check "чужой результат Бренд-директор не тронут" "[ \"\$(cat \"$course/Результаты/Бренд-директор/01-smysl.md\")\" = 'учебная библиотека 3.1' ]"
check "временная папка удалена" '[ ! -e "$tmp" ]'
check "архив остался" '[ -f "$zip" ]'
rm -rf /tmp/ref; mkdir /tmp/ref; unzip -q "$repo/$zipName" -d /tmp/ref
diff -r /tmp/ref/Агент-конструктор "$dst" && echo "PASS  разложенная промптом папка побайтно совпадает с архивом" || { echo "FAIL  разложенная папка отличается"; fails=$((fails+1)); }

agent="$dst"; cd "$agent"
echo "=== 38 приёмов"
echo "строка 2: $(sed -n 2p PRIEMY_PROFESSIONALA.md)"
n1=$(grep -cE '^### [0-9]+' PRIEMY_PROFESSIONALA.md); n2=$(grep -cE '^[0-9]+\. \*\*' PRIEMY_PROFESSIONALA.md); echo "заголовков ### N: $n1; строк «N. **»: $n2"
grep -n '38\|32 ' priemy/priemy_demo.html | head -3
check "число приёмов = 38" '[ "$n1" = 38 ] || [ "$n2" = 38 ]'
echo "=== GSAP / imagegen / TOGETHER"
g=$(grep -rliE 'gsap|scrolltrigger' . | grep -v vendor || true); echo "упоминания gsap вне vendor: ${g:-нет}"; gf=$(find . -iname '*gsap*' || true); echo "файлы gsap: ${gf:-нет}"
check "нет GSAP" '[ -z "$g" ] && [ -z "$gf" ] && [ ! -d libs ] && [ ! -d priemy/zhivye_bloki/libs ]'
ig=$(find . -iname '*imagegen*' || true); echo "файлы imagegen: ${ig:-нет}"; grep -rn 'TOGETHER' . | cut -c1-160 || true
check "нет imagegen.mjs и TOGETHER_API_KEY" '[ -z "$ig" ] && ! grep -rq "TOGETHER_API_KEY" .'
ls LICENSES

echo "=== Синтаксис"
python3 -m py_compile tools/*.py && echo "py_compile всех tools/*.py: ок" || { echo "py_compile ОШИБКА"; fails=$((fails+1)); }
for f in tools/*.js tools/*.mjs priemy/*/*.js priemy/*/*/*.js; do [ -f "$f" ] || continue; node --check "$f" >/dev/null 2>&1 && echo "ок $f" || echo "СИНТАКСИС ОШИБКА $f"; done

echo "=== cp1252: PYTHONIOENCODING=cp1252, все tools/*.py"
enc_fail=0
for f in tools/*.py; do
  for args in "" "net_takoy_папки" "stili/02_shveycarskaya_setka библиотека-образец"; do
    out=$(PYTHONIOENCODING=cp1252 python3 "$f" $args 2>&1)
    if echo "$out" | grep -q UnicodeEncodeError; then echo "UnicodeEncodeError: $f [$args]"; enc_fail=$((enc_fail+1)); fi
  done
done
check "cp1252 без UnicodeEncodeError во всех tools/*.py" "[ $enc_fail -eq 0 ]"

LIB="$repo/biblioteka_onlayn"
run(){ echo "--- $*"; "$@" 2>&1 | grep -vE '^\s*(\{|"Замеры)' | tail -40; echo "exit ${PIPESTATUS[0]}"; }
cpR(){ rm -rf "/tmp/$1"; cp -R "$repo/$1" "/tmp/$1"; echo "/tmp/$1"; }
echo "=== Инструменты на образцах"
run python3 tools/check_library.py "библиотека-образец"
V=$(cpR vbok); B=$(cpR bez_vboka); W=$(cpR vse_bloki)
echo "##### vbok (страница шире экрана телефона) — ожидается FAIL с ЕДЕТ ВБОК"
run python3 tools/check_site.py "$V" "$LIB"
echo "##### bez_vboka — ожидается PASS"
run python3 tools/check_site.py "$B" "$LIB"
echo "##### vse_bloki (16 блоков)"
run python3 tools/check_site.py "$W" "$LIB"
run python3 tools/check_site.py stili/02_shveycarskaya_setka "библиотека-образец"
run python3 tools/check_site.py "$repo/obrazec_bez_blokov" "библиотека-образец"
echo "##### snimki на vbok"
run python3 tools/snimki_sayta.py "$V" --metka proverka
ls -la "$V/_снимки" 2>&1
check "snimki: отчёт _снимки/proverka_zamery.md сохранён" '[ -f "$V/_снимки/proverka_zamery.md" ]'
echo "##### snimki на vse_bloki"
run python3 tools/snimki_sayta.py "$W" --metka proverka
ls "$W/_снимки" 2>&1
check "snimki на vse_bloki: отчёт сохранён" '[ -f "$W/_снимки/proverka_zamery.md" ]'
run python3 tools/check_koncepcii.py "$repo/obrazec_bez_blokov"
run python3 tools/shemy.py
echo "##### sloplint_agenta на bez_vboka"; run node tools/sloplint_agenta.mjs "$B"
echo "##### sloplint_agenta на vbok"; run node tools/sloplint_agenta.mjs "$V"
echo "##### sloplint_agenta на vse_bloki"; run node tools/sloplint_agenta.mjs "$W"
echo "##### vendor sloplint напрямую на bez_vboka"; run node vendor/hallmark/skills/hallmark/scripts/sloplint.mjs "$B"
echo "##### исключения"; cat tools/sloplint_isklyucheniya.json

echo "=== Установщик «Установить.command» (двойного щелчка здесь нет: запуск из терминала)"
IH="$HOME/inst"; rm -rf "$IH"; mkdir -p "$IH/Documents"; cp "$repo/$zipName" "$IH/"; (cd "$IH" && unzip -q "$zipName")
echo "--- нет папки курса"
HOME="$IH" bash "$IH/Установить.command" </dev/null 2>&1 | tail -6
check "без папки курса: «УСТАНОВКА НЕ ВЫПОЛНЕНА»" 'HOME="$IH" bash "$IH/Установить.command" </dev/null 2>&1 | grep -q "УСТАНОВКА НЕ ВЫПОЛНЕНА"'
mkdir -p "$IH/Documents/Обучение нейросети/Результаты/Бренд-директор"; echo keep > "$IH/Documents/Обучение нейросети/Результаты/Бренд-директор/01.md"
C2="$IH/Documents/Обучение нейросети"
for ans in "" "нет"; do
  echo "--- ответ «${ans}»"; printf '%s\n' "${ans}" | HOME="$IH" bash "$IH/Установить.command" 2>&1 | tail -4
  check "ответ «${ans}»: ничего не скопировано" '[ ! -e "$C2/Проекты/Агент-конструктор" ]'
done
echo "--- конец ввода без ответа"; HOME="$IH" bash "$IH/Установить.command" </dev/null 2>&1 | tail -3
check "без ввода: ничего не скопировано" '[ ! -e "$C2/Проекты/Агент-конструктор" ]'
echo "--- ответ «да»"; printf 'да\n' | HOME="$IH" bash "$IH/Установить.command" 2>&1 | tail -10
for n in 'Проекты/Агент-конструктор/INSTRUKTSIYA_AGENTA.md' '.claude/agents/agent-konstruktor.md' '.claude/skills/agent-konstruktor/SKILL.md' '.agents/skills/agent-konstruktor/SKILL.md' 'Входящие/Агент-конструктор' 'Результаты/Агент-конструктор' AGENTS.md CLAUDE.md; do
  check "установщик «да»: есть $n" "[ -e \"$C2/$n\" ]"
done
diff -r -x FRAZA_VYZOVA.txt /tmp/ref/Агент-конструктор "$C2/Проекты/Агент-конструктор" && echo "PASS  установщик: папка побайтно совпадает с архивом" || { echo "FAIL  установщик: папка отличается"; fails=$((fails+1)); }
check "установщик: Бренд-директор не тронут" '[ "$(cat "$C2/Результаты/Бренд-директор/01.md")" = keep ]'
echo "--- повторный запуск «да»"; printf 'да\n' | HOME="$IH" bash "$IH/Установить.command" 2>&1 | tail -3
check "повтор: блок в AGENTS.md один раз" '[ "$(grep -c "agent-konstruktor:start" "$C2/AGENTS.md")" = 1 ]'
check "повтор: блок в CLAUDE.md один раз" '[ "$(grep -c "agent-konstruktor:start" "$C2/CLAUDE.md")" = 1 ]'

echo "=== «Проверить программы.command»"
echo "--- с Python и Node, без ответа"; HOME="$IH" bash "$IH/Проверить программы.command" </dev/null 2>&1 | tail -25
saved="$PATH"; clean=""
IFS=':' read -ra parts <<< "$PATH"
for d in "${parts[@]}"; do
  [ -z "$d" ] && continue
  case "$(echo "$d" | tr 'A-Z' 'a-z')" in *python*|*node*) continue;; esac
  if [ "$d" = /usr/bin ] || [ "$d" = /bin ] || [ "$d" = /usr/sbin ] || [ "$d" = /sbin ]; then clean="${clean:+$clean:}$d"; continue; fi
  [ -e "$d/python3" ] || [ -e "$d/python" ] || [ -e "$d/node" ] && continue
  clean="${clean:+$clean:}$d"
done
echo "=== Тесты разработчика test_v1_2.py (дополнительно)"
rm -rf /tmp/dev; mkdir -p /tmp/dev/testy/fixtures
cp "$repo/testy/test_v1_2.py" /tmp/dev/testy/
for n in vbok bez_vboka vse_bloki biblioteka_onlayn; do cp -R "$repo/$n" /tmp/dev/testy/fixtures/; done
cp -R /tmp/ref/Агент-конструктор /tmp/dev/
(cd /tmp/dev && python3 testy/test_v1_2.py 2>&1 | tail -20); echo "test_v1_2 exit ${PIPESTATUS[0]}"


echo "=== v1.2: сценарии замечаний v1.1"
NAME="Обучение нейросети"
# 1) установка по промпту из скрытой папки сессии MiniMax (шаги выполнены командами вместо нейросети)
MH="$HOME/mm"; rm -rf "$MH"; SESS="$MH/.minimax/sessions/s-001/workspace"; mkdir -p "$SESS" "$MH/Downloads" "$MH/Desktop/Обучение нейросети/Результаты/Бренд-директор"
echo keep > "$MH/Desktop/Обучение нейросети/Результаты/Бренд-директор/01.md"
cp "$repo/$zipName" "$MH/Downloads/"; echo 'чужой файл' > "$MH/Downloads/drugoy_urok.txt"; mkdir -p "$MH/Downloads/Агент другого урока"
MC="$MH/Desktop/Обучение нейросети"
echo "--- шаг 1: echo HOME; ls -d"; ( cd "$SESS" && HOME="$MH" bash -c 'echo "$HOME"; ls -d "$HOME/Desktop" "$HOME/Documents" "$HOME/Downloads" 2>/dev/null' )
echo "--- шаг 2: поиск точного имени"; Z=""; for p in "$SESS" "$MH/Downloads" "$MH/Desktop" "$MH/Documents"; do [ -f "$p/$zipName" ] && { Z="$p/$zipName"; break; }; done; echo "архив: $Z"
check "архив найден в Загрузках по точному имени" '[ -n "$Z" ]'
CF=""; for p in "$MH/Desktop/$NAME" "$MH/Documents/$NAME"; do [ -d "$p" ] && CF="$p"; done; echo "папка курса: $CF"
TMPU="$CF/_ustanovka_vremenno"; mkdir -p "$TMPU"; unzip -q -o "$Z" -d "$TMPU"
MD="$CF/Проекты/Агент-конструктор"; mkdir -p "$MD" "$CF/.claude/agents" "$CF/Входящие/Агент-конструктор" "$CF/Результаты/Агент-конструктор"
cp -R "$TMPU/Агент-конструктор/." "$MD/"
cp "$TMPU/Агент-конструктор/agent-profile/agent-konstruktor.md" "$CF/.claude/agents/"
for s in .claude/skills/agent-konstruktor .agents/skills/agent-konstruktor; do mkdir -p "$CF/$s"; cp "$TMPU/Агент-конструктор/$s/SKILL.md" "$CF/$s/SKILL.md"; done
printf '%s\n' "Агент-конструктор: открой файл «$MD/INSTRUKTSIYA_AGENTA.md» и работай строго по нему. Если файл не открывается — напиши, что видишь, и остановись: агента заново не создавай и по компьютеру не ищи." > "$MD/FRAZA_VYZOVA.txt"
rm -rf "$TMPU"
echo "--- содержимое папки сессии после установки:"; ls -A "$SESS" | sed 's/^/  /'; echo "  (записей: $(ls -A "$SESS" | wc -l | tr -d ' '))"
check "MiniMax: папка сессии осталась пустой" '[ -z "$(ls -A "$SESS")" ]'
check "MiniMax: агент в <Рабочий стол>/Обучение нейросети/Проекты" '[ -f "$MD/INSTRUKTSIYA_AGENTA.md" ]'
check "MiniMax: в «Проекты» нет .command/.bat" '[ -z "$(find "$CF/Проекты" -maxdepth 2 \( -name "*.command" -o -name "*.bat" \))" ]'
check "MiniMax: Бренд-директор не тронут" '[ "$(cat "$CF/Результаты/Бренд-директор/01.md")" = keep ]'
check "MiniMax: Загрузки не изменены (3 записи как было)" '[ "$(ls -A "$MH/Downloads" | wc -l | tr -d " ")" = 3 ]'
FP=$(sed -n 's/.*«\([^»]*INSTRUKTSIYA_AGENTA\.md\)».*/\1/p' "$MD/FRAZA_VYZOVA.txt"); echo "путь из фразы вызова: $FP"
check "фраза вызова: абсолютный путь, файл открывается из папки сессии" '( cd "$SESS" && [ "${FP#/}" != "$FP" ] && [ -r "$FP" ] )'
cat "$MD/FRAZA_VYZOVA.txt"

# 2) установщик: отчёт ровно 3 строки
echo "--- отчёт установщика после «да» (строки после ГОТОВО):"
OUT=$(printf 'да\n' | HOME="$IH" bash "$IH/Установить.command" 2>&1)
REP=$(printf '%s\n' "$OUT" | awk 'f && NF && !/^====/ {print} /ГОТОВО/ {f=1}')
printf '%s\n' "$REP" | cat -n
check "отчёт «Установить» ровно 3 строки" '[ "$(printf "%s\n" "$REP" | grep -c .)" = 3 ]'
check "отчёт: 1 строка «Агент лежит: <абсолютный путь>»" 'printf "%s\n" "$REP" | sed -n 1p | grep -q "^Агент лежит: /"'
check "отчёт: 2 строка — фраза вызова с абсолютным путём к INSTRUKTSIYA_AGENTA.md" 'printf "%s\n" "$REP" | sed -n 2p | grep -q "^Фраза вызова: Агент-конструктор: открой файл «/.*INSTRUKTSIYA_AGENTA.md»"'
FZ="$C2/Проекты/Агент-конструктор/FRAZA_VYZOVA.txt"
check "FRAZA_VYZOVA.txt совпадает с фразой из отчёта" '[ -f "$FZ" ] && [ "$(cat "$FZ")" = "$(printf "%s\n" "$REP" | sed -n 2p | sed "s/^Фраза вызова: //")" ]'
check "в «Проекты» после установщика нет .command/.bat" '[ -z "$(find "$C2/Проекты" -maxdepth 2 \( -name "*.command" -o -name "*.bat" \))" ]'
echo "--- содержимое Проекты:"; ls -A "$C2/Проекты"; ls -A "$C2/Проекты/Агент-конструктор" | tr '\n' ' '; echo

# 3) папки курса нет
NH="$HOME/nofolder"; rm -rf "$NH"; mkdir -p "$NH/Desktop" "$NH/Documents"; cp "$repo/$zipName" "$NH/"; (cd "$NH" && unzip -q "$zipName")
echo "--- папки нет, без ответа"; HOME="$NH" bash "$NH/Установить.command" </dev/null 2>&1 | tail -8
check "папки нет, без ответа: ничего не создано на Рабочем столе" '[ ! -e "$NH/Desktop/Обучение нейросети" ] && [ ! -e "$NH/Documents/Обучение нейросети" ]'
check "папки нет, без ответа: задан вопрос «ЖДУ ВАШЕГО ОТВЕТА»" 'HOME="$NH" bash "$NH/Установить.command" </dev/null 2>&1 | grep -q "ЖДУ ВАШЕГО ОТВЕТА"'
echo "--- папки нет, ответ «нет»"; printf 'нет\n' | HOME="$NH" bash "$NH/Установить.command" 2>&1 | tail -3
check "папки нет, «нет»: ничего не создано" '[ ! -e "$NH/Desktop/Обучение нейросети" ]'
echo "--- папки нет, ответ «1»"; printf '1\n' | HOME="$NH" bash "$NH/Установить.command" 2>&1 | tail -8
check "папки нет, «1»: создана на Рабочем столе и агент там" '[ -f "$NH/Desktop/Обучение нейросети/Проекты/Агент-конструктор/INSTRUKTSIYA_AGENTA.md" ]'

# 4) установщик, скопированный в Проекты
cp "$IH/Установить.command" "$IH/Проверить программы.command" "$C2/Проекты/" 2>/dev/null
echo "--- Установить.command из Проекты"; HOME="$IH" bash "$C2/Проекты/Установить.command" </dev/null 2>&1 | tail -6
check "установщик из «Проекты»: «АГЕНТ УЖЕ УСТАНОВЛЕН»" 'HOME="$IH" bash "$C2/Проекты/Установить.command" </dev/null 2>&1 | grep -q "АГЕНТ УЖЕ УСТАНОВЛЕН"'
rm -f "$C2/Проекты/Установить.command" "$C2/Проекты/Проверить программы.command"

echo "=== БЕЗ Python и Node"
SH="$HOME/bez_pn"; rm -rf "$SH"; mkdir -p "$SH"
for c in python3 python node npm; do printf '#!/bin/sh\nexit 127\n' > "$SH/$c"; chmod +x "$SH/$c"; done
export PATH="$SH:$clean"
for c in python3 python node npm; do printf '%s -> %s\n' "$c" "$(command -v $c || echo нет)"; done
check "Python и Node не запускаются (нет или заглушка с кодом 127)" '! python3 --version >/dev/null 2>&1 && ! python --version >/dev/null 2>&1 && ! node --version >/dev/null 2>&1'
echo "--- python3 tools/check_site.py без Python:"; python3 tools/check_site.py "$B" "$LIB" 2>&1; echo "код=$?"
echo "--- node sloplint_agenta без Node:"; node tools/sloplint_agenta.mjs "$B" 2>&1; echo "код=$?"
echo "--- Проверить программы без Python/Node, без ответа:"; HOME="$IH" bash "$IH/Проверить программы.command" </dev/null 2>&1 | tail -22
echo "--- Проверить программы без Python/Node, ответ «нет»:"; printf 'нет\nнет\nнет\n' | HOME="$IH" bash "$IH/Проверить программы.command" 2>&1 | tail -14
check "пример сайта — обычный HTML" "/usr/bin/grep -qi '<html' stili/02_shveycarskaya_setka/index.html"
export PATH="$saved"
echo "=== ИТОГ: fails=$fails"
[ $fails -eq 0 ]
