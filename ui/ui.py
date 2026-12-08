"""Шаги интерфейса Artifactory OSS для лабораторной работы.

Запуск: uv run --project ui python ui/ui.py <шаг> [--headed]
Пароль администратора берется из ART_PASSWORD (или из ../.env).
Скриншоты сохраняются в ../screenshots/ как есть, без обработки.
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Callable

from playwright.sync_api import Page, sync_playwright

LAB = Path(__file__).resolve().parent.parent
SHOTS = LAB / "screenshots"
UI_URL = "http://localhost:8082"
API_URL = "http://localhost:8081/artifactory"
DEFAULT_PASSWORD = "password"
TIMEOUT_MS = 60_000


def load_env() -> None:
    env = LAB / ".env"
    if env.exists():
        for line in env.read_text(encoding="utf-8").splitlines():
            if "=" in line and not line.lstrip().startswith("#"):
                k, v = line.split("=", 1)
                os.environ.setdefault(k.strip(), v.strip())


def secret(name: str) -> str:
    value = os.environ.get(name)
    if not value:
        sys.exit(f"Задайте переменную {name}")
    return value


# ---------- REST ----------

def api(method: str, path: str, password: str | None = None, user: str = "admin",
        body: bytes | None = None, ctype: str | None = None) -> tuple[int, str]:
    req = urllib.request.Request(API_URL + path, data=body, method=method)
    token = base64.b64encode(f"{user}:{password or secret('ART_PASSWORD')}".encode()).decode()
    req.add_header("Authorization", f"Basic {token}")
    if ctype:
        req.add_header("Content-Type", ctype)
    for _ in range(10):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.status, r.read().decode("utf-8", "replace")
        except urllib.error.HTTPError as e:
            code, text = e.code, e.read().decode("utf-8", "replace")
        # после нескольких неудачных входов Artifactory на секунды блокирует запросы
        if code == 403 and "recurrent request failures" in text:
            time.sleep(5)
            continue
        return code, text
    return code, text


def repo_exists(key: str) -> bool:
    code, text = api("GET", "/api/repositories")
    if code != 200:
        sys.exit(f"Список репозиториев недоступен: HTTP {code}")
    return any(r.get("key") == key for r in json.loads(text))


def password_changed() -> bool:
    code, _ = api("GET", "/api/repositories", password=secret("ART_PASSWORD"))
    return code == 200


# ---------- браузер ----------

class Ui:
    def __init__(self, page: Page):
        self.page = page
        page.set_default_timeout(TIMEOUT_MS)

    def shot(self, name: str) -> None:
        SHOTS.mkdir(exist_ok=True)
        path = SHOTS / name
        self.page.screenshot(path=str(path))
        print(f"скриншот: screenshots/{name}")

    def cy(self, name: str):
        return self.page.locator(f'[data-cy="{name}"]')

    def sign_in(self, password: str) -> None:
        p = self.page
        p.goto(f"{UI_URL}/ui/login/")
        p.fill("input[name=username]", "admin")
        p.fill("input[name=password]", password)
        p.click("button[type=submit]")
        p.wait_for_url(lambda url: "/login" not in url)
        p.wait_for_load_state("networkidle")

    def login(self) -> None:
        self.sign_in(secret("ART_PASSWORD"))
        self.finish_wizard(None)

    def finish_wizard(self, new_password: str | None) -> None:
        """Проходит мастер первичной настройки, если он открыт."""
        p = self.page
        start = self.cy("onboardingGetStartedButton")
        try:
            start.wait_for(state="visible", timeout=10_000)
        except Exception:
            return
        dont_show = p.get_by_text("Don't show me again", exact=True)
        if dont_show.count() and dont_show.first.is_visible():
            dont_show.first.click()
        start.click()
        if new_password:
            self.cy("newPassword").fill(new_password)
            self.cy("retypePassword").fill(new_password)
            self.cy("onboardingNextButton").click()
            p.wait_for_timeout(1500)
        nxt, skip = self.cy("onboardingNextButton"), self.cy("onboarding-wizard-skip-button")
        for _ in range(8):
            if not nxt.is_visible():
                break
            if nxt.inner_text().strip() == "Finish":
                nxt.click()
                break
            skip.click()
            p.wait_for_timeout(1500)
        nxt.wait_for(state="hidden")

    def create_repo(self, rclass: str, key: str, ptype: str, url: str | None = None,
                    include: list[str] | None = None) -> None:
        if repo_exists(key):
            print(f"{key}: уже есть, пропускаем")
            return
        p = self.page
        p.goto(f"{UI_URL}/ui/admin/repositories/{rclass}/new")
        self.cy(f"repositorySelectPackageType{ptype}").click()
        self.cy("repo-key").fill(key)
        if url:
            self.cy("repoFormRemoteUrl").fill(url)
        for name in include or []:
            self.cy("availableItemsTableFilter").fill(name)
            p.get_by_text(name, exact=True).first.click()
            self.cy("includeSingleItemButton").click()
        self.cy("form-submit").click()
        p.wait_for_url(lambda u: u.rstrip("/").endswith("/ui/admin/repositories"))
        if not repo_exists(key):
            raise RuntimeError(f"{key} не появился в API после создания")
        print(f"{key}: создан ({rclass}, {ptype})")

    def open_tree(self, path: str, wait_text: str) -> None:
        self.page.goto(f"{UI_URL}/ui/repos/tree/General/{path}")
        self.page.get_by_text(wait_text, exact=True).first.wait_for()
        self.page.wait_for_load_state("networkidle")


STEPS: dict[str, Callable[[Ui], None]] = {}


def step(name: str):
    def deco(fn: Callable[[Ui], None]):
        STEPS[name] = fn
        return fn
    return deco


# ---------- шаги ----------

@step("login")
def s_login(ui: Ui) -> None:
    """task03: первый вход, смена пароля в мастере, скриншот главного экрана."""
    new = secret("ART_PASSWORD")
    if password_changed():
        print("пароль уже сменен, входим с ART_PASSWORD")
        ui.sign_in(new)
        ui.finish_wizard(None)
    else:
        ui.sign_in(DEFAULT_PASSWORD)
        ui.finish_wizard(new)
        for _ in range(12):  # смена пароля доходит до API не сразу
            ui.page.wait_for_timeout(5000)
            if password_changed():
                break
        else:
            raise RuntimeError("пароль не сменился")
        print("пароль администратора сменен")
    ui.page.goto(f"{UI_URL}/ui/packages")
    ui.page.get_by_text("All Packages").first.wait_for()
    ui.page.wait_for_load_state("networkidle")
    ui.shot("task03-home.png")


@step("repo-myapp-local")
def s_repo(ui: Ui) -> None:
    """task04: Generic local myapp-local, скриншот списка репозиториев."""
    ui.login()
    ui.create_repo("local", "myapp-local", "generic")
    ui.page.goto(f"{UI_URL}/ui/admin/repositories")
    ui.page.locator("#repositories-myapp-local-link").wait_for()
    ui.page.wait_for_load_state("networkidle")
    ui.shot("task04-repos.png")


@step("artifact-checksums")
def s_checksums(ui: Ui) -> None:
    """task08: файл 1.0.0 в дереве, панель с контрольными суммами."""
    ui.page.set_viewport_size({"width": 1920, "height": 1000})  # SHA-256 целиком
    ui.login()
    ui.open_tree("myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz", "myapp-1.0.0.tar.gz")
    sha = ui.page.get_by_text("SHA-256", exact=False).first
    sha.wait_for()
    sha.scroll_into_view_if_needed()
    ui.page.get_by_text("Checksums", exact=True).first.scroll_into_view_if_needed()
    ui.page.wait_for_timeout(500)
    ui.shot("task08-checksums.png")


@step("tree-versions")
def s_tree(ui: Ui) -> None:
    """task11: дерево myapp с версиями 1.0.0 и 1.0.1."""
    ui.login()
    ui.open_tree("myapp-local/myapp/1.0.1/myapp-1.0.1.tar.gz", "myapp-1.0.1.tar.gz")
    ui.page.get_by_text("1.0.0", exact=True).first.wait_for()
    ui.shot("task11-tree.png")


@step("developer-permission")
def s_developer(ui: Ui) -> None:
    """pro04: пользователь developer и permission myapp-dev (Read + Deploy/Cache)."""
    dev = secret("DEV_PASSWORD")
    ui.login()
    p = ui.page
    code, _ = api("GET", "/api/repositories", password=dev, user="developer")
    if code == 200:
        print("developer: уже есть, пропускаем")
    else:
        p.goto(f"{UI_URL}/ui/admin/management/users/new")
        ui.cy("user-name").fill("developer")
        ui.cy("user-email").fill("dev@example.com")
        ui.cy("user-password").fill(dev)
        ui.cy("user-retype-password").fill(dev)
        ui.cy("form-submit").click()
        p.wait_for_url(lambda u: u.rstrip("/").endswith("/management/users"))
        code, _ = api("GET", "/api/repositories", password=dev, user="developer")
        if code != 200:
            raise RuntimeError(f"developer не может войти: HTTP {code}")
        print("developer: создан")

    p.goto(f"{UI_URL}/ui/admin/management/permissions")
    ui.cy("newPermissionButton").wait_for()
    p.wait_for_load_state("networkidle")
    if p.get_by_text("myapp-dev", exact=True).count():
        print("myapp-dev: уже есть, пропускаем")
        return
    ui.cy("newPermissionButton").click()
    ui.cy("permissionNameInput").fill("myapp-dev")
    p.get_by_text("Add Repositories", exact=True).click()
    ui.cy("availableItemsTableFilter").fill("myapp-local")
    p.get_by_text("myapp-local", exact=True).first.click()
    ui.cy("includeSingleItemButton").click()
    ui.cy("resourceModalActionButton").click()
    ui.cy("panel-Users").click()
    ui.cy("plusButton").click()
    ui.cy("availableItemsTableFilter").fill("developer")
    p.get_by_text("developer", exact=True).first.click()
    ui.cy("includeSingleItemButton").click()
    ui.cy("okButton").click()
    p.get_by_text("Deploy/Cache", exact=True).wait_for()
    p.get_by_text("Read", exact=True).first.click()
    p.get_by_text("Deploy/Cache", exact=True).click()
    p.wait_for_timeout(500)
    ui.shot("pro04-permission.png")
    ui.cy("createButton").click()
    p.wait_for_url(lambda u: u.rstrip("/").endswith("/management/permissions"))
    wait_deploy_permission()
    print("myapp-dev: создан")


def wait_deploy_permission() -> None:
    """Новые права на чистом стенде начинают действовать с задержкой: чтение
    раньше, запись позже. Пробуем загрузить файл от developer, пока не будет 201,
    затем удаляем пробный файл от admin."""
    probe = "/myapp-local/permission-probe.txt"
    for _ in range(36):
        code = api("PUT", probe, password=secret("DEV_PASSWORD"), user="developer",
                   body=b"probe", ctype="text/plain")[0]
        if code == 201:
            api("DELETE", probe)
            return
        time.sleep(5)
    raise RuntimeError("права myapp-dev не применились за 3 минуты")


@step("remote-maven")
def s_remote(ui: Ui) -> None:
    """pro06: remote Maven maven-central -> https://repo1.maven.org/maven2"""
    ui.login()
    ui.create_repo("remote", "maven-central", "maven", url="https://repo1.maven.org/maven2")


