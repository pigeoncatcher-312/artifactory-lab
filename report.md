# Отчет: JFrog Artifactory

Стенд: Artifactory OSS 7.161.26 и PostgreSQL 16 в Docker Compose. Тег образа закреплен в `docker-compose.yml` вместо `latest`, чтобы прогон повторялся на той же версии.

ДЗ1 это задания task01–task15, ДЗ2 это pro01–pro10.

## Как получен вывод

Все команды выполнены скриптами `run-basic.sh` (ДЗ1) и `run-pro.sh` (ДЗ2) на чистом стенде (`docker compose down -v` перед запуском). Скрипт пишет каждую команду и ее настоящий вывод в `out/<задание>/<шаг>.txt`, а `build-report.sh` вставляет эти файлы в отчет. Команды показаны так, как они записаны в скрипте, поэтому вместо пароля везде стоит `$ART_PASSWORD`.

Пароль администратора с первого задания берется из переменной окружения `ART_PASSWORD`. Ее значение лежит в файле `.env`, который не попадает в репозиторий. Во всех скриптах заданий пароль читается как `${ART_PASSWORD:?Задайте переменную ART_PASSWORD}`. После каждого прогона скрипт проверяет, что пароля нет ни в одном файле репозитория.

В OSS-версии репозитории, пользователи и права через REST API не создаются (ответ `This REST API is available only in Artifactory Pro`, его видно в task05). Эти шаги и скриншоты делает `ui/ui.py` через Playwright в настоящем интерфейсе. Список шагов описан в `ui/README.md`.

Отличия от шаблона:

- на этой машине работал второй стенд с контейнерами `artifactory` и `artifactory-postgres`, поэтому локальный `docker-compose.override.yml` (не в репозитории) дает контейнерам имена `alab-artifactory` и `alab-artifactory-postgres`, порты те же 8081 и 8082
- curl в Git Bash на Windows портит кириллицу в `-w`, поэтому подпись кода ответа заменена с `HTTP-код` на `HTTP code`
- строки прогресс-бара curl (он печатает их, когда нет `-s`) убраны из вставленного вывода, остальной вывод не менялся

# ДЗ1. Базовые задания

## task01. Запуск стенда

```console
$ docker compose up -d
 Network artifactory-lab_default Creating 
 Network artifactory-lab_default Creating 
 Volume artifactory-lab_artifactory_data Creating 
 Volume artifactory-lab_postgres_data Creating 
 Volume artifactory-lab_postgres_data Creating 
 Volume artifactory-lab_artifactory_data Creating 
 Volume artifactory-lab_postgres_data Created 
 Volume artifactory-lab_postgres_data Created 
 Volume artifactory-lab_artifactory_data Created 
 Volume artifactory-lab_artifactory_data Created 
 Network artifactory-lab_default Created 
 Network artifactory-lab_default Created 
 Container alab-artifactory-postgres Creating 
 Container alab-artifactory-postgres Created 
 Container alab-artifactory Creating 
 Container alab-artifactory Created 
 Container alab-artifactory-postgres Starting 
 Container alab-artifactory-postgres Started 
 Container alab-artifactory-postgres Waiting 
 Container alab-artifactory-postgres Healthy 
 Container alab-artifactory Starting 
 Container alab-artifactory Started 
```

```console
$ docker compose ps
NAME                        IMAGE                                                     COMMAND                  SERVICE       CREATED         STATUS                                     PORTS
alab-artifactory            releases-docker.jfrog.io/jfrog/artifactory-oss:7.161.26   "/usr/local/bin/fips…"   artifactory   7 seconds ago   Up Less than a second (health: starting)   0.0.0.0:8081-8082->8081-8082/tcp, [::]:8081-8082->8081-8082/tcp
alab-artifactory-postgres   postgres:16-alpine                                        "docker-entrypoint.s…"   postgres      7 seconds ago   Up 6 seconds (healthy)                     5432/tcp
```

Оба контейнера в статусе `Up`. Имена с префиксом `alab-` объяснены во введении.

## task02. Проверка готовности

Скрипт опрашивает health-проверку каждые 15 секунд. Сначала соединения нет, потом приходит 503, когда сервис еще инициализируется, затем 200.

```console
$ curl -s -w "\nHTTP code: %{http_code}\n" http://localhost:8082/router/api/v1/system/health
{
	"router": {
		"node_id": "4c6d08d5abeb",
		"state": "HEALTHY",
		"message": "OK",
		"required_service_types": [
			"jfrt",
			"jfac",
			"jfmd",
			"jffe",
			"jfob",
			"jfcfg",
			"jfevt",
			"jftpl",
			"jfbus"
		]
	},
	"services": [
		{
			"service_id": "jfac@01m99hj88vy6350ymw4e4p1sr0",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfbus@01m99hj2kmvx991k16hnea18vs",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfcfg@01m99hj88vy6350ymw4e4p1sr0",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfevt@01m99hj88vy6350ymw4e4p1sr0",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jffe@01m99hj88vy6350ymw4e4p1sr0",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfmd@01m99hj8n5rmtfc4a8tfp1827q",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfob@01m99hj2kmvx991k16hnea18vs",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfrt@01m99hjbphw0wv0qeda8nv0bw5",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jftpl@0000",
			"node_id": "4c6d08d5abeb",
			"state": "HEALTHY",
			"message": "OK"
		}
	]
}
HTTP code: 200
```

