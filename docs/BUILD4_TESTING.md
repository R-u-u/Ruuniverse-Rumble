# Build 4 manual acceptance

**Build 4.1 navigation.** Start in the hub. To follow the battle steps, choose Combat Arena first. DEV · Profile also opens from the hub, where its return button reads Back to hub. Recovery and migration notices appear on the hub. Open the developer overlay to review the full profile.

Use the standalone ZIP for your computer. Extract the whole folder first. On Windows double-click Rumble.exe. On Linux allow Rumble.x86_64 to run as a program and open it. Keep Rumble.pck beside it. Close the game with the window’s X so it can record playtime. Open only one copy at a time.

**Use disposable test data.** Before testing, back up any existing profile. In the game choose **DEV · Profile → Open folder** and then close the game. Make a copy of the entire folder somewhere else. When a step asks you to replace a file, close the game first. In Windows Explorer enable **View → Show → File name extensions** so you can see the full names.

The folder is Godot’s `user://`. The developer panel shows its exact file path. Typical locations are

- Windows — paste `%APPDATA%\Godot\app_userdata\Ruuniverse Rumble` in Explorer.
- Linux — open `~/.local/share/godot/app_userdata/Ruuniverse Rumble` or the equivalent under XDG_DATA_HOME.
- macOS source runs — `~/Library/Application Support/Godot/app_userdata/Ruuniverse Rumble`.

For steps 8 and 9 extract the sample ZIP or use the [samples folder](samples). Copy sample files, never move the only copy. The test files contain fictional data.

## 1. First launch

With the game closed, move profile.json and profile.json.bak, if present, into a separate safety folder. Start the game. Open **DEV · Profile**. Expect Tester, a new profile ID, a creation date, schema 2, six owned heroes, an empty inventory, zero balances and Tank, Striker, Mage in A1–A3. Open the folder and verify profile.json exists. The right-hand snapshot scrolls.

## 2. Name and playtime

Enter a name and click **Update name**. Note the ID and creation date. Wait ten seconds and click **Save**, then **Reload**. Close and reopen the game. Check the same name, ID and creation date. Played time should have increased. Time spent with the game closed is excluded.

## 3. Owned heroes

Scroll the snapshot to heroes. Note the instance key, definition, level, Prestige, four ability levels, equipment, skin, unlock flag and acquisition details for Tank. Close and reopen. Verify the same six keys and unchanged fields. No advancement controls should appear.

## 4. Party and positions

Choose Healer, Tank and Striker for A1–A3. Click **Apply party**, then **Back to battle**. Verify the same order on the blue buttons, the matching abilities and the heroes’ positions. Close and reopen. The formation must persist. Try choosing Tank twice and clicking **Apply party**. Expect rejection. Click **Reload** to discard the pending dropdown choices. The previous valid party should return.

## 5. All four balances

For each currency click **+ 10** twice and **− 10** once. Reopen the game. Each should read 10. Subtract 10 twice from Drachma. The second deduction must be rejected and Drachma must stay at zero. The automated suite also checks unknown currencies, fractional amounts, negative values and overflow.

## 6. Both inventory types

Click **+ 1** three times and **− 1** once. Click **Add unique** twice. Note the distinct IDs in the dropdown. Reopen the game and check a stack of two and the same two IDs. Remove one selected unique item. Click **Reload** and verify the other remains. Reduce the stack to zero. Another removal must fail.

## 7. Combat isolation

Apply Tank, Striker, Mage. Start the battle. Use only Tank’s Guard break at about 9.1 battle seconds. At about 16.4 seconds inspect A1’s Brace and B1’s Recovery. Open **DEV · Profile**, save, and check the heroes section against step 3. Current HP, shield capacity, energy, timers and statuses must be absent. Reopen. A fresh encounter starts with full health and the same owned heroes.

## 8. Backup, corruption and incompatible data

1. Set the name to Recovery test. Save twice and close. Copy both profile files to a separate test folder. Move only profile.json out of the game folder. Relaunch. Expect a recovery message and the same name from the backup.
2. Close. Move the restored primary aside. Copy invalid.json into the game folder and rename the copy profile.json. Keep the valid backup. Relaunch. Expect recovery, the same name and a profile.json.preserved-… file containing the rejected data. For malformed JSON repeat with a plain text file containing only an opening brace.
3. Close. Move both active files aside. Copy invalid.json as profile.json without a backup. Relaunch. Expect a read-only warning. Try adding money. The edit must fail. Closing must leave the bad file unchanged.
4. Close. Move the invalid primary aside. Copy future.json as profile.json and return a valid backup to the folder. Launch. Expect a newer-version warning and read-only mode even with the backup. Close. Verify the file still says 999. Move the test primary aside before continuing.

## 9. Version migration

Copy legacy-v1.json as profile.json while closed. Open the game. Look for the migration notice and the name Migration test. The snapshot should show schema 2, at least 120000 playtime_ms, 30 Drachma and two sample items. Before saving or closing, inspect profile.json.bak with a text editor. It should contain schema 1 and playtime_seconds. A subsequent normal save rotates that backup. Reopen to verify the migrated data survives.

## 10. Reset and combat regression

Choose **Reset profile**, then cancel. Check the ID is unchanged. Confirm a second reset. Expect a new ID and starter values. Select **Back to battle**. Check pause, resume, speed, restart, hero inspection and both manual controls. Follow the [Build 3.1 feedback checks](../DESIGN.md#reproduce-the-feedback) for passives, shields and healing. An untouched battle should still end in defeat around 62.16 battle seconds. Repeat with timely Catalysts to win.

After testing, close the game and move the test files aside before returning any original profile files. Keep the saved copies until you have confirmed the intended profile loads.
