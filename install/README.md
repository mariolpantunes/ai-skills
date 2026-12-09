# Install

```
powershell -ExecutionPolicy Bypass -File install\install.ps1
```

The default agent is goose (`-Agent claude` or `both` for Claude). With goose the script also installs the course MCP servers and registers them in goose **switched off**.
The built-in Extension Manager turns one on when a task needs it; you can also switch it on in Extensions.
Switch it off again when the task is done.
`-SkipMcp` skips this step.
On a new PC goose has no configuration yet: start goose once, pick the provider, then run the script again.

## Manual setup

On PCs where scripts are blocked and nothing may need administrator rights: [MANUAL.md](MANUAL.md) (EN) and [MANUAL.pt.md](MANUAL.pt.md) (PT-PT), step by step without `install.ps1`.

Needs [uv](https://docs.astral.sh/uv/), Git and Node.js 20 or newer.
On a managed PC nothing may need administrator rights: `winget install --scope user ...` where the package has a per-user installer; the Node.js and Git winget packages are machine-wide, so use the zip files (Node.js LTS from nodejs.org, MinGit from git-for-windows) unpacked under `%LOCALAPPDATA%\Programs` and added to the user PATH. The script does this itself.

### 1. Install the programs

```
uv tool install git+https://github.com/rcarmo/python-office-mcp-server.git@429592566d604d223e0f9eb6b08047b76fe5500c
uv tool update-shell
```

Close and reopen goose afterwards.
Fetch, Browser and Outlook need no install step: `uvx` and `npx` download them at first use.

### 2. Add them to goose

Extensions, **Add custom extension**, type **Standard IO**, timeout 300, one per row.

| ID | Command |
|:--|:--|
| `fetch` | `uvx mcp-server-fetch==2026.12.5` |
| `browsermcp` | `npx -y @browsermcp/mcp@2.5.0` |
| `office-files` | `uv run --script <ai-skills>/plugins/office/mcp/office_files.py office-mcp-server` |
| `outlook` | `npx -y @softeria/ms-365-mcp-server@0.202.0 --preset outlook --read-only` |

Write a short description for each one: the Extension Manager chooses by it.
Then switch the new extensions off.

### 3. Extra steps

* **Browser:** install the Browser MCP extension in Chrome and press **Connect**.
* **Outlook:** the first use asks you to sign in; a university or company tenant may need an administrator's consent.

## Safety

* These are third-party programs: read each approval block (Manual approval mode).
* `office-files` has no folder limit: it can open any file you can. Work on copies.
* `office-files` runs through the wrapper `office_files.py`: without it Qwen and GLM models call some tools with no arguments. It also hides the unrelated Azure tools.