```console
$ curl -o /dev/null -s -w "%{http_code}\n" http://localhost:8082/ui/
200
```

## task03. Вход и смена пароля

Первый вход `admin/password`, новый пароль задан в мастере первого запуска. Остальные страницы мастера пропущены.

![task03-home.png](screenshots/task03-home.png)

Новый пароль работает в API:

```console
$ curl -s -u admin:$ART_PASSWORD http://localhost:8081/artifactory/api/system/version
{
  "version" : "7.161.26",
  "revision" : "86126900",
  "servicesVersions" : {
    "package_handler_version" : "5.675.60"
  },
  "addons" : [ ],
  "license" : "Artifactory OSS",
  "entitlements" : {
    "EVENT_BASED_PULL_REPLICATION" : false,
    "SMART_REMOTE_TARGET_FOR_EDGE" : false,
    "REPO_REPLICATION" : false,
    "MULTIPUSH_REPLICATION" : false
  }
}
```

## task04. Репозиторий через интерфейс

Создан local-репозиторий `myapp-local` типа Generic. В списке рядом с ним стоит демонстрационный `example-repo-local`.

![task04-repos.png](screenshots/task04-repos.png)

## task05. Репозитории через API

```console
$ curl -u admin:$ART_PASSWORD http://localhost:8081/artifactory/api/repositories
[ {
  "key" : "example-repo-local",
  "description" : "Example artifactory repository",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/example-repo-local",
  "packageType" : "Generic"
}, {
  "key" : "myapp-local",
  "description" : "",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/myapp-local",
  "packageType" : "Generic"
} ]
```

Создать репозиторий через API в OSS нельзя:

```console
$ curl -u admin:$ART_PASSWORD -X PUT \
  -H "Content-Type: application/json" \
  -d '{"rclass": "local", "packageType": "generic"}' \
  http://localhost:8081/artifactory/api/repositories/test-api-local
{
  "errors" : [ {
    "status" : 400,
    "message" : "This REST API is available only in Artifactory Pro (see: jfrog.com/artifactory/features). If you are already running Artifactory Pro please make sure your server is activated with a valid license key.\n"
  } ]
}
```

## task06. Сборка артефакта

```console
$ mkdir myapp
echo "print('hello from myapp')" > myapp/main.py
echo "1.0.0" > myapp/VERSION
tar -czf myapp-1.0.0.tar.gz -C myapp .
```

```console
$ tar -tzf myapp-1.0.0.tar.gz
./
./main.py
./VERSION
```

## task07. Публикация

Пропуски в `upload.sh` заполнены: пароль берется из `ART_PASSWORD`.

```console
$ cp ../task06-build-app/myapp-1.0.0.tar.gz .
chmod +x upload.sh
./upload.sh
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "created" : "2026-12-08T00:43:06.402Z",
  "createdBy" : "admin",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "205",
  "checksums" : {
    "sha1" : "6bdf3c8b73ee5bb221acd9d7d0b5a2a751ff855f",
    "md5" : "4a7016c070fe5670dd766780361cad8c",
    "sha256" : "7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2"
  },
  "originalChecksums" : {
    "sha256" : "7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz"
}
```

## task08. Файл в интерфейсе

Сумма SHA-256 в интерфейсе совпадает с полем `checksums.sha256` из ответа в task07.

![task08-checksums.png](screenshots/task08-checksums.png)

## task09. Скачивание

```console
$ curl -u admin:$ART_PASSWORD -O \
  http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz
```

```console
$ ls -la myapp-1.0.0.tar.gz
-rw-r--r-- 1 alimu 197609 205 Dec  8 03:43 myapp-1.0.0.tar.gz
```

```console
$ tar -tzf myapp-1.0.0.tar.gz
./
./main.py
./VERSION
```

## task10. Проверка целостности

Сумма скачанного файла и сумма из API совпадают посимвольно:

```console
$ cd ../task09-download && shasum -a 256 myapp-1.0.0.tar.gz
7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2 *myapp-1.0.0.tar.gz
```

```console
$ curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz \
  | grep sha256
    "sha256" : "7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2"
    "sha256" : "7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2"
```

Эксперимент: в конец архива дописана строка, сумма сразу стала другой.

```console
$ cd ../task09-download
echo "кусок мусора" >> myapp-1.0.0.tar.gz
shasum -a 256 myapp-1.0.0.tar.gz
c8dd182c1701c44c1aa5dc623fc15065e16cd880cdecdf8db8bb61cae99f6d56 *myapp-1.0.0.tar.gz
```

После повторного скачивания сумма снова совпадает с суммой на сервере:

```console
$ cd ../task09-download
rm myapp-1.0.0.tar.gz
curl -s -u admin:$ART_PASSWORD -O \
  http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz
shasum -a 256 myapp-1.0.0.tar.gz
7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2 *myapp-1.0.0.tar.gz
```

## task11. Новая версия

```console
$ cd ../task06-build-app
echo "print('hello from myapp v1.0.1')" > myapp/main.py
echo "1.0.1" > myapp/VERSION
tar -czf myapp-1.0.1.tar.gz -C myapp .
```

