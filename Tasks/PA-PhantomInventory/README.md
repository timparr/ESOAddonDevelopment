# PersonalAssistant phantom inventory investigation

> **Superseded on 29 December 2026.** The cause was AutoCategory 4.5.2, not PersonalAssistant: its sort hook could leave the
> game's item list stuck part-way through an update. With AutoCategory 4.7.2 installed the phantom rows have not come back.
> PersonalAssistant and Lazy Writ Crafter are both the unpatched originals again. The rest of this page is the earlier investigation.

## Status and evidence

The [eight-case test table](TestResults.md) records Tim's ongoing comparison of
AutoCategory mode and FCO filtering on the bank withdrawal and deposit screens.

**Current installed files: PA 2026.12.16 with the working minimal diagnostic
patch (+13/-3).** On 24 December 2026 at Tim's request, the tested
`PABankingCommon.lua` variant was restored and its hash verified as
`7A69AA275462C982DF5C195A5CD3A40E6C098DD86E4A313DD786178481EEF221`.
The other two previously modified files remain official originals. All eight
minimal-patch synthetic scenarios pass. Settings and SavedVariables were not
changed. ReloadUI is required to load the restored patch.

**Full patch NOT READY — independent review failed.** The recorded full patch rejects an
ordinary existing-stack fill followed by a same-item merge, even after both
requests have settled. This is a material regression of supported banking
behavior. Correctly handling it requires a serialization redesign beyond the
current fix loop. Offline tests passing do not establish suitability for use.
Do not reapply the full patch as a solution.

On 23 December 2026 Tim observed phantom inventory rows with unpatched
PersonalAssistant Banking 2026.12.16, no phantom rows with the small local
cursor-transfer diagnostic, and phantom rows again after restoring unpatched
PA. An earlier, narrower guarded variant also showed no phantom rows in Tim's
test. This A/B/A observation implicates the changed transfer path; it does not
establish the underlying cause or prove that every situation is fixed.

The recorded **full** patch is distinct from those tested variants. It routes
normal-bank new-stack moves, including partial moves, through cursor pickup and
transfer placement. It verifies source identity and quantities, destination
totals, cursor ownership and bank context; it also cancels queued work on
failure or bank close and times out unconfirmed transfers. Before a cursor
transfer, it waits up to ten seconds for all preceding stack requests in the
batch to settle on both source and destination, including existing-stack fills
and same-bag merges. It verifies the affected slot identities and quantities.
Cyclic plans and plans where a stack is both a source and a destination are
stopped: opposing pending updates can leave an intermediate count apparently
unchanged. This conservative limitation can stop otherwise valid transfers;
uncertain stacking remains blocked until the bank closes.
Existing-stack and house-bank moves retain PA's original move API. Independent
review **failed** on the material regression above; in-game testing of this
full version has not established its suitability.

The [unified patch](PA-2026.12.16-full.patch) is specific to the official
2026.12.16 files below. It is not an upstream release or a general PA fix.
The [regression runner](RunRegression.ps1) uses synthetic Lua 5.1 data only.
On 23 December, delayed same-bag merges and existing-stack fills reproduced
review findings before their corrections. Both regression suites pass afterward,
including partial plans; conservative rejection of chained, net-zero and cyclic
plans; source-before-destination and destination-before-source updates; identity
changes; timeout; and bank-close cancellation. The findings
have been sent to the PA author; no reply is recorded yet.

## File identity

Both `PersonalAssistant.addon` and
`PersonalAssistantBanking\PersonalAssistantBanking.addon` identify version
`2026.12.16`, AddOnVersion `20261216` and API `101052`. SHA-256:

| Relative file | Official original | Full patched |
|---|---|---|
| `Utilities\EventManager.lua` | `4C9A7472A480DA5B7E2E5794927966CCC7748BBF5FEAADFE7C08B5D995428534` | `CBF438FB0F7E1C172DE6CC9077C78B9F8B6BC8E438A2B0DA26B1C3562417F36E` |
| `PersonalAssistantBanking\PABanking\PABanking.lua` | `3BD44DC55F4CCF7BB6C82527E7D324F69C3B0074D24A257C433FF0DADAA7EAA8` | `247939369AA548E93F099E31AA162C8F3A6DBC34C69EA1DF6EBAFF7A147A217D` |
| `PersonalAssistantBanking\PABanking\PABankingCommon.lua` | `C571208FF514D30EA7052E4BB97686547AC37BD8761A191C6BAE9ADF6ADB8119` | `D7D9ADD42DB9769515152C841660EB7D4766414AE0150A7A9F3B062E0703889D` |

Unified patch SHA-256:
`23B95D4B520048C2182DA00951CDAE53D17A1C10E691999A0744D1B224E57911`.
Verified original files remain at
`C:\Git\ESOAddonDevelopment\PA-diagnostic-backup-20261223\latest-before-small-patch-20261223-1626`.

## Known working minimal diagnostic recovery

