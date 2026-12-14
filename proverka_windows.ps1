#requires -Version 5
# Независимая проверка v1.2 (Тея), Windows. Шаги промпта выполняются командами вместо нейросети.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$repo = $env:GITHUB_WORKSPACE
$zipName = 'agent_konstruktor_v1.2.zip'
$fails = 0
function Say($m){ Write-Output $m }
function Check($name, $cond, $detail){ if($cond){ Say "PASS  $name  $detail" } else { Say "FAIL  $name  $detail"; $script:fails++ } }
Say "=== ОС"; Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, OSArchitecture | Format-List | Out-String | Write-Output
foreach($c in 'python','python3','py','node','npm','code','claude','codex','kimi'){ $g = Get-Command $c -ErrorAction SilentlyContinue; Say "$c -> $(if($g){$g.Source}else{'нет'})" }
Say "кодовая страница консоли: $(chcp)"; Say "python stdout encoding по умолчанию: $(python -c 'import sys;print(sys.stdout.encoding)')"
Say "=== sha256 архива"; (Get-FileHash "$repo\$zipName" -Algorithm SHA256).Hash

$U = $env:USERPROFILE
$course = Join-Path $U 'Documents\Обучение нейросети'
New-Item -ItemType Directory -Force -Path (Join-Path $course 'Результаты\Бренд-директор') | Out-Null
Set-Content -LiteralPath (Join-Path $course 'Результаты\Бренд-директор\01-smysl.md') -Value 'учебная библиотека 3.1' -Encoding UTF8
$odd = Join-Path $U 'Documents\Мои файлы\архивы курса'
New-Item -ItemType Directory -Force -Path $odd | Out-Null
Copy-Item -LiteralPath "$repo\$zipName" -Destination (Join-Path $odd $zipName) -Force
Remove-Item -LiteralPath (Join-Path $U "Downloads\$zipName") -ErrorAction SilentlyContinue
Remove-Item -LiteralPath (Join-Path $U "Desktop\$zipName") -ErrorAction SilentlyContinue
$found = @()
foreach($p in @((Get-Location).Path, "$U\Downloads", "$U\Desktop", "$U\OneDrive\Desktop", "$U\OneDrive\Рабочий стол")){ $c = Join-Path $p $zipName; if(Test-Path -LiteralPath $c){ $found += $c } }
Say "шаг1 в обычных местах: $(if($found){$found -join '; '}else{'не найден'})"
$deep = @(Get-ChildItem -Path $env:USERPROFILE -Filter $zipName -Recurse -ErrorAction SilentlyContinue | ForEach-Object FullName)
$deep | ForEach-Object { Say $_ }
Check "поиск по профилю нашёл архив в необычной папке" (($deep | Where-Object { $_ -like '*архивы курса*' }).Count -ge 1) ''
$zip = Join-Path $odd $zipName
$tmp = Join-Path $odd '_tmp_unpack_konstruktor'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try { Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force; Say "Expand-Archive: ок" } catch { Say "Expand-Archive ОШИБКА: $_"; $fails++ }
Say "--- корень распаковки:"; $rootItems = @(Get-ChildItem -LiteralPath $tmp -Force); $rootItems | ForEach-Object { Say $_.Name }
Check "в корне архива нет docs/" (-not (Test-Path -LiteralPath (Join-Path $tmp 'docs'))) ''
Check "в корне архива нет ZAPUSK.txt" (-not (Test-Path -LiteralPath (Join-Path $tmp 'ZAPUSK.txt'))) ''
Check "в корне 5 записей: папка агента + 4 файла запуска" ($rootItems.Count -eq 5) "записей $($rootItems.Count)"
$launchOk = $true; foreach($l in 'Установить.bat','Установить.command','Проверить программы.bat','Проверить программы.command'){ if(-not (Test-Path -LiteralPath (Join-Path $tmp $l))){ $launchOk = $false } }
Check "файлы запуска: Установить.bat/.command, Проверить программы.bat/.command" $launchOk ''
$src = Join-Path $tmp 'Агент-конструктор'
Check "кириллица в именах после Expand-Archive" (Test-Path -LiteralPath (Join-Path $src 'библиотека-образец')) ''
Check "ZAPUSK.txt лежит в папке агента" (Test-Path -LiteralPath (Join-Path $src 'ZAPUSK.txt')) ''
$zl = [IO.File]::ReadAllLines((Join-Path $src 'ZAPUSK.txt'), [Text.Encoding]::UTF8)
Say "--- ZAPUSK.txt п.2: $($zl[1])"
Check "ZAPUSK п.2: обещает ответ 3 строками" ($zl[1] -match '3 строками') ''
Check "ZAPUSK п.2 не требует дождаться приветствия" ($zl[1] -notmatch 'дождитесь') ''
$promt = [IO.File]::ReadAllText((Join-Path $src 'PROMT_USTANOVKI.txt'), [Text.Encoding]::UTF8)
Check "промпт шаг 4 запрещает приветствие от лица агента" ($promt -match 'НЕ пиши приветствие от лица Агента-конструктора') ''

