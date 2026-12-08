# Шаги интерфейса

В Artifactory OSS репозитории, пользователей и права нельзя создать через REST API. Запрос возвращает `This REST API is available only in Artifactory Pro`. Поэтому эти действия выполняет `ui.py` в настоящем интерфейсе через Playwright и установленный Chrome. Он же снимает скриншоты для отчета. Скриншоты сохраняются как есть, без обработки.

## Запуск

Из корня репозитория:

```bash
uv run --project ui python ui/ui.py <шаг>            # без окна браузера
uv run --project ui python ui/ui.py <шаг> --headed   # с окном, для отладки
```

Пароли берутся из переменных `ART_PASSWORD` и `DEV_PASSWORD` или из файла `.env` в корне (он в `.gitignore`).

## Шаги

| Шаг | Задание | Что делает | Скриншот |
|---|---|---|---|
| `login` | task03 | первый вход `admin/password`, новый пароль в мастере, остальные страницы мастера пропускаются | `task03-home.png` |
| `repo-myapp-local` | task04 | local-репозиторий `myapp-local` типа Generic | `task04-repos.png` |
| `artifact-checksums` | task08 | файл `myapp-1.0.0.tar.gz` в дереве, раздел Checksums | `task08-checksums.png` |
| `tree-versions` | task11 | дерево `myapp` с версиями 1.0.0 и 1.0.1 | `task11-tree.png` |
| `developer-permission` | pro04 | пользователь `developer` и permission `myapp-dev` (Read и Deploy/Cache на `myapp-local`) | `pro04-permission.png` |
| `remote-maven` | pro06 | remote-репозиторий `maven-central` на `https://repo1.maven.org/maven2` | |
| `tree-maven-cache` | pro06 | закэшированный `junit-4.13.2.jar` в `maven-central-cache` | `pro06-cache.png` |
| `virtual` | pro07 | virtual-репозиторий `myapp-all` типа Maven поверх `maven-central` | |
| `repos-dev-prod` | pro08 | local-репозитории `myapp-dev-local` и `myapp-prod-local` | |

Перед созданием шаг проверяет через API, есть ли уже такой объект, и если есть, пропускает создание. Поэтому шаги можно запускать повторно.

Если шаг упал, рядом появляется `ui/error-<шаг>.png` с состоянием страницы. Такой шаг можно сделать руками по README задания и продолжить прогон (`./run-pro.sh --from proNN`).

На чистом стенде Artifactory OSS 7.161.26 все шаги прошли автоматически, ручных шагов нет. Две особенности стенда учтены в коде:

- смена пароля и новые права начинают действовать с задержкой, поэтому `login` ждет, пока API примет новый пароль, а `developer-permission` повторяет пробную загрузку от `developer`, пока не получит 201, и потом удаляет пробный файл
- после неудачных входов Artifactory несколько секунд отвечает 403 `blocked due to recurrent request failures`, поэтому `api()` в `ui.py` повторяет такие запросы, а `ui()` в `lib.sh` после каждого шага ждет, пока API снова ответит 200
