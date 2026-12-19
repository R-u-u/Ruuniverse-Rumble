# Ruuniverse Rumble · Build 7.4

[UI review and screenshots](docs/UI_REVIEW.md) · Show short summaries by default. Keep detailed projections available on demand. Copy numbers are display labels only.

## Equipment definitions and generation

[Build 7 specification](docs/BUILD7_SPECIFICATION.md) · [Build 7.0 architecture, provisional values and tests](docs/BUILD7_0.md)

[Combined 7.1–7.4 guide, provisional formulas, screenshots and acceptance tests](docs/BUILD7_4.md)

The creative director authorized the remaining equipment patches together. Heroes → select hero → Equipment manages six slots. Inventory remains read-only. Use DEV · Profile for test items and resources. Schema 2 preserves original rolls. Back up your profile before testing and avoid reopening upgraded gear with 7.0.

## Build 6.0 · Stat resolution

[Implementation, provisional tuning and manual acceptance](docs/BUILD6_0.md) · [Full Build 6 specification](docs/BUILD6_SPECIFICATION.md) · [Historical Build 5 audit](docs/PROGRESSION_READINESS.md)

## Builds 6.1–6.5 · Progression and results

[Testing, configuration and implementation notes](docs/BUILD6_TESTING.md) · [6.5 requirements](docs/BUILD6_5_SPECIFICATION.md)

The creative director authorized 6.1 through 6.4 together with 6.5. These sections supersede the historical approval markers in earlier documents. Schema 2 remains unchanged. Heroes opens one page per instance with Overview & Level, Abilities, Prestige, Equipment and Skins. Skins remain read-only. Equipment is functional from 7.1. Use DEV · Profile → Progression lab for testing. No rewards or enemy ability automation.

Level, Prestige and ability purchases share player/upgrades.gd. Profile.upgrade recomputes the quote and writes one validated candidate. Previews and combat use the 6.0 stat resolver and data/skill_resolver.gd. data/economy.gd contains costs and resource definitions. data/demo_tracks.gd contains provisional skill examples. The new reports read transient per-fighter counters and the last 60 actual targeting decisions. They never persist combat state.

## Combat UI hotfix

See [the Build 4.1 HP and shield test guide](docs/BUILD4_1_HOTFIX.md). HP and maximum HP come directly from the fighter. The HUD and overhead displays update on vitals_changed. Shield layers share a limit of 300% of effective maximum HP, configured by SHIELD_CAP_MULTIPLIER in data/balance.gd. A cap decrease trims newest shielding first. Healing and shielding remain independent. The blue strip represents the fraction of total capacity used and leaves HP visible.

## Play

1. Extract the full ZIP. Open Godot 4 (tested with 4.7.2 standard), choose **Import** and select the extracted project.godot.
2. Open the project and press **F5**. The hub loads your existing profile. Choose **Combat Arena** to start the encounter. The examples below use Tank, Striker and Mage in that order. Blue units start on the left. Hover over a party card for stats. Green shows health, blue shows initiative and gold shows energy.
3. Watch A2 act first, just after 2 seconds. When A2 has 40 energy, click **Pulse**. Check the log for 21 damage against B1 if B1 is still alive. Alternatively, save 100 energy for Climax. Hover over either control for its requirements.
4. Try **Pause**, **Resume** and the speed buttons. Pause freezes combat and disables specials. Restart clears the log and returns to a fresh running battle at 1×.
5. Try a hands-off run at 4×. Expect defeat around 62.16 battle seconds. Restart and click specials as soon as they become available to win. The report offers Retry Battle and Return to Hub. These timings assume Level 1 P0 and unmodified abilities. Press **F8** in the editor to stop.

## Build 5 · Hub and management

Follow the [Build 5 acceptance guide](docs/BUILD5_TESTING.md). Existing Build 4 and 4.1 profiles use the same local directory and schema 2. There is no migration or new save field.

