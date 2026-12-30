# Integration: AltStable + SkillUp Forever

WoW **Forever** addon (interface 16001) in `Bridge_AltStable_SkillUpForever/`. SkillUp Forever plans the leveling route of the character you're playing. This bridge brings that advice to every alt in AltStable.

Bridges follow the Integrations pattern (sibling repo `Integrations`, README "For bridge authors"): `## X-Bridge` names the two folders, `## X-Bridge-Command` the slash command, the settings are an Esc > Options page named exactly after the TOC title (registered at PLAYER_LOGIN), and `/assu settings` calls `Integrations.Open(<folder>)` when Integrations is loaded.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Debug: `/assu log verbose`, `/assu status`. Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill.

Tests: `node tools/test.js` (files, TOC, rules) and `node tools/harness.js tools/<smoke|test-*>.lua` (fengari; runs the installed AltStable's own code with made-up characters, and `tools/skillup-fake.lua` for SkillUp's API; once: `cd tools && npm install`).

`Page.lua` (the tab in AltStable: characters at the left, foldable sections at the right) and `Waypoint.lua` are the same in Bridge-AltStable-SkillUpForever and Bridge-AltStable-WhatsTraining: tell the other bridge's session about a fix to either.

`_notes/` (not in git) has the maps of the other addons' code this bridge uses, and the newest bridge's tour, popup and test files to adapt.

## Rules

- Read the other addons' data and call their own functions only. Never write to AltStable's saved data or `SkillUpForeverDB`.
- Every hook checks that the function it wraps exists, and `/assu status` says when one is missing.
- SkillUp is GPL-3: call its public API (`SkillUpForever.API`), never copy its code or data into this repo.
- Its `Professions`, `ShoppingList`, `Navigate` and `ShoppingTrip` plan every route in one frame (3 seconds, with a long one): never call them unless `ns.SkillUpIdle()`; reads go through `ns.Ask` (Plans.lua, `tools/test-busy.lua`).
- Its route, shopping list and tracking cover only the logged-in character; an alt shows the plan saved at its last login, with its age.
- Trainers and places belong to the What's Training? bridge: when `Bridge_AltStable_WhatsTraining` is loaded, this one doesn't repeat them.
- Nothing trains, buys or crafts. No real character, guild or realm names anywhere in the repo.

## Demo

`/assu demo` (Demo.lua data, Tour.lua panel) runs in the real Skill-ups tab. While it runs, everything the bridge reads comes from `ns.demo` (Skill.lua, Plans.lua and `ns.API()` check it), so nothing is added to AltStable's data and nothing is saved. Every action says what it would do instead. `/assu demo shots` (DemoShots.lua, dev only) hides the DEMO label and the panel; `/assu demo shots route` goes straight to one shot (AltStable hides the chat while it's open). Works on any character.

| Scenario | Shows | Screenshot |
| --- | --- | --- |
| tab | the tab: characters and sections | none |
| route | a live route with chances, needs, and what a trainer teaches | `docs/screenshots/route.png` |
| shopping | tracker switch and shopping list | `docs/screenshots/shopping.png` |
| alt | an alt's saved route, with its age | `docs/screenshots/alt.png` |
| train | an alt without a saved route | none |
| book | explains the Recipe Book lines and the hover: AltStable's own pages can't show made-up characters without writing to its data | real play, names hidden |
| done | how to start for real | none |
