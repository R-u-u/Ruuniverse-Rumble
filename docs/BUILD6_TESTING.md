# Builds 6.1–6.5 · Review and acceptance

Extract both files in the Build 6.5 ZIP to one folder. Launch Rumble.exe on Windows or Rumble.x86_64 on Linux. No Godot installation is required. For the easiest check, try the 6.5 combat scenarios below with starter stats **before** investing in heroes.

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

The modeled L1 P6 Epic exceeds the L1 P0 Unique. L25 P0 Epic also slightly exceeds it. L25 P6 Common exceeds every L1 P0 target, including Unique. No tuning was changed to force these results. Actual fixtures still differ from these budgets, abilities and caps affect outcomes, and only players activate special abilities.

## 6.5 · Results, targeting and the individual hero page

### What caused the Assassin to take the first attack?

Reproduced on main f7e6d55 with Assassin, Striker and Tank in A1–A3. All three definitions supplied 10 AGR. The fixed growth map omitted AGR and the default milestone and Prestige eligibility lists excluded it. The permanent resolver and live stats therefore agreed at 10. No opening buff changed AGR. At 2.17, 2.70 and 2.94 battle seconds all three enemy basics selected A1. Activating Bulwark in the reproduction raised A3 to 30 for eight seconds, redirected the next attacks and returned priority to A1 after expiry.

The ordinary rule already selects the highest living, targetable fighter's effective AGR. The first candidate wins exact ties. Position adds no score. Explicit targets such as lowest HP fraction still take priority when specified. No RNG or new targeting formula was needed. Each fixture now supplies its own base AGR.

| Tank | Striker | Mage | Support | Healer | Assassin |
|---:|---:|---:|---:|---:|---:|
| 30 | 15 | 10 | 10 | 10 | 5 |

The change moves Tank, Striker and Assassin weighted base budgets to 166.2, 160.9 and 163 respectively. No other base statistic or weighting changed. Tank, Support and Assault classifications confer no automatic bonuses.

### Manual checklist

- [ ] Save Assassin A1, Striker A2 and Tank A3 in Party. Enter Combat Arena. After about three battle seconds use DEV · Profile → Progression lab. Check the recent aggro decisions point to A3. Verify base, permanent, flat, percentage and effective AGR. Move Tank to A2, then A1, saving and starting a new encounter each time. Tank should take the first ordinary hit in every case.
- [ ] With Tank alive, activate Bulwark at 100 energy. Expect AGR 50 during its eight seconds. Automated tests additionally cover an Assassin overtaking Tank temporarily, forced ties, lowest-HP-fraction targeting and dead or untargetable candidates.
- [ ] Use fresh Tank, Striker and Mage in that order. Let the encounter run hands-off at 4×. Expect Defeat around 62.16 battle seconds. Once the last animation finishes, check the three names, survival, frozen duration, damage dealt and received, effective healing and shields. With starter stats, Tank takes 280 HP damage and grants 8 shield points.
- [ ] Choose Retry Battle. Check full health, fresh energy and cleared totals. Use each available Catalyst promptly for Victory. Return to Hub and confirm unchanged inventory, currency and progression. Try abandoning another run. No results or rewards are generated on abandonment.
- [ ] Put Healer and Tank on the team. Cast Restore after Tank loses fewer than 36 HP. Only missing HP counts as healing. Use Guard break and check that absorbed damage is excluded from HP lost. The automated test also verifies 23 incoming with 10 shield counts as 13, and healing 40 into that deficit counts as 13.
- [ ] Filter Heroes, open each owned card and check name, portrait, rarity, classification, saved ID, Level and Prestige. Compare all twelve stats, skill changes and upgrades. Equipment shows saved references, descriptions and stored attributes with zero active contribution. Skins shows the saved selection. Neither section offers transactions. Return to the collection and check the filter, order and scroll position. A changed Level can remove a hero from a filtered list.
- [ ] Close normally, reopen and check the saved party, resources and investments. Recheck the [HP and shield guide](BUILD4_1_HOTFIX.md). Use starter investments for historical numerical examples.

### Accounting and review notes

combat/battle.gd records actual HP loss after mitigation, shielding and overkill. Direct and periodic healing receive credit only for restored HP. Overhealing is tracked separately. Each accepted shield layer credits its provider with the actual amount admitted under the capacity limit, including refreshed layers. The report shows cumulative grants rather than remaining shields. combat/fighter.gd owns the transient counters. ui/results.gd reads a snapshot after the last event. An empty extension container reserves room for future encounter data. Retry constructs a fresh battle from the persisted party. No currency, drops or campaign state are produced.

ui/diagnostics.gd shows the last 60 executed targeting decisions, newest first, including effect-specific overrides. Availability probes do not write entries. ui/main.gd controls the final animation and results transition. ui/heroes.gd and ui/hero_browser.gd preserve context around the shared page. ui/inspection.gd formats resolved actions. data/roster.gd owns AGR, independent of the archetype labels.

Three regression expectations changed with the authorized fixture values. tests/loop.gd and tests/persistence.gd now require the higher-AGR A2 Tank to lose HP and the A1 Healer to stay full. tests/stat_resolution.gd computes its custom growth expectation from the authored Tank AGR. tests/outcomes.gd checks both battle outcomes, fresh retries, navigation, totals, targeting, hero pages, concurrent save rejection and all 24 demo upgrade tracks.

### Final verification

Godot 4.7.2 passed all eleven suites. Combat and presentation each reported zero failures. Systems passed 99 checks, observability 87, persistence 75, loop 75, vitals 510, management 1,063, stat resolution 1,180, progression 120 and outcomes 131. See [all commands](../DESIGN.md#automated-checks). The export and suite logs contained no script errors. Both archive integrity checks passed. Linux passed headless startup and six separate profile launches covering initial creation, reopening, current saves, migration, recovery and protection of future schemas. Windows execution and manual acceptance remain pending.

### Files by subdivision

| Stage | Code and tests |
|---|---|
| 6.1 | data/economy.gd, player/upgrades.gd, player/profile.gd, player/dev_panel.gd, ui/hero_browser.gd, ui/heroes.gd, ui/hero_page.gd, ui/inventory.gd, ui/management.gd, tests/progression.gd |
| 6.2 | data/economy.gd, data/owned.gd, data/roster.gd, data/skill_resolver.gd, player/profile.gd, player/upgrades.gd, ui/hero_page.gd, tests/progression.gd |
| 6.3 | data/demo_tracks.gd, data/economy.gd, data/roster.gd, data/skill_resolver.gd, player/upgrades.gd, ui/hero_page.gd, ui/inspection.gd, ui/main.gd, tests/progression.gd |
| 6.4 | player/dev_panel.gd, player/profile.gd, ui/diagnostics.gd, tests/progression.gd |
| 6.5 | combat/battle.gd, combat/fighter.gd, data/demo_tracks.gd, data/roster.gd, ui/diagnostics.gd, ui/hero_page.gd, ui/heroes.gd, ui/inventory.gd, ui/main.gd, ui/results.gd, tests/loop.gd, tests/persistence.gd, tests/stat_resolution.gd, tests/outcomes.gd |

New scripts include Godot UID files. Documentation includes this guide, the [6.5 specification](BUILD6_5_SPECIFICATION.md), DESIGN.md and AGENTS.md. Use the 6.5 branch for integrated testing. Review the five draft changes in ascending order.
