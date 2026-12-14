# Pre-Build 6 combat and progression audit

**Baseline** — Build 5, main commit `ce9f9ca`. This is a source review. Values below describe the running prototype, without proposing new balance rules.

**Readiness finding** — The profile already stores Level, Prestige and four ability levels. Heroes and Party display them. Raising those fields alone changes no combat numbers. The missing step is translating saved progression into effective stats or ability changes. That translation has no approved formula yet.

## Implemented statistics

[Hero definitions](../data/roster.gd) supply the base values. [Fighter](../combat/fighter.gd) recalculates each of the twelve stats using the same rule.

`effective = (base + sum of flat amounts) × (1 + sum of percentages)`

A percentage of 0.15 means +15%. Current HP, shields, initiative and energy are separate combat resources. Only maximum HP and SPD receive specific rounding or floors when stats are recalculated.

| Stat | Default in the roster factory | Actual use |
|---|---|---|
| HP · maximum health | Required per hero | Round to nearest integer, minimum 1. Sets starting health, healing limit, HP fractions and shield cap. |
| ATK · attack | Required per hero | Default scaling stat for physical damage and most other effects, including shields and damage over time if scaled. |
| MAG · magic | Initial ATK | Default scaling stat for magical damage, healing and healing over time. |
| DEF · defense | Required per hero | Subtracted from physical damage after critical multiplication. |
| RES · resistance | Initial DEF | Subtracted from magical damage after critical multiplication. |
| SPD · speed | Required per hero | Minimum 0.01. Adds this many initiative points per battle second. |
| CRIT · critical chance | 0 | Chance of a critical after a successful direct hit. |
| CDMG · critical damage | 1.5 | Total critical multiplier, so 1.5 means 150% of the rounded attack amount before mitigation. |
| ACC · accuracy | 1 | Starting term in direct hit probability. |
| EVA · evasion | 0 | Subtracted from the attacker's ACC. There is no second dodge roll. |
| TEN · tenacity | 0 | Chance to reject an individual effect explicitly marked harmful. |
| AGR · aggro | 10 | Highest effective value wins default targeting. No accumulated threat from damage or healing. |

### Base values before combat effects

IDs identify definitions even when heroes move between slots. Probability values below are fractions. MAG and RES copy ATK and DEF when the definition is built. Later changes to ATK or DEF do not propagate to MAG or RES.

| Hero | ID | HP | ATK | MAG | DEF | RES | SPD | CRIT | CDMG | ACC | EVA | TEN | AGR |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Tank | demo_a1 | 280 | 17 | 17 | 8 | 8 | 33 | 0 | 1.5 | 1 | 0 | 0 | 10 |
| Striker | demo_a2 | 215 | 16 | 16 | 5 | 5 | 48 | 0 | 1.5 | 1 | 0 | 0 | 10 |
| Mage | demo_a3 | 235 | 22 | 22 | 6 | 6 | 36 | 0 | 1.5 | 1 | 0 | 0 | 10 |
| Healer | demo_b1 | 290 | 18 | 18 | 8 | 8 | 34 | 0 | 1.5 | 1 | 0 | 0 | 10 |
| Support | demo_b2 | 220 | 17 | 17 | 5 | 5 | 46 | 0 | 1.5 | 1 | 0 | 0 | 10 |
| Assassin | demo_b3 | 240 | 22 | 22 | 6 | 6 | 37 | 0 | 1.5 | 1 | 0 | 0 | 10 |

## Implemented combat calculations

[Battle.apply, hurt, heal and advance](../combat/battle.gd) execute effects in definition order. Godot's `roundi` rounds to the nearest integer with halfway cases away from zero. The default battle seed is 42. Rolls at or below 0 fail and those at or above 1 succeed without drawing a random number. Otherwise success requires a random fraction below the chance.