```console
$ cd ../task06-build-app
curl -u admin:$ART_PASSWORD -T myapp-1.0.1.tar.gz \
  http://localhost:8081/artifactory/myapp-local/myapp/1.0.1/myapp-1.0.1.tar.gz
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.1/myapp-1.0.1.tar.gz",
  "created" : "2026-12-08T00:43:31.664Z",
  "createdBy" : "admin",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.1/myapp-1.0.1.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "217",
  "checksums" : {
    "sha1" : "50ee9d1e6f0d506977cda4c3341f4354852153a2",
    "md5" : "55a6c9e300773fc40412927d5a26043a",
    "sha256" : "04e8e1bdcaffe205f01f7d7da1aaab5a5ff36aff984f38591bca10a4825c1daf"
  },
  "originalChecksums" : {
    "sha256" : "04e8e1bdcaffe205f01f7d7da1aaab5a5ff36aff984f38591bca10a4825c1daf"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.1/myapp-1.0.1.tar.gz"
}
```

![task11-tree.png](screenshots/task11-tree.png)

## task12. Паспорт файла

В ответе видно, кто загрузил файл (`createdBy`), когда (`created`) и какого он размера (`size`).

```console
$ curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "created" : "2026-12-08T00:43:06.402Z",
  "createdBy" : "admin",
  "lastModified" : "2026-12-08T00:43:06.402Z",
  "modifiedBy" : "admin",
  "lastUpdated" : "2026-12-08T00:43:06.456Z",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "205",
  "checksums" : {
    "sha1" : "6bdf3c8b73ee5bb221acd9d7d0b5a2a751ff855f",
    "md5" : "4a7016c070fe5670dd766780361cad8c",
    "sha256" : "7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2"
  },
  "originalChecksums" : {
    "sha256" : "7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2"
  },
  "uri" : "http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz"
}
```

Список версий в папке:

```console
$ curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/
{
  "repo" : "myapp-local",
  "path" : "/myapp",
  "created" : "2026-12-08T00:43:06.431Z",
  "createdBy" : "admin",
  "lastModified" : "2026-12-08T00:43:06.431Z",
  "modifiedBy" : "admin",
  "lastUpdated" : "2026-12-08T00:43:06.431Z",
  "children" : [ {
    "uri" : "/1.0.0",
    "folder" : true
  }, {
    "uri" : "/1.0.1",
    "folder" : true
  } ],
  "uri" : "http://localhost:8081/artifactory/api/storage/myapp-local/myapp"
}
```

## task13. Конвейер

Готовый `info.sh`, конвейер в последних трех строках:

```bash
#!/usr/bin/env bash
# info.sh — выводит контрольную сумму артефакта
# Пароль из ART_PASSWORD, ищем поле sha256:
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"

curl -s -u admin:$PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz \
  | grep "sha256" | cut -d'"' -f4 | sort -u
```

```console
$ chmod +x info.sh
./info.sh
7e403e1e7d9c0e63c53794bbb99469e52ea6a583dfa7bc7428a181fd862540c2
```

`sort -u` нужен потому, что поле `sha256` в ответе встречается два раза: в `checksums` и в `originalChecksums`.

## task14. Загрузка с контрольной суммой

Сумма не вставлена в скрипт руками, а считается `shasum -a 256` перед загрузкой. Ее можно переопределить переменной `SUM`.

```console
$ cp ../task06-build-app/myapp-1.0.1.tar.gz .
shasum -a 256 myapp-1.0.1.tar.gz
04e8e1bdcaffe205f01f7d7da1aaab5a5ff36aff984f38591bca10a4825c1daf *myapp-1.0.1.tar.gz
```

Верная сумма, код 201:

```console
$ chmod +x checked-upload.sh
./checked-upload.sh
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.1-checked/myapp-1.0.1.tar.gz",
  "created" : "2026-12-08T00:43:54.972Z",
  "createdBy" : "admin",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.1-checked/myapp-1.0.1.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "217",
  "checksums" : {
    "sha1" : "50ee9d1e6f0d506977cda4c3341f4354852153a2",
    "md5" : "55a6c9e300773fc40412927d5a26043a",
    "sha256" : "04e8e1bdcaffe205f01f7d7da1aaab5a5ff36aff984f38591bca10a4825c1daf"
  },
  "originalChecksums" : {
    "sha256" : "04e8e1bdcaffe205f01f7d7da1aaab5a5ff36aff984f38591bca10a4825c1daf"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.1-checked/myapp-1.0.1.tar.gz"
}
HTTP code: 201
```

Неверная сумма `0000`, код 409, файл отклонен:

```console
$ SUM=0000 ./checked-upload.sh
{
  "errors" : [ {
    "status" : 409,
    "message" : "Checksum policy 'LocalRepoChecksumPolicy: CLIENT' rejected the artifact 'myapp-local:myapp/1.0.1-checked/myapp-1.0.1.tar.gz'. Checksums info: ChecksumsInfo{checksums={SHA-1=ChecksumInfo{type=SHA-1, original='null', actual='50ee9d1e6f0d506977cda4c3341f4354852153a2'}, MD5=ChecksumInfo{type=MD5, original='null', actual='55a6c9e300773fc40412927d5a26043a'}, SHA-256=ChecksumInfo{type=SHA-256, original='0000', actual='04e8e1bdcaffe205f01f7d7da1aaab5a5ff36aff984f38591bca10a4825c1daf'}}}"
  } ]
}
HTTP code: 409
```

