# QuestingToolsCore: post-implementation wash-up

Status: IN PROGRESS - acceptance and closeout pending
Spec: [QuestingToolsCore specification](<001 QuestingToolsCore - Specification.md>)
Plan: [QuestingToolsCore implementation plan](<002 QuestingToolsCore - Implementation Plan.md>)

## Remaining Work

None.

## Open questions

None recorded.

## Process and acceptance

| ID | Pending step |
|---|---|
| P1 | Prepare the acceptance handoff, including verified runtime identity and appropriate SavedVariables backups. |
| P2 | Complete and record the outstanding in-game checks against the specification. |
| P3 | Obtain explicit feature acceptance and complete closeout and archival. |
| P4 | Record the reviewed implementation commit outcome, including the installed checkout. |

### In-game checks

The installed manifest identifies QuestBlocker as version `0.1.0`,
`AddOnVersion 100`. The reviewed source hashes and offline evidence are in the
plan; runtime identity must be verified again before the acceptance handoff.
Do not treat informal observations as complete acceptance criteria.

#### Outstanding checks

| # | Check | Next action or expected result |
|---|---|---|
| 1 | UI and list management (AC3, AC4, AC12-AC16, AC19) | Continue verifying rendering, ordering, scrolling, list changes, persistence and profile copying in game. |
| 2 | Quest behavior (AC1, AC2, AC10, AC15, AC20) | Verify pickup refusal, enablement and manual drop behavior using suitable quests; avoid irreversible actions without the agreed safeguards. |
| 3 | Hotkeys and coexistence (AC2, AC5, AC17, AC18) | Verify previous/next, enable-toggle and settings actions, including coexistence and the remaining AC18 behavior. |
| 4 | Messaging and dependencies (AC9, AC11, AC21) | Verify dependency loading and configured HUD/chat behavior in game. |
| 5 | Release Test Suite (AC7) | Run the in-game suite and record the actual result. |
| 6 | Remaining acceptance evidence (AC6, AC8) | Review recorded offline and source evidence for saved-data rejection and AutoAbandonContracts preservation; record any limitations. |

#### Completed checks

On 27 December 2026, Tim reported that the W1 UI looks and works well and
that the W2 conversation fix "works perfectyl".
Partial observations on 22 December 2026: Tim reported that Alt+T opens
the QuestingTools settings panel and, after ReloadUI with the W1 changes,
that the quests are visible. After a further reload, Tim reported that the
list overlap was resolved and automatic quest dropping worked during normal
New Life use at Breda. These observations do not establish the remaining
parts of AC18 or the full list and quest-behavior acceptance criteria.

## Issue List

### W4 - First release review corrections

The independent first-release review identified three confirmed issues:
immediate automatic drops did not check whether the quest could be abandoned;
a malformed saved suite result prevented later runs; and the in-game suite
did not exercise profile selection or saved-list validation.

The immediate path now reports a non-abandonable quest instead of claiming a
drop. A malformed result field is reported and removed without changing other
diagnostics; malformed containing tables remain preserved and block the suite.
The Release Test Suite now exercises Auto-Refuse profile selection and
saved-list validation using synthetic data, and reports its measured lookup
time. The Lua 5.1 offline suite passed 28/28 after these changes. Independent
reviewer `questblocker-release-review` found no material issue in the
corrections or timing report. In-game checks are pending; the release review
also records an unresolved question about the live `AbandonQuest` API status.

### W3 - Rename QuestingTools to QuestBlocker

**Decision:** On 27 December 2026 Tim chose QuestBlocker as the complete
addon identity and accepted that its settings can start afresh. Previous
QuestingTools settings remain untouched; there is no automatic migration.

**Changes and evidence:** The installed checkout, manifest, runtime identifiers,
binding actions, saved-variable names, MAS profile, tests and direct private
test-harness integration use QuestBlocker. The old installed directory has no
files and is not an addon. Votan's three existing quest-action entries and ten
ESO addon-enabled entries were renamed with verified backups; all other bytes
were preserved. Offline tests passed 26/26 for QuestBlocker and 27/27 for the
private test harness. The renamed runtime has not been tested in game.

The backups are `VotansKeybinder.lua.before-QuestBlocker-rename-20261227-160259.bak`
and `AddOnSettings.txt.before-QuestBlocker-rename-20261227-160259.bak`, beside
their respective source files. ESO was stopped before the backups were taken.

The renamed `main.lua` SHA-256 is
`ECBC56390E364C9F157C27EC36E4017338EB4D69789F775584303C8FFDAE6945`.
Independent reviewer `questblocker-rename-review` found no significant
issues. The verified release runtime identity remains pending.

