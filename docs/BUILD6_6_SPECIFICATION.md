# RUUNIVERSE RUMBLE
## Build 6.6 — Visual Foundation

### 1. Objective

Establish a coherent, reusable visual identity across the existing game interfaces without undertaking final asset production.

Ruuniverse Rumble is a personal, illustrated extension of the Ruuniverse. Its presentation should evoke a dark boreal storybook rather than a conventional commercial gacha RPG.

Prioritize atmosphere, readability, visual consistency and ease of interaction.

Preserve all existing gameplay, progression, transactions and save functionality.

---

## 2. Centralized visual architecture

Establish a centralized Godot Theme resource and supporting reusable UI components.

Centralize:

- Color definitions.
- Typography.
- Font sizes.
- Spacing.
- Panel styles.
- Button styles.
- Tab styles.
- Borders and corner treatments.
- Progress bars.
- Rarity indicators.
- Prestige indicators.
- Interaction states.
- Transition durations.

Avoid hardcoding visual properties throughout individual scenes.

Future interfaces should inherit the established visual language without requiring extensive custom styling.

---

## 3. Art direction — The Boreal Storybook

The visual identity combines:

- Dark woody browns.
- Deep cyan and midnight blue.
- Restrained brass accents.
- Muted, desaturated secondary colors.
- Limited use of light-colored surfaces.
- Subtle storybook ornamentation.
- Spacious, readable compositions.

Avoid excessive gold decoration, saturated gradients, neon effects, glossy commercial styling and unnecessary visual noise.

The interface must eventually complement SBS character artwork.

### Approved foundation palette

| Token | Color | Hex |
|---|---|---|
| Blackwood | Primary warm background | #171411 |
| Heartwood | Warm panel | #29201C |
| Dark Walnut | Raised warm surface | #3C2D26 |
| Midnight | Primary cool background | #101C25 |
| Deep Tarn | Cool panel | #172D35 |
| Boreal Cyan | Raised cool surface | #24444A |
| Ash | Secondary text and muted details | #8D9895 |
| Old Brass | Decorative and progression accent | #AC8C5E |
| Ivory | Primary text and restrained highlights | #DCD8C9 |

Additional functional colors may be introduced for success, failure, health, shielding and other gameplay indicators.

Maintain adequate text contrast.

Light colors should occupy relatively little surface area, but this must not compromise readability.

### Surface families

Use warm surfaces primarily for personal management interfaces:

- Hero management.
- Inventory.
- Equipment.
- Prestige.
- Future relationships and biographies.

Use cool surfaces primarily for world-facing interfaces:

- Main hub.
- Arena.
- Combat results.
- Future campaign and exploration interfaces.

These are compositional guidelines rather than rigid restrictions.

---

## 4. Typography

Use two complementary typefaces:

- Cinzel for major headings and decorative display text.
- Inter for ordinary interface text, statistics, descriptions and controls.

Use properly licensed font assets and retain applicable license documentation.

If either font is unavailable, use a visually appropriate temporary fallback and document the substitution.

Establish a consistent typography hierarchy for:

- Screen titles.
- Section headings.
- Hero names.
- Ordinary descriptions.
- Numerical statistics.
- Secondary information.
- Button labels.

Avoid decorative typefaces for dense numerical information.

Use consistent numeral alignment where supported.

---

## 5. Rarity presentation

Establish consistent rarity colors throughout the game.

| Rarity | Color | Hex |
|---|---|---|
| Common — 1★ | Neutral gray | #999999 |
| Uncommon — 2★ | Muted green | #79AC75 |
| Rare — 3★ | Muted blue | #669CD2 |
| Epic — 4★ | Muted violet | #A382D2 |
| Legendary — 5★ | Gold | #D8AD50 |
| Unique — 6★ | Muted crimson | #D76D68 |

Apply these consistently to:

- Hero cards.
- Item cards.
- Rarity stars.
- Relevant borders.
- Material indicators.
- Hero inspection.

Avoid filling entire panels with saturated rarity colors.

Rarity must remain identifiable through stars or text, not color alone.

