# RUUNIVERSE RUMBLE
## Build 6.5 — Combat Results, Targeting Corrections and Hero Management

### 1. Development instructions

Read AGENTS.md, ROADMAP.md and existing Build 6 documentation before implementation.

Build 6.5 addresses three issues identified during manual playtesting:

- Inadequate post-battle presentation.
- Persistent undesirable targeting behavior.
- Lack of dedicated individual hero management pages.

Preserve all existing combat, progression, inventory and persistence functionality.

---

## 2. Post-battle results screen

### Current issue

Upon victory or defeat, combat simply ceases, leaving the player looking at a static battlefield until they manually restart or return to the menu.

This is not an acceptable finished combat loop.

### Required functionality

Introduce a dedicated post-battle results screen with a clear visual transition from active combat.

Upon battle conclusion:

- Finish resolving the final combat event.
- Stop combat simulation.
- Disable combat ability controls.
- Transition to the results screen.
- Clearly communicate Victory or Defeat.

### Results screen contents

Display:

- Battle outcome.
- Battle duration.
- Participating allied heroes.
- Individual hero survival status.
- Damage dealt per hero.
- Damage received per hero.
- Effective healing performed per hero.
- Shielding granted per hero.

Introduce combat statistics tracking where necessary.

Distinguish effective healing from overhealing. Avoid double-counting shield absorption as HP damage received.

### Navigation

Provide functional buttons for:

- Retry Battle.
- Return to Hub.

Retrying must initialize a fresh combat encounter using the appropriate party configuration.

Returning to the hub must correctly dispose of temporary combat state.

### Future compatibility

Reserve architectural support for displaying:

- Drachma rewards.
- Progression materials.
- Equipment drops.
- Campaign advancement.
- First-clear rewards.
- Other encounter-specific rewards.

Do not implement or fabricate rewards where reward systems do not yet exist.

---

## 3. AGR and targeting correction

### Current issue

During manual playtesting, ordinary enemy attacks continue to prioritize the Assassin over the Tank when the Tank occupies the third formation slot.

This behavior has persisted across multiple builds.

### Investigation

Before implementing a correction, inspect:

- Hero definition base AGR values.
- Permanent progression modifiers affecting AGR.
- Effective combat AGR values.
- Temporary AGR modifiers.
- Default targeting configuration.
- Formation-order tie resolution.
- Explicit targeting overrides.
- Whether targeting uses the centralized effective stat resolver.

Reproduce the reported behavior and document its actual cause.

Do not assume formation order is the sole cause.

### Required behavior

Ordinary enemy attacks using default targeting must prioritize the eligible enemy with the highest effective AGR.

Formation position must only determine the outcome when eligible targets have identical AGR and formation-order tie resolution applies.

A Tank with greater effective AGR than an Assassin must receive ordinary highest-AGR attacks regardless of formation position.

Preserve explicit ability and passive targeting overrides.

Do not introduce probabilistic aggro weighting.

### Provisional test roster AGR values

| Hero archetype | Base AGR |
|---|---:|
| Tank | 30 |
| Striker | 15 |
| Mage | 10 |
| Support | 10 |
| Healer | 10 |
| Assassin | 5 |

These values apply to the temporary test roster only.

They must not become mandatory archetype-wide stat assignments. Individual hero definitions remain authoritative.

### Targeting diagnostics

Make the following information accessible through developer inspection:

- Base AGR.
- Permanent AGR.
- Temporary AGR modifiers.
- Effective AGR.
- Selected target.
- Targeting rule used.

Where practical, record targeting decisions in the developer combat log.

### Required regression scenarios

Verify that:

- A Tank in the first slot receives ordinary attacks when possessing the highest AGR.
- A Tank in the second slot receives ordinary attacks under identical conditions.
- A Tank in the third slot receives ordinary attacks under identical conditions.
- An Assassin with temporarily increased AGR can legitimately draw attacks.
- AGR ties resolve deterministically.
- Explicit targeting overrides continue functioning.
- Defeated or otherwise ineligible heroes are excluded from targeting.

---

## 4. Dedicated individual hero management pages

### Current issue

Hero inspection currently functions primarily as an informational interface rather than a dedicated destination for managing an individual hero.

As progression systems expand, every owned hero requires a centralized management page.

### Navigation

Selecting an owned hero from the Hero Collection must open that hero's dedicated management page.

The page must:

- Identify the selected owned hero by its persistent instance ID.
- Provide clear navigation back to the Hero Collection.
- Preserve the player's collection context where practical.
- Refresh correctly when progression or equipment changes.

Do not create separate, disconnected hero management interfaces for each progression system.

### Page structure

