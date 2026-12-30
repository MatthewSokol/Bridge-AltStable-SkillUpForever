# Changelog

## [Unreleased]

## [1.0.1] - 2026-12-30

### Fixed
- **Freezes of about 3 seconds** after a login and during play, on a character with a long route: the bridge now waits until SkillUp Forever has finished planning. Until then you see the last route, and clicks on a step ask you to wait.
- A click on a step no longer sets the wrong waypoint after the route has changed.

### Known issues
- Released without a full check in game of: the Recipe Book lines, the next step on hover, the right-click menu entry, waypoints, the tracker switch, the shopping list and trip, the demo tour's last steps, and playing next to the What's Training? bridge or Addon Mender's recipe links.

## [1.0.0] - 2026-12-30

### Added
- **Skill-ups tab in AltStable:** every character's professions in one place: SkillUp Forever's route, what it still needs, its best known recipes and what a trainer teaches it now, with fees and the chance of a skill-up. Also from the right-click menu on a character, and `/assu show [name]`.
- **Saved routes for alts:** the route of the character you're playing is saved at login and when it changes. An alt shows its last one, with its age, and leaves out the steps it has passed.
- **Recipe Book lines:** an open recipe shows the chance of a skill-up at the picked character's rank, the trainer's fee and SkillUp's drop chances.
- **Next step on hover:** a profession's rank in AltStable shows that character's next step.
- **Waypoints, tracker and shopping list:** for the character you're playing, by clicking in the tab or with `/assu go`, `track`, `shop` and `trip`.
- **Demo tour:** `/assu demo` walks through the tab with made-up characters. Nothing of it is saved.
- **Welcome and What's new popups:** once after a fresh install or an upgrade, with a Take the tour button. `/assu whatsnew` shows it again.
- **LagLens reports:** with LagLens installed, its snapshots show how often the tab redraws and how long the slowest save took. Optional.

