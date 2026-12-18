# RUUNIVERSE RUMBLE
# BUILD 7 — EQUIPMENT SYSTEM

## 0. Development instructions

Read AGENTS.md, ROADMAP.md, existing progression documentation and the Build 6.6 visual foundation documentation before implementation.

Build 7 introduces persistent, individually generated, upgradeable equipment that contributes to hero statistics and allows meaningful character customization.

Preserve all existing combat, progression, inventory, hero management, visual styling and save functionality.

Use the centralized stat resolver, transaction architecture, inventory architecture and visual components established in previous builds.

Do not create parallel systems where suitable infrastructure already exists.

Build 7 is divided into five independently testable subdivisions:

- Build 7.0 — Equipment Definitions, Instances and Generation
- Build 7.1 — Equipment Management and Stat Integration
- Build 7.2 — Equipment Progression
- Build 7.3 — Special Equipment Effects
- Build 7.4 — Integration, Diagnostics and Regression Testing

Document the complete specification before implementation.

Implement ONLY Build 7.0 initially.

Subsequent subdivisions require developer approval.

All numerical balancing parameters must be centralized and configurable.

Distinguish established design requirements from provisional balancing decisions.

---

# I. DESIGN PHILOSOPHY

Equipment is an independent hero progression system.

Hero Level determines fixed statistical growth.

Prestige determines permanent percentage growth and qualitative ability modifications.

Ability Level determines individual ability progression.

Equipment provides customizable statistical investment and, where appropriate, conditional gameplay effects.

Two heroes with identical definitions, Levels, Prestige and Ability Levels must be capable of possessing different effective statistics and gameplay characteristics through equipment.

Equipment should support specialization rather than exclusively provide unconditional numerical superiority.

Equipment rarity is independent of hero rarity.

A Common hero may equip Unique equipment, and a Unique hero may equip Common equipment, provided the equipment satisfies any explicitly authored compatibility requirements.

Do not impose rarity-based equipment restrictions by default.

---

# II. GLOBAL EQUIPMENT RULES

## 1. Equipment slots

Support the following six provisional equipment slots:

1. Weapon.
2. Head.
3. Body.
4. Hands.
5. Footwear.
6. Accessory.

Each hero may equip one item per slot.

Use stable slot identifiers independent of display names.

Do not hardcode the assumption that every character uses conventional medieval weapons or armor.

For example:

- Weapon equipment may represent swords, staves, grimoires, magical focuses or other appropriate implements.
- Body equipment may represent armor, robes, ordinary clothing or supernatural protection.
- Accessories may represent jewelry, charms, relics or other personal objects.

The equipment architecture must accommodate the diverse characters and settings of the Ruuniverse.

Slot definitions should be configurable to support future additions or hero-specific exceptions.

## 2. Equipment rarity

Use the six established rarity tiers:

- 1★ Common.
- 2★ Uncommon.
- 3★ Rare.
- 4★ Epic.
- 5★ Legendary.
- 6★ Unique.

Reuse the rarity colors established in Build 6.6.

Equipment rarity may determine:

- Base statistical budget.
- Primary attribute strength.
- Secondary attribute count.
- Secondary attribute roll ranges.
- Upgrade potential.
- Eligibility for special effects.

Exact numerical rarity budgets remain provisional.

Do not automatically assume that higher-rarity equipment is superior for every hero or build.

## 3. Equipment ownership

Equipment is individually owned and persistent.

Each equipment instance has a unique persistent instance ID.

Multiple instances of the same equipment definition may possess different randomized attributes.

Equipment upgrades belong to the equipment instance, not the equipped hero.

Unequipping or transferring equipment must preserve all rolled attributes, progression and other instance-specific properties.

An equipment instance cannot be equipped by multiple heroes simultaneously.

---

# BUILD 7.0 — EQUIPMENT DEFINITIONS, INSTANCES AND GENERATION

## 4. Immutable equipment definitions

Introduce reusable equipment definitions containing:

- Stable equipment definition ID.
- Display name.
- Description.
- Equipment slot.
- Rarity.
- Artwork reference or placeholder.
- Primary attribute definitions.
- Eligible secondary attribute pools.
- Secondary attribute count configuration.
- Attribute roll ranges.
- Attribute weighting configuration.
- Equipment Level configuration.
- Upgrade growth configuration.
- Special effect definitions or references.
- Optional compatibility requirements.
- Optional tags.
- Future equipment set compatibility.

Equipment definitions must remain immutable during ordinary gameplay.