---

## 6. Prestige presentation

Prestige must remain visually independent of rarity.

Use an Old Brass motif consisting of six progression markers.

Requirements:

- Unreached Prestige stages appear subdued.
- Reached stages appear filled or highlighted.
- P3 and P6 receive distinctive ornamental markers.
- Current Prestige remains numerically identifiable.
- Prestige does not change the hero's rarity color.

Use the same reusable indicator throughout hero management and collection interfaces.

---

## 7. Reusable interface components

Establish or refine reusable components for:

- Primary buttons.
- Secondary buttons.
- Destructive or cancellation buttons.
- Navigation buttons.
- Tabs.
- Section panels.
- Currency displays.
- Hero cards.
- Inventory cards.
- Rarity indicators.
- Prestige indicators.
- Health bars.
- Shield overlays.
- Initiative bars.
- Energy bars.
- Level progress bars.
- Tooltips.
- Confirmation dialogs.
- Empty states.
- Insufficient-resource indicators.

Interactive components must communicate normal, hovered, pressed, focused, selected and disabled states where applicable.

Maintain existing functional behavior.

---

## 8. Hero collection redesign

Replace unnecessarily text-heavy collection entries with compact, portrait-oriented hero cards.

Each card should display:

- Hero portrait or artwork placeholder.
- Hero name.
- Rarity stars.
- Archetype icon or compact identifier.
- Hero Level.
- Prestige indicator.

Detailed statistics and ability descriptions belong on the individual hero management page.

Preserve existing sorting, filtering, selection and navigation functionality.

Ensure the layout can accommodate a substantially larger future hero roster.

Use neutral artwork placeholders until production character assets are available.

---

## 9. Individual hero management pages

Apply the established visual language to the existing hero management pages.

Improve:

- Hero identity presentation.
- Portrait allocation.
- Stat readability.
- Section navigation.
- Level upgrade presentation.
- Ability descriptions.
- Prestige presentation.
- Equipment placeholders.
- Skin placeholders.

Avoid unnecessary repetition of information.

Group related statistics and controls logically.

Preserve all existing progression transactions and validation.

Do not implement additional progression mechanics.

---

## 10. Inventory presentation

Use compact item cards or entries displaying:

- Item artwork or placeholder.
- Item name.
- Quantity, where applicable.
- Rarity, where applicable.
- Relevant item level, where applicable.

Move detailed descriptions and attributes into item inspection.

Preserve existing inventory functionality.

Prepare consistent visual treatments for future equipment and crafting materials.

Do not implement equipment or crafting systems.

---

## 11. Hub presentation

Refine the existing hub into a coherent central navigation screen.

Preserve all existing destinations.

Use:

- Cool boreal background surfaces.
- Clear destination panels.
- Consistent navigation icons.
- A restrained currency display.
- Strong visual hierarchy.
- Adequate negative space.

Reserve space for future illustrated backgrounds and additional destinations.

Do not create nonfunctional destinations merely for decoration.

---

## 12. Combat interface

Prioritize the battlefield and participating heroes.

Establish the following general hierarchy:

### Upper interface

- Battle information.
- Pause controls.
- Playback speed controls.

### Central interface

- Battlefield.
- Combatants.
- Health bars.
- Shield overlays.
- Initiative and other relevant combat indicators.

### Lower interface

- Allied hero identification.
- Catalyst controls.
- Climax controls.
- Relevant ability readiness information.

### Optional diagnostic interface

- Combat log.
- Detailed targeting information.
- Numerical diagnostics.
- Developer inspection controls.

Developer information should be hidden from ordinary presentation unless explicitly enabled.

Do not remove access to existing diagnostics.

Preserve all combat functionality, including health and shield display behavior.

---

## 13. Battle results presentation

Apply the visual foundation to the results screen introduced in Build 6.5.

Clearly distinguish Victory and Defeat.

Improve the presentation of:

- Battle duration.
- Participating heroes.
- Survival status.
- Damage dealt.
- Damage received.
- Effective healing.
- Shielding granted.
- Retry and Return to Hub controls.

