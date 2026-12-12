# Changelog

## 1.1.1
- New: choose what to block. The ModUtils menu has a second section, "Chilling in the Void: what to block",
  with a checkbox for every spook (about 100), sorted into Signals, Creatures, Ghosts and figures, Events,
  Sky and weather, 3 AM and Objects and places. Uncheck one to keep it in your game.
- Without ModUtils the same works through the new KEEP_SPOOKS setting in main.lua.
- A signal switched back on gets its normal chance to show up again.
- The Insomniac and the Cognition (its rare version that crashes the game) have separate checkboxes.

## 1.1.0
- New: in-game options menu through ModUtils (by Acitulen), now installed as a dependency. The main
  settings show up under Settings > Mod configs (or Ctrl+Shift+C in game). If you disable ModUtils,
  the mod works as before and uses main.lua.
- The F8 report has an "Options menu" line that shows whether the menu is working.

## 1.0.4
- Fix: the Kerfur robot spun in place instead of going to servers. The mod removed its invisible
  pathfinding helper (grayboarPawn), which it shares with the gray boars. Gray boars stay removed.
  Reload your save after updating so the Kerfur gets a new helper.

## 1.0.3
- Signals check against the wiki: three more scary signals never show up now: deer (undead deer
  at night), process (bloody skeleton) and ker (creepy Kerfur Omega that hits you in your sleep).
- If a blocked signal still arrives another way (for example already on a drive in an old save),
  what it would cause is removed too: the evil ending timer, the undead deer, the toilet duende,
  the creepy Kerfur and the blood decal.
- README: each blocked signal now says what it would have triggered.
- Unblocked angry Ariral, coffin, corpse and flesh: they only have creepy pictures and trigger nothing.

## 1.0.2
- Forbiddens audit: now also removes the Corpsewalker, the Exit Door (12 h of play), the Mountain People
  and a dark figure that appears behind you in a trigger box. See the README for the full Forbiddens list.

## 1.0.1
- Bug reports now go to GitHub: https://github.com/matla00/ChillingInTheVoid/issues
- The F8 report shows a "Mod status" line (active, or why not yet, and how many things were removed).

## 1.0.0
- Initial release.
- Removes the spooks, scares, dreams, 3 AM events, scary signals and meta paranoia in Infinite,
  Custom and Ambient. Maintenance, food and wildlife stay.
- F8 writes a report file of everything within 50 m, to help find spooks that were missed.
- Short log: one line per removal, and the same line at most once every 30 seconds.