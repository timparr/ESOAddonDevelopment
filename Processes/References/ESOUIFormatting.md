# ESOUI publishing text formatting

ESOUI's formatted text fields use BBCode (author-supplied reference, 2026-10-27). The authoritative readme header/body, manual, and changelog are `.bbcode` files in `Project\Publishing\Source Documents`. The combined `ReadMe.bbcode` is prepared in `Project\Publishing\Current release` and included in the ZIP. Keep genuine Markdown documents, plans, and checklists as `.md`. Final release ZIPs contain their own readme, changelog, and review; the matching GitHub Release asset is the durable package copy. Do not keep a duplicate local ZIP archive or superseded publishing sources. Source SVGs for the manual are in `Project\Publishing\Resources`.

For local editing, the VS Code extension **BBCode Preview** (`gimucco.bbcode-preview`) recognises `.bbcode` files and provides a live preview. Its rendering is a convenience, not a substitute for ESOUI's own preview.

The manual's relative schematic URLs identify companion files for the local handoff. Replace them with actual hosted URLs before pasting into ESOUI; relative local paths are not published image locations.

Use ordinary BBCode conversion and let the field wrap paragraphs naturally. Check the target site's preview before treating the converted text as ready; supported tags and code-block rendering can vary. Keep site-specific examples or workarounds here only if an actual rendering problem requires them.

Use size 2 bold for section headings, such as banking features. Reserve size 4 for document titles, sparingly; do not use size 4 for ordinary sections or size 5 titles.

Keep changelog versions newest first. Write concise player-facing changes, not review provenance or developer-only release-process details.

Prepare the combined readme from the authoritative header and body in `Current release` before review. Stage copies those prepared bytes into the release candidate; finalization places the same file in the ZIP and upload folder.