The separately tested minimal `+13/-3` diagnostic is preserved at
`C:\Users\timpa\.copilot\session-state\779bdf0e-5dd0-4702-b67b-5877fba80dbf\files\pa-working-primitive-swap-20261223-1719.lua`.
Its SHA-256 is
`7A69AA275462C982DF5C195A5CD3A40E6C098DD86E4A313DD786178481EEF221`.
It is the `PABankingCommon.lua` variant from Tim's A/B/A test, not the full
patch; the other two files for that variant are the verified originals above.
It lacks the full patch's safeguards and is evidence, not a proven general fix.
The minimal diagnostic is currently installed. The official originals were
used for the preceding addon-interaction tests; the full patch is not installed.

## Historical full-patch reapplication record

**Do not use these instructions while the full patch is NOT READY.** They are
retained for reproducibility, not a recommendation to install it.

Log out and exit ESO first. Stop if either manifest or any original hash differs;
do not overwrite newer or locally modified files. Minion can replace local edits.
In PowerShell, check and back up **all three** originals, then apply:

```powershell
$addon = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\PersonalAssistant'
$patch = 'C:\Git\ESOAddonDevelopment\Tasks\PA-PhantomInventory\PA-2026.12.16-full.patch'
$backup = Join-Path 'C:\Git\ESOAddonDevelopment\PA-diagnostic-backup-20261223' ('before-reapply-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$files = @(
    'Utilities\EventManager.lua',
    'PersonalAssistantBanking\PABanking\PABanking.lua',
    'PersonalAssistantBanking\PABanking\PABankingCommon.lua'
)
$original = @(
    '4C9A7472A480DA5B7E2E5794927966CCC7748BBF5FEAADFE7C08B5D995428534',
    '3BD44DC55F4CCF7BB6C82527E7D324F69C3B0074D24A257C433FF0DADAA7EAA8',
    'C571208FF514D30EA7052E4BB97686547AC37BD8761A191C6BAE9ADF6ADB8119'
)
$patched = @(
    'CBF438FB0F7E1C172DE6CC9077C78B9F8B6BC8E438A2B0DA26B1C3562417F36E',
    '247939369AA548E93F099E31AA162C8F3A6DBC34C69EA1DF6EBAFF7A147A217D',
    'D7D9ADD42DB9769515152C841660EB7D4766414AE0150A7A9F3B062E0703889D'
)
if ((Get-FileHash $patch).Hash -ne '23B95D4B520048C2182DA00951CDAE53D17A1C10E691999A0744D1B224E57911') { throw 'Patch hash mismatch' }
for ($i = 0; $i -lt $files.Count; $i++) {
    if ((Get-FileHash (Join-Path $addon $files[$i])).Hash -ne $original[$i]) { throw "Original mismatch: $($files[$i])" }
}
if (Test-Path $backup) { throw 'Backup destination already exists' }
for ($i = 0; $i -lt $files.Count; $i++) {
    $dest = Join-Path $backup $files[$i]
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    Copy-Item -LiteralPath (Join-Path $addon $files[$i]) -Destination $dest
    if ((Get-FileHash $dest).Hash -ne $original[$i]) { throw "Backup mismatch: $($files[$i])" }
}
Push-Location $addon
try {
    $check = @(git apply --check --verbose $patch 2>&1)
    $check | ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0 -or @($check | Where-Object { "$_" -like 'Checking patch *' }).Count -ne 3) {
        throw 'Patch check failed or skipped files'
    }
    git apply --verbose $patch
    if ($LASTEXITCODE -ne 0) { throw "Patch apply failed; retain backup $backup" }
} finally {
    Pop-Location
}
for ($i = 0; $i -lt $files.Count; $i++) {
    if ((Get-FileHash (Join-Path $addon $files[$i])).Hash -ne $patched[$i]) { throw "Patched hash mismatch: $($files[$i]); retain backup $backup" }
}
Write-Host "Applied and verified; recovery backup: $backup"
```

Check offline with Python and `lupa.lua51` already installed:

```powershell
& 'C:\Git\ESOAddonDevelopment\Tasks\PA-PhantomInventory\RunRegression.ps1'
```

To recover after an incomplete apply, exit ESO, inspect the installed files and
restore the three corresponding files from that operation's verified `$backup`.
For an intact full patch, verify the three patched hashes above before restoring
the verified 2026.12.16 originals; verify all three original hashes afterward.
Never restore these older files over a newer PA release or unrelated edits.
These operations do not require changing SavedVariables.

## After a PA update

Do **not** blindly apply this patch or copy the recorded files over an update.
First preserve the new official files and hashes, inspect the new version and
upstream changes, and determine whether the issue or equivalent fix is already
addressed. If a local patch is still appropriate, adapt and independently review
it against that version, rerun focused tests and arrange the relevant in-game
checks. Generate a new versioned unified diff against the new verified
originals, verify its forward and reverse applicability and file hashes, and
update this record and [MAS002](../TODO.md). Retain this diff as historical
evidence; do not silently replace its baseline.
