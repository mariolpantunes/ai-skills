---
name: write-a-skill
description: "Adds, updates, merges, removes and checks the user's own skills (SKILL.md folders) with a script, and packages or installs them. Use when the user wants to turn a repeated task into a skill or manage the skills they have."
---

# Write and manage skills

Script: `uv run <folder of this skill>/scripts/skills.py <command>`. It works the same on Windows, Linux and macOS. The skills folder is `~/.agents/skills` (goose; Windows `%USERPROFILE%\.agents\skills`) or `~/.claude/skills` (Claude); `--root DIR` or env `AI_SKILLS` overrides. Run `skills.py list` first and say which folder it uses.

1. Start from the user's best result: ask for the task, an input and the output that was good. Write down the steps that made it good.
2. If a listed skill already covers it, update that one (`edit`); do not make a parallel skill.
3. Add: `skills.py new <name> "<what it does. Use when ...>"`. The name is lowercase words joined by hyphens, for example `reply-to-client`.
4. Write the whole `SKILL.md` (header and body) to a draft file, then `skills.py edit <name> --from draft.md`; a file that breaks the format is refused and the old one is kept. The header holds `name` (same as the folder) and `description` (what it does and when, third person, under 300 characters, **always in double quotes**: an unquoted ": " is invalid YAML and goose skips the skill). Body: numbered steps, one action per step, under 60 lines, `MISSING` for absent data, a final check.
5. `skills.py check <name>` must print `ok`. It refuses names, e-mails, personal paths, IPs and secrets: move such facts to the task, not the skill.
6. Test in a **new chat** with a realistic request and with one that must NOT trigger the skill; fix the description if it triggers wrongly.
7. Merge two skills that overlap: `skills.py merge <keep> <drop>` is a dry run; add `--apply` to archive `<drop>`, then fold its steps into `<keep>` and widen its description.
8. Remove: `skills.py remove <name>` moves it to the archive; `skills.py restore <name>` brings it back. Ask the user before removing.
9. Share: `skills.py package <name>` makes `<name>.zip` with the folder as root. Install one from a colleague: `skills.py install <file.zip>`, then read its `SKILL.md` before use: the agent will follow it.
10. Claude Desktop upload: Customize, Skills, Create skill, Upload a skill. goose and Claude Code read the folder directly; open a new chat after any change.
