# Backlog

First version, 1.0.0:

- [x] P2 **1 Saved plans:** at login and when SkillUp's plan changes, save this character's route (steps, next crafts, reagents), rank and time per profession, replacing the last one.
- [x] P2 **2 Skill-ups tab:** the shared page (Page.lua), one foldable section per profession: next steps, crafts, what it still needs, and what the alt can train at its rank with the fee. For alts, "as of" and the rank it was planned at; skill-up chances recomputed at the alt's current rank.
- [x] P2 **3 Recipe Book lines:** in the open recipe, the skill-up chance at the picked character's rank, the trainer fee and SkillUp's drop chances, for any alt.
- [x] P2 **4 Skills and summary tooltips:** the next step on a profession cell.
- [x] P2 **5 For the character being played:** go to a step (waypoint), shopping list, plan trip, track.
- [x] P2 **6 Demo tour, Welcome and What's new popups, icon, README, tests for each feature.**
- [x] P2 **7 A row in the Integrations library,** through the Integrations Hub session.
- [ ] P3 **8 CurseForge link in the Integrations library:** send it to the Integrations Hub session once the project is published.
- [ ] P1 **9 Freezes of about 3 seconds after a login and in play** on a character with a long route (Perf Tuning, 2026-12-29): ask SkillUp only when it's idle. Fixed on `fix/skillup-freeze`; waits for a play test, then ships as the 1.0.1 Beta. 1.0.0 is not promoted to Release with this in it.
