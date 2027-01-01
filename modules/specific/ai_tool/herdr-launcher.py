#!/usr/bin/env python3
import hashlib
import json
import os
from pathlib import Path
import subprocess as sp
import threading
import time

import gi
gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, GLib

HOME = Path.home()
PROFILES = HOME / ".codex/account-profiles"
STATE = Path(GLib.get_user_state_dir()) / "herdr-projects/projects.json"
TREES = HOME / "codex-workspaces/herdr"
ACCOUNTS = ("personal", "work")


def discover():
    for root in [HOME, HOME / "Projects", HOME / "codex-workspaces"]:
        for folder, dirs, files in os.walk(root):
            path = Path(folder)
            if ".git" in dirs or ".git" in files:
                yield str(path.resolve())
            depth = len(path.relative_to(root).parts)
            if depth >= (1 if root == HOME else 6):
                dirs.clear()
            else:
                dirs[:] = [d for d in dirs if d not in {
                    ".git", "node_modules", "vendor", "target", "build", "dist"
                } and (not d.startswith(".") or d == ".dot-nix")]


def run(*args, cwd=None):
    result = sp.run(args, cwd=cwd, text=True, capture_output=True, timeout=30)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or result.stdout or args[0])
    return result.stdout.strip()


def worktree(project, branch):
    def git(*args):
        return run("git", *args, cwd=project)

    if git("check-ref-format", "--branch", branch) != branch:
        raise ValueError("新しいブランチ名を指定してください")
    key = hashlib.sha256(f"{project}\0{branch}".encode()).hexdigest()[:10]
    target = TREES / f"{project.name}-{branch.replace('/', '-')}-{key}"
    target.parent.mkdir(parents=True, exist_ok=True)
    git("worktree", "add", "-b", branch, str(target), "HEAD")
    return target


def spaces():
    return json.loads(run("herdr-app", "ls"))["spaces"]


def action(command, **options):
    return run("herdr-app", "do", command, json.dumps(options, ensure_ascii=False))


def open_project(project, account, resume, terminal):
    profile = PROFILES / account / "codex"
    if account not in ACCOUNTS or not profile.is_dir():
        raise ValueError("Codex のアカウント設定が見つかりません")
    env = os.environ.copy()
    for key in ("CODEX_HOME", "CODEX_ACCOUNT", "CODEX_THREAD_ID"):
        env.pop(key, None)
    sp.Popen(["herdr-app"], cwd=HOME, env=env, start_new_session=True,
             stdout=sp.DEVNULL, stderr=sp.DEVNULL)
    for attempt in range(60):
        try:
            listing = spaces()
            break
        except RuntimeError:
            if attempt == 59:
                raise
            time.sleep(.2)

    name = f"{project.name} · {account.title()}"
    for space in listing:
        if (space["name"] == name and space["folder"] == str(project)
                and not space.get("machine")):
            action("space.select", id=space["id"])
            return

    prefix = ["env", f"CODEX_HOME={profile}", f"CODEX_ACCOUNT={account}"]
    argv = prefix + [str(PROFILES / f"codex-{account}")]
    if resume:
        argv += ["resume", "--last"]
    created = json.loads(action("space.new", name=name, folder=str(project),
                                tab="Codex", argv=argv))
    if terminal:
        pane = next(t["pane"] for s in spaces() if s["id"] == created["space"]
                    for tab in s["tabs"] for t in tab["terminals"]
                    if t["terminal"] == created["terminal"])
        action("pane.split", pane=pane, direction="down",
               argv=prefix + ["bash", "-i"])


def background(fn):
    threading.Thread(target=fn, daemon=True).start()


