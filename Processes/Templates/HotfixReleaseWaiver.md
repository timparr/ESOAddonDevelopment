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
UAT report: <actual user-reported result from the single-checkout UAT>
Package verification: PENDING (Freeze has not run)
Publication approval: NOT GRANTED

## What this waiver means

The author explicitly authorized skipping the full release standards review for
this hotfix. No full code, standards, or documentation review is claimed by this
record. Run the Debug Key release suite and UAT against the single installed
checkout before Freeze. Record the suite rate and runtime version in `Diagnostic`,
retain its output at `Diagnostic evidence`, and record the runtime hash and actual
user report in the UAT fields. Freeze verifies that runtime identity and the
package contents and archive hash.
Tim's single release approval in step 8a is still required; this waiver alone
does not authorize Freeze, ESOUI upload, or GitHub publication. That approval
covers the verified frozen package and the later closeout steps.

Freeze is acceptable only when its runtime identity matches the one tested
during UAT. Any runtime code changes after UAT require repeating the relevant
tests and updating this record.

## Final package

Freeze records package verification in this document. Record the ZIP SHA-256
from Freeze in the tag and GitHub release notes; embedding a ZIP's own hash
inside that ZIP would be self-referential.
