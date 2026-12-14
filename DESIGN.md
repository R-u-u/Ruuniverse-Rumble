# Ruuniverse Rumble · milestone 2

## Play

1. Extract the full ZIP. Open Godot 4 (tested with 4.7.2 standard), choose **Import** and select the extracted project.godot.
2. Open the project and press **F5**. Combat begins immediately. Blue units start on the left. Hover over a party card for stats. Green shows health, blue shows initiative and gold shows energy.
3. Watch A2 act first, just after 2 seconds. When A2 has 40 energy, click **Pulse**. Check the log for 21 damage against B1 if B1 is still alive. Burst costs 60. Specials fire immediately and leave initiative intact.
4. Try **Pause**, **Resume** and the speed buttons. Pause freezes combat and disables specials. Restart clears the log and returns to a fresh running battle at 1×.
5. Try a hands-off run at 4×. Expect defeat around 70.3 battle seconds. Restart and click specials as soon as they become available to win. The final result stays visible until restart. Press **F8** in the editor to stop.

## Temporary tuning

These values are for testing. No character identity or story is implied.

- Edit the six rows in data/roster.gd to change stats. Keep one to five rows per side and positive whole numbers for HP, attack and speed. Defense may be zero. The first living opponent in roster order receives every hit until defeated.
- Speed is initiative points per battle second. At 100, a unit acts and starts again from zero. Exact ties resolve in roster order, left party first. Defeated units immediately stop acting.
- Each basic attack earns 20 energy up to 100. Opponents only use basics. To tune manual abilities, edit cost and power in data/abilities.gd. Pulse uses 1.8× attack and Burst uses 2.5×. Basics use 1×.
- Round attack times power, subtract defense, then apply at least one damage. The log shows actual HP lost, capped at remaining HP. Losing the last living unit ends combat.

## Implementation

combat/battle.gd owns a fresh set of fighters per battle. It advances to each attack in chronological order within the supplied time interval. This preserves fractional time across frames and speed changes. The UI owns the battle clock and updates the bottom HUD at up to 20 Hz. The battlefield samples motion at render speed. Compatibility rendering keeps graphics requirements low.

## Automated checks

From the extracted project directory with Godot on your command path, run

```sh
godot --headless --script tests/run.gd
godot --headless --quit-after 10
```

The first command checks the current sample balance, timing, controls, damage, log and results. Expect **Failures: 0**. The second starts the main scene briefly. Neither should show errors. If you change sample stats, review the expected damage and outcomes in tests/run.gd.

## Arena and timing

The simulation emits struck with battle time, source, target, applied damage and a special flag. HP, input eligibility, the log and the lower HUD follow the simulation immediately. The arena shows the approach or projectile first. Overhead HP, reaction and damage text land 0.30 battle seconds later. Visual contact never deals damage. After combat, the arena has a short interval to finish reactions.

Each actor owns its own movement. Each strike owns an effect and a snapshot of the target's resulting HP. Simultaneous hits can flash during movement. Casting during a melee run adds a casting ring while the run continues. Defeat takes priority. The arena's number method takes a signed integer and a local point. Positive values float in green for future healing displays. This encounter has no healing mechanic.

## Change the artwork

1. Drag an image into the Godot FileSystem panel and wait for import. For a static character, use a transparent, right-facing image with feet centered at the bottom. In data/looks.gd add a preset such as

   ```gdscript
   const SAMPLE = {"sprite": preload("res://art/sample.png"), "scale": 0.8,
       "socket": Vector2(23,-34), "ranged": true, "color": Color("ffcc66")}
   ```

2. Set the desired row's `"visual": Looks.SAMPLE` in data/roster.gd. Aim for about 75 pixels tall after scaling. The right side mirrors automatically. The socket uses unscaled coordinates from the feet. Optional attachment takes a preloaded Node2D scene.
3. For an animation set use a preloaded Node2D scene under the key rig instead of sprite. Implement pose(state, age) on its root. Use idle, advance, basic, cast, hit, return and defeat. Sample frames or seek a paused skeletal animation from the supplied seconds. Idle uses battle time and basic shares its clock with advance. Keep the feet at the scene origin. Avoid autonomous timers. An optional effect scene implements sample(mode, fraction, color) for projectile, spell and impact. See arena/effect.gd.
4. For scenery, duplicate arena/field.tscn, select Field and drag a 1120 by 470 landscape texture into Background. Set Slots as left-side foot positions, ordered by roster row. The right side mirrors across x = 560. Keep the ground below y = 228. Assign the duplicate to Arena Scene on the root of ui/main.tscn. Leave Background empty for the illustrated valley. The full 1120 by 760 canvas scales uniformly with letterboxing.

## Verify and export

Run `godot --headless -s tests/presentation.gd` alongside the original checks. Expect zero failures. It exercises five mirrored slots per side, ten simultaneous attacks, timing, movement, pause, speed changes between runs, casting, floating text and defeat.

For a standalone build, install matching Godot export templates and choose Project → Export → Linux or Windows → Export Project. Keep Rumble.pck beside the executable. Extract both files before running. The Linux build targets x86-64 and may need executable permission. The Windows build is unsigned and targets x64.
