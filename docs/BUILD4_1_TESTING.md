# Build 4.1 manual acceptance

Download the Windows or Linux ZIP from the review PR. Extract the whole folder. Keep Rumble.pck next to the executable. On Windows, double-click Rumble.exe. On Linux, allow Rumble.x86_64 to run as a program and open it.

**Build 4.1 uses your existing Build 4 profile.** Run only one copy. Before testing, use **DEV · Profile → Open folder**, close the game and copy profile.json and profile.json.bak (if present) somewhere safe. These tests do not require a reset. Note your original formation so you can restore it.

## 1. Launch

Start the game. Expect the hub, your saved name, four balances and three formation positions. There should be two large gameplay buttons, **Party Management** and **Combat Arena**. No battle should be running. The small **DEV · Profile** button is a test tool.

## 2. Profile display

Open **DEV · Profile**. Compare the name and all four values with the hub. Click **+ 10** next to Drachma and select **Back to hub**. Confirm only Drachma increased by 10. Use **− 10** in the same panel to restore it.

## 3. Hero inspection

Open **Party Management**. Select each name in the owned list, including a reserve. Each selection should show its stars, classification, twelve stats, basic attack, Catalyst, both passive triggers and Climax. No timer or combat effects should appear. For example, Healer should show Support (Healing) and Recovery.

## 4. Party configuration

1. Select Tank on the left and click the A1 slot at the bottom. Repeat with Striker in A2 and Mage in A3. Save if the button is enabled. An unchanged party is already saved.
2. Click **Remove** beside A2. Expect an empty slot and a disabled save button. Striker should be listed as a reserve.
3. Select Healer and click A2. With Healer still selected, click A1. Healer and Tank should swap places.
4. Select Assassin and click A3 to replace Mage. Select **Save formation**. Expect Healer, Tank and Assassin in that order.
5. Remove A3 again, choose **Back to hub** and cancel the discard prompt. The slot should still be empty. Choose **Back to hub → Discard**. The hub should still show your saved three heroes.

## 5. Persistence

Close the game with the window’s X and reopen it. Verify A1 Healer, A2 Tank and A3 Assassin in the hub and party editor. Use **Back to hub**.

## 6. Combat integration

Choose **Combat Arena**. Check that A1 is the front hero, A2 is at the upper back and A3 is at the lower back. Inspect the blue heroes. Their abilities should match the editor. Check the same three opponents as Build 3.1. Test pause, resume, inspection, speed and restart.

## 7. All three exits

- **Abandonment.** During combat, select **Abandon to hub**. Expect an immediate return with your saved party.
- **Defeat.** In Party Management restore Tank, Striker and Mage in A1–A3 and save. Enter combat at 4× and use no abilities. Expect defeat around 62.16 battle seconds. Choose **Return to hub**.
- **Victory.** Enter with that same party at 0.5× or 1×. Use the highlighted Catalyst buttons as soon as possible, repeatedly. After victory choose **Return to hub**. No rewards should be granted on any exit.

## 8. Combat isolation

With the starter trio use only A1 Guard break at about 9.1 battle seconds. Look for the 10-point shield and damaged HP. Abandon, then immediately reenter. The clock should start over, allies should start healthy, and the shield should be gone. Fresh battle-start passives still apply. Verify the saved formation, inventory and balances are unchanged. Playtime normally increases.

## 9. Repeat without restarting

Go back to the hub. Replace A2 with Support and save. Enter, inspect A2, abandon and repeat with Striker. Each arena should show the latest formation, a fresh log and one running encounter. No stale inspection panel should remain.

## 10. Regression

Check **DEV · Profile** both from the hub and during combat. The return button should lead to the screen you came from. Use the [Build 3.1 feedback checks](../DESIGN.md#reproduce-the-feedback) and [Build 4 save checks](BUILD4_TESTING.md) for detailed regression testing. Run destructive recovery exercises only on disposable copies. Restore your original formation when finished.

Record the step number, platform, party, battle time and what happened for any failure. Leave the PR open until these checks have been reviewed.
