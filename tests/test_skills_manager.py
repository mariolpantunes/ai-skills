import subprocess
import sys
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "plugins/core/skills/write-a-skill/scripts/skills.py"


HEAD = "---\nname: minutes\ndescription: Turns notes into minutes. Use when the user gives meeting notes.\n---\n"


def run(root, *args, stdin=None):
    return subprocess.run([sys.executable, str(SCRIPT), "--root", str(root), *args], capture_output=True, text=True, input=stdin)


def test_add_update_merge_remove_restore(tmp_path):
    r = run(tmp_path, "new", "minutes", "Turns notes into minutes. Use when the user gives meeting notes.")
    assert r.returncode == 0
    assert run(tmp_path, "edit", "minutes", stdin=HEAD + "1. Write three bullets.\n").returncode == 0
    assert run(tmp_path, "check", "minutes").stdout.startswith("check: ok")
    run(tmp_path, "new", "notes-summary", "Summarises notes. Use when the user gives notes.")
    assert (tmp_path / "notes-summary").is_dir()
    assert run(tmp_path, "merge", "minutes", "notes-summary").returncode == 0
    assert (tmp_path / "notes-summary").is_dir()  # dry run keeps it
    assert run(tmp_path, "merge", "minutes", "notes-summary", "--apply").returncode == 0
    assert not (tmp_path / "notes-summary").exists()
    assert run(tmp_path, "restore", "notes-summary").returncode == 0
    assert run(tmp_path, "remove", "notes-summary").returncode == 0
    assert not (tmp_path / "notes-summary").exists()


def test_check_refuses_personal_data(tmp_path):
    run(tmp_path, "new", "bad", "Does a thing. Use when asked.")
    assert run(tmp_path, "edit", "bad", stdin=HEAD.replace("minutes", "bad") + "1. Mail ana.silva@example.org from C:\\Users\\ana\\file.txt\n").returncode != 0


def test_check_refuses_unquoted_colon(tmp_path):
    run(tmp_path, "new", "colon", "Does a thing. Use when asked.")
    bad = "---\nname: colon\ndescription: Writes notices: short ones. Use when asked.\n---\n1. Write.\n"
    assert run(tmp_path, "edit", "colon", stdin=bad).returncode != 0
    good = bad.replace("description: Writes notices: short ones. Use when asked.", 'description: "Writes notices: short ones. Use when asked."')
    assert run(tmp_path, "edit", "colon", stdin=good).returncode == 0