- ui/hub.tscn reads PlayerSession.profile on entry and refreshes the player, currency row and saved formation on return. Heroes, Party, Inventory and Combat Arena are registered in a scrollable two-column grid. To add an approved destination, add a title and handler to the routes dictionary and pass a fresh view to enter. Each view receives the session profile and emits return_requested. DEV · Profile remains separate. Recovery warnings stay on the hub.
- ui/screen.gd provides shared control styling and a currency row driven by Schema.MONEY. ui/management.gd supplies Back to hub, Escape, confirmations, filters, selectable cards, empty messages and separate scrolling regions for lists and details. Each visit builds one card per record. Selection and filtering update on input, with no per-card polling. Very large collections may eventually need card recycling.
- ui/hero_browser.gd builds both rosters from a snapshot, reuses the placeholder arena dummy and marks active slots, reserves and locked records. The outline indicates the inspected instance. ui/heroes.gd derives filters from owned records. Filters intersect. Level and rarity sort highest first, archetype alphabetically, with name and instance ID breaking ties. Filtering selects the first match and never changes the party.
- ui/inspection.gd formats rarity, archetype, statistics and actions. Owned views show saved level, Prestige, the four ability levels, equipped slot references and selected skin. Basic attacks have no separate saved level. Missing gear slots and skin names are not inferred. Party inspection remains read-only. Select a Heroes card for upgrades.
- ui/inventory.gd makes distinct cards for stack counts and individual equipment IDs, even for repeated items. The two record types and any supplied unique categories are filterable. Stacks have only an identifier and count. Equipment can include name, description and category in addition to level, upgrade and numeric attributes. The viewer falls back to item IDs and displays the complete instance reference in details. The viewer cannot change items. Validated upgrades consume materials.
- ui/party.gd edits an ordered draft of owned instance IDs. Select a hero, then choose a slot. A reserve replaces its occupant. An active hero swaps with the occupant or moves to an empty slot. Remove clears a draft slot without deleting an owned record. All three positions must be filled before Save formation calls Profile.set_party. Returning with unsaved changes requires discard confirmation. Closing the application does not commit drafts.
- Profile.owned_copy returns a detached hero adapter. Heroes and Party inspection use a fresh fighter for effective statistics and resolved abilities, without starting a Battle or triggering passives. ui/inspection.gd formats both previews and live combat. Only the arena shows transient combat resources, activation times and effects.
- ui/main.tscn remains the single arena scene. Each entry uses the saved party and existing opponents. Abandon to hub exits immediately. After the last animation, victory or defeat opens the results screen. The hub disables and frees the outgoing scene, including its local simulation and visual effects. There is no battle save, reward or encounter selection.
- The formation is still three positions. A1 is forward, A2 is upper rear and A3 is lower rear. This is a provisional interface and does not add progression or other hub services.

## Persistent player state

See [the ten manual acceptance tests](docs/BUILD4_TESTING.md) and [a complete example save](docs/samples/example-v2.json). The developer-only panel pauses the arena. Saving hero progression, applying a party, loading a profile or resetting starts a fresh battle on return. Other edits resume the existing battle. Dropdowns are pending until Apply party. The snapshot updates when opened or after an operation.

### Ownership and boundaries

- The PlayerSession autoload in player/session.gd owns one local Profile independently of scenes. Use PlayerSession.profile from game services. Script-based tests inject a profile in an isolated directory. The combat simulation has no file access.
- player/schema.gd supplies the starter fixture and validates data. One local random 128-bit profile ID, UTC timestamps and elapsed session milliseconds are stored. Time includes pauses and developer inspection. No offline time is counted. A normal shutdown or successful change records time since the last save.
- The six disposable definitions remain immutable in data/roster.gd. The heroes dictionary keys are stable instance IDs scoped to this profile. Multiple keys may refer to the same definition. Starter keys are deterministic. Each record stores definition ID, level, Prestige, ability levels, equipment references, skin, unlock flag, acquisition time and source. Profile.acquire routes later copies to the matching stack. Existing records are preserved.
- The ordered party array holds distinct unlocked instance IDs. Index zero is formation slot A1. The validator currently requires three. For five, configure PARTY_SIZE, migrate existing three-slot selections and extend the development controls and HUD. The storage model already accepts an ordered list. A transient read-only template view supplies the A-slot label so a player Healer and enemy Healer have distinct labels. Combat gets fresh Owned adapters and Fighters. Damage, active effects and resource meters never enter the profile.
- Currency fixtures start at zero. Use balance, affordable, credit and debit. Transactions require a known currency and a positive integer. Counts and balances are limited to 2^53−1 for JSON number safety. Inventory uses count_stack, add_stack and remove_stack, plus add_unique, unique_item, unique_ids and remove_unique. Use unique_ids(item).size() for unique counts. Only explicit metadata is stored. No gear effects or rolls are applied. campaign remains empty.