### W1 - Settings UI appearance

**Report - what it is:** On 22 December 2026 Tim reported that the UI looks
wonky. The observed settings panel has some very dark labels, an unevenly
aligned Copy from control, and a Current Quests section extending toward the
bottom of the visible panel with no quest rows visible in the captured view.
Tim then showed the quest journal with eight active quests. The cause and full
extent of the missing visible rows remain to be established. Tim subsequently
reported that the quests are visible after reloading the changed runtime.
A subsequent settings-panel view showed clipped **Drop Always** captions and
misaligned profile-copy controls. Tim then added a quest to Auto-Refuse and
reported that its row overlapped the first active-quest row while the
Auto-Refuse pane appeared empty. After a further reload, Tim reported that
the list worked correctly.

**Solution (plan):** Correct the observed scroll-control collision, enumerate
all valid journal slots, and refresh the current quests when the settings panel
opens. Verify the affected controls and remaining layout concerns in game;
discuss any necessary design change before implementation.

**Brief record of the fix:** The saved game log reported duplicate `Scroll`,
`ScrollBar` and `ScrollChild` controls while creating the Auto-Refuse list.
The installed Votan's Improved Quests scans all `MAX_JOURNAL_QUESTS` slots;
QuestingTools previously stopped at the quest count. The correction gives the
two scroll containers distinct names, scans valid journal slots, refreshes on
panel open and clears action-button anchors before reanchoring. Focused offline
tests passed 20/20. Independent reviewer `quest-w1-review` found no significant
issues and identified scroll sizing and behavior as requiring in-game checks.
After ReloadUI, Tim reported that quests are visible. The collision and
sparse-index risks are established, but neither is confirmed as the cause of
the originally observed empty view.

The follow-up widens **Drop Always**, shows the full quest name on hover when
its label is truncated, and aligns **Go** with the copy dropdown. The offline
suite passed 20/20. Independent reviewer `quest-w1-review` found no significant
issues.
The overlapping rows are consistent with the earlier unnamed scroll-control
collision. Tim reported that it worked correctly after the latest reload;
the exact cause of the originally observed overlap is not independently
confirmed. On 27 December Tim confirmed that everything looks and works well.

### W2 - Automatic drops interrupt quest-giver conversations

**Report - what it is:** On 27 December 2026 Tim reported that a holiday
quest giver offers several quests during one conversation. Dropping unwanted
quests immediately can prevent the conversation from ending.

**Solution (plan):** Defer automatic drops acquired in a conversation until
it ends; otherwise retain immediate pickup behavior. Keep **Drop Now**
immediate. Track only matching pickups and revalidate before dropping, without
dropping unrelated existing quests. Try conversation-end alone first, without a
quiet-period timer; assess the actual holiday flow in game.

**Brief record of the fix:** Matching pickups during a conversation are queued
by journal slot and name until chatter ends. Each is revalidated and processed
from higher to lower slots; disabling the addon clears the queue. A quest
removal during the conversation cancels pending drops with an error message
rather than risking a stale slot. Manual drops remain immediate.

Independent reviewer `quest-conversation-review` found no significant issues
in runtime SHA-256
`5AD18950F8E2199402873171CCFCDA9F5B1869118978C3C7FBCD2837CC56C6BC`,
with 25/25 offline tests passing. The reviewer noted that actual interaction
state and chatter-end timing needed in-game verification. Subsequently,
an empty-queue early return avoided refreshing on unrelated conversations.
The final Lua 5.1 suite passed 26/26, including queued pickups, slot shifts,
cancellation, manual drops and the empty-queue case. Installed `main.lua`
SHA-256:
`3E256A9F530DEDE30AC443BAE6DC8EE2A1E19FB8EA54D9424E03C03FC89D2979`.
Manifest/runtime version remains `0.1.0` / `AddOnVersion 100`.

The last-saved QuestingTools SavedVariables file was backed up and verified as
`QuestingTools.lua.before-conversation-drop-test-20261227-1207.bak`. Its
source was last saved at 11:27 on 27 December; it does not establish that
subsequent in-memory changes are backed up. On 27 December, after the test
handoff, Tim reported that the fix "works perfectyl". This does not constitute
completion of the remaining feature acceptance checks.

## Process record

- Approved specification and implementation plan were committed before
  implementation as MAS commit `7350277`; work is on `feature/questing-tools`.
- Independent code review reported no high-confidence findings. The offline
  suite passed 17/17 and targeted `git diff --check` passed; the plan records
  the reviewer and reviewed source hashes.
