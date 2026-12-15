# Hotfix Release Waiver

Status: [Hotfix Waiver - Authorized]
Waiver authorized by: @Tim-P
Waiver authorized (UTC): <YYYY-MM-DDTHH:mm:ssZ>
Release version: <agreed major.minor.patch version>
Hotfix reason: <brief user-facing reason and why this is a hotfix>
Source identity: <checkout commit and source identity>
Full standards review: SKIPPED
Waiver scope: Skip the full release standards review for this hotfix only.
Release commit: <filled at freeze>
Focused synthetic tests: <x>/<y> passed
Diagnostic: <x>/<y> passed; runtime version=<release version>
Diagnostic evidence: <checkout-relative path to retained diagnostic output>
UAT runtime identity: <SHA256 of the runtime files used for UAT>
UAT report: <actual user-reported result from DEV testing>
Release unit tests: PENDING until run in the frozen release; record the pass/fail rate, runtime identity and retained report
Package verification: PENDING (Freeze has not run)
Publication approval: NOT GRANTED

## What this waiver means

The author explicitly authorized skipping the full release standards review for
this hotfix. No full code, standards, or documentation review is claimed by this
record. Focused synthetic tests and UAT performed in DEV must identify the
release runtime version and evidence. Freeze verifies the runtime identity. The release unit-test suite must pass before
Freeze; its result and runtime identity must be recorded. Freeze
verifies the package contents and archive hash.
The final author approval of the exact package remains required. This waiver
does not authorize Freeze, ESOUI upload, or GitHub publication by itself.

UAT is acceptable only when the package is a direct runtime-file port of
the tested version. Any runtime code changes after UAT require repeating
the relevant tests and updating this record.

## Final package

Freeze records package verification in this document. The final ZIP SHA-256 is
provided separately with the final package approval because embedding a ZIP's
own hash inside that ZIP would be self-referential.