### Save protocol

The local file is user://profile.json. A candidate is copied, validated and serialized as readable JSON. Successful commits replace the in-memory state only after the disk write succeeds. Call snapshot() to read an independent copy. Avoid touching the internal dictionary. The writer checks the loaded file fingerprint, stages and verifies each file beside its destination, rotates the previous valid primary to profile.json.bak and renames the staged primary into place. A failed staging operation leaves the primary intact. Temporary files are never loaded as profiles.

On first launch both files must be absent for automatic starter creation. If the primary is missing or invalid and a valid backup exists, the game restores the backup. Existing invalid bytes are copied to a unique .preserved-… file first. A newer primary schema, unreadable file or lack of any valid recovery copy puts the profile in protected mode. The panel displays a diagnostic and shows temporary or last-loaded data. Reload after restoring files, or explicitly confirm a reset to archive existing files and start over. Archived files are retained until manually removed.

Schema 2 is the first shipped persistent format. The synthetic schema 1 example uses playtime_seconds. The decoder converts it to playtime_ms, validates the entire result and preserves the previous valid version during migration. Add future migrations one version at a time in Schema.decode and test older fixtures. Future schema numbers must never be downgraded automatically.

This is a local single-writer design. The fingerprint check detects intervening changes but does not lock concurrent processes. Use one game instance at a time. Validation cannot detect every semantically valid edit or guarantee recovery from device failure. A forced termination may lose playtime since the most recent commit.

## Build 3.1 · Combat inspection

Select any hero above the arena, including opponents, to pause and inspect them. Switch heroes without closing the panel. Close, press Escape or select the same hero again to restore the previous pause state. Restart starts a fresh battle. This panel only reads combat data.

The panel shows all effective stats, current resources, shield capacity, five actions and active effects. CRIT, ACC, EVA and TEN are fractions. Last is the battle timestamp of a passive's most recent activation. Waiting means it has not triggered yet. An instant effect can finish before inspection. Ongoing effects show the provider, ability and time left, or Persistent if there is no expiry.

The top controls show shield capacity separately from HP. Green positive numbers indicate healing and coral negative numbers indicate HP damage. Gold passive notices last 2.5 real seconds and healing or shield notices last 2 real seconds while combat runs, even at 4×. A newer notice of the same kind replaces the previous one. Pause and scroll the log for the full sequence. Startup events are replayed into the log when the UI connects. The arena still presents hit reactions 0.30 battle seconds after resolution.

### Archetypes

In data/roster.gd, pass a primary archetype and optional subtype (use an empty string for none) after the role and before rarity. ARCHETYPES describes each primary. Subtypes are free text. Every rarity uses the same labels. Neither field affects stats, equipment, actions, targeting or combat rules.

| Primary | Function | Temporary examples |
| --- | --- | --- |
| Tank | Absorb, mitigate or redirect damage | A1 Tank (Shield) |
| Assault | Direct damage | A2 Striker (Physical), B3 Assassin (Burst) |
| Support | Healing, enhancement and sustain | B1 Healer (Healing), B2 Support (Enhancement) |
| Utility | Afflictions, disruption, resource manipulation and control | A3 Mage (Affliction) for burn and slow |
| Wildcard | Hybrid, adaptive or unconventional roles | No current example |

