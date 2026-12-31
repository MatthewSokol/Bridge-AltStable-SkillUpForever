# Backlog

First version, 1.0.0:

- [x] P2 **1 Saved plans:** at login and when SkillUp's plan changes, save this character's route (steps, next crafts, reagents), rank and time per profession, replacing the last one.
- [x] P2 **2 Skill-ups tab:** the shared page (Page.lua), one foldable section per profession: next steps, crafts, what it still needs, and what the alt can train at its rank with the fee. For alts, "as of" and the rank it was planned at; skill-up chances recomputed at the alt's current rank.
- [x] P2 **3 Recipe Book lines:** in the open recipe, the skill-up chance at the picked character's rank, the trainer fee and SkillUp's drop chances, for any alt.
- [x] P2 **4 Skills and summary tooltips:** the next step on a profession cell.
- [x] P2 **5 For the character being played:** go to a step (waypoint), shopping list, plan trip, track.
- [x] P2 **6 Demo tour, Welcome and What's new popups, icon, README, tests for each feature.**
- [x] P2 **7 A row in the Integrations library,** through the Integrations Hub session.
- [x] P3 **8 CurseForge link in the Integrations library:** sent to the Integrations Hub session on 2026-12-30; it goes out in the next Integrations patch.
- [x] P1 **9 Freezes of about 3 seconds after a login and in play** on a character with a long route (Perf Tuning, 2026-12-29): ask SkillUp only when it's idle. Fixed in 1.0.1.
- [ ] P1 **10 Screenshots for the README and the CurseForge gallery** #screenshot-retake
  - [ ] 10.1 `route.png`, `alt.png`, `shopping.png` (demo): sitting 2026-12-30 09:30, steps on https://claude.ai/artifact/LRqLKDwswtj3S9vuUXgpTG
  - [ ] 10.2 Recipe Book lines and the next step on hover (real play, every name cropped or painted out): sitting 2027-01-01 10:10, steps on https://claude.ai/artifact/SzTNTAHfq6Li1PgNvzT9Es
  - Sitting addons: `Bridge_AltStable_SkillUpForever AltStable AltStableProfessions SkillUpForever !BugGrabber BugSack` (AltStableProfessions is the Recipe Book; companions.js doesn't list it).
- [ ] P4 **11 The Shopping button and `/assu shop` skip the wait for SkillUp's planning** (Perf Tuning, 2026-12-30): soon after a login the window plans every tracked route in one frame. With the next code change: in `ns.OpenShopping` (Tab.lua), `if StillPlanning() then return end` right after the `SlashCmdList.SKILLUPFOREVER` check, before AltStable's sheet is hidden, with a case in `tools/test-busy.lua`.
  - [ ] 11.1 In game: `/assu shop` right after a login says SkillUp is still planning and opens nothing; a minute or two later it opens without a stop.