Do not store randomized instance-specific values inside shared definitions.

## 5. Persistent equipment instances

Extend the existing unique-item inventory architecture to support equipment instances.

Each instance must support:

- Unique persistent instance ID.
- Equipment definition ID.
- Current Equipment Level.
- Rolled primary attributes where applicable.
- Rolled secondary attributes.
- Instance-specific special effects where applicable.
- Current upgrade state.
- Acquisition metadata where available.
- Equipment assignment state.
- Future rerolling and crafting metadata.

Avoid redundant copies of authoritative equipment data.

Use stable references between hero equipment slots and owned equipment instances.

## 6. Equipment attribute architecture

Support three categories of equipment attributes.

### Primary attributes

Primary attributes establish the fundamental statistical purpose of an item.

Examples:

- HP on protective body equipment.
- ATK on physical weapons.
- MAG on magical focuses.
- SPD on mobility-oriented footwear.

These are examples, not mandatory slot-wide restrictions.

Primary attributes may be fixed or rolled according to the equipment definition.

### Secondary attributes

Secondary attributes provide variation between individual equipment instances.

Support:

- Flat stat bonuses.
- Percentage stat bonuses.
- Configurable minimum and maximum roll values.
- Configurable eligible stat pools.
- Weighted random selection.
- Rarity-dependent attribute counts.
- Rarity-dependent roll quality.

Prevent duplicate secondary attributes by default unless explicitly permitted by the equipment definition.

### Special effects

Reserve support for conditional or qualitative equipment effects.

Examples include:

- Increased RES while shielded.
- Additional AGR below an HP threshold.
- Increased healing received under specified conditions.
- A temporary stat modifier following a critical hit.

Special effect execution is deferred until Build 7.3.

## 7. Supported statistics

Equipment attributes must support the existing twelve-stat system:

HP, ATK, MAG, DEF, RES, SPD, CRIT, CDMG, ACC, EVA, TEN and AGR.

Preserve existing stat units.

Probability statistics remain fractional internally.

Distinguish between percentage modifiers and percentage-point changes where relevant.

Do not treat a 10% relative increase to CRIT as automatically equivalent to an increase of ten percentage points.

Use explicit modifier semantics.

## 8. Provisional rarity generation configuration

Provide a centralized equipment rarity configuration.

Use the following provisional secondary attribute counts for initial testing:

| Rarity | Secondary attributes |
|---|---:|
| Common | 0–1 |
| Uncommon | 1 |
| Rare | 1–2 |
| Epic | 2–3 |
| Legendary | 3–4 |
| Unique | 4–5 |

These counts are provisional generation parameters, not final balance requirements.

Special effects are authored separately and are not automatically granted solely because an item reaches a particular rarity.

Provide configurable stat budgets and roll ranges.

Reuse the existing stat-weighting framework where appropriate.

Do not treat different combat statistics as equally valuable per numerical unit.

## 9. Equipment generation service

Implement a centralized equipment generation service.

The service must support:

- Generating an equipment instance from a specific definition.
- Generating equipment from an eligible definition pool.
- Applying configured rarity and attribute rules.
- Selecting secondary attributes.
- Rolling valid attribute values.
- Assigning a unique instance ID.
- Returning a complete persistent equipment instance.

Support seeded random generation for reproducible testing.

Generation must occur once at acquisition.

Opening an inventory screen, equipping an item, restarting the game or inspecting an item must not reroll its attributes.

Do not implement loot tables, battle rewards or shops in this subdivision.

## 10. Development fixtures

Create a representative temporary equipment collection covering:

- All six equipment slots.
- All six rarity tiers.
- Flat primary attributes.
- Percentage primary attributes.
- Randomized secondary attributes.
- Different instances of the same equipment definition.
- Physical and magical specialization.
- Defensive specialization.
- Speed and targeting specialization.
- Future special effect definitions.

Use clearly identified test equipment.

Do not establish permanent Ruuniverse lore or final production item designs.

## 11. Save compatibility

Integrate equipment with existing profile persistence.

Existing profiles must load successfully.

New equipment records receive safe defaults where appropriate.

Preserve existing unique inventory items and hero ownership.

Validate equipment instance IDs, definition references, progression values and rolled attributes.

Document any required save schema migration.

Do not silently delete invalid or incompatible equipment data.

## 12. Build 7.0 acceptance criteria