$dst = Join-Path $course 'Проекты\Агент-конструктор'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item -Path (Join-Path $src '*') -Destination $dst -Recurse -Force
Get-ChildItem -LiteralPath $src -Force -Directory | Where-Object { $_.Name.StartsWith('.') } | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $dst -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $course '.claude\agents') | Out-Null
Copy-Item -LiteralPath (Join-Path $src 'agent-profile\agent-konstruktor.md') -Destination (Join-Path $course '.claude\agents\agent-konstruktor.md') -Force
foreach($s in '.claude\skills\agent-konstruktor', '.agents\skills\agent-konstruktor'){ $to = Join-Path $course $s; New-Item -ItemType Directory -Force -Path $to | Out-Null; Copy-Item -LiteralPath (Join-Path $src "$s\SKILL.md") -Destination (Join-Path $to 'SKILL.md') -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $course 'Входящие\Агент-конструктор') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $course 'Результаты\Агент-конструктор') | Out-Null
$block = @"
<!-- agent-konstruktor:start -->
Агент «Агент-конструктор»: если человек пишет «Агент-конструктор», «@agent-konstruktor», «собери сайт» или «собери сайт по библиотеке» — до любого ответа полностью прочитай Проекты/Агент-конструктор/INSTRUKTSIYA_AGENTA.md и работай строго по нему; каждый ответ начинается шапкой [Агент-конструктор · …].
<!-- agent-konstruktor:end -->
"@
foreach($f in 'AGENTS.md','CLAUDE.md'){ $p = Join-Path $course $f; if(-not (Test-Path -LiteralPath $p)){ Set-Content -LiteralPath $p -Value '' -Encoding UTF8 }; $t = Get-Content -LiteralPath $p -Raw -Encoding UTF8; if($t -notmatch 'agent-konstruktor:start'){ Add-Content -LiteralPath $p -Value $block -Encoding UTF8 } }
Remove-Item -LiteralPath $tmp -Recurse -Force
Say "=== Иерархия после раскладки промптом"
Get-ChildItem -LiteralPath $course -Force -Recurse -Depth 3 | Where-Object { $_.FullName -notmatch 'Проекты\\Агент-конструктор\\.+\\' } | ForEach-Object { Say $_.FullName.Substring($course.Length) }
$need = @('Проекты\Агент-конструктор\INSTRUKTSIYA_AGENTA.md','Проекты\Агент-конструктор\tools\check_site.py','Проекты\Агент-конструктор\tools\sloplint_agenta.mjs','Проекты\Агент-конструктор\ESLI_CHTO_TO_POSHLO_NE_TAK.md','Проекты\Агент-конструктор\ZAPUSK.txt','Проекты\Агент-конструктор\.claude\skills\agent-konstruktor\SKILL.md','.claude\agents\agent-konstruktor.md','.claude\skills\agent-konstruktor\SKILL.md','.agents\skills\agent-konstruktor\SKILL.md','Входящие\Агент-конструктор','Результаты\Агент-конструктор','AGENTS.md','CLAUDE.md')
foreach($n in $need){ Check "есть $n" (Test-Path -LiteralPath (Join-Path $course $n)) '' }
Check "чужой результат Бренд-директор не тронут" ((Get-Content -LiteralPath (Join-Path $course 'Результаты\Бренд-директор\01-smysl.md') -Raw -Encoding UTF8).Trim() -eq 'учебная библиотека 3.1') ''
Check "временная папка удалена" (-not (Test-Path -LiteralPath $tmp)) ''
Check "архив остался" (Test-Path -LiteralPath $zip) ''
$ref = Join-Path $env:TEMP 'ref'; Remove-Item -LiteralPath $ref -Recurse -Force -ErrorAction SilentlyContinue
Expand-Archive -LiteralPath "$repo\$zipName" -DestinationPath $ref -Force
$refA = Join-Path $ref 'Агент-конструктор'
function DiffDirs($a, $b){ $d = 0; Get-ChildItem -LiteralPath $a -Recurse -File -Force | ForEach-Object { $mk = (Split-Path $a -Leaf) + '\'; $rel = $_.FullName.Substring($_.FullName.LastIndexOf($mk) + $mk.Length); $o = Join-Path $b $rel; if(-not (Test-Path -LiteralPath $o) -or (Get-FileHash -LiteralPath $_.FullName).Hash -ne (Get-FileHash -LiteralPath $o).Hash){ $d++; Say "отличие: $rel" } }; return $d }
$diff = DiffDirs $refA $dst
Check "разложенная промптом папка побайтно совпадает с архивом" ($diff -eq 0) "отличий $diff"

$agent = $dst
Push-Location $agent
Say "=== 38 приёмов"
$pl = [IO.File]::ReadAllLines((Join-Path $agent 'PRIEMY_PROFESSIONALA.md'), [Text.Encoding]::UTF8)
Say "строка 2: $($pl[1])"
$n1 = @($pl | Where-Object { $_ -match '^### \d+' }).Count
Say "заголовков ### N: $n1"
Check "число приёмов = 38" ($n1 -eq 38 -and $pl[1] -match '38') ''
Select-String -LiteralPath (Join-Path $agent 'priemy\priemy_demo.html') -Pattern '38 приёмов|32 приём' -Encoding UTF8 | ForEach-Object { Say "priemy_demo.html:$($_.LineNumber): $($_.Line.Trim().Substring(0, [Math]::Min(120, $_.Line.Trim().Length)))" }

Say "=== GSAP / imagegen / TOGETHER"
$all = Get-ChildItem -LiteralPath $agent -Recurse -Force
$gf = @($all | Where-Object { $_.Name -match '(?i)gsap|scrolltrigger' }); Say "файлы gsap: $(if($gf){($gf.FullName) -join '; '}else{'нет'})"
$gt = @($all | Where-Object { -not $_.PSIsContainer -and $_.FullName -notmatch '\\vendor\\' -and $_.Extension -in '.md','.txt','.html','.css','.js','.mjs','.py','.json' } | Where-Object { [IO.File]::ReadAllText($_.FullName) -match '(?i)gsap|scrolltrigger' }); Say "упоминания gsap вне vendor: $(if($gt){($gt.FullName) -join '; '}else{'нет'})"
Check "нет GSAP" ($gf.Count -eq 0 -and $gt.Count -eq 0) ''
$ig = @($all | Where-Object { $_.Name -match '(?i)imagegen' }); Say "файлы imagegen: $(if($ig){($ig.FullName) -join '; '}else{'нет'})"
$tk = @($all | Where-Object { -not $_.PSIsContainer -and $_.Extension -in '.md','.txt','.html','.css','.js','.mjs','.py','.json' } | Where-Object { [IO.File]::ReadAllText($_.FullName) -match 'TOGETHER_API_KEY' })
$all | Where-Object { -not $_.PSIsContainer } | ForEach-Object { if(Select-String -LiteralPath $_.FullName -Pattern 'TOGETHER' -Quiet -ErrorAction SilentlyContinue){ Say "TOGETHER в: $($_.FullName.Substring($agent.Length))" } }
Check "нет imagegen.mjs и TOGETHER_API_KEY" ($ig.Count -eq 0 -and $tk.Count -eq 0) ''
Get-ChildItem -LiteralPath (Join-Path $agent 'LICENSES') | ForEach-Object { Say "LICENSES\$($_.Name)" }

Say "=== Синтаксис"
& python -m py_compile (Get-ChildItem -LiteralPath (Join-Path $agent 'tools') -Filter *.py | ForEach-Object FullName); Check "py_compile всех tools/*.py" ($LASTEXITCODE -eq 0) "exit $LASTEXITCODE"
$js = Get-ChildItem -LiteralPath $agent -Recurse -File | Where-Object { $_.Extension -in '.js','.mjs' }
foreach($f in $js){ & node --check $f.FullName *> $null; Say "$(if($LASTEXITCODE -eq 0){'ок'}else{'СИНТАКСИС ОШИБКА'}) $($f.FullName.Substring($agent.Length))" }

function RunPy($exe, [string[]]$a, $enc){
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $exe; $psi.WorkingDirectory = (Get-Location).ProviderPath; $psi.Arguments = ($a | ForEach-Object { if($_ -match '\s'){ '"' + $_ + '"' } else { $_ } }) -join ' '
  $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.UseShellExecute = $false
  $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
  if($enc){ $psi.EnvironmentVariables['PYTHONIOENCODING'] = $enc } else { $psi.EnvironmentVariables.Remove('PYTHONIOENCODING') | Out-Null; $psi.EnvironmentVariables.Remove('PYTHONUTF8') | Out-Null }
  $p = [System.Diagnostics.Process]::Start($psi); $o = $p.StandardOutput.ReadToEnd(); $e = $p.StandardError.ReadToEnd(); $p.WaitForExit()
  return @{ out = $o + $e; code = $p.ExitCode }
}
$pys = Get-ChildItem -LiteralPath (Join-Path $agent 'tools') -Filter *.py | ForEach-Object Name
$cases = @( ,@(); ,@('net_takoy_папки'); ,@('stili/02_shveycarskaya_setka','библиотека-образец') )
foreach($mode in 'cp1252','обычная'){
  Say "=== Консоль $mode : все tools/*.py"
  $bad = 0
  foreach($f in $pys){
    foreach($c in $cases){
      $a = @("tools/$f") + $c
      if($mode -eq 'cp1252'){ $r = RunPy 'python' $a 'cp1252' } else { $r = RunPy 'python' $a $null }
      if($r.out -match 'UnicodeEncodeError'){ $bad++; Say "UnicodeEncodeError: $f [$($c -join ' ')] код=$($r.code)"; Say (($r.out -split "\r?\n" | Select-Object -Last 3) -join "\n") }
    }
  }
  Check "$mode без UnicodeEncodeError во всех tools/*.py" ($bad -eq 0) "падений $bad"
}
function Run([string[]]$a){ Say "--- python $($a -join ' ')"; $r = RunPy 'python' $a 'utf-8'; $lines = $r.out -split "\r?\n" | Where-Object { $_ -notmatch '^\s*\{' }; if($lines.Count -gt 40){ $lines = $lines[($lines.Count-40)..($lines.Count-1)] }; Say ($lines -join "\n"); Say "exit $($r.code)"; return $r }
function CpR($name){ $d = Join-Path $env:TEMP "fx_$name"; Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue; Copy-Item -LiteralPath (Join-Path $repo $name) -Destination $d -Recurse; return $d }
$LIB = Join-Path $repo 'biblioteka_onlayn'
Say "=== Инструменты на образцах"
Run @('tools/check_library.py','библиотека-образец') | Out-Null
$V = CpR 'vbok'; $B = CpR 'bez_vboka'; $W = CpR 'vse_bloki'
Say "##### vbok (страница шире экрана телефона) — ожидается FAIL"
$r = Run @('tools/check_site.py',$V,$LIB)
Check "check_site на vbok: FAIL и «шире экрана»" ($r.code -eq 1 -and $r.out -match 'шире экрана') "код $($r.code)"
Say "##### bez_vboka — ожидается PASS"
$r = Run @('tools/check_site.py',$B,$LIB)
Check "check_site на bez_vboka: PASS, горизонтальной прокрутки нет" ($r.code -eq 0 -and $r.out -match 'горизонтальной прокрутки нет') "код $($r.code)"
Say "##### vse_bloki (16 блоков)"
Run @('tools/check_site.py',$W,$LIB) | Out-Null
Run @('tools/check_site.py','stili/02_shveycarskaya_setka','библиотека-образец') | Out-Null
Run @('tools/check_site.py',"$repo\obrazec_bez_blokov",'библиотека-образец') | Out-Null
Say "##### snimki на vbok"
$r = Run @('tools/snimki_sayta.py',$V,'--metka','proverka')
Get-ChildItem -LiteralPath (Join-Path $V '_снимки') -ErrorAction SilentlyContinue | ForEach-Object { Say "  $($_.Name) $($_.Length)" }
Check "snimki на vbok: отчёт напечатан (# Снимки сайта)" ($r.out -match '# Снимки сайта') ''
Check "snimki на vbok: отчёт _снимки/proverka_zamery.md сохранён" (Test-Path -LiteralPath (Join-Path $V '_снимки\proverka_zamery.md')) ''
Check "snimki на vbok: без Traceback и ConnectionResetError" ($r.out -notmatch 'Traceback|ConnectionResetError') ''
Check "snimki на vbok: ЕДЕТ ВБОК назван" ($r.out -match 'ЕДЕТ ВБОК') ''
Say "##### snimki на vse_bloki"
$r = Run @('tools/snimki_sayta.py',$W,'--metka','proverka')
Get-ChildItem -LiteralPath (Join-Path $W '_снимки') -ErrorAction SilentlyContinue | ForEach-Object { Say "  $($_.Name) $($_.Length)" }
Check "snimki на vse_bloki: отчёт сохранён, без Traceback" ((Test-Path -LiteralPath (Join-Path $W '_снимки\proverka_zamery.md')) -and $r.out -notmatch 'Traceback|ConnectionResetError') ''
Run @('tools/check_koncepcii.py',"$repo\obrazec_bez_blokov") | Out-Null
Say "--- node tools/sloplint_agenta.mjs bez_vboka"; & node tools/sloplint_agenta.mjs $B 2>&1 | Out-String | Write-Output; $sc = $LASTEXITCODE; Say "exit $sc"
Check "sloplint_agenta на bez_vboka: PASS" ($sc -eq 0) "код $sc"
Say "--- node tools/sloplint_agenta.mjs vbok"; & node tools/sloplint_agenta.mjs $V 2>&1 | Out-String | Write-Output; Say "exit $LASTEXITCODE"
Say "--- node tools/sloplint_agenta.mjs vse_bloki"; & node tools/sloplint_agenta.mjs $W 2>&1 | Out-String | Write-Output; Say "exit $LASTEXITCODE"
Say "--- vendor sloplint напрямую bez_vboka"; & node vendor/hallmark/skills/hallmark/scripts/sloplint.mjs $B 2>&1 | Out-String | Write-Output; Say "exit $LASTEXITCODE"
Pop-Location

Say "=== Тесты разработчика test_v1_2.py (дополнительно, не доказательство сами по себе)"
New-Item -ItemType Directory -Force -Path (Join-Path $env:TEMP 'dev') | Out-Null
Copy-Item -LiteralPath (Join-Path $repo 'testy\test_v1_2.py') -Destination (Join-Path $env:TEMP 'dev\test_v1_2.py') -Force
foreach($n in 'vbok','bez_vboka','vse_bloki','biblioteka_onlayn'){ Copy-Item -LiteralPath (Join-Path $repo $n) -Destination (Join-Path $env:TEMP "dev\$n") -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $env:TEMP 'dev\fixtures') | Out-Null
Get-ChildItem -LiteralPath (Join-Path $env:TEMP 'dev') -Directory | Where-Object { $_.Name -ne 'fixtures' } | ForEach-Object { Move-Item -LiteralPath $_.FullName -Destination (Join-Path $env:TEMP 'dev\fixtures') -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $env:TEMP 'dev\testy') | Out-Null; Move-Item -LiteralPath (Join-Path $env:TEMP 'dev\fixtures') -Destination (Join-Path $env:TEMP 'dev\testy\fixtures') -Force; Move-Item -LiteralPath (Join-Path $env:TEMP 'dev\test_v1_2.py') -Destination (Join-Path $env:TEMP 'dev\testy\test_v1_2.py') -Force; Copy-Item -LiteralPath $refA -Destination (Join-Path $env:TEMP 'dev\Агент-конструктор') -Recurse -Force
$env:PYTHONIOENCODING = 'utf-8'
& python (Join-Path $env:TEMP 'dev\testy\test_v1_2.py') 2>&1 | Out-String | Write-Output; Say "test_v1_2 exit $LASTEXITCODE"

Say "=== Установщик «Установить.bat» (двойного щелчка здесь нет: запуск из cmd)"
$IH = Join-Path $env:TEMP 'inst'; Remove-Item -LiteralPath $IH -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force -Path (Join-Path $IH 'Documents') | Out-Null
Copy-Item -LiteralPath "$repo\$zipName" -Destination $IH
Push-Location $IH; Expand-Archive -LiteralPath $zipName -DestinationPath $IH -Force; Pop-Location
$savedUP = $env:USERPROFILE
function Inst([string]$input_){ $env:NOPAUSE = '1'; $o = ($input_ | cmd /c "chcp 65001 >nul & call `"$IH\Установить.bat`" 2>&1" | Out-String); $code = $LASTEXITCODE; return @{ out = $o; code = $code } }
$env:USERPROFILE = $IH
Say "--- нет папки курса"; $r = Inst ''; Say $r.out; Say "код $($r.code)"
Check "без папки курса: «УСТАНОВКА НЕ ВЫПОЛНЕНА»" ($r.out -match 'УСТАНОВКА НЕ ВЫПОЛНЕНА') ''
$C2 = Join-Path $IH 'Documents\Обучение нейросети'
New-Item -ItemType Directory -Force -Path (Join-Path $C2 'Результаты\Бренд-директор') | Out-Null
Set-Content -LiteralPath (Join-Path $C2 'Результаты\Бренд-директор\01.md') -Value keep
foreach($ans in '', 'нет'){
  Say "--- ответ «$ans»"; $r = Inst $ans; Say (($r.out -split "\r?\n" | Select-Object -Last 4) -join "\n"); Say "код $($r.code)"
  Check "ответ «$ans»: ничего не скопировано" (-not (Test-Path -LiteralPath (Join-Path $C2 'Проекты\Агент-конструктор'))) ''
}
Say "--- ответ «да»"; $r = Inst 'да'; Say (($r.out -split "\r?\n" | Select-Object -Last 8) -join "\n"); Say "код $($r.code)"
foreach($n in 'Проекты\Агент-конструктор\INSTRUKTSIYA_AGENTA.md','.claude\agents\agent-konstruktor.md','.claude\skills\agent-konstruktor\SKILL.md','.agents\skills\agent-konstruktor\SKILL.md','Входящие\Агент-конструктор','Результаты\Агент-конструктор','AGENTS.md','CLAUDE.md'){ Check "установщик «да»: есть $n" (Test-Path -LiteralPath (Join-Path $C2 $n)) '' }
$d2 = DiffDirs $refA (Join-Path $C2 'Проекты\Агент-конструктор')
Check "установщик: папка побайтно совпадает с архивом" ($d2 -eq 0) "отличий $d2"
Check "установщик: Бренд-директор не тронут" ((Get-Content -LiteralPath (Join-Path $C2 'Результаты\Бренд-директор\01.md') -Raw).Trim() -eq 'keep') ''
Say "--- повторный запуск «да»"; $r = Inst 'да'; Say "код $($r.code)"
foreach($f in 'AGENTS.md','CLAUDE.md'){ $cnt = ([regex]::Matches([IO.File]::ReadAllText((Join-Path $C2 $f)), 'agent-konstruktor:start')).Count; Check "повтор: блок в $f один раз" ($cnt -eq 1) "блоков $cnt" }

function Prog([string]$input_, [string]$args_){ $env:NOPAUSE = '1'; $o = ($input_ | cmd /c "chcp 65001 >nul & call `"$IH\Проверить программы.bat`" $args_ 2>&1" | Out-String); return $o }
Say "=== «Проверить программы.bat», с Python и Node, без ответа"; Say (Prog '' '')
Say "=== «Проверить программы.bat --tolko-proverka»"; Say (Prog '' '--tolko-proverka')
if(Test-Path -LiteralPath (Join-Path $IH 'Агент-конструктор\proverka_programm.txt')){ Say "--- proverka_programm.txt:"; Say ([IO.File]::ReadAllText((Join-Path $IH 'Агент-конструктор\proverka_programm.txt'), [Text.Encoding]::UTF8)) }
$env:USERPROFILE = $savedUP


Say "=== v1.2: сценарии замечаний v1.1"
$courseName = 'Обучение нейросети'
# 1) установка по промпту из скрытой папки сессии MiniMax (шаги выполнены командами вместо нейросети)
$MH = Join-Path $env:TEMP 'mm'; Remove-Item -LiteralPath $MH -Recurse -Force -ErrorAction SilentlyContinue
$SESS = Join-Path $MH '.minimax\sessions\s-001\workspace'
foreach($p in $SESS, (Join-Path $MH 'Downloads'), (Join-Path $MH 'Desktop')){ New-Item -ItemType Directory -Force -Path $p | Out-Null }
$MC = Join-Path $MH "Desktop\$courseName"
New-Item -ItemType Directory -Force -Path (Join-Path $MC 'Результаты\Бренд-директор') | Out-Null
Set-Content -LiteralPath (Join-Path $MC 'Результаты\Бренд-директор\01.md') -Value keep
Copy-Item -LiteralPath "$repo\$zipName" -Destination (Join-Path $MH 'Downloads')
Set-Content -LiteralPath (Join-Path $MH 'Downloads\drugoy_urok.txt') -Value 'чужой файл'
New-Item -ItemType Directory -Force -Path (Join-Path $MH 'Downloads\Агент другого урока') | Out-Null
Say "--- шаг 2: поиск точного имени"; $Z = $null
foreach($p in $SESS, (Join-Path $MH 'Downloads'), (Join-Path $MH 'Desktop'), (Join-Path $MH 'Documents')){ $c = Join-Path $p $zipName; if(-not $Z -and (Test-Path -LiteralPath $c)){ $Z = $c } }
Say "архив: $Z"
Check "архив найден в Загрузках по точному имени" ([bool]$Z) ''
$CF = $null
foreach($p in (Join-Path $MH "Desktop\$courseName"), (Join-Path $MH "Documents\$courseName")){ if(-not $CF -and (Test-Path -LiteralPath $p)){ $CF = $p } }
Say "папка курса: $CF"
$TMPU = Join-Path $CF '_ustanovka_vremenno'; New-Item -ItemType Directory -Force -Path $TMPU | Out-Null
Expand-Archive -LiteralPath $Z -DestinationPath $TMPU -Force
$MD = Join-Path $CF 'Проекты\Агент-конструктор'
foreach($p in $MD, (Join-Path $CF '.claude\agents'), (Join-Path $CF 'Входящие\Агент-конструктор'), (Join-Path $CF 'Результаты\Агент-конструктор')){ New-Item -ItemType Directory -Force -Path $p | Out-Null }
Copy-Item -Path (Join-Path $TMPU 'Агент-конструктор\*') -Destination $MD -Recurse -Force
Get-ChildItem -LiteralPath (Join-Path $TMPU 'Агент-конструктор') -Force -Hidden | Where-Object { $_.Name -like '.*' } | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $MD -Recurse -Force }
Copy-Item -LiteralPath (Join-Path $TMPU 'Агент-конструктор\agent-profile\agent-konstruktor.md') -Destination (Join-Path $CF '.claude\agents')
foreach($s in '.claude\skills\agent-konstruktor', '.agents\skills\agent-konstruktor'){ $t = Join-Path $CF $s; New-Item -ItemType Directory -Force -Path $t | Out-Null; Copy-Item -LiteralPath (Join-Path $TMPU "Агент-конструктор\$s\SKILL.md") -Destination $t }
$fraza = "Агент-конструктор: открой файл «$MD\INSTRUKTSIYA_AGENTA.md» и работай строго по нему. Если файл не открывается — напиши, что видишь, и остановись: агента заново не создавай и по компьютеру не ищи."
[IO.File]::WriteAllText((Join-Path $MD 'FRAZA_VYZOVA.txt'), $fraza + "`n", (New-Object Text.UTF8Encoding $false))
Remove-Item -LiteralPath $TMPU -Recurse -Force
$sessItems = @(Get-ChildItem -LiteralPath $SESS -Force)
Say "--- папка сессии после установки, записей: $($sessItems.Count)"
Check "MiniMax: папка сессии осталась пустой" ($sessItems.Count -eq 0) ''
Check "MiniMax: агент в <Рабочий стол>\Обучение нейросети\Проекты" (Test-Path -LiteralPath (Join-Path $MD 'INSTRUKTSIYA_AGENTA.md')) ''
Check "MiniMax: скрытые папки агента скопированы" ((Test-Path -LiteralPath (Join-Path $MD '.cursor')) -and (Test-Path -LiteralPath (Join-Path $MD '.kimi-code')) -and (Test-Path -LiteralPath (Join-Path $MD '.claude'))) ''
$bad = @(Get-ChildItem -LiteralPath (Join-Path $CF 'Проекты') -Force | Where-Object { $_.Name -match '\.(command|bat)$' }); $badIn = @(Get-ChildItem -LiteralPath (Join-Path $CF 'Проекты') -Recurse -Force -File | Where-Object { $_.Extension -in '.command', '.bat' }); Say ("  .bat/.command в «Проекты» напрямую: $($bad.Count); внутри папки агента: $($badIn.Count)"); $bad = @($bad) + @($badIn)
Check "MiniMax: в «Проекты» нет .command/.bat" ($bad.Count -eq 0) "найдено $($bad.Count)"
Check "MiniMax: Бренд-директор не тронут" ((Get-Content -LiteralPath (Join-Path $MC 'Результаты\Бренд-директор\01.md') -Raw).Trim() -eq 'keep') ''
Check "MiniMax: Загрузки не изменены (3 записи как было)" (@(Get-ChildItem -LiteralPath (Join-Path $MH 'Downloads') -Force).Count -eq 3) ''
$ft = [IO.File]::ReadAllText((Join-Path $MD 'FRAZA_VYZOVA.txt'), [Text.Encoding]::UTF8).Trim()
$m = [regex]::Match($ft, '«([^»]*INSTRUKTSIYA_AGENTA\.md)»'); $FP = $m.Groups[1].Value
Say "путь из фразы вызова: $FP"; Say $ft
Push-Location $SESS
Check "фраза вызова: абсолютный путь, файл открывается из папки сессии" ([IO.Path]::IsPathRooted($FP) -and (Test-Path -LiteralPath $FP)) ''
Pop-Location

# 2) установщик: отчёт ровно 3 строки
$env:USERPROFILE = $IH
Say "--- отчёт установщика после «да» (строки после ГОТОВО):"
$r = Inst 'да'
$lines = $r.out -split "\r?\n"
$idx = -1; for($i=0; $i -lt $lines.Count; $i++){ if($lines[$i] -match 'ГОТОВО'){ $idx = $i } }
$rep = @(); if($idx -ge 0){ $rep = @($lines[($idx+1)..($lines.Count-1)] | Where-Object { $_.Trim() -and $_ -notmatch '^\s*====' -and $_ -notmatch 'Press any key|нажмите любую' }) }
$k = 0; foreach($l in $rep){ $k++; Say ("  {0}  {1}" -f $k, $l.Trim()) }
Check "отчёт «Установить» ровно 3 строки" ($rep.Count -eq 3) "строк $($rep.Count)"
if($rep.Count -ge 3){
  Check "отчёт: 1 строка «Агент лежит: <абсолютный путь>»" ($rep[0].Trim() -match '^Агент лежит: [A-Za-z]:\\') $rep[0]
  Check "отчёт: 2 строка — фраза вызова с абсолютным путём к INSTRUKTSIYA_AGENTA.md" ($rep[1].Trim() -match '^Фраза вызова: Агент-конструктор: открой файл «[A-Za-z]:\\.*INSTRUKTSIYA_AGENTA\.md»') $rep[1]
  $fzp = Join-Path $C2 'Проекты\Агент-конструктор\FRAZA_VYZOVA.txt'
  $fz = if(Test-Path -LiteralPath $fzp){ [IO.File]::ReadAllText($fzp, [Text.Encoding]::UTF8).Trim() } else { '' }
  Check "FRAZA_VYZOVA.txt совпадает с фразой из отчёта" ($fz -and $fz -eq ($rep[1].Trim() -replace '^Фраза вызова: ', '')) $fz
}
$bad2 = @(Get-ChildItem -LiteralPath (Join-Path $C2 'Проекты') -Force | Where-Object { $_.Name -match '\.(command|bat)$' })
Check "в «Проекты» после установщика нет .command/.bat" ($bad2.Count -eq 0) ''
Say "--- содержимое Проекты:"; Get-ChildItem -LiteralPath (Join-Path $C2 'Проекты') -Force | ForEach-Object { Say "  $($_.Name)" }
Say ((Get-ChildItem -LiteralPath (Join-Path $C2 'Проекты\Агент-конструктор') -Force | ForEach-Object { $_.Name }) -join ' ')

# 3) папки курса нет
$NH = Join-Path $env:TEMP 'nofolder'; Remove-Item -LiteralPath $NH -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path (Join-Path $NH 'Desktop'), (Join-Path $NH 'Documents') | Out-Null
Copy-Item -LiteralPath "$repo\$zipName" -Destination $NH
Expand-Archive -LiteralPath (Join-Path $NH $zipName) -DestinationPath $NH -Force
$env:USERPROFILE = $NH
function Created(){ (Test-Path -LiteralPath (Join-Path $NH "Desktop\$courseName")) -or (Test-Path -LiteralPath (Join-Path $NH "Documents\$courseName")) -or (Test-Path -LiteralPath (Join-Path $NH "OneDrive\Desktop\$courseName")) }
Say "--- папки нет, без ответа"; $r = Inst ''; Say $r.out
Check "папки нет, без ответа: ничего не создано на Рабочем столе" (-not (Created)) ''
Check "папки нет, без ответа: задан вопрос «ЖДУ ВАШЕГО ОТВЕТА»" ($r.out -match 'ЖДУ ВАШЕГО ОТВЕТА') ''
Say "--- папки нет, ответ «нет»"; $r = Inst 'нет'; Say (($r.out -split "\r?\n" | Select-Object -Last 3) -join "\n")
Check "папки нет, «нет»: ничего не создано" (-not (Created)) ''
Say "--- папки нет, ответ «1»"; $r = Inst '1'; Say (($r.out -split "\r?\n" | Select-Object -Last 8) -join "\n")
Check "папки нет, «1»: создана на Рабочем столе и агент там" ((Test-Path -LiteralPath (Join-Path $NH "Desktop\$courseName\Проекты\Агент-конструктор\INSTRUKTSIYA_AGENTA.md")) -or (Test-Path -LiteralPath (Join-Path $NH "OneDrive\Desktop\$courseName\Проекты\Агент-конструктор\INSTRUKTSIYA_AGENTA.md"))) ''
Say "--- Desktop:"; Get-ChildItem -LiteralPath $NH -Force -Recurse -Depth 1 | ForEach-Object { Say "  $($_.FullName)" }

# 4) установщик, скопированный в Проекты
$env:USERPROFILE = $IH
Copy-Item -LiteralPath (Join-Path $IH 'Установить.bat') -Destination (Join-Path $C2 'Проекты')
Copy-Item -LiteralPath (Join-Path $IH 'Проверить программы.bat') -Destination (Join-Path $C2 'Проекты')
Say "--- Установить.bat из Проекты"
$env:NOPAUSE = '1'; $o = ('' | cmd /c "chcp 65001 >nul & call `"$C2\Проекты\Установить.bat`" 2>&1" | Out-String); Say $o
Check "установщик из «Проекты»: «АГЕНТ УЖЕ УСТАНОВЛЕН»" ($o -match 'АГЕНТ УЖЕ УСТАНОВЛЕН') ''
Remove-Item -LiteralPath (Join-Path $C2 'Проекты\Установить.bat'), (Join-Path $C2 'Проекты\Проверить программы.bat') -Force
$env:USERPROFILE = $savedUP

Say "=== БЕЗ Python и Node"
$clean = ($env:PATH -split ';') | Where-Object { $_ -and ($_ -notmatch '(?i)python|nodejs|node') -and -not (Test-Path -LiteralPath (Join-Path $_ 'python.exe')) -and -not (Test-Path -LiteralPath (Join-Path $_ 'node.exe')) -and -not (Test-Path -LiteralPath (Join-Path $_ 'py.exe')) }
$saved = $env:PATH
$env:PATH = ($clean -join ';')
foreach($c in 'python','python3','py','node','npm'){ $g = Get-Command $c -ErrorAction SilentlyContinue; Say "$c -> $(if($g){$g.Source}else{'нет'})" }
Check "Python и Node отсутствуют в PATH" (-not (Get-Command python -ErrorAction SilentlyContinue) -and -not (Get-Command node -ErrorAction SilentlyContinue) -and -not (Get-Command py -ErrorAction SilentlyContinue)) ''
Push-Location $agent
Say "--- python без Python:"; try { & python tools/check_site.py $B 2>&1 | Out-String | Write-Output } catch { Say "$_" }
Say "--- node sloplint_agenta без Node:"; try { & node tools/sloplint_agenta.mjs $B 2>&1 | Out-String | Write-Output } catch { Say "$_" }
Pop-Location
$env:USERPROFILE = $IH
Say "--- Проверить программы без Python/Node, без ответа:"; Say (Prog '' '')
$env:USERPROFILE = $savedUP
$env:PATH = $saved
Say "=== ИТОГ: fails=$fails"
if($fails -gt 0){ exit 1 } else { exit 0 }
