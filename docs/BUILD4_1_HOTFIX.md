# Build 4.1 combat UI hotfix

## What changed

The overhead bar previously stored a second HP value. Combat changed HP immediately, but the actor replayed old HP snapshots when hits and heals reached animation contact 0.30 battle seconds later. Pausing could prolong the mismatch. Maximum HP changes could also clamp HP without scheduling any contact, leaving the old value on screen indefinitely.

Both bars now use the fighter’s current HP divided by its effective maximum. The numeric tracker and inspection read those same fields. The actor and HUD receive immediate change notifications, including on recalculation and shield-only damage. Hit reactions and floating numbers still use animation timing. They cannot change either bar.

The thin blue strip on the upper edge of the overhead HP bar shows total remaining shield divided by the shield cap. It has a three-pixel minimum when positive so small shields remain visible. It never covers the HP fill. The total also appears above the combatant, on the selector and in a dedicated row on the allied card. Inspection shows current shield / cap and individual layers. Blue Block numbers show absorption. Coral negative numbers show actual HP loss. Green positive numbers show healing.

In combat/fighter.gd, SHIELD_CAP_MULTIPLIER is 3.0. Total capacity is the effective maximum HP times that value, rounded down. After existing stack and refresh rules, only available room is granted. An entirely rejected grant creates no layer. On a maximum reduction, keep oldest layers first and discard the newest excess. Increasing the maximum later does not restore discarded points. Absorption still consumes oldest layers first. Durations, encounter tuning, hero definitions and save schema are unchanged.

## Manual checks in the desktop build

Extract the full hotfix ZIP and launch Rumble. This uses your existing Build 4.1 profile. Note your current party so you can restore it afterward. All times below refer to the battle clock.

1. Open **Party Management**. Put Tank in A1, Striker in A2 and Healer in A3. Save and return to the hub. Enter **Combat Arena**, select **0.5×** and wait. Each hit should shorten A1’s colored HP fill and bottom green bar at the same time. The narrow yellow bar is initiative.
2. At about 6 seconds click A3’s **Restore** once. Before the next enemy attack A1 should move from 214/280 to 250/280. Immediately pause or inspect A1. Both HP fills should be close to 89%. Resume. No old hit should undo the heal.
3. Save A1’s energy until about 15.3 seconds. Click **Bulwark**. Inspect A2. Expect full HP (215/215), shield 44/645 and a blue strip above the full HP fill. A3 should also show 44 at full health. The blue strip measures shield relative to its cap, not relative to missing health.
4. Observe the next attacks on A1. The remaining shield decreases first. Check blue Block numbers against the log. Only damage beyond shielding should reduce HP. After eight battle seconds, untouched Bulwark shields should disappear and the bottom totals should read zero.
5. Restart. Use only A1’s **Guard break** at about 9.1 seconds. B3 hits at 10.81 seconds. Expect 10 blocked and 4 HP lost from that hit. The following hit comes quickly, so check the log separately. Follow the [passive and healing checks](../DESIGN.md#reproduce-the-feedback) with the original Tank, Striker and Mage party.
6. Restart again. Verify fresh HP, no stale shields and no leftover damage numbers. Try 4×, inspection, pause, abandonment and reentry. Complete the [Build 4.1 loop checks](BUILD4_1_TESTING.md) and restore your previous formation.

## Guided check for full healing and oversized shields

The regular heroes do not supply enough shielding to reach the cap. The following test uses an isolated temporary profile and scripted effects without altering the playable encounter. It requires the **source ZIP** and Godot 4.7.2. The desktop game ZIP excludes tests.

1. Extract the source ZIP. Open the folder containing project.godot.
2. Open a terminal in that folder. On Windows, right-click the folder background and choose **Open in Terminal**.
3. Run the command below. If Godot is not on your command path, replace godot with the full executable path. In PowerShell, use an ampersand followed by the quoted path, for example `& "C:\Godot\Godot.exe" --script tests/vitals.gd -- --preview`. Substitute your actual file name.

```sh
godot --script tests/vitals.gd -- --preview
```

4. Click the wide **Next** button across the top after each check. The other controls are intentionally covered during this test. Compare the A1 overhead and lower card against these checkpoints.

| Checkpoint | HP | Shield | Expected result |
| --- | --- | --- | --- |
| Direct hit | 245 / 280 | 0 | Matching HP fractions |
| A3 Restore | 280 / 280 | 0 | Full immediately, even before animation contact |
| Oversized shield | 1,000 / 1,000 | 1,500 | Blue strip half full, HP fully visible |
| Further grants | 1,000 / 1,000 | 3,000 | Full strip with excess discarded |
| Absorption | 1,000 / 1,000 | 2,500 | Blue Block 500 and no HP loss |
| Maximum falls | 280 / 280 | 840 | Both amounts capped |
| Maximum rises and shield removed | 280 / 1,000 | 0 | No automatic healing or shield refill |
| Timed shield and expiration | 280 / 1,000 | 40 then 0 | Strip appears and disappears |

After the last click the remaining automated checks run and the test exits. For an unattended run, use `godot --headless --script tests/vitals.gd`. Expect zero failures. The suite also checks delayed contacts, damage and healing over time, Brace, overflow damage, stack refresh, ignored duplicates, maximum-HP debuff expiration and all four speeds.
