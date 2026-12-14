# Ruuniverse Rumble — Build 6 · Hero Progression Framework

## 0. Development procedure

This is the design specification for all five independently testable subdivisions. It records requirements, not implementation status. Read AGENTS.md, ROADMAP.md, DESIGN.md, existing project documentation and [the readiness audit](PROGRESSION_READINESS.md) before work. Document this full scope first. Connect ownership, hero and ability definitions, combat statistics, inventory, currencies and management incrementally. Preserve Builds 1–5.

**Only 6.0 is initially authorized.** Test each subdivision and stop for explicit developer approval before the next. Never merge an implementation branch without developer approval. Centralize and document all balance parameters for easy editing outside UI and combat scripts. Separate design rules from provisional tuning.

## I. Design philosophy

Level grants fixed raw growth and material-gated milestone boons. Prestige uses duplicates for percentage growth and qualitative ability changes. Ability Level independently develops Catalyst, Passive I, Passive II and Climax. These are three independent permanent investments.

Rarity shapes initial and long-term potential. Inexpensive leveling, accessible materials and plentiful duplicates keep lower tiers useful early. Higher rarities should have substantially greater potential over time without immediately displacing invested heroes. A fully Prestiged Epic should decisively exceed an uninvested Unique's raw statistical budget. An invested Epic nearing its first Level and Ability milestones should be competitive with an uninvested Unique. At equal full investment higher rarities should generally lead overall, with exceptions for specialization and ability interactions. Archetypes describe heroes without restricting their design.

## II. Global rules

All six rarities share inclusive ranges of Hero Level 1–112, Prestige 0–6 and Ability Level 1–32. Hero milestones occur at 25, 50, 75, 100 and 112. Prestige ability milestones occur at P3 and P6. Ability milestones occur at 8, 16, 24 and 32.

## Build 6.0 — Stat resolution and progression architecture

1. **Central resolver.** Translate immutable hero definitions and persistent ownership records into permanent stats. Heroes, Party, upgrade previews, combat initialization, developer diagnostics and future equipment and skins must use the same calculation. Isolate transient combat state.
2. **Statistics.** Preserve HP, ATK, MAG, DEF, RES, SPD, CRIT, CDMG, ACC, EVA, TEN and AGR with existing meanings and units except where explicitly changed. Probabilities remain fractional. CRIT 0.15 means 15%.
3. **Definitions.** Support rarity, Level 1 stats, individual fixed per-level growth and hero-specific distribution, milestone configuration, Prestige eligibility and overrides, Prestige ability patches, individual ability growth and milestones, per-stat hard/soft cap overrides, future equipment modifiers, skins and ability replacements. Missing growth is zero. Never assign identical growth to every stat implicitly.
4. **Provisional rarity budgets.** Use configurable weights and budget validation for authors. HP, SPD, CRIT and AGR have distinct units and value. Document weights. Never automatically redistribute authored stats to meet targets. Preserve the test roster where possible and separately document necessary fixture changes.

| Stars | Rarity | Abstract base | Abstract growth per level |
|---|---|---:|---:|
| 1 | Common | 100 | 1.00 |
| 2 | Uncommon | 115 | 1.30 |
| 3 | Rare | 135 | 1.70 |
| 4 | Epic | 160 | 2.30 |
| 5 | Legendary | 185 | 3.10 |
| 6 | Unique | 215 | 4.20 |