Establish a reusable hero management layout with the following sections:

#### A. Hero identity

Display:

- Hero name.
- Portrait or artwork placeholder.
- Rarity.
- Archetype and subtype, where applicable.
- Current Hero Level.
- Current Prestige.
- Relevant progression indicators.

Reserve sufficient space for future production character artwork.

#### B. Overview and Level

Display:

- All twelve combat statistics.
- Current Hero Level and maximum Level.
- Next Level milestone.
- Level upgrade controls.
- Upgrade cost previews.
- Required materials.
- Projected stat changes.

Connect controls to existing functional progression systems wherever available.

#### C. Abilities

Display:

- Basic attack description.
- Catalyst.
- Passive I.
- Passive II.
- Climax.
- Individual Ability Levels.
- Current resolved ability descriptions.
- Upcoming ability milestones.
- Ability upgrade controls where supported.

Clearly distinguish changes resulting from Ability Level and Prestige.

#### D. Prestige

Display:

- Current Prestige.
- Maximum Prestige.
- Hero-specific duplicate quantities.
- Nectar quantities.
- Next Prestige requirements.
- Current cumulative stat bonuses.
- Upcoming ability modifications.
- Prestige upgrade controls where supported.

#### E. Equipment

Establish a dedicated equipment management section.

Support presentation of:

- Equipment slots.
- Currently equipped items.
- Item descriptions.
- Equipment stat contributions.
- Equip and unequip controls where functional equipment systems exist.

If equipment transactions have not yet been implemented, provide clearly identified placeholders.

Do not invent a new equipment system as part of this build.

#### F. Skins

Reserve a dedicated section for future skin management.

Support existing skin information where available.

Do not implement skin acquisition, skin-specific abilities or production artwork.

### Future expansion

The hero management page must accommodate future additions without requiring a complete architectural replacement:

- Character biographies.
- Lore entries.
- Relationships and bonds.
- CG galleries.
- Alternate outfits.
- Team synergies.
- Character-specific progression systems.

These features are not part of Build 6.5 implementation.

### UI requirements

- Reuse existing UI components and centralized themes.
- Support scrolling where necessary.
- Avoid overcrowding the interface.
- Maintain consistent navigation between sections.
- Display actual saved progression values.
- Do not duplicate progression calculation or transaction logic inside UI scripts.
- Clearly identify unavailable functionality.
- Do not present nonfunctional controls as working features.

Production artwork and final visual styling are not required.

---

## 5. Acceptance checklist

### Combat results

- [ ] Victory opens a dedicated results screen.
- [ ] Defeat opens a dedicated results screen.
- [ ] Combat simulation stops correctly.
- [ ] Battle statistics are accurate.
- [ ] Retry initializes a fresh encounter.
- [ ] Return to Hub functions correctly.

### Targeting

- [ ] The original targeting issue has been reproduced and its cause documented.
- [ ] The highest-AGR eligible hero receives ordinary highest-AGR attacks.
- [ ] Tank targeting functions independently of formation position.
- [ ] Temporary AGR changes affect targeting correctly.
- [ ] Explicit targeting overrides remain functional.
- [ ] Defeated heroes cannot be selected as ordinary targets.

### Hero management

- [ ] Every owned hero has an individual management page.
- [ ] Hero identity and progression values are correct.
- [ ] All twelve statistics are displayed.
- [ ] Ability information is accessible.
- [ ] Prestige information is accessible.
- [ ] Equipment has a dedicated management section.
- [ ] Existing progression transactions are accessible through the appropriate sections.
- [ ] Unimplemented functionality is clearly identified.
- [ ] Navigation functions correctly.
- [ ] Saved progression remains intact after restarting the game.

### Regression

- [ ] Existing combat functionality remains operational.
- [ ] HP and shield displays remain accurate.
- [ ] Existing progression calculations remain unchanged.
- [ ] Inventory and currency balances remain accurate.
- [ ] Existing saves remain compatible.
- [ ] Automated tests pass.

---

## 6. Out of scope

Do not implement:

- New progression economies.
- New equipment mechanics.
- Battle reward distribution.
- Campaign progression.
- Summoning.
- Shops.
- Crafting or recycling.
- Relationship progression.
- CG unlocking.
- Production artwork.
- Final UI styling.
- General combat rebalancing.

---

## 7. Required delivery

Provide:

1. Implementation summary.
2. Root-cause analysis of the AGR targeting issue.
3. Files added or modified.
4. Any provisional balance changes.
5. Automated test results.
6. Beginner-friendly manual testing instructions.
7. Known limitations.
8. Acceptance checklist.
9. Pull request for developer review.

Do not merge without developer approval.
