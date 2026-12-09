# install.ps1 - workstation setup for AI courses (generic, safe to re-run)
# Installs the agent app (Claude Desktop or goose Desktop), uv and Git with winget, fetches the skills repo,
# links the skills for the agent, and creates the work layout:
#   ai\private\in         originals (never connect this folder to Claude)
#   ai\private\restored   restored results
#   ai\work\masked        masked copies: the folder you give to Claude
#   ai\tools, hints       masking tools and the hint files to paste
# For goose it also installs the course MCP servers and registers them switched off (see README.md; -SkipMcp to skip).
# Run:  powershell -ExecutionPolicy Bypass -File install.ps1 [-Agent goose|claude|both] [-Source <git url or folder>] [-WithCli] [-SkipMcp]
# Windows PowerShell 5.1 compatible; plain ASCII on purpose.
param(
    [string]$Source  = 'https://github.com/mariolpantunes/ai-skills',
    [string]$RepoDir = (Join-Path $env:USERPROFILE 'ai-skills'),
    [string]$AiHome  = (Join-Path $env:USERPROFILE 'ai'),  # not Documents: OneDrive may sync it
    [ValidateSet('claude','goose','both')][string]$Agent = 'goose',   # which agent app to set up
    [switch]$WithCli,
    [switch]$RegisterMcp,   # add the masked-reader MCP server to the agent config (backs it up first)
    [switch]$SkipApps,
    [switch]$SkipMcp        # goose: do not install or register the course MCP servers
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ok = 0; $todo = @()
$useClaude = $Agent -in 'claude','both'
$useGoose  = $Agent -in 'goose','both'

function Step($m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Done($m) { Write-Host "  [ok]   $m" -ForegroundColor Green; $script:ok++ }
function Todo($m) { Write-Host "  [todo] $m" -ForegroundColor Yellow; $script:todo += $m }
function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}
# Managed PCs: nothing may ask for administrator rights, so every install is per user (--scope user).
# Returns $false when the package has no per-user installer or winget fails; the caller falls back or lists a todo.
function Winget-Install($id, $label) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw 'winget not found: install App Installer from the Microsoft Store.' }
    winget install -e --id $id --scope user --accept-source-agreements --accept-package-agreements --silent
    # 0 = installed, -1978335189 = already installed / no update
    if ($LASTEXITCODE -notin 0, -1978335189) { Write-Host "  winget could not install $id per user ($LASTEXITCODE)" -ForegroundColor Yellow; return $false }
    Refresh-Path
    return $true
}
function Add-UserPath($dir) {
    $p = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (($p -split ';') -notcontains $dir) { [Environment]::SetEnvironmentVariable('Path', ($p.TrimEnd(';') + ';' + $dir), 'User') }
    Refresh-Path
}
function Get-Zip($url, $destDir) {   # download a zip and unpack it so that $destDir holds the content
    $tmp = Join-Path $env:TEMP ('ai-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    Invoke-WebRequest -Uri $url -OutFile "$tmp\a.zip" -UseBasicParsing -Headers @{ 'User-Agent' = 'ai-skills-install' }
    Expand-Archive -Path "$tmp\a.zip" -DestinationPath "$tmp\x"
    $inner = @(Get-ChildItem "$tmp\x")
    if (Test-Path $destDir) { Remove-Item $destDir -Recurse -Force }
    New-Item -ItemType Directory -Path (Split-Path $destDir) -Force | Out-Null
    if ($inner.Count -eq 1 -and $inner[0].PSIsContainer) { Move-Item $inner[0].FullName $destDir } else { Move-Item "$tmp\x" $destDir }
    Remove-Item $tmp -Recurse -Force
}
function Install-NodeUser {   # Node.js LTS zip into %LOCALAPPDATA%\Programs\nodejs (the winget package is a machine-wide MSI)
    $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
    $v = (Invoke-RestMethod 'https://nodejs.org/dist/index.json' -UseBasicParsing | Where-Object { $_.lts } | Select-Object -First 1).version
    $dest = Join-Path $env:LOCALAPPDATA 'Programs\nodejs'
    Get-Zip "https://nodejs.org/dist/$v/node-$v-win-$arch.zip" $dest
    Add-UserPath $dest
    return (Test-Path (Join-Path $dest 'npx.cmd'))
}
function Install-GitUser {    # MinGit zip into %LOCALAPPDATA%\Programs\MinGit (the Git.Git package is machine-wide)
    $rel = Invoke-RestMethod 'https://api.github.com/repos/git-for-windows/git/releases/latest' -UseBasicParsing -Headers @{ 'User-Agent' = 'ai-skills-install' }
    $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { '64-bit' }
    $asset = $rel.assets | Where-Object { $_.name -like "MinGit-*-$arch.zip" -and $_.name -notlike '*busybox*' } | Select-Object -First 1
    if (-not $asset) { return $false }
    $dest = Join-Path $env:LOCALAPPDATA 'Programs\MinGit'
    Get-Zip $asset.browser_download_url $dest
    Add-UserPath (Join-Path $dest 'cmd')
    return (Test-Path (Join-Path $dest 'cmd\git.exe'))
}

# 1. Applications
Step 'Applications'
if (-not $SkipApps) {
    if ($useClaude) {
        $claudeExe = Join-Path $env:LOCALAPPDATA 'AnthropicClaude\claude.exe'
        if (Test-Path $claudeExe) { Done 'Claude Desktop already installed (version left alone: it updates itself)' }
        elseif (Winget-Install 'Anthropic.Claude' 'Claude Desktop') { Done 'Claude Desktop installed' } else { Todo 'Claude Desktop: no per-user install; ask IT' }
    }
    if ($useGoose) {
        if (Winget-Install 'AgenticAIFoundation.gooseDesktop' 'goose Desktop') { Done 'goose Desktop installed (or already there)' } else { Todo 'goose Desktop: no per-user install; ask IT to deploy it' }
    }
    if (Get-Command uv -ErrorAction SilentlyContinue) { Done 'uv already installed' }
    elseif (Winget-Install 'astral-sh.uv' 'uv') { Done 'uv installed' } else { Todo 'uv not installed' }
    if (Get-Command git -ErrorAction SilentlyContinue) { Done 'Git already installed' }
    elseif ((Winget-Install 'Git.Git' 'Git') -or (Install-GitUser)) { Done 'Git installed (per user)' } else { Todo 'Git not installed' }
    if ($WithCli) {
        if (Get-Command claude -ErrorAction SilentlyContinue) { Done 'Claude Code already installed' }
        elseif (Winget-Install 'Anthropic.ClaudeCode' 'Claude Code') { Done 'Claude Code installed' } else { Todo 'Claude Code not installed' }
    }
} else { Done 'Applications skipped (-SkipApps)' }

# 2. Skills repo (git clone or pull; a folder as -Source is copied)
Step "Skills repo ($Source)"
$git = Get-Command git -ErrorAction SilentlyContinue
if (Test-Path -LiteralPath $Source -PathType Container) {
    if (Test-Path $RepoDir) { Move-Item $RepoDir ("$RepoDir.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss')) }
    Copy-Item -LiteralPath $Source -Destination $RepoDir -Recurse
    Done "Copied from folder to $RepoDir"
} elseif ($git -and (Test-Path (Join-Path $RepoDir '.git'))) {
    git -C $RepoDir pull --ff-only
    if ($LASTEXITCODE -ne 0) { Todo 'git pull failed; the copy that is there is kept' } else { Done "Updated $RepoDir" }
} elseif ($git) {
    if (Test-Path $RepoDir) { Move-Item $RepoDir ("$RepoDir.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss')) }  # a copy that is not a git clone
    git clone $Source $RepoDir
    if ($LASTEXITCODE -ne 0) { throw 'git clone failed' }
    Done "Cloned to $RepoDir"
} else { throw 'Git is not available; re-run after installing it.' }
$skills = @(Get-ChildItem -Path (Join-Path $RepoDir 'plugins') -Recurse -Filter SKILL.md | ForEach-Object { $_.Directory })
if ($skills.Count -lt 1) { throw "no skills found in $RepoDir" }
Done "$($skills.Count) skills on disk"

# 3. Link the skills (directory junctions, no admin needed): Claude Code reads ~\.claude\skills, goose reads ~\.agents\skills (flat)
function Link-Skills($dst) {
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    $linked = 0
    foreach ($s in $skills) {
        $link = Join-Path $dst $s.Name
        if (Test-Path $link) {
            $item = Get-Item $link -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { [IO.Directory]::Delete($link) } else { Todo "$($s.Name): a real folder is in the way, left alone"; continue }
        }
        New-Item -ItemType Junction -Path $link -Target $s.FullName | Out-Null
        $linked++
    }
    Done "$linked skill links in $dst (they follow git pull)"
}
if ($useClaude) { Step 'Link skills into ~\.claude\skills (Claude Code)'; Link-Skills (Join-Path $env:USERPROFILE '.claude\skills') }
if ($useGoose)  { Step 'Link skills into ~\.agents\skills (goose)';       Link-Skills (Join-Path $env:USERPROFILE '.agents\skills') }

# 4. Work layout, tools, hints
Step "Work folders under $AiHome"
foreach ($d in 'private\in', 'private\restored', 'work\masked', 'tools', 'hints') {
    New-Item -ItemType Directory -Force -Path (Join-Path $AiHome $d) | Out-Null
}
Copy-Item (Join-Path $RepoDir 'plugins\privacy\skills\mask-sensitive\scripts\*.py') (Join-Path $AiHome 'tools') -Force
Copy-Item (Join-Path $RepoDir 'plugins\privacy\mcp\masked_reader.py') (Join-Path $AiHome 'tools') -Force
Copy-Item (Join-Path $RepoDir 'plugins\office\mcp\office_files.py') (Join-Path $AiHome 'tools') -Force
Copy-Item (Join-Path $RepoDir 'install\tools\*.cmd') (Join-Path $AiHome 'tools') -Force
Copy-Item (Join-Path $RepoDir 'hints\*') (Join-Path $AiHome 'hints') -Force
$terms = Join-Path $AiHome 'private\terms.txt'
if (-not (Test-Path $terms)) {
    "# One name per line (people, companies, products). Optional type: ORG: Acme Lda`r`n# Lines that start with # are ignored." | Set-Content -Path $terms -Encoding Ascii
}
Done 'tools, hints and terms.txt in place'

# 4a. goose: global hints = the course instructions (an existing different file is kept as a .bak copy)
$gooseCfgDir = Join-Path $env:APPDATA 'Block\goose\config'
if ($useGoose) {
    Step 'goose: global hints'
    New-Item -ItemType Directory -Force -Path $gooseCfgDir | Out-Null
    $hintsDst = Join-Path $gooseCfgDir '.goosehints'
    $hintsSrc = Join-Path $RepoDir 'hints\global-instructions.md'
    if ((Test-Path $hintsDst) -and ((Get-FileHash $hintsDst).Hash -ne (Get-FileHash $hintsSrc).Hash)) {
        Copy-Item $hintsDst ("$hintsDst.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    }
    Copy-Item $hintsSrc $hintsDst -Force
    Done "global hints in $hintsDst (open a new chat to load them)"
}

# 4b. goose: course MCP servers (pinned versions), registered switched OFF; the Extension Manager turns them on
if ($useGoose -and -not $SkipMcp) {
    Step 'goose: course MCP servers'
    if (-not $SkipApps) {
        if (Get-Command npx -ErrorAction SilentlyContinue) { Done 'Node.js already installed' }
        elseif (Install-NodeUser) { Done 'Node.js LTS installed per user (zip, no admin)' } else { Todo 'Node.js not installed' }
    }
    if (-not (Get-Command npx -ErrorAction SilentlyContinue)) { Todo 'npx not on PATH: browser and Outlook extensions need Node.js (open a new PowerShell and run again)' }
    $uvCmd = (Get-Command uv -ErrorAction SilentlyContinue).Source
    if (-not $uvCmd) { Todo 'uv not found: MCP servers not installed' }
    else {
        $office = 'git+https://github.com/rcarmo/python-office-mcp-server.git@429592566d604d223e0f9eb6b08047b76fe5500c'
        & $uvCmd tool install $office
        if ($LASTEXITCODE -ne 0) { Todo 'uv tool install office-mcp-server failed' } else { Done 'installed office-mcp-server' }
        & $uvCmd tool update-shell
        $bin = (& $uvCmd tool dir --bin | Out-String).Trim()
        $q = { param($v) "'" + $v.Replace("'", "''") + "'" }   # YAML single-quoted scalar
        # id, description (the Extension Manager picks by it), command, arguments
        $mcp = @(
            @('fetch', 'Read a public web page as text', 'uvx', @('mcp-server-fetch==2026.12.5')),
            @('browsermcp', 'Drive your own Chrome tab: read pages, click, fill forms', 'npx', @('-y', '@browsermcp/mcp@2.5.0')),
            @('office-files', 'Create, read and edit Word .docx, Excel .xlsx and PowerPoint .pptx files, no Office needed', $uvCmd, @('run', '--script', (Join-Path $AiHome 'tools\office_files.py'), (Join-Path $bin 'office-mcp-server.exe'))),
            @('outlook', 'Read Outlook mail and calendar through Microsoft 365 (read-only, sign-in needed)', 'npx', @('-y', '@softeria/ms-365-mcp-server@0.202.0', '--preset', 'outlook', '--read-only'))
        )
        $cfg = Join-Path $gooseCfgDir 'config.yaml'
        if (-not (Test-Path $cfg)) { Write-Host '  goose has no config yet: start goose once, pick the provider, then run this script again to register the extensions' -ForegroundColor Yellow }
        else {
            $lines = [IO.File]::ReadAllLines($cfg)
            $block = New-Object System.Collections.Generic.List[string]
            foreach ($m in $mcp) {
                if ($lines -match ('^  ' + [regex]::Escape($m[0]) + ':\s*$')) { Done "$($m[0]) already in the goose config (left as it is)"; continue }
                $argList = (@($m[3]) | ForEach-Object { & $q $_ }) -join ', '
                foreach ($l in @("  $($m[0]):", '    enabled: false', '    type: stdio', "    name: $($m[0])", "    description: $(& $q $m[1])",
                                 "    cmd: $(& $q $m[2])", "    args: [$argList]", '    timeout: 300')) { $block.Add($l) }
            }
            if ($block.Count) {
                Copy-Item $cfg ("$cfg.bak-mcp-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
                $out = New-Object System.Collections.Generic.List[string]
                $placed = $false
                foreach ($l in $lines) {
                    $out.Add($l)
                    if (-not $placed -and $l -match '^extensions:\s*$') { $out.AddRange($block); $placed = $true }
                }
                if (-not $placed) { $out.Add('extensions:'); $out.AddRange($block) }
                [IO.File]::WriteAllLines($cfg, $out, (New-Object Text.UTF8Encoding($false)))
                Done "extensions registered, switched off, in $cfg (open a new chat)"
            }
        }
    }
}

# 4c. masked-reader MCP server (opt-in): the agent reads documents only through masked text
if ($RegisterMcp -and $useGoose) {
    Step 'Registering the masked-reader extension in goose'
    $uv = (Get-Command uv -ErrorAction SilentlyContinue).Source
    $cfg = Join-Path $gooseCfgDir 'config.yaml'
    if (-not $uv) { Todo 'uv not found: cannot register the extension' }
    elseif (-not (Test-Path $cfg)) { Todo 'goose has no config yet: start goose once, pick the provider, then run this again with -RegisterMcp' }
    else {
        $lines = [IO.File]::ReadAllLines($cfg)
        if ($lines -match '^\s{2}masked-reader:') { Done 'masked-reader already in the goose config' }
        else {
            Copy-Item $cfg ("$cfg.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
            $reader = Join-Path $AiHome 'tools\masked_reader.py'
            $block = @('  masked-reader:', '    name: Masked reader', "    cmd: '$uv'", "    args: [run, --script, '$reader']",
                       '    enabled: true', '    type: stdio', '    timeout: 300', "    envs: {AI_HOME: '$AiHome'}")
            $out = New-Object System.Collections.Generic.List[string]
            $placed = $false
            foreach ($l in $lines) {
                $out.Add($l)
                if (-not $placed -and $l -match '^extensions:\s*$') { foreach ($b in $block) { $out.Add($b) }; $placed = $true }
            }
            if (-not $placed) { $out.Add('extensions:'); foreach ($b in $block) { $out.Add($b) } }
            [IO.File]::WriteAllLines($cfg, $out, (New-Object Text.UTF8Encoding($false)))
            Done "masked-reader registered in $cfg (open a new chat)"
        }
    }
}
if ($RegisterMcp -and $useClaude) {
    Step 'Registering the masked-reader MCP server in Claude Desktop'
    $uv = (Get-Command uv -ErrorAction SilentlyContinue).Source
    if (-not $uv) { Todo 'uv not found: cannot register the MCP server' } else {
        $cfgDir = Join-Path $env:APPDATA 'Claude'
        New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
        $cfg = Join-Path $cfgDir 'claude_desktop_config.json'
        $obj = [ordered]@{}
        if (Test-Path $cfg) {
            Copy-Item $cfg ("$cfg.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
            $raw = [IO.File]::ReadAllText($cfg).TrimStart([char]0xFEFF)
            if ($raw.Trim()) { $parsed = $raw | ConvertFrom-Json; foreach ($p in $parsed.PSObject.Properties) { $obj[$p.Name] = $p.Value } }
        }
        $servers = [ordered]@{}
        if ($obj.Contains('mcpServers') -and $obj['mcpServers']) { foreach ($p in $obj['mcpServers'].PSObject.Properties) { $servers[$p.Name] = $p.Value } }
        $servers['masked-reader'] = [ordered]@{
            command = $uv
            args    = @('run', '--script', (Join-Path $AiHome 'tools\masked_reader.py'))
            env     = [ordered]@{ AI_HOME = $AiHome }
        }
        $obj['mcpServers'] = $servers
        [IO.File]::WriteAllText($cfg, ($obj | ConvertTo-Json -Depth 10), (New-Object Text.UTF8Encoding($false)))
        Done "masked-reader registered in $cfg (restart Claude Desktop)"
    }
}

# 5. Check
Step 'Check'
Refresh-Path
foreach ($c in 'uv', 'git') { if (Get-Command $c -ErrorAction SilentlyContinue) { Done "$c on PATH" } else { Todo "$c not on PATH yet: open a new PowerShell" } }
if (Get-Command uv -ErrorAction SilentlyContinue) {
    $env:AI_HOME = $AiHome
    uv run (Join-Path $AiHome 'tools\sensitive.py') scan (Join-Path $AiHome 'work') | Out-Host
    if ($LASTEXITCODE -eq 0) { Done 'masking tool runs (scan: CLEAN)' } else { Todo 'masking tool did not run clean' }
}

Write-Host "`n$ok ok, $($todo.Count) todo" -ForegroundColor Cyan
if ($useClaude) { Write-Host @"

Next, by hand in Claude Desktop:
  1. Sign in with your Claude account.
  2. Customize > Plugins > Add marketplace: mariolpantunes/ai-skills  (then add core, office, data, privacy)
  3. Settings > Instructions: paste $AiHome\hints\global-instructions.md
  4. Connect only the folder $AiHome\work (never the folder private).
  5. Connectors > Microsoft 365 > Connect.
  6. Optional: run install.ps1 -RegisterMcp, restart Claude Desktop: Claude then reads your documents only through the masked-reader tools.
Put documents in $AiHome\private\in, double-click tools\mask.cmd, then work on work\masked.
"@ }
if ($useGoose) { Write-Host @"

Next, by hand in goose:
  1. Start goose, choose the model provider, paste the key you were given.
  2. Settings > Chat > Default mode: Manual approval (the default is Autonomous).
  3. Open the folder $AiHome\work\masked as the working folder; start a new chat.
  4. Ask: "which skills do you have?" and "what rules do you follow?"
  5. Optional: run install.ps1 -Agent goose -RegisterMcp once goose has been started: goose then reads your documents only through the masked-reader extension.
goose has no folder fence: never work in the folder private.
Put documents in $AiHome\private\in, double-click tools\mask.cmd, then work on work\masked.
"@ }
if ($todo.Count) { exit 1 }