На сервере осталась та же сумма, что посчитана локально:

```console
$ curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.1-checked/myapp-1.0.1.tar.gz \
  | grep sha256 | sort -u
    "sha256" : "04e8e1bdcaffe205f01f7d7da1aaab5a5ff36aff984f38591bca10a4825c1daf"
```

## task15. AQL

Все файлы `myapp*` в репозитории:

```console
$ curl -s -u admin:$ART_PASSWORD -X POST \
  -H "Content-Type: text/plain" \
  -d 'items.find({"repo": "myapp-local", "name": {"$match": "myapp*"}})' \
  http://localhost:8081/artifactory/api/search/aql

{
"results" : [ {
  "repo" : "myapp-local",
  "path" : "myapp/1.0.0",
  "name" : "myapp-1.0.0.tar.gz",
  "type" : "file",
  "size" : 205,
  "created" : "2026-12-08T00:43:06.402Z",
  "created_by" : "admin",
  "modified" : "2026-12-08T00:43:06.402Z",
  "modified_by" : "admin",
  "updated" : "2026-12-08T00:43:06.456Z"
},{
  "repo" : "myapp-local",
  "path" : "myapp/1.0.1",
  "name" : "myapp-1.0.1.tar.gz",
  "type" : "file",
  "size" : 217,
  "created" : "2026-12-08T00:43:31.664Z",
  "created_by" : "admin",
  "modified" : "2026-12-08T00:43:31.664Z",
  "modified_by" : "admin",
  "updated" : "2026-12-08T00:43:31.672Z"
},{
  "repo" : "myapp-local",
  "path" : "myapp/1.0.1-checked",
  "name" : "myapp-1.0.1.tar.gz",
  "type" : "file",
  "size" : 217,
  "created" : "2026-12-08T00:43:54.972Z",
  "created_by" : "admin",
  "modified" : "2026-12-08T00:43:54.972Z",
  "modified_by" : "admin",
  "updated" : "2026-12-08T00:43:54.976Z"
} ],
"range" : {
  "start_pos" : 0,
  "end_pos" : 3,
  "total" : 3
}
}
```

Итоговый запрос только для версии 1.0.0. Условие по имени заменено условием по пути:

```
items.find({"repo": "myapp-local", "path": {"$match": "myapp/1.0.0*"}})
```

```console
$ curl -s -u admin:$ART_PASSWORD -X POST \
  -H "Content-Type: text/plain" \
  -d 'items.find({"repo": "myapp-local", "path": {"$match": "myapp/1.0.0*"}})' \
  http://localhost:8081/artifactory/api/search/aql

{
"results" : [ {
  "repo" : "myapp-local",
  "path" : "myapp/1.0.0",
  "name" : "myapp-1.0.0.tar.gz",
  "type" : "file",
  "size" : 205,
  "created" : "2026-12-08T00:43:06.402Z",
  "created_by" : "admin",
  "modified" : "2026-12-08T00:43:06.402Z",
  "modified_by" : "admin",
  "updated" : "2026-12-08T00:43:06.456Z"
} ],
"range" : {
  "start_pos" : 0,
  "end_pos" : 1,
  "total" : 1
}
}
```

Запрос вернул ровно один файл `myapp/1.0.0/myapp-1.0.0.tar.gz`.

# ДЗ2. Задания pro

## pro01. Retention

Перед запуском опубликованы версии 1.0.2, 1.0.3 и 1.0.4, чтобы было что чистить.

```console
$ cd ../task06-build-app
for v in 1.0.2 1.0.3 1.0.4; do
  echo "print('hello from myapp v$v')" > myapp/main.py
  echo "$v" > myapp/VERSION
  tar -czf myapp-$v.tar.gz -C myapp .
  curl -s -o /dev/null -w "$v: HTTP %{http_code}\n" -u admin:$ART_PASSWORD -T myapp-$v.tar.gz \
    http://localhost:8081/artifactory/myapp-local/myapp/$v/myapp-$v.tar.gz
done
1.0.2: HTTP 201
1.0.3: HTTP 201
1.0.4: HTTP 201
```

```console
$ curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/ | grep uri
    "uri" : "/1.0.0",
    "uri" : "/1.0.1",
    "uri" : "/1.0.1-checked",
    "uri" : "/1.0.2",
    "uri" : "/1.0.3",
    "uri" : "/1.0.4",
  "uri" : "http://localhost:8081/artifactory/api/storage/myapp-local/myapp"
```

Скрипт с заполненными пропусками (пароль из `ART_PASSWORD`, метод `DELETE`):

```bash
#!/usr/bin/env bash
# cleanup.sh — оставляет 2 последние версии myapp, остальные удаляет
set -euo pipefail

PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"
KEEP=2

versions=$(curl -fsS -u "admin:$PASSWORD" "$ART_URL/api/storage/$REPO/myapp/" \
  | grep -o '"uri" : "/[^"]*"' \
  | sed 's#"uri" : "/##; s#"##' \
  | sort -V)

total=$(echo "$versions" | wc -l | tr -d ' ')
echo "Найдено версий: $total, оставляем последние $KEEP"

to_delete=$(echo "$versions" | head -n "$((total - KEEP))")

for v in $to_delete; do
  # HTTP-метод удаления:
  curl -fsS -u "admin:$PASSWORD" -X DELETE -o /dev/null "$ART_URL/$REPO/myapp/$v/"
  echo "Удалено: $v"
done
```