5. **Fixed growth.** Raw = base + growth × (Level − 1). Deterministic, permanent and fractional. Round only for existing combat semantics or display.
6. **Milestones.** After growth, add eligible percentage bonuses within one category. Levels 25, 50, 75 and 100 give 5% each. Level 112 gives 10%, totaling 30%.
7. **Prestige.** Compound 12% per stage across all rarities. P0 through P6 multipliers are 1.000000, 1.120000, 1.254400, 1.404928, 1.57351936, 1.7623416832 and 1.973822685184. Provisional permanent formula is raw × (1 + cumulative milestone fraction) × 1.12^Prestige. Support stat-specific eligibility and overrides. Document provisional exclusions and respect probability and multiplier units and caps.
8. **Categories.** Separate base, fixed growth, permanent milestones, Prestige, future equipment, future skins, temporary flat and percentage effects, then constraints. Preserve temporary stacking. Allow future special percentage rules. Never apply preview modifiers twice.
9. **Constraints.** Support uncapped, hard and soft policies. Require M > T. Return x for x ≤ T and T + ((M − T) × (x − T)) / ((M − T) + (x − T)) otherwise. Ensure continuity, monotonic increase, diminishing returns, safe arithmetic and approach to M without overshoot. Recompute from uncapped values every time.
10. **DEF and RES.** Keep flat mitigation. Use configurable progression-relative soft thresholds and asymptotes that generally grow with Level and Prestige. Centralize and explain provisional coefficients.
11. **SPD.** Higher inherent durability generally lowers threshold and ceiling. Normalize permanent maximum HP to avoid penalizing ordinary Level and Prestige gains. Exclude temporary HP and shields. Avoid circular calculations and allow hero-specific overrides.
12. **AGR.** Keep deterministic highest AGR, formation-order ties and explicit ability/passive overrides. Default uncapped. No random weighting.
13. **TEN.** Configurable soft caps and existing resistance checks. Reserve future hooks for fatigue, post-resist reductions and internal cooldowns. Do not activate these.
14. **ACC and EVA.** Per-hero hard, soft or uncapped policies. Keep safe ACC minus EVA probability handling without immutable archetype restrictions.
15. **Other stats.** Default HP, ATK, MAG and configurable CDMG to uncapped. Maintain current HP and SPD minima. CRIT chance cannot exceed 100%. Shield capacity remains three times effective maximum HP at every HP value. Future shield ability scaling governs supply.
16. **Breakdown.** Expose base, growth, milestone and Prestige contributions, other permanent modifiers, uncapped permanent value, temporary modifiers, cap policy, threshold, ceiling and final effective value for future previews and diagnostics.
17. **Acceptance.** All heroes resolve valid stats. Preserve Level 1 P0 baselines wherever fixtures permit. Verify deterministic growth, cumulative milestones, compounding, continuous monotone soft caps, progression-sensitive defenses, HP-sensitive SPD, hero overrides, identical management/combat resolution and temporary effect isolation. Existing combat, management and automated tests must pass. No player-facing upgrade transactions.

## Build 6.1 — Hero leveling and milestones · awaiting approval

18. **Upgrades.** In hero inspection support one level, multiple levels, next milestone and maximum affordable, with cost and before/after stat previews. Stop at 112.
19. **Drachma.** Cost from L to L+1 = round(base × (1 + rate)^(L − 1)). Sum individually rounded steps for bulk purchases. Preserve intermediate precision and use sufficiently large integer balances and expenditures.

| Rarity | Base Drachma | Compounded rate |
|---|---:|---:|
| Common | 20 | 8% |
| Uncommon | 30 | 9% |
| Rare | 45 | 10% |
| Epic | 70 | 11% |
| Legendary | 100 | 12% |
| Unique | 150 | 13% |

20. **Milestone-Makers.** Six separate stacks named Milestone-Maker Common, Uncommon, Rare, Epic, Legendary and Unique. Require the matching rarity plus ordinary Drachma to enter each milestone. Quantities for all rarities are 5 at 25, 10 at 50, 15 at 75, 20 at 100 and 25 at 112. Total 75. Even 24→25 needs five. Bulk upgrades must cover every gate.
21. **Future conversion.** Stable item IDs, rarity metadata and stack counts must accommodate future lower-to-higher conversions, Drachma charges, configurable ratios, sources and sinks. No crafting or recycling in Build 6.
22. **Safety.** Centrally validate ownership, current and target Level, maximum, funds and all materials. Persist resource deductions and progression atomically. Leave both unchanged on failure and explain why.
23. **Interface.** Reuse Build 5 controls. Show current/max Level, current/projected stats, Drachma, required and owned materials, next milestone and boon preview, shortages and maximum state. No production artwork.
24. **Acceptance.** Verify single/bulk upgrades, every rarity cost, unskippable gates, wrong-rarity rejection, failure isolation, restart persistence, matching management and combat stats and Level 112 enforcement. Developer tools must grant required test resources. Pass automated tests.