- Equipment definitions load correctly.
- Equipment instances possess unique persistent IDs.
- All six equipment slots are represented.
- All six rarities are represented.
- Attribute generation respects configured pools and ranges.
- Seeded generation is reproducible.
- Different instances of the same definition can possess different attributes.
- Generated attributes persist after restarting.
- Existing profiles remain compatible.
- Existing gameplay remains functional.
- Automated tests pass.

Do not implement ordinary player-facing equip transactions in Build 7.0.

---

# BUILD 7.1 — EQUIPMENT MANAGEMENT AND STAT INTEGRATION

## 13. Equipment assignment

Implement functional equipment assignment through the dedicated hero management pages established in Build 6.5.

Support:

- Equipping an owned item.
- Unequipping an item.
- Replacing equipped equipment.
- Transferring equipment between owned heroes.
- Inspecting equipped and unequipped equipment.
- Comparing candidate equipment against currently equipped equipment.

All operations must use persistent hero and equipment instance IDs.

## 14. Equipment compatibility

Validate:

- Hero ownership.
- Equipment ownership.
- Equipment slot compatibility.
- Existing equipment assignment.
- Optional authored compatibility requirements.

Do not introduce blanket hero rarity restrictions.

Do not impose archetype restrictions unless explicitly authored.

Equipment assignment must not depend on temporary combat state.

## 15. Transaction safety

Equipment assignment and transfer operations must be atomic.

A failed transaction must not:

- Remove existing equipment.
- Duplicate equipment.
- Lose equipment.
- Assign one instance to multiple heroes.
- Modify unrelated progression.

When transferring equipment from another hero, clearly communicate the existing assignment before confirmation.

A successful operation must update the relevant hero assignments and persist the profile.

## 16. Centralized stat resolver integration

Integrate equipment modifiers into the existing permanent stat resolution pipeline.

Do not implement a separate equipment stat calculation inside the inventory interface, hero management interface or combat initialization.

Use the following provisional calculation order:

1. Hero base statistics.
2. Fixed Hero Level growth.
3. Permanent milestone bonuses.
4. Compounded Prestige bonuses.
5. Flat equipment modifiers.
6. Percentage equipment modifiers.
7. Other future permanent modifier categories.
8. Temporary combat modifiers.
9. Final applicable stat constraints.

Equipment modifiers are applied after intrinsic Level, milestone and Prestige progression.

For ordinary compatible statistics:

Equipment-adjusted stat = (Intrinsic hero stat + sum of flat equipment modifiers) × (1 + sum of percentage equipment modifiers)

Equipment percentage modifiers accumulate additively within their default category.

Support explicit alternative stacking behavior where authored.

Do not multiply flat equipment contributions by Prestige a second time.

Preserve existing probability-stat semantics and stat-specific modifier eligibility.

## 17. Stat cap interaction

Equipment modifiers must interact correctly with the existing:

- DEF soft caps.
- RES soft caps.
- HP-relative SPD soft caps.
- ACC constraints.
- EVA constraints.
- TEN constraints.
- CRIT probability constraints.
- Other hero-specific cap policies.

Do not apply stat caps repeatedly to already capped values.

Preserve uncapped values until the appropriate final constraint stage.

Document whether permanent equipment HP contributes to the SPD cap calculation.

Use the existing progression-normalized HP policy unless an explicitly documented adjustment is necessary.

Do not silently alter the approved SPD relationship.

## 18. Stat previews

Provide equipment comparison previews using the actual centralized stat resolver.

Display:

- Current equipped item.
- Candidate equipment item.
- Current resolved statistics.
- Projected resolved statistics.
- Positive and negative stat differences.
- Relevant cap interactions.

Account for removal of the existing item when calculating replacement previews.

Do not simply add the candidate item's displayed attributes to the hero's existing statistics.

## 19. Hero equipment interface

Populate the Equipment section of the individual hero management page.

Display six equipment slots around or adjacent to the hero artwork area.

Each slot should communicate:

- Slot type.
- Empty or occupied state.
- Equipped item artwork or placeholder.
- Equipment rarity.
- Equipment Level.

Selecting a slot opens an appropriate equipment inspection or selection interface.

Use the established Boreal Storybook theme.

Preserve sufficient space for future hero artwork.

## 20. Equipment selection interface

Display eligible owned equipment.

Support filtering or sorting by:

- Equipment slot.
- Rarity.
- Equipment Level.
- Equipped or unequipped state.
- Name.

Where practical, support filtering by relevant attribute types.

Clearly identify equipment currently assigned to another hero.

Do not overcrowd equipment cards with complete attribute descriptions.

Detailed information belongs in the inspection and comparison interface.

## 21. Inventory integration

