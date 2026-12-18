> Historical 7.0 instructions. For the combined release see [Build 7.4](BUILD7_4.md).

# Build 7.0 · Equipment definitions, instances and generation

[Complete Build 7 brief](BUILD7_SPECIFICATION.md) · [Design and headless commands](../DESIGN.md)

Only 7.0 is active. Test gear lives in the existing inventory. The developer grant is the only acquisition path. Nothing changes hero stats or combat. Assignment and stat integration (7.1), progression (7.2), effects (7.3) and broader tools (7.4) each require approval.

## Try it

1. Close older versions. Use a test profile or back up the game’s user data folder first. Developer grants save immediately. To locate the folder, open **DEV · Profile → Open folder**. Close the game before copying files.
2. Extract the entire Build 7.0 ZIP into a new folder. Leave Rumble.pck beside Rumble.exe on Windows or Rumble.x86_64 on Linux. Start that executable. From source, import project.godot in Godot 4.7.2, wait for the fonts and press F5.
3. Check your name, balances, party and inventory before changing anything. From the hub choose **DEV · Profile → Add test gear** once, then **Back to hub → Inventory**. Expect eight additional individual items. No Drachma or materials are spent.
4. Filter to **Weapon**. Select both Test Focus cards in turn. Compare the two MAG values and secondary lines. In the tested seed the MAG rolls were 4.8094 and 5.9153. Item order may change after saving. Scroll the inspection pane for longer rolls.
5. Check Test Edge for a fixed attack bonus, Test Coat for relative HP, Test Grips for CRIT percentage points and Test Beacon for the inactive effect note. Check stars and the slot filters against the table below.
6. Record both Focus rolls. Reopen Inventory and restart the game without granting more items. Verify the same values. You can compare the complete 32-character inventory keys under DEV · Profile in the snapshot. A second grant intentionally repeats the eight seeded rolls under fresh keys.
7. Compare your hero page, party and arena stats with the original values. The hero Equipment tab remains read-only. Play a battle and return to the hub. No gear drops or changes should occur.

![Test Focus in the existing Inventory screen](screenshots/equipment7.png)

### Acceptance checklist

- [ ] Existing profile, legacy items, heroes, formation and balances load intact.
- [ ] Eight new records cover six slots and six rarity tiers. Two Focus instances have distinct rolls and IDs.
- [ ] Each item's primary, secondary count and units match the tables. No secondary stat repeats.
- [ ] Repeated inspection and restarts preserve rolls. A repeat grant has fresh IDs.
- [ ] Combat, management and progression still work. No equipping, gear upgrades or active effects.
- [ ] Headless generation, persistence and previous suites report zero failures.

## Implementation and authoring

| File | Purpose |
| --- | --- |
| data/equipment.gd | Frozen catalog, six stable slot keys, generation configuration, modifier and instance validation |
| player/equipment_generator.gd | Local random stream, uniform eligible definition selection, weighted stat sampling, unique key and detached record |
| player/profile.gd | One sample batch on a private candidate, validated and written through the existing commit operation |
| player/schema.gd | Legacy and equipment validation, reference and slot checks |
| player/dev_panel.gd | Sample grant separate from ordinary gameplay |
| ui/inventory.gd | Existing card styles, rarity indicators, slot filters and read-only modifier inspection |
| tests/equipment.gd | Seeded generation, invalid data, repeated inspection, stale saves, recovery and compatibility |
| DESIGN.md, AGENTS.md and docs/ | Boundaries, full brief, test guide and screenshot |

The catalog uses the existing roster deep-freeze helper, Build 6 stat names and weights and Build 6.6 rarity colors. Hero rarity and archetype play no role. Use a stable key in FIXTURES with title, slot, rarity, stat, mode and two inclusive bounds. Equal bounds give a fixed line. Use OVERRIDES to narrow eligible stats, allow duplicate secondaries or reference an authored effect. Each definition supports a primary array, weighted pool, count range, level schedule, growth, requirements, effects, tags, set ID and art key. Empty fields reserve future authored data. A PNG at art/items/<definition-id>.png replaces the neutral icon.

