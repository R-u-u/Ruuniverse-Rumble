# Build 6.0 — Stat resolution and progression architecture

**Scope.** Existing saved Levels and Prestige now affect stats in Heroes, Party and the arena. A fresh starter profile still plays like Build 5. There are no purchase buttons, developer progression controls or new resources. [The specification](BUILD6_SPECIFICATION.md) records all five stages. Sections 18–47 are future work requiring separate approvals. [The readiness audit](PROGRESSION_READINESS.md) describes the earlier Build 5 baseline.

## Acceptance guide

### Normal download

1. Close any earlier build. Extract the entire ZIP into its own folder, leaving Rumble.pck beside the program. Open Rumble.exe on Windows or Rumble.x86_64 on Linux. On Linux enable execution in file properties if needed.
2. Check your usual profile name, currencies and formation. Open **Heroes** and select Tank. At Level 1 P0 expect 280 HP, 17 ATK, 17 MAG, 8 DEF, 8 RES, 33 SPD and 10 AGR. Compare the same hero in **Party**. No upgrade or spending controls should appear.
3. Enter **Combat Arena**. Select the same deployed hero to inspect stats. If Tank is in reserve you can check another active hero instead. Compare maximum HP and the twelve stats before temporary effects. Current HP and energy can change during battle. Try pause, speed changes, restart and returning to the hub.
4. For targeting, put Assassin in A1 and Tank in A3 with any other starter in A2. Save, enter the arena and watch the first enemy hit. Equal AGR favors A1. Use Tank's Bulwark at 100 energy. Tank gains 20 AGR and living allies receive shields. Check the blue strips and shield counts. Leave and re-enter. No temporary values should carry over. Restore your original formation if changed.

### See a progressed hero without editing a save

The normal build intentionally has no way to buy levels. The optional test below uses a disposable profile from the **source branch**. Desktop exports omit test scripts.

1. On GitHub choose the build-6-0-stat-resolution branch, then **Code → Download ZIP**. Extract it. Use Godot 4.7.2 standard. In the folder containing project.godot, open a terminal. On Windows, right-click the folder background and choose **Open in Terminal**.
2. Run the following command. If Godot is not on your command path, replace `godot` with your executable's path. In Windows PowerShell use `& "C:\path\to\Godot.exe"` followed by the same arguments.

```sh
godot -s tests/stat_resolution.gd -- --preview
```

3. Confirm the hub says **Stat test**. Open Heroes, Party and Combat Arena. The A1 Tank should read Level 25, Prestige 1 in management, with **470 maximum HP and 48.22 ATK** in all three views. Compare to the starter above. Raw HP is 280 + 24 × 5 = 400. The two multipliers give 400 × 1.05 × 1.12 = 470.4, rounded to 470. ATK becomes 41 × 1.05 × 1.12 = 48.216, displayed to two decimals.
4. Close the test window normally to discard the fixture. Launch your usual game and check your original profile. No file copying or reset is necessary.

### Acceptance checklist