Equipment must appear correctly in the existing inventory.

Display:

- Item name.
- Rarity.
- Equipment Level.
- Slot.
- Artwork placeholder.
- Assignment state.

Selecting an item displays its complete attributes and progression information.

Equipment instances must remain distinguishable even when sharing the same definition.

## 22. Build 7.1 acceptance criteria

- All six slots accept compatible equipment.
- Incompatible equipment is rejected.
- Equipment can be equipped, replaced and unequipped.
- Equipment can be transferred between heroes.
- One instance cannot be equipped by multiple heroes.
- Equipment assignment persists after restart.
- Flat modifiers resolve correctly.
- Percentage modifiers resolve correctly.
- Equipment bonuses interact correctly with Prestige and stat caps.
- Equipment comparison previews match actual resulting statistics.
- Management and combat statistics remain consistent.
- Automated tests pass.

---

# BUILD 7.2 — EQUIPMENT PROGRESSION

## 23. Equipment Level

Introduce independent Equipment Level progression.

Use the following provisional progression configuration:

- Minimum Equipment Level: 1.
- Maximum Equipment Level: 24.
- Equipment milestones: 6, 12, 18 and 24.

Support configurable maximum levels and milestone schedules.

Do not hardcode the provisional values throughout implementation.

Equipment progression is independent of Hero Level, Prestige and Ability Level.

Do not impose Hero Level requirements unless explicitly authored.

## 24. Equipment growth

Equipment definitions must support independently configured attribute growth.

Upgradeable properties may include:

- Primary flat attributes.
- Primary percentage attributes.
- Secondary flat attributes.
- Secondary percentage attributes.
- Authored milestone bonuses.
- Future special effect scaling.

Do not apply one universal growth coefficient to every equipment attribute.

Preserve original rolled attribute values.

Calculate upgraded attributes from the original roll and configured progression rules.

Do not repeatedly compound previously rounded displayed values.

## 25. Equipment milestones

Support discrete milestone modifications.

Milestones may:

- Increase an existing attribute.
- Increase an existing attribute's growth coefficient.
- Unlock a predefined additional attribute.
- Improve an authored special effect.

Milestone behavior must be configurable.

Do not reroll existing equipment attributes during ordinary upgrades.

If a milestone introduces randomized attributes, generate and persist those attributes once when the milestone is reached.

Preview interfaces must not reveal or reroll future randomized results improperly.

Exact milestone benefits remain provisional.

## 26. Upgrade costs and materials

Equipment upgrades require Drachma and configurable equipment progression materials.

Support:

- Rarity-dependent base costs.
- Rarity-dependent cost growth.
- Level-dependent material requirements.
- Milestone-specific material requirements.
- Configurable material definitions.

Use clearly identified development placeholders for equipment upgrade materials.

Do not establish permanent material names without developer approval.

Do not conflate equipment materials with:

- Hero Level Milestone-Makers.
- Nectar.
- Ambrosia.
- Ability upgrade materials.

Exact equipment costs and material quantities remain provisional.

## 27. Equipment upgrade transactions

Support:

- Single-level upgrades.
- Multiple-level upgrades.
- Upgrading to the next milestone.
- Upgrading as far as currently affordable.
- Cost previews.
- Attribute improvement previews.

Validate:

- Equipment ownership.
- Current Equipment Level.
- Target Equipment Level.
- Maximum Equipment Level.
- Drachma affordability.
- Required materials.
- Milestone requirements.

A failed transaction must not consume resources or modify equipment.

A successful transaction must update the equipment instance, consume resources and persist the profile.

Equipped items must immediately update their owner's resolved permanent statistics.

## 28. Equipment upgrade interface

Display:

- Equipment name.
- Rarity.
- Current Equipment Level.
- Maximum Equipment Level.
- Current attributes.
- Projected attributes.
- Upgrade costs.
- Owned materials.
- Next milestone.
- Milestone requirements.
- Maximum-Level state.

Use the established theme and reusable progression components.

Preserve original attribute roll information for developer inspection.

## 29. Build 7.2 acceptance criteria

- Equipment upgrades function independently of hero progression.
- Equipment growth resolves correctly.
- Equipment milestones resolve correctly.
- Original attribute rolls are preserved.
- Upgrade costs match configuration.
- Failed transactions consume no resources.
- Upgraded equipped items immediately affect hero statistics.
- Transferred equipment retains its Level and attributes.
- Equipment progression persists after restart.
- Maximum Equipment Level cannot be exceeded.
- Automated tests pass.

---

