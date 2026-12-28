# Dev process redesign: overall plan

Tim wants a streamlined way of working on the ESO addons that:

- produces good code and never breaks ESOUI's rules;
- keeps quick fixes quick, and lets big features be built carefully, a playable piece at a time, so he can play as it's developed;
- gives a decent overview of the ideas, with a new idea added at any moment;
- doesn't cost many tokens.

The session "DevProcessRedesign ticket system design" holds this plan and designs stage 1. Building and release each get a fresh session when their turn comes.

## Stages

1. **Issues** (done on 28/12/26): the list is in GitHub instead of `Tasks/TODO.md`. See "Stage 1" below.
2. **Building:** plan, build and review steps at two speeds, with a script that checks ESOUI's rules. Brief not written yet.
3. **Release:** a slimmer release process that starts from the finished issues. Brief not written yet.

Each stage is usable before the next one starts. Nothing is built until Tim says go to that stage's detailed plan.

## What Tim has agreed

- **Statuses:** idea, planning, ready, in progress, testing, done. Quick fixes skip planning.
- **Planning** covers what a feature should do, what it shouldn't, how Tim will know it works, and how it will be built. A big feature gets one review of all that by a fresh session before any code. Plan reviews stay because they often find things.
- **Testing is light.** As many in-game autotests as possible and as few manual steps as possible. A manual check is optional unless the change touched the code it covers.
- **Release checks fit the change.** A release with the same code Tim has already checked needs no new check in the game.
- **Specs, plans and wash-ups stay** as readable files in git, linked from the issue, because they help anyone picking up an addon to contribute. The templates keep their structure but get lighter and less rigid.

## Proposed, and not yet confirmed by Tim

- One short process file per stage in this repo (Planning, Building, Testing, Release) and one ESOUI rules file. Claude's skills are a few lines that point to them.
- Reviews report findings and Tim decides. The exceptions would be anything that could damage players' saved settings or break an ESOUI rule.
- Dropped is not a status. In GitHub it would be an item closed as "not planned".
- Any change to a saved data format counts as big.

## Stage 1: issues

**Agreed on 28/12/26**

- They are called issues, GitHub's own word, not tickets or work items.
- GitHub holds the list, in the private repo `timparr/Issues`, with a project board called "Issues". One list covers the addons and the tooling, including the workspace app.
- Board columns: Idea, Planning, Ready, In progress, Testing, Done. Fields: Area (Addons or Tooling), Project, Size, Fix version. Project can be empty.
- New items take GitHub's own number. Existing IDs such as IC039 stay at the start of the title.
- **Fix version** is set when the work joins the addon's `dev` branch. It is the version that code already carries. If the version changes at release, change it on all of that addon's open items.
- **Done** means Tim has said it works, or it needs no manual check. **Closed** means it's live. Items that never go to ESOUI close when they're Done and get no fix version.
- The Board tab shows open items only. A "Next release" tab shows open items with a fix version.
- Each item has a "Documents" section at the top, linking to its spec, plan and wash-up. Those stay as files in this repo, and the links should point to `main` once the current branch is merged.
- Ideas are added with `.idea` in the workspace app's chat box, which plugs in at `idea(words)` in `C:\git\Workspace\logic\shortcuts.py`. Saying "idea: ..." to Claude is the fallback. `.issues` opens the board.
- A session can read one item without loading the whole list.

- `.idea` takes no project code. Claude fills in missing projects afterwards.
- How sessions use the list is in `C:\git\Workspace\rules\issues.md`, and the script is `C:\git\Workspace\logic\issues.py`.

**Moving the to-dos across**

- All 62 entries in `Tasks/TODO.md` are issues now, with their old IDs at the start of the title. So are TPS001, TPS002, LIB002 and Group Summaries (D11), which had no entry of their own.
- The old release process tests are dropped, because stage 3 replaces them. IC034, IC041, NOM007 and FBG004 stay open until Tim decides on TPS003.
- The workspace app's `SNAGS.md` is closed: all eight snags were fixed, and new faults go in the issues list.
- `TODO.md` is now a short page saying where the list went, because about 50 files link to it.
- When `feature/questing-tools` is merged into `main`, change the document links in the issues to `main`.

## Notes for stage 2, building

- Start from `C:\git\specs\build-and-review-ticket-skills-spec.md`, which describes two skills, build-ticket and review-ticket. They don't cover the product and testing sides, so those need adding.
- Lighten the templates and keep their structure. A review can cover scope creep instead of a template section.
- A check that every library version an addon requires is already published would be useful: QuestBlocker first required one that wasn't.

**Branches, as Tim set out on 28/12/26**

- Each addon has a `dev` branch and a `release` branch. `release` matches what players have.
- A bigger feature gets its own branch from `dev`, and is merged into `dev` once it's tested. Small changes go straight onto `dev`.
- A hotfix branches from `release` and is merged into both `release` and `dev`.
- A release merges `dev` into `release`.
- The game folder shows one branch at a time, normally `dev`. Tell Tim before switching it, and never while he's playing.

**Saved settings when the game folder switches branch**

- Back up the addon's settings before each switch, with the game closed, then let them carry over. Restore a backup only if something breaks. No new tool is needed: `PackageRelease.ps1 -Action Backup` makes the copy.
- Going back to code with an older settings format needs an older backup. When returning to the newer code, put the newer settings back.
- A feature that changes the format needs an upgrade step, tested on a real backup in the last released format. That matters most when `dev` has already changed format since the last release, because the format number goes up at most once per release.
- Keep `InventoryCompanion_DEV-20261205-001610808Z.lua` in InventoryCompanion's backups. It's the latest full copy found in format 16, which 1.10.0 uses.
- Don't build more than this until a real problem turns up.

## Notes for stage 3, release

- The issue for this stage is MAS001.
- Before a release, list the addon's open issues with a fix version. All of them go out, so anything not Done is finished first or goes out as it is, as Tim decides. Taking code out again is a last resort.
- After the upload is accepted, close them.

- Slim the process around the tools that already worked for QuestBlocker's first release: `Release Tools\PackageRelease.ps1` and `Release Tools\Publish-ESOUI.ps1`.
- ESOUI's update API can change the title, version, description and changelog, but not the category.

## Keep in mind

- This repo is public on GitHub. The issues are private, so don't copy private details from them into files here.
- Commits here must use Tim's GitHub no-reply address. This repo is already set up for it, and a new addon repo needs it set before its first commit.
- The test and debug window (TPS003) is being designed in the session "ESO addons workspace files". Read its specification only.
- Leave `PA-diagnostic-backup-20261223` and `Tasks/PA-PhantomInventory/PA-2026.12.16-full.patch` out of git. They contain another author's code.
