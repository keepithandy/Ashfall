# Crossroads editor startup regression — 13 December 2026

Owner log at the integrated `79c3610` baseline reported 395 calls to `creek_x` on Nil in woodland ecology, and one obsolete receipt script parse failure followed by its loader error. The scene continued assembling; that does not make the errors acceptable.

- The editor runs scene/countryside tool scripts. Ecology used a static RefCounted profile instance in a non-tool helper. The creek equation is independent of instance state. Share the pure static center calculation with the existing terrain instance API, preserving identical geography and deterministic species selection.
- The obsolete `receipts/e01/smoke_extract_e01.gd` is not the tracked E01 fixture. Git ignored receipts already; Godot did not. Track a root receipts/.gdignore to prevent local evidence scripts from entering the editor resource scan without deleting any local evidence.
- Preserve the ecology fixture and test registry. Add an intentionally broken receipt script to the import check and open the actual Crossroads scene in a rendered editor process. Require editor-mode sky and woodland story receipts and reject errors. Run existing woodland and ANCHOR suites on main pushes as well as their existing PR triggers.

## Acceptance pending

Pull the hotfix, close/reopen the Godot editor on Crossroads, confirm no Nil calls or stale receipt parse errors, then check the normal game startup and existing extraction loop. The Windows editor observation and CI results are required before claiming the fix verified. This is corrective work, not a new roadmap milestone.
