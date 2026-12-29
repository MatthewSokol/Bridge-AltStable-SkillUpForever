# Integration: AltStable + SkillUp Forever

WoW **Forever** addon (interface 16001) in `Bridge_AltStable_SkillUpForever/`. SkillUp Forever plans the leveling route of the character you're playing. This bridge brings that advice to every alt in AltStable.

Bridges follow the Integrations pattern (sibling repo `Integrations`, README "For bridge authors"): `## X-Bridge` names the two folders, `## X-Bridge-Command` the slash command, the settings are an Esc > Options page named exactly after the TOC title (registered at PLAYER_LOGIN), and `/assu settings` calls `Integrations.Open(<folder>)` when Integrations is loaded.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Debug: `/assu log verbose`, `/assu status`. Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill.

Tests: `node tools/test.js` (files and TOC) and `node tools/harness.js tools/smoke.lua` (fengari; runs the installed AltStable's own code with made-up characters; once: `cd tools && npm install`).

`Page.lua` (the tab in AltStable: characters at the left, foldable sections at the right) and `Waypoint.lua` are the same in Bridge-AltStable-SkillUpForever and Bridge-AltStable-WhatsTraining: tell the other bridge's session about a fix to either.

`_notes/` (not in git) has the maps of the other addons' code this bridge uses, and the newest bridge's tour, popup and test files to adapt.

## Rules

- Read the other addons' data and call their own functions only. Never write to AltStable's saved data or `SkillUpForeverDB`.
- Every hook checks that the function it wraps exists, and `/assu status` says when one is missing.
- SkillUp is GPL-3: call its public API (`SkillUpForever.API`), never copy its code or data into this repo.
- Its route, shopping list and tracking cover only the logged-in character; an alt shows the plan saved at its last login, with its age.
- Trainers and places belong to the What's Training? bridge: when `Bridge_AltStable_WhatsTraining` is loaded, this one doesn't repeat them.
- Nothing trains, buys or crafts. No real character, guild or realm names anywhere in the repo.

## Demo

Not built yet (backlog 6).
