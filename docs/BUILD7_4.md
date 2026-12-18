# Ruuniverse Rumble · Combined Build 7.4

[Original specification](BUILD7_SPECIFICATION.md) · [Generation and original roll ranges](BUILD7_0.md) · [All test commands](../DESIGN.md)

The developer approved 7.1–7.4 together. All four subdivisions extend 7.0. The prices, growth values, materials and special effects below are provisional examples. No loot system, shop, crafting, set bonus or final item art is included.

**Back up your user data before testing.** From DEV · Profile choose Open folder, close the game and copy the folder somewhere safe. Saves are immediate. Use only the new version once you upgrade equipment. The old 7.0 validator may treat upgraded gear as invalid and restore an older backup.

Extract the entire preview ZIP to a new folder. Keep Rumble.pck next to Rumble.exe on Windows or Rumble.x86_64 on Linux. For source, import project.godot in Godot 4.7.2 and press F5.

## 7.1 · Put an item on a party member

1. If you already have the 7.0 samples, keep them. Otherwise choose **DEV · Profile → Add test gear** once. Return to the hub. **Party** controls who fights. **Heroes** controls what they wear.
2. Open **Heroes → Tank → Equipment**. Select **Weapon**, open the wide dropdown below the six slots and select **Test Edge**. Scroll the comparison down to see current and projected stats. Click **Equip**. Return to Overview, then Party, and compare ATK. A fresh starter Tank with only the seeded Edge goes from 17 to 19 ATK.
3. Select Weapon again. Compare both Test Focus items by their short identifiers and different MAG rolls. Sort by name, rarity, level or unassigned first. Filter by MAG and then return to All attributes. Replace Edge with Focus. The projected ATK should lose the old Edge contribution.
4. Open Striker's Weapon slot. Choose the exact Focus held by Tank. Click Transfer and cancel. Check Tank still has it. Repeat and confirm. The previous owner’s slot clears and any replaced item becomes free. Click Unequip to free the transferred item.
5. Inspect **Inventory → Unique equipment**. Compare the item suffix, slot, owner, level and detailed values. Reopen the game. Assignment and all original rolls should survive.

![Six slots and replacement comparison](screenshots/74-equipment.png)

[Inventory with assignments](screenshots/74-items.png)

The hero slot map is the only assignment authority. Full instance keys are used for mutations, with a six-character prefix to distinguish copies on cards. Slot, ownership, unlock and optional authored ID, archetype or rarity lists are checked without blanket restrictions. Transfers verify the expected source owner. Every change commits a validated private candidate through Profile. Legacy generic items remain inspectable and supply no stats.

For each stat compute intrinsic growth, milestones and Prestige as in Build 6. Then compute (intrinsic + flat + percentage points) × (1 + summed relative bonuses) × any explicitly authored independent factors. Percentage points are fractional. For example +2 points adds 0.02 to CRIT. The optional definition stacking map uses multiply for independent factors. Add temporary flats to the uncapped permanent result, apply summed temporary percentages, then constrain once. Management displays the constrained permanent projection. Combat always starts with its uncapped counterpart. Permanent gear HP enters the unchanged SPD normalization of uncapped HP divided by the intrinsic progression multiplier minus fixed HP growth. Temporary shields and HP buffs do not enter this normalization. Shield capacity stays at three times effective maximum HP.

## 7.2 · Upgrade a selected item

Choose an equipped or free Level 1 Test Edge and click **Upgrade item → Milestone**. Without resources the button should be disabled. Get **DEV · Profile → Test resources** and repeat. This also funds other test tracks. Level 6 costs 56 Drachma, five test gear parts and one test gear seal. The Edge primary rises from 2 to 2.7 ATK. Try +1, a typed destination followed by Enter, and Max affordable. Purchase the selected target. Check the new values in Overview, transfer the item and reopen the game. Level 24 is the maximum.

![Upgrade preview](screenshots/74-upgrade.png)

| Rarity | Base Drachma | Step growth |
| --- | ---: | ---: |
| Common | 10 | 5% |
| Uncommon | 15 | 6% |
| Rare | 20 | 7% |
| Epic | 30 | 8% |
| Legendary | 45 | 9% |
| Unique | 60 | 10% |

For every destination level n, charge round(base × (1 + rate)^(n − 2)) plus ceil(n / 6) parts. Levels 6, 12, 18 and 24 require respectively 1, 2, 3 and 4 extra seals. Sum individual rounded steps and every crossed gate. Requote at purchase and use the shared resource check and deduction path. No hero level prerequisite.

Derive every line from its original value × (1 + rate × (level − 1) + reached bonuses). Primary flat, relative and point growth rates are 5%, 3% and 2.5%. Secondary rates are 2.5%, 2% and 1.5%. Focus primary MAG overrides the flat rate to 6.5%. Levels 6, 18 and 24 add 0.10, 0.15 and 0.25 to the factor. Level 12 adds 0.01 per subsequent level. Rules can filter by group or stat and include a predefined extra line. There are no randomized milestone unlocks or rerolls.

## 7.3 · Verify equipment effects

Put Test Stride and Test Beacon on the same active hero. Enter Combat Arena and click their inspection button immediately. First light grants 20 shield for up to eight battle seconds. Ward grants +4 RES while shielded at Level 1. Resume and inspect again after the shield breaks or expires. Ward should be inactive unless another shield is present. Unequip Stride and retry in a fresh arena. The opening shield should disappear.

