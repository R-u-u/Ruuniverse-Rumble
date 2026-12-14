# Ruuniverse Rumble — Long-term development roadmap

This roadmap records the game's intended direction. Each implementation milestone requires separate approval from the creative director. See [DESIGN.md](DESIGN.md) for the current prototype and its rules.

## Game identity

Ruuniverse Rumble is a lightweight, single-player, incremental 2D arena RPG inspired by AFK Arena. The final art direction calls for illustrated characters and environments without pixel art.

## Character rarity and acquisition

Each character has an innate rarity from one to six stars. One- through five-star characters are commonplace or otherwise nameless. Six-star characters are named Ruuniverse original characters (OCs).

Players acquire every six-star character for the first time through natural story progression. Each character becomes eligible for the summon pool only after the player completes that character’s story unlock. Subsequent copies contribute to Prestige. Summon probabilities remain provisional.

## Character progression

Four systems shape a character’s growth.

| System | Intended effect |
| --- | --- |
| Level | Each level grants fixed stat increases. Milestones require special materials and grant larger bonuses. |
| Prestige | Duplicate copies grant percentage improvements across character statistics. Prestige may also unlock or modify abilities. |
| Gear | Weapons and armor provide randomized flat or percentage stat modifiers. Equipment level and upgrades influence those modifiers. |
| Abilities | Players upgrade each of four abilities independently. Advancement includes milestones and material requirements. |

### Ability structure

Basic attacks are independent of all four ability slots.

| Slot | Ability | Activation |
| --- | --- | --- |
| 1 | Catalyst | Manually activated combat ability |
| 2 | Passive | Passive |
| 3 | Passive | Passive |
| 4 | Climax | Manually activated ultimate |

### Progression materials

The inventory holds progression items and materials separately from currencies. Players use materials to advance heroes, abilities, weapons and armor.

### Skins

Alternative appearances may change abilities and playstyles. A skin’s impact can range from a minor mechanical adjustment to a substantially different character build.

## Currencies

| Currency | Intended use |
| --- | --- |
| RuuCoin | Premium currency that can substitute for other currencies at variable exchange rates. |
| Drachma | Common currency for basic hero and gear upgrades and ordinary purchases. |
| Ambrosia | Currency for character summoning. |
| Halcyon Gem | Rare currency for buying Ambrosia, rare gear, hero copies and other valuable items. |

Currency exchange rates and acquisition rates remain undefined.

## Combat systems

- Derive each hero’s effective combat statistics from all applicable progression systems.
- Use speed-based initiative to determine when combatants act. Aggro and targeting rules determine whom they target.
- Support character-specific Catalysts, passives and Climaxes through modular combat effects and ability modifiers.
- Allow team combinations to empower specific groups of heroes. These combinations may modify existing abilities or introduce new ones.

## Hub world

Players return to a central hub after combat. From there, they can manage heroes, configure parties, review inventory and equipment, visit shops, exchange currencies and summon characters. The hub also provides access to story progression, the Dojo, Tower Trials and future game modes.

## Character development

Character development includes affinity and interpersonal relationships, unlockable dialogue, individual character stories and lore. Players can also collect character illustrations (CGs).

## Development guidelines

- Implement systems incrementally through separately approved milestones. A roadmap entry alone does not authorize implementation.
- Preserve existing functionality and regression tests. Keep individual characters and their interactions out of hardcoded core logic.
- Obtain creative director approval before finalizing formulas, prices, drop rates, progression ceilings or character abilities.
- Commit documentation changes separately from gameplay changes.