1. **Resistance.** Skip defeated targets. For each effect marked `harmful`, roll the target's TEN before applying it. Burn and slow are marked. Ordinary physical and magical hits are unmarked. A miss on one damage effect does not cancel a separate burn or slow.
2. **Effect amount.** Compute `roundi(flat amount + source stat × scale)`. Both amount and scale default to zero. An explicit `scaling` key overrides the stat in the table. Plain `stat` effects retain their original flat and percentage fields instead of using this rounded amount.
3. **Direct hit.** Physical and magical effects roll `ACC − target EVA + accuracy bonus` with default bonus 0. On success, roll CRIT. Use CDMG on a critical and 1 otherwise. No starter hero naturally misses, evades, crits or resists with unmodified stats.
4. **Damage.** Compute `max(1, roundi(rounded amount × critical multiplier − target mitigation stat × 1.0))`. The minimum and mitigation factor are battle settings. Physical uses DEF and magical uses RES. The Mage has a 1× magical basic. Other basics use 1× physical. Striker's Pulse against Healer gives `roundi(16 × 1.8) − 8 = 21` before shields.
5. **Absorption and HP.** Consume shield layers oldest first. Subtract at most the remaining HP from health. A fully blocked hit can deal 0 HP damage despite the damage minimum. Only positive HP loss queues dealt, received and threshold events. Zero HP stops actions, resets initiative and queues defeat reactions. A party loses when no member remains alive.
6. **Healing.** Living targets gain `clamp(rounded amount, 0, maximum HP − current HP)`. Only positive gains trigger healed. No critical, mitigation, revival or shield restoration. Restore uses 2× MAG, or up to 36 HP at base. Renew gives 9 immediately and 6 each second for four seconds.
7. **Periodic effects.** The amount is fixed on application. Burn deals 4 each second for three seconds through the shield routine, bypassing further hit, critical, TEN and defense rolls. Healing ticks use normal healing limits. First tick follows one interval. A tick at the exact end runs before expiration.

### Stacking and maximum HP

- Each recalculation starts from the definition. All matching flat modifiers add before all matching percentages, which also add together. Concurrent +15% haste and −12% slow give 1.03× speed. Fractions survive for non-HP stats. There is no general upper stat cap or defense floor.
- Matching requires the same source (side, slot and skill ID for battle effects) and effect ID. ID defaults to the stat key or effect type. Default limit is one. At the limit, refresh replaces the oldest match and restarts timing, while `ignore` rejects the incoming effect. Different sources or IDs can coexist. Replacement bypasses normal expiration callbacks.
- Missing duration means indefinite. The default tick interval is one second. Explicit durations and intervals have a 0.01 second floor. Normal expiration and explicit removal recalculate stats and may run an expiration effect.
- Fighters start at full effective HP. Later maximum increases grant no immediate healing. Decreases clamp current HP without firing damage events. Shield capacity is `floor(effective maximum HP × 3.0)` from `SHIELD_CAP_MULTIPLIER`. Excess is discarded. Refresh frees the replaced layer's capacity first. A falling cap trims newest layers first. Increasing the cap never restores lost shielding. The demo grants fixed shield amounts independent of current HP.

## Targeting and formation

[Target selection](../combat/targets.gd) uses the skill's target specification or the hero default when empty. An effect can select its own targets. The skill must first have a valid selection. The default is one enemy with highest AGR.

- Candidates must be alive, targetable, on the requested side and in the requested zero-based slot if specified. Self can select a living caster even while untargetable. All selects every valid candidate. Random and ranked selections take distinct targets up to the requested count.
- Equal scores retain the first valid formation slot. **Assassin in A1 beats Tank in A3 on a 10–10 tie.** Bulwark adds 20 AGR to Tank for eight seconds, making Tank the default target at 30 AGR. Guard break grants no AGR. Archetype, rarity and visual depth confer no priority.
- Lowest current HP and lowest HP fraction are different rules. Assassin's Execute uses current HP, while Ambush and Healer's Restore use current HP divided by maximum HP on their respective target sides. Highest or lowest named stat and nearest are also supported.
- Nearest compares squared distance between logical points `(side × 10, slot)`. On-screen movement never changes targeting. The save currently requires three different unlocked instances. A1 is forward and A2/A3 are rear positions.