### Reproduce the feedback

Use 0.5× for easier observation. Times below are battle seconds. Restart between runs.

1. **Opening passives.** Immediately inspect B1 Healer. Gift and B2's Inspire give B1 five energy each. Look for both sources at 0.00s in the log and 10 starting energy.
2. **Conditional passive.** At about 4.2s, use A2 Striker's Pulse. Momentum adds five initiative. Check its gold notice, log entry and last activation time in A2's panel.
3. **Shield and healing.** Restart. Use only A1 Tank's Guard break just after the third basic, around 9.1s. Inspect A1 for 10 shield. B3 hits at 10.81s for 14 before absorption. The shield blocks 10, breaks and 4 HP is lost. B2 deals another 9 at 10.87s.
4. **Continue that run.** B1 falls through 35% HP around 13.89s. Recovery restores six HP at about 14.89, 15.89, 16.89 and 17.89s. Inspect B1 around 16.4s for the active heal and its remaining time. Switch to A1 to see the eight-point Brace shield triggered around 16.22s. Close the panel and check the four green Recovery entries for 24 HP total.

Run `godot --headless -s tests/observability.gd` for automated checks of inspection and feedback, including this shield and healing sequence at all four speeds.

## Build 3 hero model

All six heroes are disposable test fixtures. The allied Tank, Striker (physical damage) and Mage face a Healer, Support and Assassin. Both sides use basics and passives. Only the allied side has manual controls. Use DEV · Profile to place any of the six in an allied slot.

| Layer | Responsibility |
| --- | --- |
| data/roster.gd | Recursively read-only dictionaries with stable id, short title, display name, description, innate rarity (1–6), role, tags, growth, base stats, default target, visual preset and five action records. |
| data/owned.gd | One in-memory copy per owner. Reserves level (1), Prestige (0), equipment, skin, ability levels and source modifiers. Resolve Level growth and milestones, Prestige, explicit replacements and runtime patches on detached copies. |
| combat/fighter.gd | One battle only. Owns resolved abilities, effective stats, current HP, initiative, energy, cooldown timestamps and active effects. |
| combat/battle.gd | Advances combat, selects targets through combat/targets.gd, applies effects and dispatches passive reactions. |

Build 6.0 applies authored stat growth (+5 HP and +1 ATK per level in the demo), cumulative Level milestone bonuses and compounded Prestige. From 6.3, all four special tracks also resolve independent authored growth.

### Add a hero

1. Copy a complete hero(...) entry in data/roster.gd and replace one existing test slot. The field fits five per side. The bottom cards are designed for three.
2. Choose a unique permanent code independent of party position. The helper derives the demo ID and ability IDs from this code. Keep it stable if you change the display name. Pass base AGR immediately after the code. Set role, rarity, HP, ATK, DEF, SPD and visual preset. The helper defaults the name to the role, MAG to ATK and RES to DEF. Adjust additional fields in the row before freeze(row) or provide a separate factory returning the same schema.
3. Choose a basic effect, a Catalyst array (name, description, cost, effects, optional target), two passive arrays (name, event, effect, target) and a Climax array (name, description, effects, target). Keep individual choices in the data layer. Run all suites and check the new hero in the arena.

### Define an ability

Use data/abilities.gd to build an action before freezing a custom row. For example, this combines existing effects into a temporary support Catalyst.

```gdscript
row.catalyst = Skills.make(
    id + "_aid", "Aid", "Heal and shield the ally with the lowest HP fraction.",
    [MEND, WARD],
    {"cost": 40, "cooldown": 4, "target": WEAK}
)
```

Each action has an ID, title, description and ordered effects. Options include energy cost, cooldown in battle seconds, event, target, condition (below as an inclusive HP fraction and/or required status), milestones, animation clip and visual hit-effect scene. Basic attacks are separate from Catalyst, Passive I, Passive II and Climax. The basic clock uses SPD. Manual actions spend shared energy without resetting initiative. Silence blocks manual actions. Ability levels default to 1. Use an owned record's replacements or patches keyed by slot to experiment without editing shared data.

