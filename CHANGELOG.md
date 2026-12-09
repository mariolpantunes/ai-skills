# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versioning: [SemVer](https://semver.org/).

## [Unreleased]

### Fixed
- `office-files` runs through `plugins/office/mcp/office_files.py`: a top-level `oneOf` in four tool schemas made Qwen and GLM call them with no arguments.

### Added
- `install/MANUAL.md` and `MANUAL.pt.md`: setup for goose by hand, without scripts or administrator rights.
- `install.ps1 -Agent goose` installs the course MCP servers (pinned; one `office-files` server for Word, Excel and PowerPoint) and registers them switched off; `-SkipMcp`; manual steps in `install/README.md`.

### Fixed
- `skills.py check` and `edit` refuse an unquoted description holding `: ` (invalid YAML: goose skipped such skills); found on winpc-6 with a real model.

### Fixed
- `powerbi-starter`: the description is quoted; the unquoted `: ` made the header invalid YAML and goose skipped the skill.
- Skill wording is agent-neutral (`office-checklist`, `write-a-skill`); goose install steps added.

### Added
- `write-a-skill` manages skills with `scripts/skills.py` (add, update, merge, remove with archive, restore, check, package, install; standard library only, tested on Windows and Linux). Default folder `~/.agents/skills` (goose), else `~/.claude/skills`; `--root` or `AI_SKILLS` overrides. Tests: `tests/test_skills_manager.py`.
- Automatic detection of names, organisations, labelled ids (NISS, SNS, ID documents) and birth dates (`pii_auto.py`: context rules + local spaCy Portuguese NER, aliases, review file `terms.auto.txt`); PDF normalisation (`normalize.py`, PyMuPDF layout analysis); `restore --docx` writes the real-value summary as a Word file. Tests: `tests/test_auto.py`.
- `install.ps1 -Agent goose|both`: installs goose Desktop (winget `AgenticAIFoundation.gooseDesktop`), links the skills into `~\.agents\skills`, copies the global instructions to goose's `.goosehints` (a different existing file is kept as `.bak`), and with `-RegisterMcp` adds the masked-reader extension to goose's `config.yaml` (backup first; needs goose started once). Run on Windows 11 over SSH; the live model call was not tested.
- `masked_reader.py`: MCP server that returns only masked text (5 tools, no restore); `install.ps1 -RegisterMcp`; tests; verified in Claude Code, goose and on Windows 11.
- `powerbi-starter` skill and `make_pbip.py`: Power BI project (TMDL + PBIR) from a clean CSV; files checked against Microsoft's JSON schemas; opened in Power BI Desktop 2.160 on Windows 11 (needs Refresh for data).
- Marketplace with plugins `core`, `office`, `data`, `privacy` (11 skills moved from `iap-office-skills`, 5 new: `prompt-brief`, `step-check`, `markdown-first`, `mask-sensitive`, `scan-before-sharing`).
- `sensitive.py` (mask, restore, scan) with tests; `mask.cmd`, `restore.cmd`, `scan.cmd`.
- `hints/` and `install/install.ps1` (tested on Windows 11 over SSH, run twice).