| Fixture | Authored behavior |
| --- | --- |
| Beacon | Ward gains 0.1 RES per level above 1 until Level 12 sets it to 7 |
| Coat | Below 50% HP gain 15 AGR. Threshold becomes 60% at Level 18. Taking HP damage adds 1 DEF for 2s with a 4s cooldown |
| Hood | Below 50% HP receive 25% more healing. Effective healing triggers +10% RES for 3s with a 4s cooldown |
| Grips | Critical hits grant +15% SPD for 3s with a 4s cooldown. Level 6 changes duration to 4s and Level 24 changes cooldown to 3s |
| Edge | Dealing HP damage grants 1 ATK for 4s, two stacks, 3s cooldown |
| Focus | Status application on wearer attempts −5% SPD against an enemy for 2s, unique Chill group, 5s cooldown. Enemy defeat gives 2 MAG for 5s |
| Stride | First light grants the opening shield described above |

The battle queue uses the existing start, dealt, received, critical, healed, applied and defeat events. Reactions fire at most once per originating action and use the battle clock. Each trigger has a source instance and effect key. Timed statuses use the existing refresh, limited stack, ignore, replace and target-wide unique-group policies. Shield and low-HP conditions are recomputed from live vitals. Healing bonuses apply before rounding and clamping to missing HP. Combat inspection separates active traits from permanent stats. No live effects, timers or cooldowns enter saves. Complex scripting, set interactions and arbitrary condition trees remain unsupported.

## 7.4 · Diagnostics and verification

- **DEV · Profile → Equipment lab** combines optional definition, slot and rarity filters. Pick a seed, click Generate and compare original and upgraded rolls. Repeating a seed and pool gives new IDs with reproducible rolls. Change Level or remove a free test item. Equipped items must first be unequipped.
- **DEV · Profile → Progression lab** compares intrinsic, unequipped capped, equipped raw and permanent stats with per-item contributions. Use its resource selector for individual parts, seals and Drachma. Enter from the arena via **DEV** for active equipment and effective stats. Edits in combat rebuild the encounter on exit.
- [Equipment lab screenshot](screenshots/74-lab.png). Developer changes bypass costs and still validate ownership and saves.

### Configuration and changed files

| Files | Purpose |
| --- | --- |
| data/equipment.gd, gear_rules.gd, economy.gd | Definition overrides, requirements, price pairs, dedicated placeholder materials, growth, gates and trait templates |
| data/owned.gd, stat_resolver.gd | Detached equipped records, permanent and effective breakdowns |
| player/gear_actions.gd, profile.gd, schema.gd, upgrades.gd, equipment_generator.gd | Atomic assignments, resource quotes, save validation, source-independent grants and hero previews |
| combat/fighter.gd, battle.gd | Conditional effects, stacking, healing and passive queue integration |
| ui/hero_page.gd, gear_view.gd, inventory.gd, inspection.gd | Slots, selection, comparisons, upgrade flow and readable effects |
| player/dev_panel.gd, ui/gear_lab.gd, ui/diagnostics.gd | Separate generation, inspection and comparison tools |
| tests/gear_integration.gd, management.gd, outcomes.gd | New combined suite and updated assertions for previously read-only equipment |

Schema 2 retains ownership keys, acquisition metadata, original gear_rolls, effects and reserved metadata. Reached gates derive from level. Upgrade count equals level minus one. Definition references and slot uniqueness are validated. Materials use inventory.stacks with test-gear-part and test-gear-seal. No migration or automatic grants. Keep stable IDs and preserve archived files on invalid data. Profile.grant_gear accepts eligible definitions, seed and source. Future callers can reuse it without adding acquisition logic to combat. No production balance or downgrade support is claimed.

### Acceptance checklist

- [ ] 7.1 — Equip all six slots, compare, replace, cancel and confirm transfer, unequip and restart.
- [ ] 7.2 — Check shortfalls, deductions, gates, previews, retained rolls and maximum level.
- [ ] 7.3 — Verify start, shield, low HP and timed effects, cooldowns, expiration and removal.
- [ ] 7.4 — Inspect the labs, retry combat, return to hub and reopen both old and upgraded saves.

Run the [full suite](../DESIGN.md) after importing fonts. The focused command is **godot --headless -s tests/gear_integration.gd**. It uses temporary profiles. Rerun it to reproduce bare and fully geared comparisons, P0 versus P6, Common plus Unique gear, combined modifiers, defense, speed and chance cap stress tests, AGR targeting, shields, transfers, maximum gear and combat effects. The tests found no unexpected balance-rule deviations. High HP gear can lower the speed threshold by design. Enemy ability automation remains incomplete, so these checks do not establish final combat balance.

Godot 4.7.2 passed all 14 suites with zero failures, including 117 combined checks and 1,727 generation checks. The other suites covered combat, presentation, systems, observability, persistence, loop, vitals, management, stat resolution, hero progression, outcomes and visual behavior. Source launch and both exports passed. Linux process tests covered new, legacy, damaged and future profiles plus reopening original 7.0 gear and upgraded assigned equipment twice each. Windows runtime still needs manual review.
