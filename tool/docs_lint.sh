#!/usr/bin/env bash
# Линтер документации: ловит расхождения, которые ревьюер находит в последний час.
#
# Usage: tool/docs_lint.sh
# Exit:  0 — чисто, 1 — есть находки.
#
# Проверяет:
#   1. Мёртвые термины — отменённые сущности и значения, использованные как действующие.
#   2. Битые §-ссылки — цитируемая секция должна существовать в целевом файле.
#   3. Битые пути — упомянутый файл проекта должен существовать либо быть в списке
#      запланированных (tool/docs_lint_planned.txt).
#
# Из проверки 1 исключены:
#   - docs/_core/decisions.md — append-only, отменённые формулировки обязаны сохраниться;
#   - docs/01_product/outputs/tz.md — дословное ТЗ, правке не подлежит;
#   - строки-цитаты (начинаются с «>») — баннеры БОЛЬШОГО ИЗМЕНЕНИЯ;
#   - строки с маркером отмены («отменён», «выведен из употребления», «Заменён»,
#     «вместо», «Вырезано», «Устарело», «не подключено», «Ревизия»), то есть те,
#     где термин упомянут именно как мёртвый.

set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

found=0

FILES=$(find docs lib -name '*.md' \
  ! -path 'docs/_core/decisions.md' \
  ! -path 'docs/01_product/outputs/tz.md' | sort)
FILES="CLAUDE.md $FILES"

python3 - $FILES <<'PY' || found=1
import re, sys, pathlib

files = sys.argv[1:]
rc = 0

# ---------------------------------------------------------------- 1. мёртвые термины
DEAD = [
    (r'StudySession',            'сессия как сущность выведена из употребления'),
    (r'\bDeck\b',                'Deck выведен из употребления, единица работы — Round'),
    (r'HomeBloc',                'блок статистики называется StatisticsBloc'),
    (r'shared_preferences',      'заменён на Hive'),
    (r'cards\.json',             'словарь лежит в assets/data/words.json'),
    (r'24 карточ',               'колода из 24 карточек отменена: 50 слов в ассете'),
    (r'[Bb]ottom nav',           'bottom navigation отменён: два маршрута'),
    (r'лучший стрик за сессию',  'метрика называется рекордом'),
    (r'5 правильных ответ',      'порог запоминания 3'),
    (r'пять правильных',         'порог запоминания 3'),
    (r'на пятом',                'порог запоминания 3'),
    (r'0\.\.5',                  'прогресс слова 0..3'),
    (r'0\.\.4',                  'пул изучаемых 0..2'),
    (r'1\.\.4',                  '«изучаемые» на хоуме — прогресс 1..2'),
    (r'5 галоч|пять галоч',      'на карте 3 галочки'),
    (r'порог 5',                 'порог 3'),
    (r'AutoTabsRouter',          'вкладок нет, два обычных маршрута'),
    (r'экран прогресса',         'экран прогресса отменён, статистика на хоуме'),
]

RETIRED_CTX = re.compile(
    r'отмен|выведен|Заменён|заменён|вместо|Вырезано|Устарело|не подключено|'
    r'не ставим|Ревизия|Удалено|БОЛЬШОЕ ИЗМЕНЕНИЕ|перестал|больше не|'
    r'Было \| Стало|Supersedes',
    re.IGNORECASE,
)

for f in files:
    p = pathlib.Path(f)
    try:
        lines = p.read_text().splitlines()
    except OSError:
        continue
    for n, line in enumerate(lines, 1):
        if line.lstrip().startswith('>') or RETIRED_CTX.search(line):
            continue
        for pat, why in DEAD:
            if re.search(pat, line):
                print(f'МЁРТВЫЙ ТЕРМИН: {f}:{n} — {why}')
                print(f'    {line.strip()[:160]}')
                rc = 1

# ---------------------------------------------------------------- 2. битые §-ссылки
def headings(path):
    try:
        return set(re.findall(r'^#{2,4}\s+(\d+(?:\.\d+)*)', pathlib.Path(path).read_text(), re.M))
    except OSError:
        return None

def resolve(target, origin):
    for base in ('', 'docs/', str(pathlib.Path(origin).parent) + '/'):
        cand = pathlib.Path(base + target)
        if cand.is_file():
            return str(cand)
    return None

for f in files:
    p = pathlib.Path(f)
    try:
        lines = p.read_text().splitlines()
    except OSError:
        continue
    own = headings(f) or set()
    for n, line in enumerate(lines, 1):
        for m in re.finditer(r'(?<![.\w])§(\d+(?:\.\d+)*)', line):
            sec = m.group(1)
            # ближайший .md слева от § в этой же строке; иначе — сам файл
            # .md считается адресатом ссылки, только если стоит рядом (≤40 символов):
            # иначе «файл упомянут в начале строки, § — в конце» даёт ложную привязку
            befores = [b for b in re.finditer(r'`([^`]+\.md)`', line[:m.start()])
                       if m.start() - b.end() <= 40]
            if befores:
                target = befores[-1].group(1)
                cand = resolve(target, f)
                if cand is None:
                    continue                      # путь проверит блок 3
                hs = headings(cand)
                if hs is not None and hs and sec not in hs:
                    print(f'БИТАЯ §-ССЫЛКА: {f}:{n} → {target} §{sec} — такой секции нет')
                    rc = 1
            elif own and sec not in own:
                print(f'БИТАЯ §-ССЫЛКА: {f}:{n} → §{sec} — своей секции с таким номером нет')
                rc = 1

# ---------------------------------------------------------------- 3. битые пути
planned_file = pathlib.Path('tool/docs_lint_planned.txt')
planned = set()
if planned_file.is_file():
    planned = {l.strip() for l in planned_file.read_text().splitlines()
               if l.strip() and not l.startswith('#')}

PATH_RE = re.compile(r'`((?:docs|lib|tool|test|assets/data)/[^`\s]+\.(?:md|dart|sh|json|yaml))`')
seen_planned = set()

for f in files:
    p = pathlib.Path(f)
    try:
        lines = p.read_text().splitlines()
    except OSError:
        continue
    for n, line in enumerate(lines, 1):
        for m in PATH_RE.finditer(line):
            t = m.group(1)
            if any(c in t for c in '<>*{'):
                continue
            if pathlib.Path(t).exists():
                continue
            if t in planned:
                seen_planned.add(t)
                continue
            print(f'БИТЫЙ ПУТЬ: {f}:{n} → {t}')
            print('    файла нет. Создай его или внеси в tool/docs_lint_planned.txt')
            rc = 1

# запланированный путь, который уже создан, обязан уйти из списка
for t in sorted(planned):
    if pathlib.Path(t).exists():
        print(f'УСТАРЕЛ СПИСОК: {t} уже существует — убери из tool/docs_lint_planned.txt')
        rc = 1

sys.exit(rc)
PY

if [ "$found" -eq 0 ]; then
  echo "docs_lint: чисто"
else
  echo
  echo "docs_lint: найдены расхождения. Каждое — правило, которое где-то врёт."
  echo "Легитимное упоминание отменённого термина помечается словом-маркером"
  echo "(«отменён», «выведен из употребления», «вместо») или оформляется цитатой «>»."
fi
exit "$found"
