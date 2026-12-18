# Builds 6.1–6.5 · Review and acceptance

These subdivisions were authorized together. Review in order. Changes use the existing schema 2 save and backup protocol. Test on a disposable profile or back up the user data directory with the game closed. Developer tools and purchases **save immediately**. Keep older executables closed. Nothing here awards resources for combat.

## 6.1 · Level

In Heroes click a card. The left side identifies the owned record. Choose +1, enter a target and press Enter, choose Next milestone or choose Max affordable. Review projected stats and requirements before clicking Upgrade. Use DEV · Profile → Test resources for test funding. The grant raises low balances to the test minimum. It never reduces existing stacks.

- [ ] With no money, upgrading is disabled. With money and no matching materials, maximum affordable stops at 24.
- [ ] For a fresh Rare Tank, 1→2 costs 45 Drachma. Reaching 25 takes five Rare Milestone-Makers. Crossing all gates takes 75. Confirm the cost preview, deductions, 112 cap and restart persistence.
- [ ] Return to the collection and compare the selected hero with Party and combat.

See [the specification](BUILD6_SPECIFICATION.md) for all six rates and gates. data/economy.gd defines the material catalog, stable IDs and per-step rounding. player/upgrades.gd quotes from the current snapshot. player/profile.gd recomputes costs at purchase and commits a single candidate. No conversion is active. Hero pages in ui/hero_page.gd use the 6.0 resolver. Inventory uses display names when available. Run godot --headless -s tests/progression.gd. The first stage passed 29 checks and the existing 1,063 management checks.