# BUILD 7.3 — SPECIAL EQUIPMENT EFFECTS

## 30. Special effect architecture

Implement support for authored conditional equipment effects.

Special effects are optional.

Not every equipment item requires a special effect.

Reuse the existing combat effect, passive trigger and modifier architecture wherever practical.

Do not introduce a disconnected second combat effect engine.

## 31. Supported effect categories

Support representative equipment effects involving:

- Conditional flat stat modifiers.
- Conditional percentage stat modifiers.
- Battle-start effects.
- HP threshold conditions.
- Shield-presence conditions.
- Damage dealt triggers.
- Damage received triggers.
- Critical hit triggers.
- Healing triggers.
- Status application triggers.
- Defeat triggers.
- Temporary buffs and debuffs.

Reuse existing effect capabilities.

Document unsupported effect categories rather than introducing unnecessary new combat mechanics.

## 32. Effect ownership and lifecycle

Every equipment effect must retain an identifiable source equipment instance.

Equipment effects must:

- Initialize correctly when combat begins.
- Apply only while the relevant conditions are satisfied.
- Respect configured duration and stacking rules.
- Respect trigger cooldowns where applicable.
- Avoid duplicate initialization.
- Avoid recursive trigger loops.
- Expire or deactivate correctly.
- Remain isolated from persistent progression.

Removing an item outside combat must remove its associated effects from future encounters.

## 33. Equipment effect stacking

Support explicit stacking policies.

Equipment effects may be configured to:

- Stack.
- Refresh.
- Replace.
- Ignore duplicate applications.
- Remain unique within a specified effect group.

Preserve the existing combat modifier stacking architecture.

Do not assume every percentage effect stacks multiplicatively.

## 34. Conditional stat resolution

Distinguish permanent equipment attributes from conditional combat effects.

For example, an item granting additional RES while shielded must not display that conditional RES as an unconditional permanent statistic.

Management previews must identify conditional effects separately.

Combat inspection must show their active or inactive state.

## 35. Representative effect fixtures

Implement temporary test equipment demonstrating:

- Additional RES while shielded.
- Increased AGR below a specified HP threshold.
- A temporary modifier following a critical hit.
- Increased healing received under an authored condition.
- A battle-start effect.

These are test fixtures, not canonical equipment designs.

## 36. Equipment effect progression

Allow equipment special effects to reference Equipment Level and reached equipment milestones.

Support authored changes to:

- Numerical strength.
- Duration.
- Trigger cooldown.
- Activation threshold.
- Other compatible effect properties.

Do not introduce automatic special effect growth without configured definitions.

## 37. Future equipment set compatibility

Reserve metadata and architectural support for equipment sets.

Future equipment sets may grant effects based on the number or combination of equipped pieces.

Do not implement set bonuses in Build 7.

Do not introduce nonfunctional set bonus controls into the player interface.

## 38. Build 7.3 acceptance criteria

- Equipment effects initialize correctly.
- Conditional effects activate and deactivate correctly.
- Effects retain identifiable equipment sources.
- Trigger and stacking rules function correctly.
- Equipment effects coexist with hero passives and abilities.
- Equipment effects respect applicable stat constraints.
- Temporary equipment effects do not modify saved permanent progression.
- Removing equipment prevents its effects from appearing in future encounters.
- Automated tests pass.

---

# BUILD 7.4 — INTEGRATION, DIAGNOSTICS AND REGRESSION TESTING

## 39. Developer equipment tools

Extend the existing developer interface.

Support:

- Generating equipment from a specific definition.
- Generating equipment of a selected rarity.
- Generating equipment for a selected slot.
- Seeded generation.
- Granting test equipment.
- Removing test equipment safely.
- Setting Equipment Level within valid limits.
- Granting equipment upgrade materials.
- Granting Drachma.
- Inspecting original attribute rolls.
- Inspecting current upgraded attributes.
- Inspecting equipped hero assignments.
- Inspecting equipment modifier contributions.
- Inspecting active equipment special effects.

Developer controls may bypass ordinary resource requirements.

They must still preserve valid ownership, assignment and save integrity.

Keep developer controls separate from ordinary player-facing equipment management.

## 40. Equipment diagnostics

Extend the existing stat breakdown interface to expose:

- Intrinsic hero statistics.
- Flat equipment contributions by item.
- Percentage equipment contributions by item.
- Equipment-adjusted uncapped statistics.
- Applicable stat constraints.
- Final permanent statistics.
- Temporary equipment effects.
- Final effective combat statistics.