### Provisional calculations

Shared progression and combat parameters live in data/balance.gd. Author hero-specific stats and abilities in data/roster.gd. The default battle seed is 42.

- Use data/stat_resolver.gd for permanent and effective stats. Add temporary flats to uncapped permanent stats, then multiply by one plus summed temporary percentages. Apply caps once. Recompute on modifier changes. Round maximum HP to at least 1, clamp current HP to the maximum and floor speed at 0.01. Remove a source with fighter.remove(source), optionally narrowing to an effect ID.
- Keys are hp (maximum HP), attack (ATK), mag (MAG), defense (DEF), res (RES), speed (SPD), crit (CRIT), cdmg (CDMG), acc (ACC), eva (EVA), ten (TEN) and agr (AGR). Current HP, energy and initiative are separate.
- SPD fills 100 initiative per turn at SPD points per second. Each basic earns 20 energy, capped at 100. Base Catalysts cost 40 or 60. Tank P3 changes Guard break to 50. Climaxes cost 100 with a six-second cooldown. Energy changes clamp to 0–100. Direct initiative changes clamp to 0–99.999 to keep a positive delay before the next basic.
- Hit chance is ACC minus EVA plus an optional accuracy bonus (0). Roll CRIT on hit. TEN can resist effects marked harmful. Probabilities saturate at 0 and 1. Default ACC is 1, EVA, TEN and CRIT are 0. CDMG is 1.5. Tank has 30 AGR, Striker 15, Assassin 5 and other test heroes 10. Tests force misses and criticals.
- Round amount plus scale times the scaling stat. Physical uses ATK, magical and healing use MAG. Override with scaling. Multiply by CDMG on a critical, subtract DEF or RES times mitigation (1), round and apply a minimum of 1 before shields. Consume oldest shields first and cap HP loss at remaining HP. Healing stops at maximum HP. Periodic effects snapshot their amount and skip hit, critical and defense rolls.

### Effects and targeting

Each effect uses a type. Physical and magical damage use physical and magical. Other immediate types are heal, energy, initiative and remove. Timed types include shield, stat (stat key, amount and/or percent), aggro, status, dot and hot. A negative modifier marked harmful is a resistible debuff. Set id for named statuses such as silence or untargetable. Remove matches by id and optionally source.

Sources combine side, formation index and ability ID. By default the same source and effect ID refresh one stack. Set limit to allow more stacks. At capacity the oldest stack is replaced, or stack set to ignore refuses the new application. Different sources coexist. Duration defaults to indefinite, interval to one second, both with a 0.01-second minimum. The first tick occurs after one interval. A tick at expiry resolves first. Natural expiration, shield depletion and explicit combat removal emit removed and can apply an on_expire effect. Refresh and direct source removal do not trigger it.

An effect target overrides its ability target, which defaults to the hero target. Use side ally or enemy (default), optional zero-based slot and count (default 1). Rules include aggro (highest), nearest (logical distance between formation points at x = 0 and 10, y = slot), hp (lowest absolute), ratio (lowest fraction), highest or lowest with stat, random without replacement, self and all. Ties follow roster order. Dead units and untargetable candidates are skipped. Self can still act while untargetable.

### Events and deterministic timing

The simulation advances to the next initiative boundary, periodic tick or expiration. At equal times process timed effects before basics, in roster order with the left side first. Resolve each originating action and its queued reactions before the next basic. A defeated hero cannot act. The last defeat ends combat.

Passive events belong to the affected hero. Available event keys are start, basic, activation (manual), dealt, received, critical, healed, ally_defeat, enemy_defeat, threshold, applied and removed. Threshold passives check a downward crossing of their below fraction (35% for the demos). Passive I precedes Passive II. Reactions append to a first-in, first-out queue. Each passive slot may fire once per reaction batch, preventing feedback loops. The UI reads availability without advancing the combat random stream.

## Implementation

