# Setting up in-game tests

Follow the applicable feature or release process. Read-only scan tests do not
require separate approval; acceptance and release gates still apply. Identify
and separately approve actions that change live inventory or normal-profile
SavedVariables. Diagnostic reports may be recorded as described below.

The normal Debug Key and `/ictest` show one completion line with the pass count
in chat and on the HUD. Complete diagnostics are retained in memory, including
Quick Transfers details; the Debug Key also includes AutoCategory diagnostics.
Use `/ictest verbose` or `/ictest veryverbose` for full chat output. Report-save
failures are displayed explicitly. Reload or log out to persist the report;
a crash does not save in-memory diagnostics.

## Where the tests are

`/ictest` in the addon itself runs only read-only checks. The tests that replace
game functions are never released:

- `Tests/InGame` is the private addon `InventoryCompanionTests`. Copy the folder
  into the game's `AddOns` under that name, and enable it: `/ictest` then runs its
  tests too. Its summary line in the report shows that they ran, so check for it
  before recording a release result.
- `Tests/InFile` holds the tests that need the local variables of an addon file.
  Only `Run-RuleTests.py` runs them.

## Temporary investigations

Use the Debug Key for temporary investigations. If setup is needed, the
first press can display instructions and arm the investigation; the second
runs it once. Otherwise, run it directly. For an armed investigation, keep
the state in memory only and clear it before running so an error cannot leave
the key armed. Report an incorrect context or diagnostic failure explicitly.
Do not add investigation buttons to settings.

For guided acceptance, a temporary investigation may span multiple Debug Key
presses. Each press checks the requested context/action, records its outcome
and gives the next instruction in HUD and chat. Ask the author only for
actions or observations the addon cannot perform programmatically. Automate
supported setup, settings/mode changes, checks and restoration through
production APIs. Select suitable items from real scans; inventory moves still
need authorization and normal safety checks. Keep progress in memory, provide
cancellation and recovery instructions before changes, and retain cumulative
diagnostic reports so earlier results survive the bounded report history.
Restore temporary settings on completion, cancellation and failure, reporting
any restoration errors explicitly.
Do all non-interactive setup, settings changes and recording on the first
test press; later presses are for actions or observations requiring the author.
Use an independent oracle; do not confuse row data or API classification
with visual confirmation. Leave unavailable and separately gated checks
pending at the end of the outstanding-checks table.

For results that need to be read outside the game, append a report using
`DiagnosticLog.RecordTestReport`. Tell the tester to `/reloadui` or log out to
persist it; do not ask them to copy chat output. This intentionally writes to
the separate diagnostic SavedVariables and its bounded history retains the
latest 10 reports. Do not clear existing reports.

Remove temporary investigation controls and code when the investigation is
finished, unless their retention is separately agreed.