Allow comparison between equipped and unequipped configurations.

Do not display abstract equipment budgets as exact predictions of combat performance.

## 41. Future acquisition compatibility

Prepare equipment generation and ownership services for future integration with:

- Shops.
- Campaign rewards.
- Dojo rewards.
- Tower Trials rewards.
- Boss encounters.
- Loot tables.
- Crafting.
- Special event rewards.

Equipment generation must remain independent of the eventual acquisition source.

Do not implement these acquisition systems during Build 7.

## 42. Future recycling and crafting compatibility

Preserve sufficient instance metadata for future:

- Equipment dismantling.
- Material recycling.
- Equipment crafting.
- Attribute rerolling.
- Reforging.
- Equipment rarity conversion where appropriate.
- Upgrade material recovery.

Do not implement these systems in Build 7.

## 43. Balance validation scenarios

Create reproducible scenarios covering:

- An unequipped hero.
- A fully equipped hero.
- Common and Unique equipment on the same hero.
- Identical equipment on heroes with different Prestige levels.
- Flat and percentage equipment modifier interactions.
- Equipment affecting DEF and RES soft caps.
- Equipment affecting HP and SPD.
- Equipment affecting ACC, EVA and TEN.
- Equipment affecting deterministic AGR targeting.
- Equipment interacting with shield capacity.
- Equipment transfers between heroes.
- Fully upgraded equipment.
- Conditional equipment effects.
- Multiple equipment effects interacting with hero passives.

Report unexpected outcomes.

Do not silently rebalance approved hero progression rules.

## 44. Save validation

Verify persistence of:

- Equipment ownership.
- Equipment instance IDs.
- Equipment definition references.
- Original randomized attributes.
- Equipment Level.
- Reached milestones.
- Equipment assignments.
- Equipment upgrade materials.
- Relevant instance-specific effect configuration.

Validate references during profile loading.

Prevent duplicated ownership and multiple simultaneous assignments.

Preserve existing save backup and recovery behavior.

## 45. Regression testing

Verify continued functionality of:

- Hub navigation.
- Hero collection.
- Individual hero management pages.
- Party configuration.
- Inventory.
- Hero Level upgrades.
- Prestige upgrades.
- Ability Level upgrades.
- Currency transactions.
- Combat initialization.
- Basic attacks.
- Catalyst activation.
- Passive activation.
- Climax activation.
- Targeting.
- Healing.
- Shielding.
- Temporary modifiers.
- Battle results.
- Retry and Return to Hub.
- Profile persistence.

Preserve the Build 6.6 visual foundation.

## 46. Documentation

Update project documentation to include:

- Equipment definition architecture.
- Equipment instance architecture.
- Equipment generation rules.
- Rarity configuration.
- Equipment slot configuration.
- Attribute roll semantics.
- Stat calculation order.
- Equipment progression formulas.
- Equipment milestone behavior.
- Upgrade material definitions.
- Special effect architecture.
- Equipment assignment transactions.
- Save schema changes.
- Developer tool instructions.
- Equipment authoring instructions.
- Automated test instructions.
- Provisional balance parameters.
- Known limitations.
- Deferred features.

---

# III. EXPLICITLY OUT OF SCOPE

Do not implement:

- Functional shops.
- Summoning.
- Campaign rewards.
- Battle loot distribution.
- Final loot tables.
- Equipment crafting.
- Equipment dismantling.
- Material recycling.
- Attribute rerolling.
- Reforging.
- Equipment set bonuses.
- Skin-specific equipment systems.
- Production equipment artwork.
- Production character artwork.
- Character-specific Climax resource systems.
- Expanded party sizes.
- General combat rebalancing.
- Final equipment economy balancing.
- Final equipment balance.

Do not expand scope merely because an architectural extension point makes a future feature easy to implement.

---

# IV. REQUIRED DELIVERY FORMAT

For each subdivision, provide:

1. Implementation summary.
2. Files added or modified.
3. Equipment architecture changes.
4. Numerical formulas and configuration changes.
5. Assumptions and provisional balance decisions.
6. Save compatibility implications.
7. Automated test results.
8. Known limitations.
9. Beginner-friendly manual testing instructions.
10. Acceptance checklist.
11. Pull request suitable for developer review.

Stop after completing the currently authorized subdivision.

Do not proceed to subsequent subdivisions without explicit approval.

Do not merge implementation branches without developer approval.

The immediate implementation target is BUILD 7.0 ONLY.

Preserve this complete Build 7 specification in project documentation for subsequent implementation.