@step("tree-maven-cache")
def s_cache(ui: Ui) -> None:
    """pro06: закэшированный junit в дереве."""
    ui.login()
    ui.open_tree("maven-central-cache/junit/junit/4.13.2/junit-4.13.2.jar", "junit-4.13.2.jar")
    ui.shot("pro06-cache.png")


@step("virtual")
def s_virtual(ui: Ui) -> None:
    """pro07: virtual Maven myapp-all поверх maven-central."""
    ui.login()
    ui.create_repo("virtual", "myapp-all", "maven", include=["maven-central"])


@step("repos-dev-prod")
def s_dev_prod(ui: Ui) -> None:
    """pro08: Generic local myapp-dev-local и myapp-prod-local."""
    ui.login()
    ui.create_repo("local", "myapp-dev-local", "generic")
    ui.create_repo("local", "myapp-prod-local", "generic")


def main() -> None:
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8")
    load_env()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", nargs="?")
    parser.add_argument("--headed", action="store_true")
    args = parser.parse_args()
    if args.step not in STEPS:
        print("Шаги:", ", ".join(STEPS), file=sys.stderr)
        sys.exit(2)
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chrome", headless=not args.headed)
        page = browser.new_page(viewport={"width": 1440, "height": 900}, locale="en-US")
        try:
            STEPS[args.step](Ui(page))
        except Exception:
            SHOTS.mkdir(exist_ok=True)
            page.screenshot(path=str(LAB / "ui" / f"error-{args.step}.png"))
            raise
        finally:
            browser.close()


if __name__ == "__main__":
    main()