Use restrained celebratory or subdued visual treatments appropriate to the outcome.

Do not implement battle rewards.

---

## 14. Transitions and interaction feedback

Introduce lightweight, reusable interface animations.

| Interaction | Target duration |
|---|---:|
| Button hover | 100 ms |
| Button press | Brief compression |
| Menu transition | 180 ms |
| Tab transition | 120 ms |
| Level upgrade | Brief brass-colored pulse |
| Prestige upgrade | Distinct ornamental flourish |
| Insufficient resources | Brief warning highlight |
| Battle conclusion | 300 ms |

Durations are configurable presentation targets.

Use subtle fades, highlights and small positional or scale changes.

Avoid lengthy animations that interrupt repeated management tasks.

UI animation timing must remain independent of combat playback speed.

Animations must not delay or interfere with transaction validation, save operations or combat simulation.

---

## 15. Developer interface separation

Keep developer functionality accessible but visually separate from ordinary gameplay.

Hide diagnostic information behind clearly identified developer controls or toggles.

Preserve access to:

- Combat logs.
- Stat breakdowns.
- Targeting diagnostics.
- Progression testing controls.
- Other existing developer utilities.

Do not delete or disable developer functionality to improve visual presentation.

---

## 16. Asset preparation

Prepare reusable interfaces for eventual production assets.

Support replacement of placeholders with:

- Hero portraits.
- Character illustrations.
- Item icons.
- Currency icons.
- Material icons.
- Environmental backgrounds.
- Decorative textures.
- Interface ornamentation.

Use stable asset references and avoid embedding placeholder artwork directly into gameplay logic.

Do not generate or acquire production artwork during this build.

Document recommended asset placement and replacement procedures.

---

## 17. Acceptance checklist

### Visual consistency

- [ ] Existing screens use the centralized theme.
- [ ] The approved boreal palette is consistently applied.
- [ ] Typography and spacing are coherent.
- [ ] Text remains legible.
- [ ] Buttons and tabs have clear interaction states.
- [ ] Rarity colors are consistent.
- [ ] Prestige indicators are distinct from rarity.

### Management interfaces

- [ ] Hero collection cards are compact and readable.
- [ ] Individual hero pages have clear visual hierarchy.
- [ ] Inventory entries are less text-heavy.
- [ ] Existing progression controls remain functional.
- [ ] Navigation remains consistent.
- [ ] Larger collections remain manageable.

### Combat and results

- [ ] The battlefield receives appropriate visual priority.
- [ ] Ability controls remain accessible.
- [ ] Health and shield displays remain accurate.
- [ ] Developer diagnostics can be hidden and restored.
- [ ] Victory and Defeat screens follow the established visual language.
- [ ] Retry and Return to Hub remain functional.

### Animation and regression

- [ ] Menu transitions function correctly.
- [ ] Interaction feedback is visible and unobtrusive.
- [ ] UI animation timing is independent of combat speed.
- [ ] Repeated navigation does not create animation conflicts.
- [ ] Existing transactions remain functional.
- [ ] Existing saves remain compatible.
- [ ] Automated tests pass.

---

## 18. Explicitly out of scope

Do not implement:

- Production character artwork.
- Production environmental artwork.
- Final character animations or rigging.
- Final decorative textures.
- Equipment mechanics.
- New progression systems.
- Battle rewards.
- Shops.
- Summoning.
- Campaign progression.
- Crafting.
- Recycling.
- Relationships.
- CG galleries.
- Combat balance changes.

This is a visual foundation build, not a final artistic overhaul.

---

## 19. Required delivery

Provide:

1. Implementation summary.
2. Files and scenes modified.
3. Centralized theme and component documentation.
4. Font assets and applicable licenses.
5. Instructions for replacing artwork placeholders.
6. Screenshots of updated interfaces where possible.
7. Automated test results.
8. Beginner-friendly manual testing instructions.
9. Known limitations and visual deviations.
10. Acceptance checklist.
11. Pull request for developer review.

Do not merge without developer approval.
