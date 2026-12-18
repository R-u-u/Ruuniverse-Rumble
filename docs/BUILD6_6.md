# Build 6.6 · The Boreal Storybook

[Visual brief and full checklist](BUILD6_6_SPECIFICATION.md) · [Gameplay reference](../DESIGN.md) · [Upgrade tests](BUILD6_TESTING.md)

The four hub destinations, saved heroes, combat rules and upgrade prices are unchanged. This build reorganizes the existing screens around browsing, comparing and acting. The arena now binds the previously empty energy bar to the same fighter energy used by the number and skill checks. HP and shield signals, cap and timing remain unchanged. No save migration is required.

![Hub and four destinations](screenshots/hub.png)

## Screen gallery

These are Godot captures at 1120 × 760 using disposable test profiles. The invested Tank is Level 25, P3 with a Level 8 Catalyst. The loss shows the starter party.

| Screen | What to look for |
| --- | --- |
| [Heroes](screenshots/heroes.png) | Six portraits per row, rarity stars and independent Prestige markers |
| [Overview](screenshots/level.png) · [Abilities](screenshots/catalyst.png) · [Prestige](screenshots/prestige.png) | Current and projected values, milestones and purchase controls |
| [Equipment](screenshots/equipment.png) · [Inventory](screenshots/inventory.png) | Read-only equipment, compact entries and item inspection |
| [Party](screenshots/party.png) | Assigned slots and shared hero identification |
| [Arena](screenshots/arena.png) | Controls above the field and three allied action panels below |
| [Victory](screenshots/end.png) · [Defeat](screenshots/loss.png) | Duration, survival, damage dealt and taken, actual healing and granted shields |

## Manual acceptance

**Use a test profile or make a backup first.** Close all game versions. With the project open in Godot, choose Project → Open User Data Folder and copy the folder elsewhere. Developer grants, purchases and formation changes save immediately.

1. Extract the whole preview ZIP. Keep Rumble.pck beside Rumble.exe on Windows or Rumble.x86_64 on Linux. Start the executable. Alternatively import project.godot in Godot 4.7.2 and press F5.
2. Check your name, balances and formation. Hover a destination, press and release it, then try Tab and Enter. Open Heroes, filter by archetype, sort by level and click a card. Compare its stars, level and P number with the page. Switch tabs quickly. Return to the collection and check the filters.
3. On an unfunded profile try Next milestone. Check the warning and disabled purchase. In the hub choose DEV · Profile → Test resources and go back. Open Tank, preview the next milestone and buy it. Watch the heading pulse. Try Abilities and upgrade one track. Fuse through P3 and P6. Count the filled diamonds and check the original star color. Reopen the game to verify the saved changes.
4. Open Inventory, inspect several Milestone-Makers and filter to Unique equipment. If empty, check the empty message. Add a test item from DEV · Profile → Add unique and inspect it. Try Party, remove one member, go back, cancel the discard dialog, then discard. Confirm the original party remains.
5. In Combat Arena try 0.5× and 4×. Pause, click an inspection button, close it and resume. Watch energy fill and spend it on a ready Catalyst or Climax. Use Tank’s Guard break to see the shield strip separately from HP. Open and close DEV log. Under DEV → Progression lab look for live targeting and stat breakdowns. Exit without edits.
6. For both outcomes use a fresh starter formation. Leave it alone for defeat, then Retry Battle and use available Catalysts frequently for victory. Check the report columns, retry reset and Return to Hub. Repeat navigation and check that the log starts hidden.

### Review checklist

- [ ] Warm management and cool world screens, readable type and visible hover, focus, press, selection and disabled states.
- [ ] Independent stars and Prestige, compact cards, accessible filters and inspectable item details.
- [ ] Purchases, insufficient funds, saved upgrades, party drafts and read-only tabs behave correctly.
- [ ] Arena meters, manual actions, developer controls, both reports, retry and return work.
- [ ] Motion stays brief across speeds and repeated input. Existing profiles reopen correctly.

## Component and file guide