class Launcher(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="Herdr Projects",
                         default_width=580, default_height=660)
        self.history = json.loads(STATE.read_text()) if STATE.exists() else {}
        self.projects = [p for p in self.history if Path(p).is_dir()]
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        for side in ("top", "bottom", "start", "end"):
            getattr(box, "set_margin_" + side)(20)
        self.set_child(box)
        header = Gtk.Box(spacing=10)
        box.append(header)
        self.search = Gtk.SearchEntry(placeholder_text="プロジェクトを検索", hexpand=True)
        header.append(self.search)
        browse = Gtk.Button(label="フォルダーを選ぶ…")
        browse.connect("clicked", self.browse)
        header.append(browse)
        self.list = Gtk.ListBox(css_classes=["boxed-list"])
        self.list.set_filter_func(lambda row: self.search.get_text().casefold() in row.path.casefold())
        self.search.connect("search-changed", self.filter_projects)
        box.append(Gtk.ScrolledWindow(child=self.list, vexpand=True, min_content_height=190))
        row = Gtk.Box(spacing=12)
        box.append(row)
        row.append(Gtk.Label(label="Codex"))
        self.account = Gtk.DropDown.new_from_strings(["Personal", "Work"])
        row.append(self.account)
        self.remember = Gtk.CheckButton(label="アカウントを記憶", active=True)
        row.append(self.remember)
        self.resume = Gtk.CheckButton(label="前回のセッションを再開")
        self.terminal = Gtk.CheckButton(label="下にターミナルを開く", active=True)
        for widget in (self.resume, self.terminal):
            box.append(widget)
        self.branch = Gtk.Entry(placeholder_text="新規 worktree のブランチ名（省略可）")
        box.append(self.branch)
        self.message = Gtk.Label(xalign=0, wrap=True, css_classes=["dim-label"])
        box.append(self.message)
        self.launch = Gtk.Button(label="Herdr で開く", css_classes=["suggested-action"])
        self.launch.connect("clicked", self.start)
        box.append(self.launch)
        self.list.connect("row-selected", self.selected)
        self.branch.connect("changed", self.options)
        self.connect("close-request", lambda *_: not box.get_sensitive())
        self.populate([])
        background(lambda: GLib.idle_add(self.populate, sorted(set(discover()))))

    def filter_projects(self, *_):
        self.list.invalidate_filter()
        row = self.list.get_selected_row()
        if not row or not row.get_child_visible():
            self.list.select_row(next((r for r in self.list if r.get_child_visible()), None))

    def options(self, *_):
        tree = bool(self.branch.get_text().strip())
        self.resume.set_sensitive(not tree)
        self.message.set_text("HEAD から別の作業フォルダーを作ります。未コミットの変更は引き継ぎません。"
                              if tree else "開いている Space があれば切り替えます。再開と分割は新規 Space のみです。")

    def selected(self, _, row):
        if row:
            account = self.history.get(row.path)
            self.account.set_selected(1 if account == "work" else 0)
            self.remember.set_active(row.path not in self.history or account is not None)
            self.branch.set_text("")
            self.options()

    def populate(self, paths):
        for path in paths:
            if path not in self.projects:
                self.projects.append(path)
        for i, path in enumerate(self.projects):
            if self.list.get_row_at_index(i):
                continue
            row = Gtk.ListBoxRow()
            row.path = path
            labels = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, margin_top=6,
                             margin_bottom=6, margin_start=10, margin_end=10)
            labels.append(Gtk.Label(label=Path(path).name, xalign=0, css_classes=["heading"]))
            labels.append(Gtk.Label(label=path.replace(str(HOME), "~", 1), xalign=0,
                                    ellipsize=2, css_classes=["dim-label", "caption"]))
            row.set_child(labels)
            self.list.append(row)
        if not self.list.get_selected_row():
            self.list.select_row(self.list.get_row_at_index(0))

    def browse(self, *_):
        def chosen(dialog, result):
            try:
                path = str(Path(dialog.select_folder_finish(result).get_path()).resolve())
            except GLib.Error:
                return
            self.search.set_text("")
            self.list.invalidate_filter()
            self.populate([path])
            row = self.list.get_row_at_index(self.projects.index(path))
            self.list.select_row(row)
            row.grab_focus()
        Gtk.FileDialog().select_folder(self, None, chosen)

    def start(self, *_):
        row = self.list.get_selected_row()
        if not row or not row.get_child_visible():
            self.message.set_text("プロジェクトを選んでください")
            return
        project = Path(row.path)
        account = ACCOUNTS[self.account.get_selected()]
        remember = self.remember.get_active()
        resume = self.resume.get_active()
        terminal = self.terminal.get_active()
        branch = self.branch.get_text().strip()
        self.get_child().set_sensitive(False)
        self.message.set_text("Herdr を開いています…")

        def launch():
            target = project
            try:
                if branch:
                    target = worktree(project, branch)
                open_project(target, account, resume and not branch, terminal)
                history = self.history.copy()
                for path in (project, target):
                    history.pop(str(path), None)
                    history = {str(path): account if remember else None, **history}
                STATE.parent.mkdir(parents=True, exist_ok=True)
                tmp = STATE.with_suffix(".tmp")
                tmp.write_text(json.dumps(history, ensure_ascii=False))
                tmp.replace(STATE)
                GLib.idle_add(self.get_application().quit)
            except Exception as error:
                GLib.idle_add(self.failed, str(error) or type(error).__name__, target)
        background(launch)

    def failed(self, message, target):
        self.get_child().set_sensitive(True)
        self.populate([str(target)])
        self.list.select_row(self.list.get_row_at_index(self.projects.index(str(target))))
        self.message.set_text(message[:350])


if __name__ == "__main__":
    app = Gtk.Application(application_id="dev.herdr.Projects")
    app.connect("activate", lambda app: (app.get_active_window() or Launcher(app)).present())
    app.run()