```console
$ chmod +x cleanup.sh
./cleanup.sh
Найдено версий: 6, оставляем последние 2
Удалено: 1.0.0
Удалено: 1.0.1
Удалено: 1.0.1-checked
Удалено: 1.0.2
```

Проверочная команда:

```console
$ curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/ | grep uri
    "uri" : "/1.0.3",
    "uri" : "/1.0.4",
  "uri" : "http://localhost:8081/artifactory/api/storage/myapp-local/myapp"
```

Остались только 1.0.3 и 1.0.4. Вместе с 1.0.0–1.0.2 удалена и папка `1.0.1-checked` из task14: скрипт считает версией любую папку внутри `myapp/`. `head -n "$((total - KEEP))"` берет из отсортированного списка все строки, кроме двух последних, то есть все версии, кроме двух самых новых.

## pro02. publish.sh

```bash
#!/usr/bin/env bash
# publish.sh — упаковка и публикация артефакта с проверкой результата
# Использование: ./publish.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./publish.sh <версия>}"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"
ART_NAME="myapp-$VERSION.tar.gz"

# 1. Упаковка каталога myapp в архив $ART_NAME
#    (как в задании 6):
tar -czf "$ART_NAME" -C myapp .

# 2. Загружаем и запоминаем HTTP-код ответа
CODE=$(curl -s -u "admin:$PASSWORD" -o /dev/null -w "%{http_code}" \
  -T "$ART_NAME" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME")

# 3. Код успешной загрузки:
if [[ "$CODE" == "201" ]]; then
  echo "Опубликовано: $REPO/myapp/$VERSION/$ART_NAME"
else
  echo "Ошибка публикации: HTTP $CODE" >&2
  exit 1
fi
```

```console
$ cp -r ../task06-build-app/myapp .
echo "1.1.0" > myapp/VERSION
ls myapp
VERSION
main.py
```

```console
$ chmod +x publish.sh
./publish.sh 1.1.0
Опубликовано: myapp-local/myapp/1.1.0/myapp-1.1.0.tar.gz
```

С неверным паролем скрипт печатает код ответа и завершается с ошибкой, а не пишет «Опубликовано»:

```console
$ ART_PASSWORD=wrong ./publish.sh 1.1.0
Ошибка публикации: HTTP 401

$ echo $?
1
```

## pro03. deploy.sh

```bash
#!/usr/bin/env bash
# deploy.sh — находит последнюю версию myapp и распаковывает в deploy/
set -euo pipefail

PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"

versions=$(curl -fsS -u "admin:$PASSWORD" "$ART_URL/api/storage/$REPO/myapp/" \
  | grep -o '"uri" : "/[^"]*"' \
  | sed 's#"uri" : "/##; s#"##' \
  | sort -V)

# 1. Последняя строка списка:
latest=$(echo "$versions" | tail -n 1)
echo "Последняя версия: $latest"

file="myapp-$latest.tar.gz"
curl -fsS -u "admin:$PASSWORD" -o "/tmp/$file" \
  "$ART_URL/$REPO/myapp/$latest/$file"

rm -rf deploy && mkdir deploy
# 2. Распаковка /tmp/$file в каталог deploy:
tar -xzf "/tmp/$file" -C deploy

echo "Развёрнута версия: $(cat deploy/VERSION)"
```

Первый запуск разворачивает последнюю на тот момент версию 1.1.0:

```console
$ chmod +x deploy.sh
./deploy.sh
Последняя версия: 1.1.0
Развёрнута версия: 1.1.0
```

Публикуется 1.1.1:

```console
$ cd ../pro02-publish
echo "1.1.1" > myapp/VERSION
./publish.sh 1.1.1
Опубликовано: myapp-local/myapp/1.1.1/myapp-1.1.1.tar.gz
```

Второй запуск сам находит новую версию:

```console
$ ./deploy.sh
Последняя версия: 1.1.1
Развёрнута версия: 1.1.1
```

## pro04. Права доступа

Пользователь `developer` и permission `myapp-dev` созданы в интерфейсе. На `myapp-local` выданы Read и Deploy/Cache, право Delete/Overwrite не выдано.

![pro04-permission.png](screenshots/pro04-permission.png)

Загрузка разрешена, код 201:

```console
$ echo "test" > test.txt
curl -u developer:$DEV_PASSWORD -T test.txt \
  -w "\nHTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/developer-test/test.txt
{
  "repo" : "myapp-local",
  "path" : "/developer-test/test.txt",
  "created" : "2026-12-09T07:46:19.098Z",
  "createdBy" : "developer",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/developer-test/test.txt",
  "mimeType" : "text/plain",
  "size" : "5",
  "checksums" : {
    "sha1" : "4e1243bd22c66e76c2ba9eddc1f91394e57f9f83",
    "md5" : "d8e8fca2dc0f896fd7cb4cb0031ba249",
    "sha256" : "f2ca1bb6c7e907d06dafe4687e579fce76b37e4e93b7605022da52e6ccc26fd2"
  },
  "originalChecksums" : {
    "sha256" : "f2ca1bb6c7e907d06dafe4687e579fce76b37e4e93b7605022da52e6ccc26fd2"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-local/developer-test/test.txt"
}
HTTP code: 201
```

