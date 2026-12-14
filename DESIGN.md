# Combat sandbox · milestone 1

## Play

1. Extract the full ZIP. Open Godot 4 (tested with 4.7.2 standard), choose **Import** and select the extracted project.godot.
2. Open the project and press **F5**. Combat begins immediately. The left column is your party. Each row shows attack, defense, speed, remaining health, initiative and energy.
3. Watch A2 act first, just after 2 seconds. When A2 has 40 energy, click **Pulse**. Check the log for 21 damage against B1 if B1 is still alive. Burst costs 60. Specials fire immediately and leave initiative intact.
4. Try **Pause**, **Resume** and the speed buttons. Pause freezes combat and disables specials. Restart clears the log and returns to a fresh running battle at 1×.
5. Try a hands-off run at 4×. Expect defeat around 70.3 battle seconds. Restart and click specials as soon as they become available to win. The final result stays visible until restart. Press **F8** in the editor to stop.

## Temporary tuning

These values are for testing. No character identity or story is implied.

- Edit the six rows in data/roster.gd to change stats. Keep three rows per side and positive whole numbers for HP, attack and speed. Defense may be zero. The first living opponent in roster order receives every hit until defeated.
- Speed is initiative points per battle second. At 100, a unit acts and starts again from zero. Exact ties resolve in roster order, left party first. Defeated units immediately stop acting.
- Each basic attack earns 20 energy up to 100. Opponents only use basics. To tune manual abilities, edit cost and power in data/abilities.gd. Pulse uses 1.8× attack and Burst uses 2.5×. Basics use 1×.
- Round attack times power, subtract defense, then apply at least one damage. The log shows actual HP lost, capped at remaining HP. Losing the last living unit ends combat.

## Implementation

combat/battle.gd owns a fresh set of fighters per battle. It advances to each attack in chronological order within the supplied time interval. This preserves fractional time across frames and speed changes. The UI passes elapsed time and listens for log messages. ui/main.gd builds the fixed three-slot columns once, updates bars at up to 20 Hz during play and refreshes immediately after input or battle end. ui/avatar.gd draws geometric placeholders. Compatibility rendering keeps graphics requirements low.

## Automated checks

From the extracted project directory with Godot on your command path, run

```sh
godot --headless --script tests/run.gd
godot --headless --quit-after 10
```

The first command checks the current sample balance, timing, controls, damage, log and results. Expect **Failures: 0**. The second starts the main scene briefly. Neither should show errors. If you change sample stats, review the expected damage and outcomes in tests/run.gd.
