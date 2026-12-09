# Manual setup for goose (no scripts, no administrator)

For PCs where running scripts is not allowed.
Everything is installed for your own user; nothing here asks for administrator rights.
If a step is blocked, note which one and tell IT: the list at the end says what to ask for.
Português: [MANUAL.pt.md](MANUAL.pt.md).

## 1. Programs

Open **Command Prompt** or **Windows Terminal**. You only type single commands; no script file is run.

| Program | How |
|:--|:--|
| goose Desktop | `winget install -e --id AgenticAIFoundation.gooseDesktop --scope user`; if winget says there is no per-user installer, ask IT to deploy it |
| uv | `winget install -e --id astral-sh.uv --scope user`; or unzip the Windows zip from <https://github.com/astral-sh/uv/releases/latest> into `%LOCALAPPDATA%\Programs\uv` |
| Node.js LTS | download the Windows **zip** (not the installer) from <https://nodejs.org/en/download>, unzip it into `%LOCALAPPDATA%\Programs\nodejs` so that `npx.cmd` is in that folder |

Git is not needed: download the skills as a zip (step 3).

Add the folders to your PATH without administrator rights:
Start menu, type **environment variables**, open **Edit environment variables for your account**, select **Path**, **Edit**, **New**, add:

* `%LOCALAPPDATA%\Programs\nodejs`
* `%LOCALAPPDATA%\Programs\uv` (only if you unzipped uv; winget adds its own)
* `%USERPROFILE%\.local\bin` (where uv puts tools)

Close and reopen the terminal, then check: `uv --version` and `node --version`.

## 2. Start goose once

Start goose, choose the model provider and paste the key you were given.
Settings, Chat, Default mode: **Manual approval**.
Close goose.

## 3. Skills and hints

1. Download <https://github.com/mariolpantunes/ai-skills/archive/refs/heads/main.zip> and unzip it into `%USERPROFILE%\ai-skills` (the folder `plugins` must be directly inside).
2. Create the folder `%USERPROFILE%\.agents\skills`.
3. Copy **every skill folder** (the ones that contain `SKILL.md`) from `ai-skills\plugins\core\skills`, `...\data\skills`, `...\office\skills` and `...\privacy\skills` into `.agents\skills`. The skills sit side by side, one folder each, without the `core`, `data`, `office` or `privacy` level in between.
4. Copy `ai-skills\hints\global-instructions.md` to `%APPDATA%\Block\goose\config\` and rename it to `.goosehints` (replace the old one if you were asked; keep a copy of it).
5. Create the work folders: `%USERPROFILE%\ai\private\in`, `ai\private\restored`, `ai\work\masked`, `ai\tools`, `ai\hints`.
6. Copy into `%USERPROFILE%\ai\tools`: `plugins\privacy\skills\mask-sensitive\scripts\*.py`, `plugins\privacy\mcp\masked_reader.py`, `plugins\office\mcp\office_files.py` and `install\tools\*.cmd`.

Open a new chat in goose and ask: "which skills do you have?".

## 4. Extensions

First install the Office server (one command, in the terminal):

```
uv tool install git+https://github.com/rcarmo/python-office-mcp-server.git@429592566d604d223e0f9eb6b08047b76fe5500c
uv tool update-shell
```

Then in goose: **Extensions**, **Add custom extension**, type **Standard IO**, timeout 300, one per row.
Write the description: the Extension Manager picks by it.
Switch each one **off** after adding it.

| ID | Command | Description |
|:--|:--|:--|
| `fetch` | `uvx mcp-server-fetch==2026.12.5` | Read a public web page as text |
| `browsermcp` | `npx -y @browsermcp/mcp@2.5.0` | Drive your own Chrome tab: read pages, click, fill forms |
| `office-files` | `uv run --script %USERPROFILE%\ai\tools\office_files.py %USERPROFILE%\.local\bin\office-mcp-server.exe` | Create, read and edit Word, Excel and PowerPoint files, no Office needed |
| `outlook` | `npx -y @softeria/ms-365-mcp-server@0.202.0 --preset outlook --read-only` | Read Outlook mail and calendar (read-only, sign-in needed) |

If goose does not expand `%USERPROFILE%`, type the full path (for example `C:\Users\<you>\ai\tools\office_files.py`).

Extra steps: for **browsermcp** install the Browser MCP extension in Chrome and press **Connect**; **outlook** asks you to sign in at the first use (a tenant may need an administrator's consent).

## 5. Work

Put documents in `ai\private\in`, mask them (`tools\mask.cmd`, double-click) and open `ai\work\masked` as the working folder in goose.
Never work in the folder `private`: goose has no folder fence.
If `.cmd` files are also blocked, ask IT or ask the trainer for masked copies.

## What to ask IT if a step is blocked

* Run `winget` (or install goose Desktop for your user).
* Run programs from `%LOCALAPPDATA%` and `%USERPROFILE%`: `node.exe`, `npx.cmd`, `uv.exe`, `uvx.exe`.
* Allow `uv`/`npx` to download packages from `pypi.org`, `files.pythonhosted.org`, `github.com` and `registry.npmjs.org`.
* Allow `.cmd` files in `%USERPROFILE%\ai\tools`.