Удаление запрещено, код 403:

```console
$ curl -u developer:$DEV_PASSWORD -X DELETE \
  -w "\nHTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/developer-test/test.txt
{
  "errors" : [ {
    "status" : 403,
    "message" : "Artifact deletion error: Not enough permissions to delete/overwrite all artifacts under 'myapp-local/developer-test/test.txt' (user: 'developer' needs DELETE permission)."
  } ]
}
HTTP code: 403
```

Тестовый файл потом удален под admin:

```console
$ curl -s -u admin:$ART_PASSWORD -X DELETE \
  -w "HTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/developer-test/
rm -f test.txt
HTTP code: 204
```

**Почему CI-пользователю не дают право удалять.** CI нужно только публиковать новые версии. Если пароль CI утечет или в пайплайне будет ошибка, без права удаления нельзя стереть или подменить уже выпущенные версии, на которые опираются прод и другие сборки. Это принцип минимальных прав. Удаление старых версий делает отдельная задача retention с другой учетной записью, как в pro01.

## pro05. Секреты

Строка в `publish.sh`, через которую скрипт получает пароль:

```console
$ grep -n "ART_PASSWORD" ../pro02-publish/publish.sh
7:PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
```

Без переменной скрипт сразу останавливается с понятной ошибкой:

```console
$ cd ../pro02-publish
env -u ART_PASSWORD ./publish.sh 1.2.0
./publish.sh: line 7: ART_PASSWORD: Задайте переменную ART_PASSWORD

$ echo $?
1
```

С переменной публикация проходит:

```console
$ cd ../pro02-publish
echo "1.2.0" > myapp/VERSION
./publish.sh 1.2.0
Опубликовано: myapp-local/myapp/1.2.0/myapp-1.2.0.tar.gz
```

Файл `~/.netrc` (пароль в нем подставлен из переменной, в отчет не попадает):

```console
$ cat > ~/.netrc <<EOF
machine localhost
login admin
password $ART_PASSWORD
EOF
chmod 600 ~/.netrc
ls -l ~/.netrc
-rw-r--r-- 1 alimu 197609 62 Dec  9 10:46 /c/Users/alimu/.netrc
```

```console
$ curl -n http://localhost:8081/artifactory/api/repositories
[ {
  "key" : "example-repo-local",
  "description" : "Example artifactory repository",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/example-repo-local",
  "packageType" : "Generic"
}, {
  "key" : "myapp-local",
  "description" : "",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/myapp-local",
  "packageType" : "Generic"
} ]
```

После проверки скрипт удалил `~/.netrc`, до прогона этого файла не было.

**Что выбрать для CI-сервера.** Переменную окружения. В CI пароль хранится в секретах (Settings → Secrets в GitHub, Credentials в Jenkins), система подставляет его в переменную только на время задачи и маскирует в логах. `.netrc` это файл в домашнем каталоге, его надо как-то создать на агенте, и тогда пароль лежит на диске открытым текстом и остается там после сборки. На общих агентах его могут прочитать другие задачи. `.netrc` удобен для своего ноутбука, где не хочется каждый раз делать `export`.

## pro06. Remote-репозиторий

Создан remote-репозиторий `maven-central` на `https://repo1.maven.org/maven2`. Один и тот же jar скачан два раза:

```console
$ time curl -s -u admin:$ART_PASSWORD -o /dev/null \
  http://localhost:8081/artifactory/maven-central/junit/junit/4.13.2/junit-4.13.2.jar

real	0m0.906s
user	0m0.000s
sys	0m0.015s
```

```console
$ time curl -s -u admin:$ART_PASSWORD -o /dev/null \
  http://localhost:8081/artifactory/maven-central/junit/junit/4.13.2/junit-4.13.2.jar

real	0m0.067s
user	0m0.000s
sys	0m0.015s
```

Первая загрузка (строка `real`) заметно дольше, потому что Artifactory сам скачивает файл из Maven Central. Вторая в разы быстрее, файл отдан из кэша. Кэш виден в дереве как `maven-central-cache`:

![pro06-cache.png](screenshots/pro06-cache.png)

**Чем remote отличается от local.** В local-репозиторий файлы загружаем мы сами, он хранит наши артефакты, и они существуют только там. Remote это прокси к внешнему репозиторию: в него ничего не загружают, он скачивает файл из источника при первом запросе и дальше отдает копию из кэша. Сборки получаются быстрее и продолжают работать, если внешний репозиторий недоступен или файл в нем удалили.

## pro07. Virtual-репозиторий

Создан virtual-репозиторий `myapp-all` типа Maven, в него включен `maven-central`. Тот же jar запрошен через virtual:

```console
$ curl -s -u admin:$ART_PASSWORD -o /dev/null -w "%{http_code}\n" \
  http://localhost:8081/artifactory/myapp-all/junit/junit/4.13.2/junit-4.13.2.jar
200
```

Код 200: virtual нашел файл в `maven-central`.

