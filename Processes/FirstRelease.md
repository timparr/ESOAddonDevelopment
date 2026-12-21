# First ESOUI release

Use this alongside the [release process](Release.md) when an addon needs its
first ESOUI listing. The normal review, version agreement, backup, UAT and
release approval still apply; this document describes the manual first-upload
route when there is no listing ID for the automated uploader.

An addon already listed on ESOUI does not need a new listing just because this
is its first MAS release. Record its existing ID and ensure the proposed
version is later than the published version. Its first MAS release needs a
review and changelog, but not a previous MAS review baseline.

## Preparation

1. Follow the main release process through version agreement. With no previous
   published release, record that the review has no prior baseline. Back up
   the complete SavedVariables file immediately after agreement.
2. Prepare and review the release documents and code, and run relevant offline
   checks. Once ready, present the runtime identity and ask Tim to run the
   normal in-game test round when ready. Record the actual test results and
   Tim's observations.
3. Complete and commit the pre-package review and documents. The three package
   checks remain pending until the package is verified. Obtain Tim's release
   approval before preparing the final package or uploading.

## Manual package and upload

1. Build the ZIP from the reviewed checkout. Use one top-level folder matching
   the addon name, include the manifest and every manifest-listed runtime file,
   the ReadMe, Changelog, review and any required license notices. Exclude
   version control, executables, scripts and unrelated development files.
2. Verify the archive's exact entries, without duplicates or extras, and
   compare every file's bytes or hash against the reviewed source. Complete the
   three package checks and mark the review approved only when all checks pass.
   Commit the completed review, include that exact review in the final ZIP,
   and verify the final ZIP and its hash again.
3. Put the ZIP and a copy of `ReadMe.bbcode` together in the addon's MAS
   `Publish\Current release` folder for Tim. Identify the result as a manual
   first-release package, not an automated Freeze.
4. Tim uploads the ZIP and listing text through ESOUI's new-addon page.
   Confirm that ESOUI accepted the intended version and record the listing ID
   and URL. If the uploaded description intentionally differs from the ZIP
   copy, record the approved difference; do not silently claim byte identity.

## After acceptance

- Configure the listing ID and publication capabilities in the addon's release
  profile. Verify the profile and automated tooling before the next release.
- Record the verified ZIP hash and the commit containing the completed review
  as the manual release evidence. After ESOUI accepts the intended version,
  create an annotated `v<version>` tag on that commit, including the ZIP name
  and SHA-256 in the tag message. Push the addon repository and tag.
- Create the GitHub Release for that tag with the accepted ZIP and completed
  review, using the released Changelog for its notes. Verify the downloadable
  ZIP hash and tag before treating release closeout as complete.
- The manual package has no `freeze.json`: do not invent one or claim Freeze
  ran. The automated `Advance` action requires real Freeze state; do not run it
  against this manual release.
- Immediately begin the **1.0.0** release and automatically upload it using
  the normal release workflow, including version agreement, UAT and release
  approval. Configure the ESOUI token if needed and update the release
  documents and version identities during preparation. If 1.0.0 is not later
  than the published version or is lower than the checkout version, stop and
  resolve the version before proceeding.