- [ ] All starter stats match the [baseline table](PROGRESSION_READINESS.md#base-values-before-combat-effects).
- [ ] A progressed Tank agrees across Heroes, Party and combat.
- [ ] Automatic checks confirm growth, all milestone boundaries and P0–P6 compounding.
- [ ] Curves are continuous and monotone. Defense responds to progression and SPD to inherent HP. Per-hero policies work.
- [ ] Temporary effects do not change permanent stats or the saved profile.
- [ ] Navigation, existing combat, shielding and save recovery remain operational. No upgrade transactions appear.

## Implementation notes

### Resolution order

The shared entry point is [StatResolver.permanent](../data/stat_resolver.gd). Pass a hero definition and either an Owned adapter or a record containing level and prestige. For a hypothetical preview, pass a detached record with the desired values. No save or battle is required. Heroes and Party already construct the same [Fighter](../combat/fighter.gd) as combat. Enemies without ownership use Level 1 P0. Preview fighters do not trigger battle-start passives.

1. Read the immutable definition. Resolve each of twelve keys using `raw = base + growth × (Level − 1)`. An absent growth entry contributes zero. Demo heroes explicitly retain +5 HP and +1 ATK. Other stats have zero fixed growth. MAG and RES remain independent after definition creation.
2. Sum reached Level bonuses at 25, 50, 75 and 100 (+5% each) and 112 (+10%). Multiply eligible raw stats by one plus this sum, then by `1.12^Prestige`. P6 gives 1.973822685184. The combined Level 112 P6 factor is about 2.566 on eligible raw stats.
3. Store uncapped permanent values and derive constraints. Equipment and skin contributions are reserved as zero. A future implementation must supply these here, once. The permanent report also includes the constrained value before temporary effects.
4. On effect changes, `effective` starts from the **uncapped** permanent value. Add temporary flats, multiply by one plus summed temporary percentages and apply the policy once to this result. Preserve source, refresh and expiry rules. Existing removable Owned modifiers still enter the fighter's effect list. Special stacking can extend this step. No recalculation runs per rendering frame.
5. Round maximum HP with Godot roundi and enforce HP ≥ 1 and SPD ≥ 0.01. Preserve fractional values elsewhere. Effective CRIT is bounded to 0–1. Shield capacity remains floor(3 × effective maximum HP). High HP carries no extra shield penalty. Flat physical and magical mitigation, ACC minus EVA, TEN checks, deterministic highest AGR and formation tie order remain intact.

`fighter.permanent.rows[key]` records base, growth, raw, milestone and Prestige amounts, combined multiplier, equipment and skin placeholders, uncapped permanent, policy and constrained permanent. `fighter.breakdown[key]` also contains temporary_flat, temporary_percent, uncapped_effective and final. The nested cap includes policy, threshold and ceiling where applicable. The snapshot reports the applied Level, Prestige and normalized HP. These are runtime values only.

### Provisional tuning and authoring

Edit [data/balance.gd](../data/balance.gd) for shared progression bounds, bonuses, rates, eligibility, curves, weights, rarity targets, floors and common combat settings. Individual hero and skill data live in [the roster](../data/roster.gd). The following tuning can be revised without changing the approved formulas.

- **Eligibility.** Both percentage categories default to HP, ATK, MAG, DEF, RES and SPD. Probability fractions, CDMG and AGR stay outside these categories to avoid automatic chance saturation, multiplier inflation and targeting shifts. Explicit growth or overrides can specialize a hero.
- **Soft caps.** Return x up to threshold T. Above it use `T + (M − T) / (1 + (M − T)/(x − T))`, algebraically equivalent to the specified curve. This avoids multiplying large excess values. The slope starts at one and gradually decreases toward zero. Soft policies require finite M > T. Malformed overrides log an error and fall back to the default policy.
- **DEF and RES.** Let F = (1 + 0.01 × (Level − 1)) × 1.12^Prestige. Use T = 12F and M = 24F. This leaves all starter defenses and ordinary test bonuses intact. Both bounds rise to allow more investment while retaining flat mitigation. Defense curve rates are independently configurable.
- **SPD.** Normalize H = uncapped permanent HP / applied HP multiplier − fixed HP growth, floored at 1. With current sources this recovers inherent Level 1 HP, so ordinary leveling and Prestige do not lower the cap. Temporary HP and shields never enter H. Let S = (1 + sensitivity) / (1 + sensitivity × H / reference HP). Defaults are sensitivity 0.5, reference HP 250, T = 64S and M = 100S. This leaves starter speeds unchanged while reducing both bounds for naturally durable heroes. Sensitivity zero disables the HP relationship.
- **Other stats.** HP, ATK, MAG, AGR, CDMG, ACC, EVA and TEN default to uncapped. ACC and EVA can offset one another before probability saturation. The battle roll safely handles chances outside 0–1. TEN supports a custom curve. Battle.resisted is the extension point for future resistance behavior. No fatigue, cooldown or reduction exists.

The optional last two roster factory arguments are growth and progression. Use internal stat keys. This synthetic example shows the data shape only.

```gdscript
var growth = {"hp": 2.5, "mag": 0.75}
var progression = {
    "milestones": {25: 0.05, 50: 0.05, 75: 0.05, 100: 0.05, 112: 0.10},
    "milestone_eligible": {"speed": false},
    "prestige_eligible": {"agr": true},
    "prestige_rates": {"agr": 0.03},
    "speed_curve": {"sensitivity": 0.25},
    "caps": {
        "acc": {"policy": "hard", "ceiling": 1.1},
        "eva": {"policy": "none"},
        "ten": {"policy": "soft", "threshold": 0.4, "ceiling": 0.85}
    }
}
```

An explicit milestone map replaces the complete default schedule. Eligibility and rates override individual stats. A fixed per-stat cap replaces any computed curve for that key. Each ability definition reserves growth, milestones and prestige_modifications. They do not yet change ability behavior. Existing detached replacements and patches remain available.

### Budget validation and limitations

[StatBudget.validate](../data/stat_budget.gd) sums each base stat times its weight and separately sums per-level growth times the same weights. It reports actuals, targets, signed gaps and validity within a provisional ±10% on both measures. Weights per internal unit are HP 0.1, ATK 1, MAG 0.8, DEF 2, RES 2, SPD 1.2, CRIT 100, CDMG 10, ACC 15, EVA 120, TEN 50 and AGR 0.2. One percentage point of CRIT contributes 1 unit. The weighting distinguishes bulk HP, per-hit mitigation, action frequency and fractional probabilities. It is a starting heuristic without empirical calibration. It never edits a definition or feeds into combat.

| Existing fixture | Base / target | Growth / target |
|---|---:|---:|
| Tank | 162.2 / 135 | 1.5 / 1.7 |
| Striker | 159.9 / 115 | 1.5 / 1.3 |
| Mage | 162.3 / 160 | 1.5 / 2.3 |
| Healer | 166.2 / 135 | 1.5 / 1.7 |
| Support | 159.8 / 115 | 1.5 / 1.3 |
| Assassin | 164.0 / 160 | 1.5 / 2.3 |

All six miss at least the growth tolerance. No roster or previous test values were rebalanced. There are no Common, Legendary or Unique demo definitions. Epic versus Unique outcomes remain unverified. Budgets cannot predict combat performance, especially with manual player abilities and no enemy special automation.

### Save compatibility and tests

Schema 2, save paths, backups and recovery are unchanged. Stat calculation reads existing records. Previously stored values beyond the new ranges are preserved. Calculations use Level 1–112 and Prestige 0–6 and inspection discloses a mismatch. This covers the Build 5 stress fixture with Level 121 and P7. Ability levels remain stored metadata pending 6.3. No new resources or migration.

Run `godot --headless -s tests/stat_resolution.gd` for the new checks and printed budget report. Use [the full regression instructions](../DESIGN.md#automated-checks) for all suites. The report's budget deviations are authoring findings, independent of test failures.

**Verification on Godot 4.7.2.** All nine suites passed. Combat and presentation reported zero failures. The counted suites passed 99 systems, 87 observability, 75 persistence, 75 gameplay loop, 510 vitals, 1,063 management and 1,180 stat checks. The normal and isolated preview startup checks passed. Both x64 ZIPs passed integrity checks. Linux passed headless startup and six separate launches covering profile creation, reopening, current data, migration, recovery and protection of newer saves. Windows execution and developer acceptance remain pending.

**Changed files.** Added data/balance.gd, data/stat_resolver.gd, data/stat_budget.gd, tests/stat_resolution.gd and their Godot UIDs. Updated data/roster.gd, data/abilities.gd, combat/fighter.gd and combat/battle.gd. Updated arena/actor.gd, ui/main.gd and ui/inspection.gd for shared resource limits and legacy record feedback. Documentation includes AGENTS.md, DESIGN.md, this guide, the complete specification and the unchanged pre-Build 6 audit.