**Одинаковый путь в local и remote.** Virtual ищет файл по репозиториям по порядку списка и отдает первый найденный. Если файл с одинаковым путем есть и в local, и в remote, клиент получит тот, чей репозиторий стоит выше. Отсюда атака dependency confusion. Внутренний пакет, например `com.company:utils`, лежит в local. Злоумышленник публикует в открытом репозитории пакет с тем же именем и большей версией. Если remote стоит выше local или поиск выбирает самую новую версию по всем репозиториям, сборка скачает чужой код. Поэтому local ставят первым, а для внутренних имен в remote настраивают исключения (Exclude Patterns), чтобы такие пути никогда не запрашивались снаружи.

## pro08. Promotion

Созданы `myapp-dev-local` и `myapp-prod-local`. Версия 1.2.0 собрана один раз и опубликована в dev:

```console
$ cd ../task06-build-app
echo "print('hello from myapp v1.2.0')" > myapp/main.py
echo "1.2.0" > myapp/VERSION
tar -czf myapp-1.2.0.tar.gz -C myapp .
```

```console
$ cd ../task06-build-app
curl -u admin:$ART_PASSWORD -T myapp-1.2.0.tar.gz \
  http://localhost:8081/artifactory/myapp-dev-local/myapp/1.2.0/myapp-1.2.0.tar.gz
{
  "repo" : "myapp-dev-local",
  "path" : "/myapp/1.2.0/myapp-1.2.0.tar.gz",
  "created" : "2026-12-09T07:47:53.833Z",
  "createdBy" : "admin",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-dev-local/myapp/1.2.0/myapp-1.2.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "215",
  "checksums" : {
    "sha1" : "a196e9d0b305268265ea9d3bed2d7f34011404da",
    "md5" : "a856106dca6699d0d0bd24dffc94edde",
    "sha256" : "0d12a088fc5857bfb535ecc779fb92794c96d50be471a8700c2458900b086d9f"
  },
  "originalChecksums" : {
    "sha256" : "0d12a088fc5857bfb535ecc779fb92794c96d50be471a8700c2458900b086d9f"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-dev-local/myapp/1.2.0/myapp-1.2.0.tar.gz"
}
```

Промоушн: тот же файл скачан из dev и загружен в prod без пересборки.

```console
$ curl -s -u admin:$ART_PASSWORD -o promo.tar.gz \
  http://localhost:8081/artifactory/myapp-dev-local/myapp/1.2.0/myapp-1.2.0.tar.gz
curl -u admin:$ART_PASSWORD -T promo.tar.gz \
  http://localhost:8081/artifactory/myapp-prod-local/myapp/1.2.0/myapp-1.2.0.tar.gz
{
  "repo" : "myapp-prod-local",
  "path" : "/myapp/1.2.0/myapp-1.2.0.tar.gz",
  "created" : "2026-12-09T07:47:54.167Z",
  "createdBy" : "admin",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-prod-local/myapp/1.2.0/myapp-1.2.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "215",
  "checksums" : {
    "sha1" : "a196e9d0b305268265ea9d3bed2d7f34011404da",
    "md5" : "a856106dca6699d0d0bd24dffc94edde",
    "sha256" : "0d12a088fc5857bfb535ecc779fb92794c96d50be471a8700c2458900b086d9f"
  },
  "originalChecksums" : {
    "sha256" : "0d12a088fc5857bfb535ecc779fb92794c96d50be471a8700c2458900b086d9f"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-prod-local/myapp/1.2.0/myapp-1.2.0.tar.gz"
}
```

Суммы рядом:

```console
$ shasum -a 256 promo.tar.gz
for r in myapp-dev-local myapp-prod-local; do
  echo "$r: $(curl -s -u admin:$ART_PASSWORD \
    http://localhost:8081/artifactory/api/storage/$r/myapp/1.2.0/myapp-1.2.0.tar.gz \
    | grep sha256 | sort -u | cut -d"\"" -f4)"
done
rm -f promo.tar.gz
0d12a088fc5857bfb535ecc779fb92794c96d50be471a8700c2458900b086d9f *promo.tar.gz
myapp-dev-local: 0d12a088fc5857bfb535ecc779fb92794c96d50be471a8700c2458900b086d9f
myapp-prod-local: 0d12a088fc5857bfb535ecc779fb92794c96d50be471a8700c2458900b086d9f
```

sha256 в dev, в prod и у локальной копии один и тот же: в прод попал ровно тот файл, который проверяли в dev.

**Что плохого в схеме «для прода пересоберем заново».** Новая сборка это уже другой артефакт. Между сборками могут поменяться зависимости, базовый образ, версия компилятора, время в архиве, и даже на том же коде получится другой файл с другой суммой. Тестировали один файл, а в прод уйдет другой, который никто не проверял. Промоушн переносит проверенный бинарник без изменений, и одинаковая sha256 это доказывает.

## pro09. Мини-CI/CD

Перед запуском `myapp` из task06 скопирован в `pro02-publish`, в `VERSION` записано 1.3.0.

