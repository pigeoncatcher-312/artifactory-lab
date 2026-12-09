#!/usr/bin/env bash
# run-pro.sh — прогон заданий pro01..pro10 (ДЗ2), запускать после run-basic.sh
# Использование: ./run-pro.sh [--from proNN]
# Вывод каждого шага пишется в out/proNN/*.txt, скриншоты в screenshots/.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
need_password
: "${DEV_PASSWORD:?Задайте переменную DEV_PASSWORD (пароль пользователя developer)}"
export DEV_PASSWORD
cd "$LAB"

FROM="pro01"
[[ "${1:-}" == "--from" ]] && FROM="${2:?Укажите задание, например pro06}"
started=0
at() {  # at proNN — выполнять ли блок этого задания
  [[ "$1" == "$FROM" ]] && started=1
  (( started )) && rm -rf "out/$1" && return 0
  return 1
}

wait_health

# --- pro01. Retention
if at pro01; then
  step pro01 prepare 'cd ../task06-build-app
for v in 1.0.2 1.0.3 1.0.4; do
  echo "print('"'"'hello from myapp v$v'"'"')" > myapp/main.py
  echo "$v" > myapp/VERSION
  tar -czf myapp-$v.tar.gz -C myapp .
  curl -s -o /dev/null -w "$v: HTTP %{http_code}\n" -u admin:$ART_PASSWORD -T myapp-$v.tar.gz \
    http://localhost:8081/artifactory/myapp-local/myapp/$v/myapp-$v.tar.gz
done'
  step pro01 before 'curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/ | grep uri'
  step pro01 cleanup 'chmod +x cleanup.sh
./cleanup.sh'
  step pro01 after 'curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/ | grep uri'
fi

# --- pro02. publish.sh
if at pro02; then
  rm -rf pro02-publish/myapp pro02-publish/myapp-*.tar.gz
  step pro02 copy-app 'cp -r ../task06-build-app/myapp .
echo "1.1.0" > myapp/VERSION
ls myapp'
  step pro02 publish 'chmod +x publish.sh
./publish.sh 1.1.0'
  step_fail pro02 wrong-password 'ART_PASSWORD=wrong ./publish.sh 1.1.0'
fi

# --- pro03. deploy.sh
if at pro03; then
  step pro03 deploy-1 'chmod +x deploy.sh
./deploy.sh'
  step pro03 publish-new 'cd ../pro02-publish
echo "1.1.1" > myapp/VERSION
./publish.sh 1.1.1'
  step pro03 deploy-2 './deploy.sh'
fi

# --- pro04. Права доступа
if at pro04; then
  ui developer-permission
  step pro04 upload 'echo "test" > test.txt
curl -u developer:$DEV_PASSWORD -T test.txt \
  -w "\nHTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/developer-test/test.txt'
  step pro04 delete 'curl -u developer:$DEV_PASSWORD -X DELETE \
  -w "\nHTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/developer-test/test.txt'
  step pro04 cleanup 'curl -s -u admin:$ART_PASSWORD -X DELETE \
  -w "HTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/developer-test/
rm -f test.txt'
fi

# --- pro05. Секреты
if at pro05; then
  step pro05 line 'grep -n "ART_PASSWORD" ../pro02-publish/publish.sh'
  step_fail pro05 no-variable 'cd ../pro02-publish
env -u ART_PASSWORD ./publish.sh 1.2.0'
  step pro05 with-variable 'cd ../pro02-publish
echo "1.2.0" > myapp/VERSION
./publish.sh 1.2.0'
  had_netrc=0
  [[ -f "$HOME/.netrc" ]] && { cp "$HOME/.netrc" "$HOME/.netrc.lab-backup"; had_netrc=1; }
  step pro05 netrc 'cat > ~/.netrc <<EOF
machine localhost
login admin
password $ART_PASSWORD
EOF
chmod 600 ~/.netrc
ls -l ~/.netrc'
  step pro05 curl-n 'curl -n http://localhost:8081/artifactory/api/repositories'
  if (( had_netrc )); then mv "$HOME/.netrc.lab-backup" "$HOME/.netrc"; else rm -f "$HOME/.netrc"; fi
fi

# --- pro06. Remote-репозиторий
if at pro06; then
  ui remote-maven
  step pro06 first 'time curl -s -u admin:$ART_PASSWORD -o /dev/null \
  http://localhost:8081/artifactory/maven-central/junit/junit/4.13.2/junit-4.13.2.jar'
  step pro06 second 'time curl -s -u admin:$ART_PASSWORD -o /dev/null \
  http://localhost:8081/artifactory/maven-central/junit/junit/4.13.2/junit-4.13.2.jar'
  ui tree-maven-cache
fi

# --- pro07. Virtual-репозиторий
if at pro07; then
  ui virtual
  step pro07 via-virtual 'curl -s -u admin:$ART_PASSWORD -o /dev/null -w "%{http_code}\n" \
  http://localhost:8081/artifactory/myapp-all/junit/junit/4.13.2/junit-4.13.2.jar'
fi

# --- pro08. Promotion
if at pro08; then
  ui repos-dev-prod
  step pro08 build 'cd ../task06-build-app
echo "print('"'"'hello from myapp v1.2.0'"'"')" > myapp/main.py
echo "1.2.0" > myapp/VERSION
tar -czf myapp-1.2.0.tar.gz -C myapp .'
  step pro08 to-dev 'cd ../task06-build-app
curl -u admin:$ART_PASSWORD -T myapp-1.2.0.tar.gz \
  http://localhost:8081/artifactory/myapp-dev-local/myapp/1.2.0/myapp-1.2.0.tar.gz'
  step pro08 promote 'curl -s -u admin:$ART_PASSWORD -o promo.tar.gz \
  http://localhost:8081/artifactory/myapp-dev-local/myapp/1.2.0/myapp-1.2.0.tar.gz
curl -u admin:$ART_PASSWORD -T promo.tar.gz \
  http://localhost:8081/artifactory/myapp-prod-local/myapp/1.2.0/myapp-1.2.0.tar.gz'
  step pro08 sums 'shasum -a 256 promo.tar.gz
for r in myapp-dev-local myapp-prod-local; do
  echo "$r: $(curl -s -u admin:$ART_PASSWORD \
    http://localhost:8081/artifactory/api/storage/$r/myapp/1.2.0/myapp-1.2.0.tar.gz \
    | grep sha256 | sort -u | cut -d"\"" -f4)"
done
rm -f promo.tar.gz'
fi

# --- pro09. Мини-CI/CD
if at pro09; then
  step pro09 prepare 'echo "print('"'"'hello from myapp v1.3.0'"'"')" > ../pro02-publish/myapp/main.py
echo "1.3.0" > ../pro02-publish/myapp/VERSION'
  step pro09 run-1.3.0 'chmod +x pipeline.sh
./pipeline.sh 1.3.0'
  step_fail pro09 run-9.9.9 './pipeline.sh 9.9.9'
  step pro09 cleanup-9.9.9 'curl -s -u admin:$ART_PASSWORD -X DELETE -w "HTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/myapp/9.9.9/
rm -f ../pro02-publish/myapp-9.9.9.tar.gz
curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/ | grep uri'
fi

# --- pro10. GitHub Actions: только файл pro10-ci/publish.yml, запускать нечего

check_no_password
echo "ДЗ2: все шаги выполнены."
