# Builds 6.1–6.5 · Review and acceptance

These subdivisions were authorized together. Review in order. Changes use the existing schema 2 save and backup protocol. Test on a disposable profile or back up the user data directory with the game closed. Developer tools and purchases **save immediately**. Keep older executables closed. Nothing here awards resources for combat.

## 6.1 · Level

In Heroes click a card. The left side identifies the owned record. Choose +1, enter a target and press Enter, choose Next milestone or choose Max affordable. Review projected stats and requirements before clicking Upgrade. Use DEV · Profile → Test resources for test funding. The grant raises low balances to the test minimum. It never reduces existing stacks.

- [ ] With no money, upgrading is disabled. With money and no matching materials, maximum affordable stops at 24.
- [ ] For a fresh Rare Tank, 1→2 costs 45 Drachma. Reaching 25 takes five Rare Milestone-Makers. Crossing all gates takes 75. Confirm the cost preview, deductions, 112 cap and restart persistence.
- [ ] Return to the collection and compare the selected hero with Party and combat.

See [the specification](BUILD6_SPECIFICATION.md) for all six rates and gates. data/economy.gd defines the material catalog, stable IDs and per-step rounding. player/upgrades.gd quotes from the current snapshot. player/profile.gd recomputes costs at purchase and commits a single candidate. No conversion is active. Hero pages in ui/hero_page.gd use the 6.0 resolver. Inventory uses display names when available. Run godot --headless -s tests/progression.gd. The first stage passed 29 checks and the existing 1,063 management checks.

## 6.2 · Fusion

Use DEV · Profile → Test resources to bring each test stack to at least 1,000. In Heroes → Tank → Prestige check the current and projected stats. Scroll for the breakdown. Fuse one stage at a time.

- [ ] P1 for Rare Tank uses two Tank copies and three Nectar. Check inventory after buying. Ambrosia stays unchanged.
- [ ] At P3 Guard break costs 50 energy. At P6 it also returns 5 energy. Check retained Level, abilities and party after restart. No further fusion is available.
- [ ] A missing stack blocks the entire transaction. There is no Level prerequisite.

These Tank changes are provisional fixtures only. data/economy.gd uses the specified incremental copy table and provisional Nectar equal to stars × target stage. Profile.acquire unlocks or creates the first playable record and routes repeats to hero-copy/<definition>. No summoning interface exists. Historical ownership records stay intact. Missing stacks count as zero. data/skill_resolver.gd applies authored patches to detached skill copies. Tests passed 48 progression and 1,063 management checks.

## 6.3 · Abilities

Choose Abilities and use the selector at top right. Check the current and projected effects. The spin box holds the destination level. Use +1 for next-level changes and scroll for the other tracks. All temporary track values in data/demo_tracks.gd are provisional examples.

- [ ] Upgrade only Catalyst to 8. Other tracks stay unchanged. Verify all four can reach 32 independently. Basic has no track.
- [ ] Missing Ability Notes block milestones. Each track needs 20 total. Confirm the final saved values after a restart.
- [ ] With Tank Catalyst 32 and Prestige 6, Guard break costs 50, shields for 53 and returns 5 energy. Check in combat.

Development costs are round(25 × 1.10^(current level − 1)) per step. Ability Notes (test) gate 8, 16, 24 and 32 with 2, 4, 6 and 8 respectively. No approved economy is implied. The detached skill copy receives numeric growth first, then reached ability milestones in ascending order, then P3 and P6. A patch may replace the entire skill explicitly, add numeric deltas, set nested fields, set indexed effect fields and append effects in that order. Later explicit writes to the same field win. Unrelated nested fields survive. Whole arrays are explicit replacements. Resolution records sources. Existing explicit replacements and runtime patches follow progression. Future skin and synergy stages belong before temporary effects. Progression itself does not require a particular activation resource. Shared energy remains unchanged. Tests passed 71 progression and 1,063 management checks.

## 6.4 · Diagnostics and integration

Choose DEV · Profile → Progression lab. Select a hero on the left and a saved comparison on the right. Change Level, Prestige and the four skill fields. Scroll the report. Select From and To for arbitrary level cost previews. In combat, open the same lab for live stats.

- [ ] Preview without saving. Check raw and capped values, stat contributions, resolved effects, patch sources and budgets. Save hero and relaunch. Progression overrides bypass cost but respect bounds. Saving a hero in battle starts a new encounter when leaving the developer panel.
- [ ] Grant and remove selected resources. Confirm Reset this hero affects only the selected record. Clear resources removes all Drachma and progression stacks including copies. Both resets request confirmation. Other currencies, equipment and unrelated stacks remain intact.
- [ ] Check the existing hub, party, inventory, combat, HP and shield tests. Temporary changes must disappear on exit.

ui/diagnostics.gd, player/dev_panel.gd and player/profile.gd provide this interface. No schema change. Run tests/progression.gd and tests/stat_resolution.gd for repeatable comparisons, combined bonuses, high defense, high HP and speed, extreme probabilities and skill interactions. Progression passed 120 checks and management passed 1,063.

### Synthetic comparison

Only the six temporary heroes are playable. The test suite also allocates each rarity's authored target equally in weighted HP, ATK and SPD. These synthetic uncapped budgets isolate progression math. They do not estimate combat performance.

| Rarity | L1 P0 | L25 P0 | L1 P6 | L25 P6 | L112 P6 skills 32 |
|---|---:|---:|---:|---:|---:|
| Common | 100 | 130.20 | 197.38 | 256.99 | 541.42 |
| Uncommon | 115 | 153.51 | 226.99 | 303.00 | 665.36 |
| Rare | 135 | 184.59 | 266.47 | 364.35 | 830.60 |
| Epic | 160 | 225.96 | 315.81 | 446.00 | 1065.65 |
| Legendary | 185 | 272.37 | 365.16 | 537.61 | 1357.65 |
| Unique | 215 | 331.59 | 424.37 | 654.50 | 1747.94 |

The modeled L1 P6 Epic exceeds the L1 P0 Unique. L25 P0 Epic also slightly exceeds it. L25 P6 Common exceeds every L1 P0 target, including Unique. No tuning was changed to force these results. Actual fixtures still differ from these budgets, abilities and caps affect outcomes, and enemy specials remain manual-only on the player side.