```bash
#!/usr/bin/env bash
# pipeline.sh — мини-CI/CD: публикация → деплой → проверка
# Использование: ./pipeline.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./pipeline.sh <версия>}"

echo "=== Этап 1: публикация $VERSION ==="
# 1. Публикация скриптом из pro02. Он пакует myapp относительно своей папки,
#    поэтому запускаем его из нее:
(cd ../pro02-publish && ./publish.sh "$VERSION")

echo "=== Этап 2: деплой ==="
# 2. Деплой скриптом из pro03. Он создает deploy/ в своей папке, а этап 3
#    читает ../pro03-deploy/deploy/VERSION:
(cd ../pro03-deploy && ./deploy.sh)

echo "=== Этап 3: проверка ==="
ACTUAL=$(cat ../pro03-deploy/deploy/VERSION)
# 3. Развернутая версия должна равняться запрошенной:
if [[ "$ACTUAL" == "$VERSION" ]]; then
  echo "OK: в продуктиве версия $ACTUAL"
else
  echo "ПРОВАЛ: просили $VERSION, а развернулась $ACTUAL" >&2
  exit 1
fi
```

```console
$ echo "print('hello from myapp v1.3.0')" > ../pro02-publish/myapp/main.py
echo "1.3.0" > ../pro02-publish/myapp/VERSION
```

Успешный прогон:

```console
$ chmod +x pipeline.sh
./pipeline.sh 1.3.0
=== Этап 1: публикация 1.3.0 ===
Опубликовано: myapp-local/myapp/1.3.0/myapp-1.3.0.tar.gz
=== Этап 2: деплой ===
Последняя версия: 1.3.0
Развёрнута версия: 1.3.0
=== Этап 3: проверка ===
OK: в продуктиве версия 1.3.0
```

Проверка на честность с 9.9.9:

```console
$ ./pipeline.sh 9.9.9
=== Этап 1: публикация 9.9.9 ===
Опубликовано: myapp-local/myapp/9.9.9/myapp-9.9.9.tar.gz
=== Этап 2: деплой ===
Последняя версия: 9.9.9
Развёрнута версия: 1.3.0
=== Этап 3: проверка ===
ПРОВАЛ: просили 9.9.9, а развернулась 1.3.0

$ echo $?
1
```

README ожидает падения на этапе публикации, но пайплайн упал на этапе проверки. `publish.sh` не проверяет версию: он упаковывает каталог `myapp` и кладет архив под именем из аргумента. Каталог есть, поэтому архив `myapp-9.9.9.tar.gz` опубликован, хотя внутри лежит `VERSION` со значением 1.3.0. Деплой выбрал 9.9.9 как самую новую папку и распаковал этот архив. Третий этап сравнил запрошенную версию с `deploy/VERSION`, нашел расхождение и завершил пайплайн с кодом 1. Ошибку поймала проверка, иначе в «проде» числилась бы версия, которой нет. Неверная версия 9.9.9 после этого удалена из репозитория:

```console
$ curl -s -u admin:$ART_PASSWORD -X DELETE -w "HTTP code: %{http_code}\n" \
  http://localhost:8081/artifactory/myapp-local/myapp/9.9.9/
rm -f ../pro02-publish/myapp-9.9.9.tar.gz
curl -s -u admin:$ART_PASSWORD \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/ | grep uri
HTTP code: 204
    "uri" : "/1.0.3",
    "uri" : "/1.0.4",
    "uri" : "/1.1.0",
    "uri" : "/1.1.1",
    "uri" : "/1.2.0",
    "uri" : "/1.3.0",
  "uri" : "http://localhost:8081/artifactory/api/storage/myapp-local/myapp"
```

## pro10. GitHub Actions

Workflow с заполненными пропусками. Он лежит в `pro10-ci/`, а не в `.github/workflows/`, чтобы не запускаться в этом репозитории без стенда и секретов.

```yml
name: publish

on:
  push:
    branches: [main]

jobs:
  build-and-publish:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Подготовить приложение
        run: |
          mkdir myapp
          echo "print('hello from CI')" > myapp/main.py
          echo "${{ github.run_number }}" > myapp/VERSION

      - name: Упаковать артефакт
        # 1. Упаковка myapp в myapp-<номер>.tar.gz:
        run: tar -czf myapp-${{ github.run_number }}.tar.gz -C myapp .

      - name: Опубликовать в Artifactory
        run: |
          # 2. Флаг curl для загрузки файла:
          CODE=$(curl -s -o /dev/null -w "%{http_code}" \
            -u "${{ secrets.ART_USER }}:${{ secrets.ART_PASSWORD }}" \
            -T myapp-${{ github.run_number }}.tar.gz \
            "${{ secrets.ART_URL }}/myapp-local/myapp/${{ github.run_number }}/myapp-${{ github.run_number }}.tar.gz")
          # 3. Код успешной загрузки:
          if [ "$CODE" != "201" ]; then
            echo "Публикация не удалась: HTTP $CODE"
            exit 1
          fi
          echo "Опубликовано, код $CODE"
```

**Чем CI отличается от запуска на ноутбуке.** В CI каждая сборка начинается на чистой машине с одним и тем же описанием окружения из файла в репозитории. Там нет случайно установленных пакетов, старых файлов в папке и локальных переменных, поэтому результат зависит только от кода в коммите и повторяется. На ноутбуке скрипт может пройти из-за того, что у меня что-то уже установлено или лежит рядом, и тогда «у меня работало», а у других нет. Еще в CI сборка запускается сама на каждый push, видно, кто и из какого коммита собрал артефакт, а пароль берется из секретов, а не из файлов на чьем-то компьютере.

