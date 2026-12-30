# Release testing checklist

A standing checklist: each unit of work adds its group, so it always holds everything the next release needs tested. Every row starts with an outline id. `auto executed` rows Claude runs; untagged rows are yours, in game. A problem written on a row is a failed test and blocks the release unless you defer it.

## 1 Automated

- [x] 1.1 The pipeline's check, test, tryout and verify stages pass `auto executed · after each change` [beta] [P1]

## 2 First version: the quick check

- [x] 2.1 After a full game restart, the Welcome popup shows once, `/assu status` says AltStable, SkillUp Forever and the Recipe Book are ready with no red lines, and there are no Lua errors [beta] [P1]
- [x] 2.2 `/assu show` opens AltStable on Skill-ups with your own professions, and each route matches SkillUp's own Route page [beta] [P1]
- [x] 2.3 Pick an alt you haven't logged in on since installing: its best known recipes and what a trainer teaches it, with fees, look right [beta] [P1]
- [x] 2.4 Log in on another character, wait 15 seconds, then pick the first one: its route shows, with its age and the rank it was made at [beta] [P1]
- [ ] 2.5 Screenshot: `/assu demo shots route`, Print Screen, Escape; then the same with `/assu demo shots alt` and `/assu demo shots shopping` (the user shipped the 1.0.0 Beta without it) [backlog] [P1]
- [ ] 2.6 Screenshots from real play, names hidden: the Recipe Book lines and the next step on hover (BACKLOG 10.2) [backlog] [P1]

## 3 First version: the rest

- [ ] 3.1 In AltStable's Recipe Book, pick an alt and open a recipe it can learn: "Skill-up" and "Trainer fee" lines appear once each; a dropped recipe has a "Drop chance" line [backlog] [P2]
- [ ] 3.2 With Addon Mender's recipe links on, the same recipe still shows its Link, Trainer, Vendor and Quest lines, none twice [backlog] [P2]
- [ ] 3.3 Hover a profession rank on AltStable's Skills page (and Account Summary, if it has profession columns): the next step shows, once, however often you hover [backlog] [P2]
- [ ] 3.4 Right-click a character in AltStable: Skill-ups is in the menu and opens the tab on it [backlog] [P2]
- [ ] 3.5 Click a buy or train step of the character you're playing, or type `/assu go`: a waypoint is set to the right place [backlog] [P2]
- [ ] 3.6 Click "On SkillUp's tracker" twice: the profession leaves SkillUp's tracker and comes back, and the Shopping list section follows once SkillUp has planned again [backlog] [P2]
- [ ] 3.7 `/assu shop` opens SkillUp's shopping window, and `/assu trip` sets its waypoints [backlog] [P2]
- [ ] 3.8 Gain a skill point with the tab open: the rank and chances follow within a few seconds, with no stutter [backlog] [P2]
- [ ] 3.9 `/assu demo`: every step shows made-up characters under a DEMO label; End tour, and closing AltStable, bring your own back [backlog] [P2]
- [ ] 3.10 `/assu` opens the settings in Integrations (or Esc > Options without it), and the Chat logging choice sticks after `/reload` [backlog] [P2]
- [ ] 3.11 With the AltStable + What's Training? bridge on too, both tabs work, and an alt's train steps show only the fee here [backlog] [P2]
- [ ] 3.13 In AltStable's Options turn on "World camera presentation" (its default), close AltStable, then `/assu demo`: the tour panel shows although the game UI is hidden. Outside the tour, clicking a buy or train step answers at the bottom of the tab, and "Open SkillUp's shopping window" closes AltStable and shows it. Turn the option off again if you prefer [backlog] [P2]
- [ ] 3.12 Fold a section, `/reload`: it's still folded [backlog] [P3]

## 4 No more freezes (1.0.1)

On the character with the longest SkillUp route. Fails if the game stops for a moment.

- [x] 4.1 `/reload`, and within the first minute hover its profession rank in AltStable and open the Skill-ups tab: no freeze, and its last route shows (proven from the saved data of the evening of 2026-12-29: 40 LagLens snapshots, slowest answer 8.8 ms, no freeze charged to the bridge) [beta] [P1]
- [x] 4.2 About three minutes after that `/reload`, the tab's title says "live", and `/assu status` says SkillUp's slowest answer took under 100 ms (proven from the saved data of the evening of 2026-12-29: 40 LagLens snapshots, slowest answer 8.8 ms, no freeze charged to the bridge) [beta] [P1]
- [x] 4.3 Learn a recipe or gain a skill point, then play on for two minutes: no freeze, and `/assu status` still says under 100 ms (proven from the saved data of the evening of 2026-12-29: 40 LagLens snapshots, slowest answer 8.8 ms, no freeze charged to the bridge) [beta] [P1]
- [ ] 4.4 Right after a `/reload`, click a buy or train step in the tab: a line asks you to wait. A few minutes later the same click sets the right waypoint [backlog] [P2]