| Files | Responsibility |
| --- | --- |
| ui/boreal.tres, ui/boreal.gd, ui/fonts/ | Base Theme, tabular Inter numerals, Cinzel display variation, palette, spacing, type sizes, cached warm and cool variations and motion |
| ui/screen.gd, ui/mark.gd | Shared controls, currency row, optional textures, neutral icons, stars and six Prestige diamonds with double outlines at 3 and 6 |
| ui/management.gd, ui/hero_browser.gd, ui/heroes.gd | Confirmation, selection, filters, scroll containers, roster cards and grid |
| ui/hero_page.gd, ui/party.gd, ui/inventory.gd, ui/inspection.gd | Per-instance tabs, level meter, stat comparisons, party and item details |
| ui/hub.gd, ui/main.gd, ui/results.gd | Runtime layouts in hub.tscn and main.tscn and the result overlay. Existing scene files need no structural changes |
| arena/actor.gd, arena/valley.gd | Overhead meters, type, recolored placeholder environment and optional backdrop |
| player/dev_panel.gd, ui/diagnostics.gd | Developer-only controls, raw profile identifiers and live diagnostics |
| export_presets.cfg, tests/visual.gd, tests/management.gd, tests/outcomes.gd, tests/stat_resolution.gd | License inclusion and coverage for the new components, grid, player labels and stat table |

Extend ui/screen.gd for a world screen or ui/management.gd for warm management. Use panel, label, centered, mark, button and meter. The default button is secondary. Choose Primary, Danger, Navigation, Card or Tab for special cases. Use toggle mode for persistent selection. Meter variations include Health, Shield, Initiative, Energy and Level. The overhead actor draws directly using the same palette and existing width functions. Rarity indexes 1–6 match the brief. Ash is lifted for reading secondary text and brass is lightened for small labels. Health, shield, success and warning colors are functional accents.

Boreal motion is local to the control. A new tween replaces any existing tween for the same property. Hover takes 100 ms, compression 65 ms, menus 180 ms, tabs 120 ms, conclusions 300 ms and feedback 380 ms. UI feedback follows the transaction result. It never advances or delays combat or saves.

The unmodified variable fonts come from Google Fonts [Cinzel](https://github.com/google/fonts/tree/main/ofl/cinzel) and [Inter](https://github.com/google/fonts/tree/main/ofl/inter). Retain the [Cinzel license](../ui/fonts/Cinzel-OFL.txt) and [Inter license](../ui/fonts/Inter-OFL.txt), both SIL OFL 1.1. Godot can supply individual missing glyphs such as stars.

### Replacing placeholders

Create the relevant folder under the project root, add a PNG and let Godot import it. Reopen the screen and re-export both platforms. Missing files use procedural placeholders. Match case. Keys use Godot String.validate_filename(), so a slash becomes an underscore. Pick unique sanitized names. Keep transparent icons padded inside their frames. Changing art requires no save edit.

| Path beneath art/ | Key and use |
| --- | --- |
| portraits/, illustrations/ | Hero definition ID plus .png, for example demo_a1.png. A square portrait and a wider page illustration fit within their allotted space |
| items/, materials/ | Item definition or stack key, for example milestone-maker-4.png |
| currencies/ | Currency name, for example Drachma.png |
| ornaments/ | Heroes.png, Party.png, Inventory.png, Combat Arena.png or sky.png |
| backgrounds/ | world.png or management.png at 1120 × 760, valley.png at 1120 × 470. An explicit battlefield texture takes priority |
| textures/ | Optional repeating world.png and management.png overlays. Supply transparency in the file |

## Verification and limits

Run the [headless commands](../DESIGN.md) from the repository root, starting with godot --headless --import for the fonts. Godot 4.7.2 returned zero failures in all 12 suites. Combat and presentation passed. Counted checks were systems 99, observability 87, persistence 75, loop 75, vitals 510, management 1,075, stat resolution 1,180, progression 120, outcomes 131 and visual 63. Management includes 126 heroes and 240 inventory records. The updated assertions inspect the actual grid, individual page and Party view, and check that raw instance IDs stay out of player labels.

The launch smoke check and both exports passed. Six isolated Linux launches covered creation, reopening, schema 2, legacy migration, corruption recovery and protection of a future version. Windows runtime and physical display testing await manual review.

The layout scales from a fixed landscape canvas. Long names can clip, especially in compact cards. Inventory falls back to the item key when no display name exists. Cards are created per record, with scrolling and no virtualization. The compact starter roster leaves space for more rows. Portraits and icons are symbolic. No final art, new mechanics, rewards or balance changes are included.