## Initiative, energy and abilities

- Living fighters start at zero initiative. Gain `SPD × elapsed battle seconds`. At constant speed the first basic takes `100 / SPD` seconds. At 100, reset to zero before checking eligibility. No overflow carries. Direct initiative effects clamp to 0–99.999. Pause stops advancement. The UI offers 0.5×, 1×, 2× and 4×.
- The simulation steps to the next tick, expiry or initiative threshold, using a tolerance of 0.0000001 seconds. Timed effects precede basics. Simultaneous basics resolve sequentially in party then slot order, player side first. A defeated fighter can lose a pending turn.
- Energy starts at 0 before start passives. Gift gives Healer 5 and Inspire gives the whole allied side 5. Every activated basic grants 20 up to 100 before damage rolls, even on a miss or block. Energy effects clamp to 0–100. Taking damage gives no automatic energy.
- The player manually activates Catalyst and Climax without spending initiative. Catalyst costs 40 for Striker, Healer and Support, or 60 for Tank, Mage and Assassin. Climax costs 100 with a six-second cooldown. Other demo cooldowns are zero. Both skills spend the same energy pool. Enemies use automatic basics and passives without automatic special casting.
- Eligibility checks life, energy, cooldown by skill ID and any required status or HP fraction. Manual casts also require a running battle, no silence and a valid target. Cost and cooldown apply once selected, before effects. Silence only gates manual casting.
- Passives check slot I then II on queued events. Each slot can fire once per reaction queue resolution. Current triggers include battle start, manual activation, ally or enemy defeat, and crossing from above 35% HP to 35% or lower while alive. A low starting value alone does not trigger that crossing.

## Saved progression and Build 6 boundaries

[Schema 2](../player/schema.gd) stores each record under `heroes[instance_id]`. [Profile.owned_copy](../player/profile.gd) creates detached copies for management previews and the saved party. Combat effects and resources stay local to the battle.

| Saved field | Starter value and validation | Implemented effect today |
|---|---|---|
| `level` | 1, whole number ≥1 | Display, sort and filter. No stat growth. |
| `prestige` | 0, whole number ≥0 | Display only. No percentage bonus or unlock. |
| `ability_levels` | Exactly `catalyst`, `passive1`, `passive2`, `climax`. Each starts at 1 and must be a whole number ≥1. | Resolved skill carries the level for inspection. No effect scaling or milestone changes. Basic has no saved level. |

The numeric validation maximum of 2⁵³−1 protects JSON precision. No gameplay ceiling is defined. Equipment references, selected skin and ownership metadata are also saved. Gear attributes and skins currently supply no combat bonuses.

### Existing extension points and limitations

- [Owned.resolve](../data/owned.gd) copies a replacement or base skill, assigns its level, then merges a patch with overriding keys. Fighter accepts an initial modifier list. The profile path leaves modifiers, replacements and patches empty. Management previews construct a fighter without firing battle-start passives.
- The demo growth dictionary contains HP 5 and ATK 1. No runtime calculation reads it. [Ability templates](../data/abilities.gd) start with empty milestone maps. No upgrade transaction, material expenditure, duplicate conversion or progression reward is wired into the loop.
- Direct mitigation is flat, many effects use fixed amounts, and percentage modifiers share one additive pool. Extra DEF can push hits to the minimum. Increasing SPD raises basic frequency and energy income together. Increasing HP also raises shield capacity and changes fraction-based targets. Stat changes can therefore affect several systems at once.
- **Planned only.** The [roadmap](../ROADMAP.md) describes fixed level gains, material milestones, duplicate-based Prestige, gear modifiers and four independently upgradeable abilities. Growth values, stacking between progression sources, costs, caps, unlocks and milestone effects remain design decisions. This audit assigns none of them.
