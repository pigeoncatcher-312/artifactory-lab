#!/usr/bin/env bash
# lib.sh — общие функции для run-basic.sh и run-pro.sh
# Подключается через: source "$(dirname "$0")/lib.sh"

LAB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ART_URL="http://localhost:8081/artifactory"
HEALTH_URL="http://localhost:8082/router/api/v1/system/health"

# Пароль берется из окружения. Файл .env лежит рядом, в git не попадает.
if [[ -z "${ART_PASSWORD:-}" && -f "$LAB/.env" ]]; then
  set -a; . "$LAB/.env"; set +a
fi

need_password() {
  : "${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
  export ART_PASSWORD
}

# Ждем, пока health-проверка вернет 200, не дольше 10 минут.
wait_health() {
  local deadline=$((SECONDS + 600)) code
  while :; do
    code=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_URL" || true)
    [[ "$code" == "200" ]] && { echo "health: 200"; return 0; }
    if (( SECONDS >= deadline )); then
      echo "Artifactory не поднялся за 10 минут (последний код: $code)." >&2
      echo "Смотрите: docker compose logs -f" >&2
      return 1
    fi
    echo "health: ${code:-нет ответа}, ждем..."
    sleep 15
  done
}

# Папка задания по короткому имени: task07 -> task07-upload
task_dir() {
  local d
  d=$(ls -d "$LAB/$1"-*/ 2>/dev/null | head -n 1)
  [[ -n "$d" ]] || { echo "Нет папки для $1" >&2; return 1; }
  echo "${d%/}"
}

# step <task> <name> <command>
# Выполняет команду в папке задания и пишет в out/<task>/<name>.txt
# саму команду (как набрана, без подстановки пароля) и ее настоящий вывод.
# Ненулевой код выхода останавливает прогон. IN=root — выполнить в корне репозитория.
step() { _run_step 0 "$@"; }

# step_fail — то же, но ошибка ожидаема: код выхода записывается в файл.
step_fail() { _run_step 1 "$@"; }

_run_step() {
  local expect_fail=$1 task=$2 name=$3 cmd=$4 dir out rc
  if [[ "${IN:-}" == "root" ]]; then dir="$LAB"; else dir=$(task_dir "$task") || return 1; fi
  out="$LAB/out/$task/$name.txt"
  mkdir -p "$(dirname "$out")"
  echo ">>> $task/$name"
  set +e
  {
    printf '$ %s\n' "$cmd"
    (cd "$dir" && bash -c "set -o pipefail; $cmd") 2>&1
    rc=$?
    if (( expect_fail )); then printf '\n$ echo $?\n%s\n' "$rc"; fi
    exit "$rc"
  } | tee "$out"
  rc=${PIPESTATUS[0]}
  set -e
  if (( expect_fail == 0 && rc != 0 )); then
    echo "Шаг $task/$name завершился с кодом $rc, прогон остановлен." >&2
    exit "$rc"
  fi
  if (( expect_fail == 1 && rc == 0 )); then
    echo "Шаг $task/$name должен был завершиться ошибкой, но прошел." >&2
    exit 1
  fi
  return 0
}

# Вызов шага автоматизации интерфейса (ui/ui.py)
ui() {
  echo ">>> ui: $*"
  uv run --project "$LAB/ui" python "$LAB/ui/ui.py" "$@" || {
    echo "Шаг интерфейса '$1' не выполнен. Сделайте его руками и запустите прогон дальше." >&2
    exit 1
  }
  wait_unblocked
}

# После неудачных входов Artifactory на несколько секунд отвечает 403
# "blocked due to recurrent request failures". Ждем, пока блок снимется.
wait_unblocked() {
  local i code
  sleep 3
  for i in $(seq 1 20); do
    code=$(curl -s -o /dev/null -w "%{http_code}" -u "admin:$ART_PASSWORD" "$ART_URL/api/system/ping")
    [[ "$code" == "200" ]] && return 0
    sleep 3
  done
  echo "API не отвечает 200 (последний код $code)" >&2
  exit 1
}

# Пароль не должен попасть ни в один файл, кроме .env
check_no_password() {
  need_password
  local pats=(-e "$ART_PASSWORD")
  [[ -n "${DEV_PASSWORD:-}" ]] && pats+=(-e "$DEV_PASSWORD")
  if grep -rIlF --exclude-dir=.git --exclude-dir=.venv --exclude=.env \
       "${pats[@]}" "$LAB"; then
    echo "Пароль найден в файлах выше. Коммитить нельзя." >&2
    exit 1
  fi
  echo "Пароль в файлах не найден."
}