combat/battle.gd owns a fresh set of fighters per battle. It advances to each attack in chronological order within the supplied time interval. This preserves fractional time across frames and speed changes. The UI owns the battle clock and updates the bottom HUD at up to 20 Hz. The battlefield samples motion at render speed. Compatibility rendering keeps graphics requirements low.

## Automated checks

From the extracted project directory with Godot on your command path, run

```sh
godot --headless --import
godot --headless --script tests/run.gd
godot --headless -s tests/presentation.gd
godot --headless -s tests/systems.gd
godot --headless -s tests/observability.gd
godot --headless -s tests/persistence.gd
godot --headless -s tests/loop.gd
godot --headless -s tests/vitals.gd
godot --headless -s tests/management.gd
godot --headless -s tests/stat_resolution.gd
godot --headless -s tests/progression.gd
godot --headless -s tests/outcomes.gd
godot --headless -s tests/visual.gd
godot --headless -s tests/equipment.gd
godot --headless -s tests/gear_integration.gd
godot --headless --quit-after 10
```

The first command checks the current sample balance, timing, controls, damage, log and results. Expect **Failures: 0**. The following suites check presentation, combat systems, feedback, persistence, the hub loop, HP and shield displays, management, stat resolution, progression, targeting and results. The last starts the hub briefly. Check every command for script errors. If you change sample stats, review the expected damage and outcomes in tests/run.gd.

## Arena and timing

The simulation emits struck with battle time, source, target, applied damage and a special flag. HP, input eligibility, the log and the lower HUD follow the simulation immediately. The arena shows the approach or projectile first. Overhead HP changes immediately with the lower HUD. Reactions and damage text land 0.30 battle seconds later. Visual contact never deals damage. After combat, the arena has a short interval to finish reactions.

Each actor owns its own movement. Each strike records its damage and whether it was lethal for animation purposes. Animation contact never writes HP. Simultaneous hits can flash during movement. Casting during a melee run adds a casting ring while the run continues. Defeat takes priority. The arena's number method takes a signed integer and a local point. Positive values float in green for healing. Periodic damage and healing use the changed signal.

## Change the artwork

1. Drag an image into the Godot FileSystem panel and wait for import. For a static character, use a transparent, right-facing image with feet centered at the bottom. In data/looks.gd add a preset such as

   ```gdscript
   const SAMPLE = {"sprite": preload("res://art/sample.png"), "scale": 0.8,
       "socket": Vector2(23,-34), "ranged": true, "color": Color("ffcc66")}
   ```

2. Pass Looks.SAMPLE as the visual argument in data/roster.gd. Aim for about 75 pixels tall after scaling. The right side mirrors automatically. The socket uses unscaled coordinates from the feet. Optional attachment takes a preloaded Node2D scene.
3. For an animation set use a preloaded Node2D scene under the key rig instead of sprite. Implement pose(state, age) on its root. Use idle, advance, basic, cast, hit, return and defeat. Sample frames or seek a paused skeletal animation from the supplied seconds. Idle uses battle time and basic shares its clock with advance. Keep the feet at the scene origin. Avoid autonomous timers. An optional effect scene implements sample(mode, fraction, color) for projectile, spell and impact. See arena/effect.gd.
4. For scenery, duplicate arena/field.tscn, select Field and drag a 1120 by 470 landscape texture into Background. Set Slots as left-side foot positions, ordered by roster row. The right side mirrors across x = 560. Keep the ground below y = 228. Assign the duplicate to Arena Scene on the root of ui/main.tscn. Leave Background empty for the illustrated valley. The full 1120 by 760 canvas scales uniformly with letterboxing.

## Verify and export

Run `godot --headless -s tests/presentation.gd` alongside the original checks. Expect zero failures. It exercises five mirrored slots per side, ten simultaneous attacks, timing, movement, pause, speed changes between runs, casting, floating text and defeat.

For a standalone build, install matching Godot export templates and choose Project → Export → Linux or Windows → Export Project. Keep Rumble.pck beside the executable. Extract both files before running. The Linux build targets x86-64 and may need executable permission. The Windows build is unsigned and targets x64.