Use Generator.new(seed).generate(definition_id) or from_pool(eligible_ids) on that generator. Without a seed the stream is randomized. The latter draws one uniform list entry. Pass distinct IDs for equal chances. Unknown IDs and empty pools return an empty dictionary. A successful result contains id and record. Only the caller commits it. Fresh cryptographic IDs and UTC acquisition timestamps are independent of the seeded sequence. The development grant uses seed 700 and intentionally adds Focus twice. Seed replay assumes unchanged Godot RNG, catalog order and configuration.

### Provisional tuning

| Test item | Slot | Stars | Primary |
| --- | --- | ---: | --- |
| Edge | weapon | 1 | ATK +2 |
| Hood | head | 2 | RES +1–3 |
| Coat | body | 3 | HP +3–6% relative |
| Grips | hands | 4 | CRIT +1–2.5 percentage points |
| Stride | footwear | 5 | SPD +2–5 |
| Beacon | accessory | 6 | AGR +12–25 |
| Focus ×2 | weapon | 4 | MAG +4–8 |

| Tier | Secondary count | Weighted units per flat or point roll | Relative range |
| --- | ---: | ---: | ---: |
| Common | 0–1 | 0.25–0.5 | 0.5–1% |
| Uncommon | 1 | 0.4–0.7 | 0.8–1.4% |
| Rare | 1–2 | 0.6–1 | 1.2–2% |
| Epic | 2–3 | 0.8–1.3 | 1.6–2.6% |
| Legendary | 3–4 | 1–1.6 | 2–3.2% |
| Unique | 4–5 | 1.2–2 | 2.4–4% |

The count ranges come from the brief. Primary values, budgets, weights and eligibility are test assumptions. Draw a uniform integer count, then draw each stat with probability equal to its weight divided by remaining weight. Remove the stat after selection unless duplicates are enabled. Primary stats are independent. The provisional weights are HP 4, ATK and MAG 3, DEF, RES, SPD and AGR 2, and CRIT, CDMG, ACC, EVA and TEN 1. Edge and Hood restrict this pool. No rarity automatically grants an effect.

For flat and point rolls divide each budget endpoint by Balance.WEIGHTS[stat]. Relative rolls use the independent fractional band because the equivalent flat amount depends on the wearer. Multiply bounds by 10,000 and round to integer ticks, roll uniformly including both endpoints and divide by 10,000. The default pool uses relative ATK, points for CRIT, ACC, EVA and TEN, and flat values elsewhere. CDMG remains a multiplier. For example a 0.10 relative bonus on 0.15 CRIT would mean 0.165, while 0.10 points would mean 0.25. This illustrates units only. No modifier is applied yet.

### Save contract and limits

Schema 2 remains unchanged. No migration or starter grant is needed. The existing inventory.unique dictionary key is the instance ID. The item field references the definition. Level 1 and upgrade 0 are the only generated and accepted progression state for new gear in 7.0. The future level schedule is inert. The numeric-only legacy attributes map stays empty for these records so older readers can preserve them. gear_version 1 identifies the extension. gear_rolls holds primary and secondary arrays of stat, mode and value. Source and acquired_at record origin. The effects map reserves per-instance data for authored effect references and metadata reserves future instance properties.

Only heroes[owner].equipment[slot] references an assignment. New gear starts unassigned. The validator rejects duplicate or wrong-slot references for new gear. Existing generic items retain their old rules. Missing definitions, invalid rolls or versions use the standard preserved-file and backup recovery path. A stale writer cannot partially grant a batch. Keep old definitions available or migrate them explicitly before tightening ranges, changing pools or removing IDs. The current validator checks saved rolls against the current catalog. Test generation is reproducible within the tested engine version. The sample grant has no dedicated undo. No new production art or final balance is implied.

## Verification

Run the commands in DESIGN.md starting with godot --headless --import. For the new suite alone follow import with godot --headless -s tests/equipment.gd. It uses an isolated profile.

Godot 4.7.2 passed all 13 suites with zero failures. Combat and presentation passed. Counted checks covered systems 99, observability 87, persistence 75, gameplay loop 75, vitals 510, management 1,075, stat resolution 1,180, progression 120, outcomes 131, visual 63 and equipment 1,727. The launch smoke test and both desktop exports passed. Six Linux process launches covered new, existing, migrated, recovered and protected future saves. A separate exported Linux round trip through 7.0 → 6.6 → 7.0 retained all eight records, their rolls, heroes, party and balances. Windows runtime testing remains open.