## Build 6.2 — Prestige and fusion · awaiting approval

25. **Duplicates.** First acquisition unlocks one playable owned hero. Subsequent copies stack against the stable hero definition and cannot create additional playable instances or repeated party entries. Prepare an acquisition interface for future gacha without summoning.
26. **Nectar.** Stackable fusion material distinct from summoning Ambrosia. Centralize provisional requirements by rarity and target Prestige. Quantities remain open.
27. **Duplicates per step.** Provisional table. Each column is the incremental cost from the preceding stage. Unique increases every other stage. Keep Level, Ability Levels, gear and all other ownership data.

| Rarity | P1 | P2 | P3 | P4 | P5 | P6 |
|---|---:|---:|---:|---:|---:|---:|
| Common | 4 | 8 | 12 | 16 | 20 | 24 |
| Uncommon | 3 | 6 | 9 | 12 | 15 | 18 |
| Rare | 2 | 4 | 6 | 8 | 10 | 12 |
| Epic | 2 | 3 | 4 | 5 | 6 | 7 |
| Legendary | 1 | 2 | 3 | 4 | 5 | 6 |
| Unique | 1 | 1 | 2 | 2 | 3 | 3 |

28. **Stats.** Reuse 6.0 compounded 12% resolution everywhere including fusion previews.
29. **P3/P6 changes.** Author any combination of Catalyst, Passive I, Passive II and Climax changes to coefficients, resource costs, cooldowns, durations, targets, triggers, existing effects, additional effects or full replacements. Cumulative unless explicitly replaced. No automatic changes without definitions. Demonstrate both stages with fixtures.
30. **Transactions.** Verify ownership, current stage, maximum, matching duplicates, Nectar and explicit prerequisites. Atomically consume both and persist advancement. No Level prerequisite without further approval.
31. **Interface.** Show current/next Prestige, owned and required copies and Nectar, current/projected bonuses, upcoming P3/P6 changes and maximum state.
32. **Acceptance.** Verify one playable instance, hero-specific quantities, all six stages, configured duplicate and Nectar costs, compounding, P3/P6 changes, retention of other investments, failure isolation, restart persistence for copies and Prestige, and passing automation.

## Build 6.3 — Ability progression · awaiting approval

33. **Tracks.** Catalyst, Passive I, Passive II and Climax each advance independently from 1 to 32. No Basic upgrade track.
34. **Growth.** Author continuous growth and discrete changes independently within modular effects. Support damage/healing coefficients, shields, flat values, percentage modifiers, durations, cooldowns, resource costs, target counts, trigger thresholds, activation conditions, statuses and additional or replacement effects. No universal damage multiplier.
35. **Milestones.** Levels 8, 16, 24 and 32 allow quantitative or qualitative changes. Illustrative fixture options include adding a debuff, extending a buff, reducing energy, adding a target, changing a passive trigger or introducing an effect. These are not canonical abilities. Supply representative fixtures.
36. **Materials.** Centralize configurable Drachma costs, distinct stackable ability materials and material-gated milestones. Clearly mark provisional development names, rarity distribution, quantities and cost coefficients. Keep separate from Nectar and Milestone-Makers.
37. **Resolution.** Start from immutable definitions, then individual Ability Level growth, reached ability milestones, reached Prestige modifications, future skins, future team synergy and applicable temporary effects in that order. Document overlapping patch precedence, retain changes from every source unless explicitly replaced and never mutate shared definitions.
38. **Future Climax.** Shared energy remains for now. Avoid assuming standard energy for every track. Preserve room for elapsed time, damage dealt or received, healing performed, statuses applied or removed, ally/enemy defeat, personal resources or compound conditions. Do not implement these resources in Build 6.
39. **Transactions.** Offer single, multiple, next milestone and maximum affordable with cost previews and before/after descriptions. Atomically validate ownership, ability identity, current/target Level, resources and maximum. Persist success.
40. **Interface.** Show all four tracks, current/max levels, resolved descriptions, next changes, upcoming milestone and effect preview, costs, owned materials and maximum state. Distinguish Prestige and Ability Level modifications.
41. **Acceptance.** Verify independence, Level 32 limit, numerical growth, milestones, combined Prestige and Level effects, immutability, upgraded combat behavior, failure isolation, restart persistence and passing automated tests.

