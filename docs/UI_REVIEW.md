# Build 7.4 · Interface review

Extract the entire ZIP and run Rumble.exe on Windows or Rumble.x86_64 on Linux. Keep Rumble.pck beside the executable. This preview uses your existing save. Changes save immediately. To make a backup, choose **DEV · Profile → Open folder**, close the game and copy the folder.

## Equip a party member

1. Check the active lineup in **Party**. Return to the hub and open **Heroes**. Select that hero and choose **Equipment**. If you have no gear, use **DEV · Profile → Add test gear** once.
2. Pick **Weapon**, then an item card. The arrows show which stats will rise or fall. Choose **Details** to check every stat and cap, then **Back**. Selecting a card only previews it.
3. Click **Equip** for an empty slot or **Replace** for an occupied slot. If another hero wears the item, try **Transfer** and cancel. Verify the original owner still wears it.
4. Check the owner in **Inventory → Unique equipment**. Reopen the game and confirm the assignment survived. Inventory and Party remain read-only for gear.

![Weapon selection](screenshots/ui-equipment.png)

[Full comparison](screenshots/ui-details.png) · [Upgrade preview](screenshots/ui-upgrade.png) · [Inventory](screenshots/ui-items.png)

## Check a hero

Open **Overview & Level**. Change the target level without buying. Check the three featured stats against **All stats**. In **Abilities**, switch between the four tabs and check **All abilities**. Open **Prestige** for the next rank and ability changes.

![Level preview](screenshots/ui-hero.png)

[Ability tabs](screenshots/ui-ability.png) · [Prestige](screenshots/ui-prestige.png)

## Check the team

In [Party](screenshots/ui-party.png), toggle **Details** to inspect passives and all stats. Finish a battle. Each colored bar shows one hero’s share of the party total for that measure. Zero totals leave the bars empty. Try **Retry Battle** and **Return to Hub**.

![Battle results](screenshots/ui-results.png)

## Implementation and verification

The UI reads existing projections and battle summaries. No save schema, costs, combat rules or equipment rolls changed. Compact numbers round for readability. Repeated gear names use copy numbers sorted by saved ID. Numbers may change when copies enter or leave inventory. Actions still use full IDs. Icons are placeholders.

All 14 [headless suites](../DESIGN.md) passed in Godot 4.7.2, including summary toggles, ability selection and comparisons against actual item rolls. Screenshots use a disposable profile and test resources. Both ZIPs passed integrity checks. The Linux export passed launch, migration, recovery, future-save protection and existing gear checks. The Windows export still needs a Windows playthrough.
