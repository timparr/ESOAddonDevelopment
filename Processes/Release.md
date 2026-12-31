# Release process

Use this workflow for every ESO add-on release. Follow the [release review template](Templates/ReleaseReview.md) for the standards and evidence. A hotfix may skip that review only with Tim's explicit authorization and the [hotfix waiver](Templates/HotfixReleaseWaiver.md).

For a new ESOUI listing without an ID, follow the manual route in [FirstRelease.md](FirstRelease.md) alongside this workflow.

The add-on checkout contains the runtime, manifest, publishing source documents, and the root release documents. `Project\Publishing\Source Documents` is authoritative for the ReadMe header/body and Changelog. The MAS add-on folder contains release tools, backups, plans, and the frozen package area. The release profile identifies both locations.

## Preparation and review sequence

**Changes to the source documents wait for Tim's Save.** Propose every change to a ReadMe header, ReadMe body or Changelog in `Project\Publishing\Source Documents` on the text card of the Workspace app, and commit it after Tim has saved it. Two things write directly: replacing `[current version]` with the agreed version (step 2), and the release scripts.

0. **Stop and outline.** Briefly outline the release steps and wait for Tim's approval to begin.
1. **Read the ESOUI comments, review the documents and agree the version.** Read the comments on the add-on's ESOUI page (`https://www.esoui.com/downloads/fileinfo.php?id=<id>`), back to the previous release and any older moderator's comment that has not been dealt with. Fix every point that a moderator raised, or say under Findings in the review why not. Establish the published baseline from the annotated `v<version>` tag and closeout records. Review cumulative changes and update the working Changelog from them, keeping unreleased changes under `[current version]` until the version is agreed. List the authoritative ReadMe header, ReadMe body and Changelog for Tim to review, with a concise per-document summary of changes since the published baseline (including when a document is unchanged); discuss them and make agreed changes together before recommending a version. Verify the current checkout's manifest/runtime version and release tool, then recommend a version and reason. Wait for agreement. Do not recommend below the checkout version; a successful prior release's `Advance` has already moved it to the next patch. Version agreement authorizes the release preparation, scope, reviews and packaging preparation without further routine approval stops. Continue through the steps, stopping for review failures or unexpected problems requiring Tim's decision, and follow the UAT handoff in step 7 and separate release approval in step 8a.
1a. **Back up SavedVariables only before a risky change.** A daily job zips the whole SavedVariables folder with `Release Tools\Backup-SavedVariables.py`, which is enough for other releases. When the release changes how the add-on stores its settings, take one more copy before the new version goes into the game's folder. From the MAS root:

   ```powershell
   & '.\Release Tools\PackageRelease.ps1' -Addon <Addon> -Action Backup
   ```

   It copies the file as it is on disk, from the last `/reloadui` or logout, so never ask Tim to log out for it. It verifies the copy and reports its hash; if the expected file is missing it warns and creates no backup. Record that absence rather than claiming a backup exists.

