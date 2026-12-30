# Integration: AltStable + SkillUp Forever

SkillUp Forever plans the profession leveling route of the character you're playing. This bridge brings that advice to every alt in AltStable: each character's route, its chance of a skill-up on every recipe, and what a trainer can teach it right now.

## What makes Integration: AltStable + SkillUp Forever different

- SkillUp Forever only plans for the character you're on. This keeps each character's last route, so you can check any alt without logging in on it.
- The chances are worked out again for the rank the alt has now, and steps it has already passed are left out.
- It only uses SkillUp Forever's public API and AltStable's own functions. It never changes either addon's saved data.

## Features

- **Skill-ups tab in AltStable:** your characters at the left, and one foldable section per profession at the right, with a search box. SkillUp's route, what it still needs, and the recipes a trainer teaches that character now, with the fee.
- **Routes for alts:** each character's route is saved while you play it. On an alt you see how old it is and the rank it was made at.
- **Recipe Book lines:** an open recipe in AltStable's Recipe Book also shows the chance of a skill-up at the picked character's rank, the trainer's fee, and SkillUp's drop chances.
- **Next step on hover:** hover a profession's rank on AltStable's Skills page to see that character's next step.
- **For the character you're playing:** click a buy or train step for a waypoint, put a profession on SkillUp's tracker, see its shopping list and plan the trip.

The chances are estimates. They leave out SkillUp's talent bonus, which belongs to the character you're playing.

## How to use

1. Install it next to AltStable and SkillUp Forever, and restart the game.
2. Open AltStable and pick **Skill-ups** at the left, or right-click a character and choose **Skill-ups**.
3. Log in on each alt once: that saves its route. Open its professions once too, so AltStable can read its recipes.

New here? Type `/assu demo` for a two-minute tour with made-up characters.

## Game versions

WoW Forever (interface 16001). Needs AltStable and SkillUp Forever. AltStable's Recipe Book has to be on (it is by default) for the recipe lists.

## Within the game's rules

The bridge never trains, buys, crafts or sends anything. It shows information, sets waypoints and changes SkillUp's own tracking when you click.

## Commands

- `/assu` - settings (also `/assu settings`, `/assu options`)
- `/assu show [name]` - the Skill-ups tab, on that character
- `/assu go [profession]` - a waypoint to your next trainer or vendor
- `/assu track <profession>` - on or off SkillUp's tracker and shopping list
- `/assu shop` - SkillUp's shopping window
- `/assu trip` - waypoints to the vendors on your shopping list
- `/assu demo` - a short tour with made-up characters (`demo next`, `back`, `off`)
- `/assu whatsnew` - what's new in this version
- `/assu status` - what the bridge can see
- `/assu log off|basic|verbose` - chat logging
- `/assu help` - this list

## Works with Integrations

[Integrations](https://github.com/MatthewSokol/Integrations) (`/intg`) gathers your bridges in one window and shows this bridge's settings on its own tab. It's optional.

<!-- feature-status:start -->
## Feature status

### In Beta

In the Beta version. To get Betas in the CurseForge app, right-click the addon and set its release type to Beta.

- **Skill-ups tab in AltStable:** every character's professions in one place: SkillUp Forever's route, what it still needs, its best known recipes and what a trainer teaches it now, with fees and the chance of a skill-up. Also from the right-click menu on a character, and `/assu show [name]`.
- **Saved routes for alts:** the route of the character you're playing is saved at login and when it changes. An alt shows its last one, with its age, and leaves out the steps it has passed.
- **Recipe Book lines:** an open recipe shows the chance of a skill-up at the picked character's rank, the trainer's fee and SkillUp's drop chances.
- **Next step on hover:** a profession's rank in AltStable shows that character's next step.
- **Waypoints, tracker and shopping list:** for the character you're playing, by clicking in the tab or with `/assu go`, `track`, `shop` and `trip`.
- **Demo tour:** `/assu demo` walks through the tab with made-up characters. Nothing of it is saved.
- **Welcome and What's new popups:** once after a fresh install or an upgrade, with a Take the tour button. `/assu whatsnew` shows it again.
- **LagLens reports:** with LagLens installed, its snapshots show how often the tab redraws and how long the slowest save took. Optional.

<!-- feature-status:end -->

## Support

Report bugs and ideas in the CurseForge comments. `/assu status` shows what to include.

## License

MIT
