#!/usr/bin/env bash
# run-basic.sh — прогон базовых заданий task01..task15 (ДЗ1)
# Использование: ./run-basic.sh [--fresh]
#   --fresh  удалить стенд вместе с данными и поднять заново
# Вывод каждого шага пишется в out/taskNN/*.txt, скриншоты в screenshots/.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
need_password
cd "$LAB"

if [[ "${1:-}" == "--fresh" ]]; then
  docker compose down -v
  rm -rf out/task* screenshots/task*
fi

# --- task01. Запуск стенда
IN=root step task01 docker-version "docker version --format 'Client: {{.Client.Version}}  Server: {{.Server.Version}}'"
IN=root step task01 up "docker compose up -d"
IN=root step task01 ps "docker compose ps"

# --- task02. Ожидание готовности
wait_health
step task02 health 'curl -s -w "\nHTTP code: %{http_code}\n" http://localhost:8082/router/api/v1/system/health'
step task02 ui 'curl -o /dev/null -s -w "%{http_code}\n" http://localhost:8082/ui/'

# --- task03. Вход и смена пароля (интерфейс)
ui login
step task03 version 'curl -s -u admin:$ART_PASSWORD http://localhost:8081/artifactory/api/system/version'

# --- task04. Репозиторий myapp-local (интерфейс)
ui repo-myapp-local

# --- task05. Список репозиториев через API
step task05 repositories 'curl -u admin:$ART_PASSWORD http://localhost:8081/artifactory/api/repositories'
step task05 create-api 'curl -u admin:$ART_PASSWORD -X PUT \
  -H "Content-Type: application/json" \
  -d '"'"'{"rclass": "local", "packageType": "generic"}'"'"' \
  http://localhost:8081/artifactory/api/repositories/test-api-local'

# --- task06. Приложение и архив
rm -rf task06-build-app/myapp task06-build-app/myapp-*.tar.gz
step task06 build 'mkdir myapp
echo "print('"'"'hello from myapp'"'"')" > myapp/main.py
echo "1.0.0" > myapp/VERSION
tar -czf myapp-1.0.0.tar.gz -C myapp .'
step task06 ls 'ls -la myapp-1.0.0.tar.gz'
step task06 list 'tar -tzf myapp-1.0.0.tar.gz'

# --- task07. Публикация
step task07 upload 'cp ../task06-build-app/myapp-1.0.0.tar.gz .
chmod +x upload.sh
./upload.sh'

# --- task08. Артефакт в интерфейсе
ui artifact-checksums

# --- task09. Скачивание
rm -f task09-download/myapp-1.0.0.tar.gz
step task09 download 'curl -u admin:$ART_PASSWORD -O \
  http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz'
step task09 ls 'ls -la myapp-1.0.0.tar.gz'
step task09 list 'tar -tzf myapp-1.0.0.tar.gz'

# --- task10. Проверка целостности (выполняется в папке task09)
step task10 local-sum 'cd ../task09-download && shasum -a 256 myapp-1.0.0.tar.gz'
step task10 api-sum 'curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz \
  | grep sha256'
step task10 tamper 'cd ../task09-download
echo "кусок мусора" >> myapp-1.0.0.tar.gz
shasum -a 256 myapp-1.0.0.tar.gz'
step task10 redownload 'cd ../task09-download
rm myapp-1.0.0.tar.gz
curl -s -u admin:$ART_PASSWORD -O \
  http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz
shasum -a 256 myapp-1.0.0.tar.gz'

# --- task11. Версия 1.0.1 (выполняется в папке task06)
step task11 build 'cd ../task06-build-app
echo "print('"'"'hello from myapp v1.0.1'"'"')" > myapp/main.py
echo "1.0.1" > myapp/VERSION
tar -czf myapp-1.0.1.tar.gz -C myapp .'
step task11 upload 'cd ../task06-build-app
curl -u admin:$ART_PASSWORD -T myapp-1.0.1.tar.gz \
  http://localhost:8081/artifactory/myapp-local/myapp/1.0.1/myapp-1.0.1.tar.gz'
ui tree-versions

# --- task12. Паспорт артефакта
step task12 file 'curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz'
step task12 folder 'curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/'

# --- task13. Конвейер
step task13 info 'chmod +x info.sh
./info.sh'

# --- task14. Загрузка с проверкой суммы
step task14 sum 'cp ../task06-build-app/myapp-1.0.1.tar.gz .
shasum -a 256 myapp-1.0.1.tar.gz'
step task14 good 'chmod +x checked-upload.sh
./checked-upload.sh'
step task14 bad 'SUM=0000 ./checked-upload.sh'
step task14 server-sum 'curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.1-checked/myapp-1.0.1.tar.gz \
  | grep sha256 | sort -u'

# --- task15. AQL
step task15 all 'curl -s -u admin:$ART_PASSWORD -X POST \
  -H "Content-Type: text/plain" \
  -d '"'"'items.find({"repo": "myapp-local", "name": {"$match": "myapp*"}})'"'"' \
  http://localhost:8081/artifactory/api/search/aql'
step task15 v100 'curl -s -u admin:$ART_PASSWORD -X POST \
  -H "Content-Type: text/plain" \
  -d '"'"'items.find({"repo": "myapp-local", "path": {"$match": "myapp/1.0.0*"}})'"'"' \
  http://localhost:8081/artifactory/api/search/aql'

check_no_password
echo "ДЗ1: все шаги выполнены."