2. **Prepare the release documents.** After version agreement, replace `[current version]` with the agreed version. Keep `## Version`, `## AddOnVersion`, and the init-file `Version` synchronized. Build root `ReadMe.bbcode` from `ReadMe-Header.bbcode` followed by `ReadMe-Body.bbcode`; copy `Project\Publishing\Source Documents\Changelog.bbcode` byte-for-byte to root `Changelog.bbcode`. Create root `ReleaseReview.md` from the template, or use the hotfix waiver only when authorized. Do not keep a second `Publish\Archive` ZIP copy.
3. **Compare the baseline and record the change summary.** Compare committed checkout source with the last approved review. Draft **Changes reviewed** and present the scope, changed files/methods, and summary to Tim. Continue directly to standards review; do not imply review or tests are complete.
4. **Review the source.** Keep every row of the template, word for word, and mark what does not apply `N/A`: Freeze refuses a review with a row missing. Assess applicable template criteria against current code and publishing materials, inspect changed paths and callers, and cite prior PASS results only where source and behavior are unchanged. Follow the [review findings workflow](README.md#review-findings) and [after-review steps](README.md#after-review).
5. **Run the ESOUI rules check and relevant synthetic/offline tests.** From the MAS root:

   ```powershell
   & '.\Release Tools\PackageRelease.ps1' -Addon <Addon> -Action Check
   ```

   It finds libraries that are used but not listed, replaced game functions, layout attributes that ESO does not have, required libraries without a minimum version, settings stored by character name, and inventory slot listeners without a bag filter. Fix what it finds before the in-game test, as Freeze runs it again and refuses the release. If a finding is right as it is, add the line that it prints, with the reason, under Findings in the review. It needs `python -m pip install lupa` and the current game source in `C:\git\EsoUi\esoui`. Then use safe tests relevant to the release. Record actual pass rates; tests do not replace source review.
6. **Review the documentation and report.** Check the header, body, and Changelog against the template. Complete the report's source review, documentation checks, version recommendation, and findings. Keep unassessed criteria pending. Follow [after review](README.md#after-review).
7. **Prepare and hand off UAT.** Follow the [in-game acceptance handoff](README.md#in-game-acceptance-handoff). Commit the manifest and runtime files to be tested. From the MAS root, record the runtime identity:

   ```powershell
   & '.\Release Tools\PackageRelease.ps1' -Addon <Addon> -Action RuntimeIdentity
   ```

   RuntimeIdentity requires the manifest and manifest-listed runtime files to be clean and committed. If the schema changed, identify and verify the actual older-schema backup before the handoff.

8. **Tim Runs the test round in the single installed checkout.** Run the add-on's Release Test Suite on the prepared runtime. Reload or log out, then verify the result:

   ```powershell
   & '.\Release Tools\Read-ReleaseSuiteResult.ps1' -Addon <Addon> -ExpectedVersion <version>
   ```

   The default SavedVariables file is based on the checkout folder leaf. Record the passing rate and exact runtime hash in `ReleaseReview.md` as `- UAT: PASS; runtime identity: <64-hex hash>; <Tim's actual functionality report>`. A passing guided test that explicitly asks Tim to check user-observable behavior and records his Pass satisfies the UAT observation for that behavior; cite the guided test and result instead of requesting a duplicate free-form report. Ask for Tim's actual observations only for relevant behavior or environment differences not covered by passing guided tests. Do not infer unobserved coverage from automated results or a UI trigger alone. If the suite or report exposes a problem, fix and commit it, then repeat the round with a new identity. When the saved-variable schema changed, use an actual older-schema SavedVariables backup for migration UAT in this same installed checkout. Follow the backup, logout, restore, verification, and recovery safeguards; synthetic migration tests alone are insufficient.

8a. **Complete and commit the review for Tim's single release approval.** Tim can give that approval beforehand: when you ask to prepare a release, show both texts in full and ask for one yes to "prepare it, and publish if the review finds nothing". That yes is the single GO only if the review has no findings, every test passes, the runtime is the one that Tim checked in the game, and the texts are the ones that Tim saw. Otherwise present the release to Tim as below. Put the completed `ReadMe.bbcode`, `Changelog.bbcode`, and `ReleaseReview.md` at the checkout root and commit them. Ensure the review contains the exact UAT line, the agreed version, and `Release commit: <filled at freeze>`. Before Freeze, leave Status `[Not Approved]` and only the three package checks pending. Present the commit, review, documents, ESOUI ID, and compatibility target to Tim. Once Tim accepts the completed review and these exact release details, that is the single GO for this release: do not ask for another GO for Freeze, ESOUI Publish, tagging, Advance, or GitHub publication; proceed through those steps in order. Seek renewed approval only if a material change to the approved release is needed, and stop for Tim's decision if an unexpected issue arises.

9. **Freeze.** After approval, run:

   ```powershell
   & '.\Release Tools\PackageRelease.ps1' -Addon <Addon> -Action Freeze
   ```

   Freeze requires a clean Git checkout whose folder and manifest have release names, whose manifest/init identities match the profile, and whose version fields agree. Until Tim's physical folder switch, the existing checkout paths do not yet satisfy release naming and cannot be frozen. Freeze also requires the root documents and Changelog source to match. It validates the review or authorized hotfix waiver, requires its UAT identity to match the runtime, checks the exact package paths, fills the package rows, sets final status, and commits the completed review. It includes a root `LICENSE` file when present. It builds and byte-verifies the ZIP under the MAS add-on's `Publish\Current release`, then writes `freeze.json`. Record the reported ZIP hash and **Freeze commit**. No separate release installation is created or tested.

10–11. **Removed.** There is no test round against another folder or extra package step. Step 8 is the UAT; Freeze performs final package verification and builds the ZIP.

12. **Publish to ESOUI.** The 8a approval covers this exact frozen package. The uploader verifies `freeze.json`, ZIP hash/entries, and the approved review before sending anything. Use the locally stored ESOUI token; never paste it into chat, source, command-line arguments, logs, or repository files. A one-time token setup is `pwsh -File '.\Release Tools\Publish-ESOUI.ps1' -Addon <Addon> -Action SaveToken`; `-Action List` can check the configured add-on ID. Use `-WhatIf` for local validation without contacting ESOUI. For the live workflow:

   ```powershell
   pwsh -File '.\Release Tools\Publish-ESOUI.ps1' -Addon <Addon> -Id <id> -Compatible <game-version> -Action Publish -Confirm:$false
   ```

   Publish sends the non-saving test request first and submits live only when the test succeeds. Confirm ESOUI accepts the intended version. Do not retry an uncertain live request automatically; inspect its outcome first. By default, uploaded description and Changelog come from the frozen ZIP. `-AllowDocumentationMismatch` uploads differing checkout-root ReadMe/Changelog without changing the ZIP; use it only when Tim approved those exact alternate documents.

13. **Tag and create the GitHub Release.** Only after ESOUI accepts the intended version, create an annotated `v<version>` tag on the **Freeze commit** (not the 8a review commit), with the ZIP filename and SHA-256 in the tag message. Push the add-on repo and the tag. Create the GitHub Release for that tag using the ZIP still in MAS `Current release` and the completed `ReleaseReview.md`; base the notes on the frozen Changelog and include the ZIP SHA-256. Verify the downloadable asset hash matches Freeze's record and the release uses the intended tag.

14. **Advance, archive plans, and push.** Run:

   ```powershell
   & '.\Release Tools\PackageRelease.ps1' -Addon <Addon> -Action Advance
   ```

   Advance requires a clean checkout and an annotated tag pointing to the Freeze commit. It increments the patch in `Version`, `AddOnVersion`, and the init file, inserts `[current version]` in the source Changelog if absent, copies that Changelog to the root, commits, and removes `freeze.json` and the ZIP from `Current release` (the GitHub Release is now the durable copy). Archive completed plans in MAS and update links, then push the add-on repo and MAS. The single approval from 8a covers steps 9 to 14.

### Short human transfer check

For step 8, ask Tim to report ordinary workflows he actually used on the tested
runtime, what worked or failed, and any relevant environment differences.
Passing guided tests that explicitly capture his observations satisfy this
report for the behaviors they cover; do not request duplicate observations.
Ask about a specific workflow only when it matters and has not been exercised;
do not demand an exhaustive matrix or infer success from silence. Record actual
observations and unavailable cases in the UAT line.

## Failures and rollback

- A failed test or UAT blocks Freeze. Fix and commit the source, update the review, and repeat affected offline and in-game tests. Any changed runtime requires a new RuntimeIdentity and test round; any changed release commit/documents requires renewed approval.
- Freeze requires the entire checkout to be clean. If Freeze fails after writing the completed review but before placing the ZIP, it restores the original review and rolls back its review commit. Do not manually reset or edit `freeze.json` to bypass a failure.
- To undo a successful but unpublished Freeze, first ensure the checkout is clean and tag `v<version>` does not exist, then run `PackageRelease.ps1 -Action Discard`. It restores the review from the pre-Freeze reviewed commit, commits the reopened review, and removes the ZIP and freeze state. Fix the issue, retest where needed, and obtain a new 8a approval before freezing again. Discard refuses after the tag exists; never use it to undo a published release.
- If Publish reports an uncertain network result, inspect ESOUI before retrying. After acceptance, preserve the frozen identity: do not discard or rebuild it. Stop and resolve discrepancies before tagging or advancing.
- If Advance or GitHub closeout fails, retain the tag and evidence, do not delete release artifacts or rewrite history by hand, and resolve the failure before claiming closeout.

## Version numbering

Use `major.minor.patch`; bug fixes default to patch, compatible feature releases may increment minor, and incompatible changes may increment major. The manifest's `AddOnVersion` is `major * 10000 + minor * 100 + patch`. Freeze accepts legacy `major.minor` as patch zero, but all three version declarations must agree. Advance increments the patch and synchronizes the manifest, encoded version, and runtime version.
