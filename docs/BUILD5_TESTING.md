# Build 5 manual acceptance guide

## Launch

Close any older copy first. Extract the whole Windows or Linux ZIP to a new folder. Keep Rumble.pck beside the executable. Double-click Rumble.exe on Windows. On Linux allow Rumble.x86_64 to run as a program and open it. Godot users can instead import project.godot from the Build 5 source branch and press F5.

The game shares your Build 4.1 save. Write down your current party order so you can restore it. The developer buttons change the actual profile. Skip them if you prefer to use the separate test profile below. No reset is necessary.

## Checklist

1. **Hub navigation.** Check your name and four balances. Open Heroes, Party and Inventory in turn. Use Back to hub or Escape each time. Enter Combat Arena and click Abandon to hub. DEV · Profile should open separately.
2. **Collection.** In Heroes, scroll over the left list. A starter profile has six cards. Each shows a placeholder, name, stars, level, Prestige, archetype and subtype. Check the three active labels against the hub.
3. **Filters.** Use the first menu to sort by rarity, level and archetype. Highest stars and levels come first. Starter levels are tied. Combine 2 stars with Tank to get no matches on the starter roster. Clear filters restores all cards and keeps the sort order. Use the large profile below for different levels.
4. **Inspection.** Select Tank. Scroll over the right panel separately. Check Tank (Shield), 3 stars, the twelve stats, Basic, Catalyst, both passives, Climax and four ability levels. Check gear, skin and owned ID at the bottom. A fresh starter has level 1, Prestige 0, no equipped slots and no selected skin. No upgrade controls should appear.
5. **Party.** Choose a reserve card and click A2 to replace the occupant. Select the A2 hero and click A1 to swap. Remove A3. Saving should be disabled. Fill A3 with a reserve and click Save formation. Check the hub order. Make another change, go back and choose Discard. The saved order should remain.
6. **Shared details.** Compare the same owned ID in Party and Heroes. Statistics, abilities, gear, skin and ownership information should match. The outlined card is selected for inspection. Active and Reserve describe formation membership.
7. **Inventory.** An empty profile should show an empty message. To add examples on a test save, open DEV · Profile, click + 1 beside Sample stack twice and Add unique twice, then close the panel. Expect the sample count to increase by two and two separate test-item records with different full instance IDs.
8. **Categories.** Switch between Stackable items, Unique equipment and All categories. Select individual cards. Check quantity on stacks and level, upgrade, ID and available attributes on equipment. No actions should change an item here.
9. **Large lists.** Use the isolated preview below or repeat the development tool's Add unique on a test save. Scroll to the last card, select it and resize the window. The list and details should scroll separately while the header, filters and party controls stay accessible.
10. **Persistence.** On the normal build, close the window and relaunch. Compare your name, balances, inventory, saved formation and inspected hero data. Playtime should advance. The isolated preview deliberately starts fresh each time.
11. **Arena.** Check A1 through A3 against the hub. Abandon mid-fight, then return. Verify fresh HP and energy. Restore Tank, Striker and Mage in that order and save. Let one battle run at 4× without intervention for defeat. In another, use specials whenever ready for victory. Click Return to hub after each result. Neither result grants rewards.
12. **Regression.** Try pause, speed, restart and combat inspection. Follow the [HP and shield checks](BUILD4_1_HOTFIX.md) for healing, absorption and shield limits. Confirm developer tools still open separately. Restore your original party and save.

## Optional isolated preview for larger collections

With Godot 4.7.2 available as `godot`, open a terminal in the source folder containing project.godot. Run the following command.

```sh
godot -s tests/management.gd -- --preview
```

Look for **Collection test**. This session uses a temporary folder. Close the window to discard the fixture. Test scripts are excluded from desktop ZIPs.

- Heroes contains 126 instances. Sort by level to see level 121 first. Select Level 2 to see one locked instance. In Party it can be inspected but cannot fill a slot.
- Inspect the starting A1 in Party. Expect Prestige 7, ability levels 2 through 5, test-slot referencing unit-000 and test-skin. These are stored test values with no new gameplay effects.
- Inventory contains 120 stacks and 120 unique instances. Filter to Test group for one Test record. Expect attack 4.5, upgrade 2 and the literal description “Sample [text]”.

## Automated verification

See [DESIGN.md](../DESIGN.md) for the commands and component notes. All eight suites passed on Godot 4.7.2. Combat and presentation reported zero failures. The other suites passed 99 system, 87 observability, 75 persistence, 75 loop, 510 vitals and 1,063 management checks. Management counts include individual card boundaries and sort comparisons.

Both desktop archives passed integrity checks. Linux passed a headless smoke test and six separate launches covering creation, reopening, current data, migration, recovery and protection of newer saves. Windows execution and manual acceptance remain pending.