## Build 6.4 — Progression diagnostics and integration · awaiting approval

42. **Developer tools.** Keep separate from player management. Set any owned hero's Level 1–112, Prestige 0–6 and each Ability Level 1–32. Grant and remove Drachma, each Milestone-Maker, Nectar, ability materials and hero-specific copies. Reset an individual hero or test resource pool. Preview total costs between arbitrary levels. Inspect permanent/effective stats, cap contributions and resolved abilities with modification sources. Overrides may bypass costs while respecting ranges and save integrity.
43. **Comparisons.** Compare rarities, Levels, Prestige and Ability Levels. Separate raw budgets where available from actual resolved stats. Include uncapped and capped values. Budgets cannot predict exact combat performance.
44. **Reproducible balance scenarios.** Cover Level 1 P0 and Level 25 P0 across all rarities, Level 1 P6 Epic against Level 1 P0 Unique, Level 25 P6 Common against uninvested higher tiers and full investment across rarities. Exercise high DEF/RES, high HP/SPD, extreme ACC/EVA/TEN, combined milestones and Prestige, and ability/Prestige interactions. Evaluate against design goals. Report surprises without silently retuning. Do not claim full balance while enemy ability automation is incomplete.
45. **Saves.** Migrate only when necessary. Preserve profiles, ownership, Level, Prestige, Ability Levels, party, other data, backups and corruption recovery. Safely default new material and duplicate records. Never silently delete incompatible data. Test save/load across all systems.
46. **Regression.** Verify hub navigation, collection, hero inspection, party configuration, inventory inspection, combat initialization, basics, Catalyst, passives, Climax, targeting, healing, shielding, HP and shield displays, temporary modifiers, victory, defeat, hub return and persistence. Combat effects must never become permanent.
47. **Documentation.** Maintain architecture, calculation order, cap formulas, budget methodology, Level costs, milestone and Prestige requirements, ability resolution order, materials, schema changes, tool and automated test instructions, limitations, provisional values and deferred features. Clearly identify implementation status.

## III. Exclusions throughout Build 6

No equipment acquisition, upgrades or combat modifiers beyond extension points. No shops, summoning, gacha, campaigns, battle rewards, Dojo, Tower Trials, crafting, recycling, rarity conversion, skin acquisition, team synergy, relationship progression, CG unlocking, production artwork or final UI overhaul. No enemy automatic ability activation, character-specific Climax resources, TEN fatigue or final economy or hero balancing. Extension points grant no additional scope.

## IV. Delivery and approval

Each subdivision must provide (1) implemented summary, (2) changed files, (3) formulas and configuration changes, (4) assumptions and provisional tuning, (5) save impact, (6) automated results, (7) limitations, (8) beginner manual steps, (9) concise acceptance checklist and (10) a reviewable pull request. Stop after the authorized subdivision. Wait for explicit approval before continuing or merging.
