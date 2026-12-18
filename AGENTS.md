# Development guidelines

- Use [ROADMAP.md](ROADMAP.md) for the project's long-term creative direction. Each implementation milestone requires separate approval. Preserve existing functionality and regression tests. Keep documentation changes in separate commits from gameplay changes.
- Read DESIGN.md before editing. Work on the approved milestone only. Consult the creative director before adding systems or making major creative choices. Keep examples neutral and replaceable.
- Use Godot 4 and GDScript. Prefer small scripts, descriptive names, typed state and simple built-in controls. Explain changes and testing in plain language.
- Keep roster and ability definitions in data/. Treat them as immutable. Keep current combat state in combat/ and rendering and input in ui/. Never branch combat logic on a character name or roster index.
- Keep simulation deterministic and independent of rendering, wall time and scene nodes. Prefer one battle clock, bounded UI updates and event-driven logging. Avoid per-character processing loops and unnecessary dependencies.
- Update DESIGN.md when rules or controls change. Add regression checks for changed behavior. Run the headless tests and launch smoke check documented there. Inspect output for script errors even on a successful exit. Report unverified behavior.
- Exclude generated .godot caches and local exports from source distributions.

## Battle presentation

- Keep simulation events one-way. Never wait for motion, callbacks or collisions to resolve attacks. Preserve exact battle timestamps and snapshot applied results.
- Keep actor visuals, environments and effect adapters in arena/. Use foot origins, mirrored slots and Y sorting. Select artwork in data/looks.gd. Maintain the pose and sample contracts in DESIGN.md.
- Sample movement and effects on the shared battle clock. Keep overlapping actions independent. Test pause, speed changes, simultaneous hits, defeat and restart.
- Run tests/presentation.gd as well as the original tests. Keep generated desktop binaries out of the source branch.

## Local player state

- Use PlayerSession.profile and its validated operations. Read snapshots and pass detached combat copies to battles. Never write runtime combat state to the profile.
- Preserve stable definition IDs and instance IDs. For a schema change add an incremental migration, an older fixture and recovery tests. Never silently replace corrupt or newer saves.
- Run tests/systems.gd, tests/observability.gd and tests/persistence.gd alongside the original suites. Use isolated test directories. Keep real profiles, backups and test output out of source control.

## Hub and arena

- Keep navigation independent of combat rules. Create a fresh arena per entry and release its temporary state on every exit.
- Keep party drafts separate from saved instance IDs until a validated save succeeds. Run tests/loop.gd alongside the Build 4 suites for navigation and profile integration changes.
- Add approved destinations through the hub route list. Keep developer operations separate. Reuse ui/management.gd for collection screens and ui/hero_browser.gd for owned hero previews. Keep inventory browsing and Party inspection read-only. Use the dedicated hero page and validated Profile operations for approved investments.
- Preserve saved IDs and optional metadata. Test empty, filtered and long collections using isolated fixtures. Run tests/management.gd and tests/vitals.gd with the other regression suites.

## Build 6 boundaries

- Read docs/BUILD6_SPECIFICATION.md and docs/BUILD6_0.md. Treat docs/PROGRESSION_READINESS.md as the historical Build 5 baseline. Test each subdivision and wait for explicit approval before moving on or merging.
- Use data/stat_resolver.gd for all permanent previews and effective stat calculations. Start from uncapped permanent values for temporary changes. Keep shared tuning in data/balance.gd and individual overrides in immutable hero data. Never rebalance automatically from authoring budgets.
- Run tests/stat_resolution.gd alongside all earlier suites. Preserve legacy records and use disposable profiles for tests.


## Progression and results

- Read docs/BUILD6_TESTING.md and docs/BUILD6_5_SPECIFICATION.md. The creative director authorized 6.1–6.5 together. Further implementation and merges require approval.
- Keep resource checks and prices outside the UI. Quote and commit one complete candidate. Treat duplicate copies as definition-specific stacks. Keep ability dictionaries immutable and document patch precedence.
- Target by effective AGR, with roster order breaking ties. Keep fixture values in definitions. Credit results at the applied HP and shield changes, including periodic effects. Run tests/progression.gd and tests/outcomes.gd along with the earlier suites.

## Equipment

- Read docs/BUILD7_SPECIFICATION.md and docs/BUILD7_0.md. The developer authorized 7.1–7.4 together. Read docs/BUILD7_4.md. Wait for explicit approval before merging or adding systems.
- Keep catalog definitions immutable, generate once at acquisition and persist the original rolls in inventory.unique. Never reroll during inspection or loading. Preserve legacy unique records. Run the headless import for the Build 6.6 fonts and include tests/visual.gd and tests/equipment.gd in the regression run. Run tests/gear_integration.gd too. Keep assignment and upgrades atomic and resolve from acquisition rolls. Gear reactions use the battle queue.
