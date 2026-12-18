# WoWXUI: research and design choices

The CoA product targets both Grimfall and Ascension's 3.3.5-style client; Forever is a separate product with modern APIs. A shared idea is not automatically shared code. Favor restrained, game-native presentation, understandable defaults, optional features, and client behavior that continues to work in combat. Research references inform designs; they are not evidence that WoWX already has those features.

## Healer party and raid frames — current priority

- [ElvUI for WotLK](https://github.com/Roflsockie/ElvUI-WotLK) demonstrates a coherent full UI, secure group-unit handling and compact group layouts. WoWX can provide the useful information without reproducing its visual identity or breadth of configuration.
- [XPerl CoA](https://github.com/imag187/XPerl/tree/Conquest-of-Azeroth) is particularly relevant to the custom-class work and existing player expectations. Use it as an audit reference, not as proof that its old resource IDs or artwork mappings are correct on every server.
- [HealBot CoA](https://github.com/linnyexe/HealBot-CoA) is worth studying for healer workflows, including binding actions to units and presenting healing information. Its behavior and licensing need a closer audit before choosing or copying any implementation.

The first WoWX group-frame candidate has secure target buttons, health, power, level/name, raid markers, ready checks and three harmful-aura icons with type colors; it is opt-in and needs actual group/combat testing on both clients. Range warnings offer a choice of fading the frame or tinting the health bar red. It also shows incoming heals where the client exposes that data. The user selected several type-colored harmful effects as the default. While awaiting the user's helpful-effect preference, the provisional default is two player-cast buffs with temporary effects first; a Unit Frames switch can hide them. This does not distinguish healing spells from other player-cast buffs, and live validation is pending. It is not yet XPerl or ElvUI parity. Discuss and verify the next decisions with the user: which debuffs and buffs to show together; click-to-heal and keybind interaction; absorbs and resurrection indicators where these clients actually expose them; pets, threat and raid subgroup layout. Custom-class dispels must be observed before claiming that a Sun Cleric can remove a given type. A harmful aura's type is not proof the player can dispel it.

## Exploration and maps

[GatherMate 3.3.5 and database](https://github.com/stevemcqueenz/gathermate-and-database-3.3.5a) provides a relevant reference for resource nodes and maps. WoWX's discovery prototype records observations, not confirmed spawn timers: see `MAP_AUDIT.md`. Decide together whether an optional seed dataset is desirable once basic discovery and map/minimap placement work. Waypoints and quest guidance are separate design decisions; prefer clear in-world/minimap guidance without implying that unverified quest databases work on custom servers.

## Damage and healing meters

[Recount 3.3.5](https://github.com/cornernote/wow-3.3.5-addons/tree/master/Recount) is a relevant reference for a small encounter meter and breakdowns. A WoWX meter could replace another standalone addon while preserving the native look. First agree on the default views, encounter segmentation, reset policy and detail level; verify combat-log coverage, pets and performance on both CoA servers before promising accurate numbers.

## Convenience and the full suite

[Leatrix Plus Ascension](https://github.com/Xurkon/Leatrix-Plus) illustrates small convenience functions that could reduce addon clutter. Audit individual features and compatibility before proposing defaults: automation, repairs, selling, social and quest conveniences have different user preferences and server rules. Continue auditing unit-frame status, bags, bars, cast information, profiles and accessibility against native behavior and relevant addons. Build incrementally; player-facing toggles should control recognizable features rather than expose internal subsystems.

Every candidate needs a separate choice of scope and a live compatibility check. Do not copy code or assets without checking its actual license and attribution requirements. The goal is a cohesive suite, not a claim of parity before the work and testing are complete.
