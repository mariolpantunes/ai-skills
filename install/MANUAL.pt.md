# Instalação manual do goose (sem scripts, sem administrador)

Para PCs onde não é permitido executar scripts.
Tudo é instalado para o seu utilizador; nada aqui pede direitos de administrador.
Se um passo for bloqueado, anote qual e diga aos serviços informáticos: a lista no fim indica o que pedir.
English: [MANUAL.md](MANUAL.md).

## 1. Programas

Abra a **Linha de comandos** ou o **Terminal do Windows**. Só escreve comandos simples; nenhum ficheiro de script é executado.

| Programa | Como |
|:--|:--|
| goose Desktop | `winget install -e --id AgenticAIFoundation.gooseDesktop --scope user`; se o winget disser que não há instalador por utilizador, peça aos serviços informáticos que o instalem |
| uv | `winget install -e --id astral-sh.uv --scope user`; ou descompacte o zip de Windows de <https://github.com/astral-sh/uv/releases/latest> em `%LOCALAPPDATA%\Programs\uv` |
| Node.js LTS | descarregue o **zip** de Windows (não o instalador) de <https://nodejs.org/en/download> e descompacte-o em `%LOCALAPPDATA%\Programs\nodejs`, de modo que o `npx.cmd` fique nessa pasta |

O Git não é necessário: as skills descarregam-se em zip (passo 3).

Junte as pastas ao PATH sem administrador:
menu Iniciar, escreva **variáveis de ambiente**, abra **Editar as variáveis de ambiente da sua conta**, selecione **Path**, **Editar**, **Novo**, e adicione:

* `%LOCALAPPDATA%\Programs\nodejs`
* `%LOCALAPPDATA%\Programs\uv` (só se descompactou o uv; o winget trata do seu)
* `%USERPROFILE%\.local\bin` (onde o uv põe as ferramentas)

Feche e volte a abrir o terminal e verifique: `uv --version` e `node --version`.

## 2. Arrancar o goose uma vez

Arranque o goose, escolha o fornecedor do modelo e cole a chave que lhe foi dada.
Settings, Chat, Default mode: **Manual approval**.
Feche o goose.

## 3. Skills e instruções

1. Descarregue <https://github.com/mariolpantunes/ai-skills/archive/refs/heads/main.zip> e descompacte-o em `%USERPROFILE%\ai-skills` (a pasta `plugins` tem de ficar diretamente lá dentro).
2. Crie a pasta `%USERPROFILE%\.agents\skills`.
3. Copie **cada pasta de skill** (as que contêm `SKILL.md`) de `ai-skills\plugins\core\skills`, `...\data\skills`, `...\office\skills` e `...\privacy\skills` para `.agents\skills`. As skills ficam lado a lado, uma pasta cada, sem o nível `core`, `data`, `office` ou `privacy` pelo meio.
4. Copie `ai-skills\hints\global-instructions.md` para `%APPDATA%\Block\goose\config\` e mude-lhe o nome para `.goosehints` (se já existir um, guarde uma cópia).
5. Crie as pastas de trabalho: `%USERPROFILE%\ai\private\in`, `ai\private\restored`, `ai\work\masked`, `ai\tools`, `ai\hints`.
6. Copie para `%USERPROFILE%\ai\tools`: `plugins\privacy\skills\mask-sensitive\scripts\*.py`, `plugins\privacy\mcp\masked_reader.py`, `plugins\office\mcp\office_files.py` e `install\tools\*.cmd`.

Abra uma conversa nova no goose e pergunte: "que skills tens?".

## 4. Extensões

Primeiro instale o servidor Office (um comando, no terminal):

```
uv tool install git+https://github.com/rcarmo/python-office-mcp-server.git@429592566d604d223e0f9eb6b08047b76fe5500c
uv tool update-shell
```

Depois, no goose: **Extensions**, **Add custom extension**, tipo **Standard IO**, timeout 300, uma por linha.
Escreva a descrição: o Extension Manager escolhe por ela.
**Desligue** cada extensão depois de a adicionar.

| ID | Comando | Descrição |
|:--|:--|:--|
| `fetch` | `uvx mcp-server-fetch==2026.12.5` | Read a public web page as text |
| `browsermcp` | `npx -y @browsermcp/mcp@2.5.0` | Drive your own Chrome tab: read pages, click, fill forms |
| `office-files` | `uv run --script %USERPROFILE%\ai\tools\office_files.py %USERPROFILE%\.local\bin\office-mcp-server.exe` | Create, read and edit Word, Excel and PowerPoint files, no Office needed |
| `outlook` | `npx -y @softeria/ms-365-mcp-server@0.202.0 --preset outlook --read-only` | Read Outlook mail and calendar (read-only, sign-in needed) |

As descrições ficam em inglês de propósito: o modelo escolhe a extensão por elas.
Se o goose não expandir `%USERPROFILE%`, escreva o caminho completo (por exemplo `C:\Users\<utilizador>\ai\tools\office_files.py`).

Passos extra: no **browsermcp** instale a extensão Browser MCP no Chrome e carregue em **Connect**; o **outlook** pede início de sessão na primeira utilização (um tenant pode exigir o consentimento de um administrador).

## 5. Trabalhar

Ponha os documentos em `ai\private\in`, mascare-os (`tools\mask.cmd`, duplo clique) e abra `ai\work\masked` como pasta de trabalho no goose.
Nunca trabalhe na pasta `private`: o goose não tem barreira de pastas.
Se os ficheiros `.cmd` também estiverem bloqueados, peça ajuda aos serviços informáticos ou ao formador.

## O que pedir aos serviços informáticos se um passo for bloqueado

* Executar o `winget` (ou instalar o goose Desktop para o seu utilizador).
* Executar programas a partir de `%LOCALAPPDATA%` e `%USERPROFILE%`: `node.exe`, `npx.cmd`, `uv.exe`, `uvx.exe`.
* Permitir que o `uv` e o `npx` descarreguem pacotes de `pypi.org`, `files.pythonhosted.org`, `github.com` e `registry.npmjs.org`.
* Permitir ficheiros `.cmd` em `%USERPROFILE%\ai\tools`.
