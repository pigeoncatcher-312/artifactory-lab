#!/usr/bin/env bash
# build-report.sh — собирает report.md из report/*.md и вывода в out/
# Маркеры в report/*.md:
#   @@out task07/upload@@        вставить out/task07/upload.txt блоком кода
#   @@file pro10-ci/publish.yml@@ вставить файл репозитория блоком кода
#   @@shot task03-home.png@@     вставить скриншот из screenshots/
set -euo pipefail
cd "$(dirname "$0")"

# Проверка стиля текста: без «ё», без «;» в прозе (кроме пунктов списка).
bad=0
for f in report/*.md; do
  if grep -n 'ё' "$f"; then echo "  ^ буква ё в $f" >&2; bad=1; fi
  if grep -nE ';' "$f" | grep -vE '^[0-9]+:\s*([-*]|[0-9]+\.) ' | grep -v '@@'; then
    echo "  ^ точка с запятой в прозе: $f" >&2; bad=1
  fi
done
(( bad == 0 )) || { echo "Исправьте текст и запустите снова." >&2; exit 1; }

fence() {  # блок кода
  echo '```'"$2"
  if [[ "$2" == "console" ]]; then
    # убираем строки прогресс-бара curl (он пишет их в stderr без -s)
    tr -d '\r' < "$1" | grep -vE '^  % Total|^ +Dload|^ +0 +0 +0 +0' || true
  else
    cat "$1"
  fi
  [[ -z "$(tail -c 1 "$1")" ]] || echo
  echo '```'
}

{
  for f in report/*.md; do
    while IFS= read -r line || [[ -n "$line" ]]; do
      if [[ "$line" =~ ^@@out\ (.+)@@$ ]]; then
        src="out/${BASH_REMATCH[1]}.txt"
        [[ -f "$src" ]] || { echo "Нет файла $src" >&2; exit 1; }
        fence "$src" "console"
      elif [[ "$line" =~ ^@@file\ (.+)@@$ ]]; then
        src="${BASH_REMATCH[1]}"
        [[ -f "$src" ]] || { echo "Нет файла $src" >&2; exit 1; }
        ext="${src##*.}"; [[ "$ext" == "sh" ]] && ext="bash"
        fence "$src" "$ext"
      elif [[ "$line" =~ ^@@shot\ (.+)@@$ ]]; then
        src="screenshots/${BASH_REMATCH[1]}"
        [[ -f "$src" ]] || { echo "Нет скриншота $src" >&2; exit 1; }
        echo "![${BASH_REMATCH[1]}]($src)"
      else
        printf '%s\n' "$line"
      fi
    done < <(tr -d '\r' < "$f")
    echo
  done
} > report.md.tmp
mv report.md.tmp report.md
echo "report.md собран: $(grep -c '^### ' report.md) разделов."
