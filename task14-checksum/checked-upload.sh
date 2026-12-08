#!/usr/bin/env bash
# checked-upload.sh — загрузка с проверкой контрольной суммы на приёме
# Пароль из ART_PASSWORD. SUM можно передать снаружи (SUM=0000 ./checked-upload.sh),
# по умолчанию считается из файла: shasum -a 256 myapp-1.0.1.tar.gz
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
SUM="${SUM:-$(shasum -a 256 myapp-1.0.1.tar.gz | cut -d" " -f1)}"

curl -u admin:$PASSWORD \
  -H "X-Checksum-Sha256:$SUM" \
  -T myapp-1.0.1.tar.gz \
  -w "\nHTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/myapp/1.0.1-checked/myapp-1.0.1.tar.gz
