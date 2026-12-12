# Chilling in the Void (no spooks)

Turns Voices of the Void from a horror game into a calm job simulator. The monsters, scares, creepy events,
nightmares and meta paranoia are removed. The job stays: signals, maintenance, food, the base and the
wildlife.

Some spooks are prevented entirely and some are removed as they appear within about a second (up to about 10 seconds right after
loading a save). It is possible that you might catch a glimpse or a sound of one before it goes but haven't actually encountered any during testing.

## Which game modes

| Mode | What the mod does |
|---|---|
| Infinite | Active (Recomended) |
| Custom | Active |
| Ambient | Active (Ambient already removes some events; the mod removes the rest; Servers and transformers will degrade slower and the day length is longer) |
| Story | **Not supported.** The mod does nothing there, because the story is built around its spooks. |
| Sandbox | Off by default (the game uses a different mode value for it). You can switch it on in the settings (`ACTIVE_GAMEMODES`, remove the `--` in front of `[4] = true`). It isn't tested there. |
| Tutorial, Halloween, Solar | Off |

## Install

**With r2modman or the Thunderstore Mod Manager (recommended)**
1. Pick Voices of the Void in the mod manager.
2. Install **Chilling in the Void**. The mod manager also installs what it needs: the loader
   (unreal_shimloader, which includes UE4SS) and **ModUtils**, which adds the in-game options menu.
   If you imported the zip by hand ("Import local mod"), these aren't installed for you:
   also install **unreal_shimloader** from the Online tab, or the mod won't run.

> **Important: update UE4SS, or the game will run at a low FPS.**
> The UE4SS version that comes with unreal_shimloader has slow searches through the game's objects
> for this mod: with it the game drops to low fps. The mod was made and tested with **UE4SS 4.0 (experimental)**, and
> swapping in its `UE4SS.dll` fixes it:
>
> 1. Close the game.
> 2. Download the latest **experimental** RE-UE4SS release from
>    https://github.com/UE4SS-RE/RE-UE4SS/releases (the `UE4SS_v...zip`, not the `zDEV` one) and unzip it
>    anywhere. Inside is `ue4ss\UE4SS.dll`.
> 3. In the mod manager, go to **Settings** and choose **Browse profile folder**.
> 4. In that folder, rename `ue4ss.dll` to `ue4ss.dll.old`.
> 5. Copy the downloaded `UE4SS.dll` into the same folder and name it `ue4ss.dll`.
> 6. Start the game with **Start modded**.
>
> To undo it, delete the new `ue4ss.dll` and rename `ue4ss.dll.old` back. Updating or reinstalling
> unreal_shimloader puts the old file back, so do this again after a shimloader update. Other mods
> that only work with the old UE4SS may not like the newer one.

3. Start the game with **Start modded** in the mod manager.

The mod also works without ModUtils. If you don't want it, just disable or uninstall ModUtils in the
mod manager (it may warn you that Chilling in the Void depends on it; that's fine). Nothing else is
needed: the mod then uses the settings in `main.lua` (see Settings).

**Manual install**
1. Install UE4SS 4.0 (experimental, RE-UE4SS) for Voices of the Void yourself. Older UE4SS versions
   make the game run very slowly with this mod.
2. Copy the `mod` folder from this download into `VotV\Binaries\Win64\ue4ss\Mods\` (or `...\Win64\Mods\`,
   depending on your UE4SS version), and rename it to `ChillingInTheVoid`.
3. It must contain `enabled.txt` and `Scripts\main.lua`.
4. Optional: install [ModUtils](https://thunderstore.io/c/voices-of-the-void/p/acitulen/ModUtils/) as its
   own page describes, for the in-game options menu. Without it the mod uses the settings in `main.lua`.

**Uninstall:** remove or disable the mod in the mod manager. For a manual install, delete the
`ChillingInTheVoid` folder or its `enabled.txt`. See the FAQ for what happens to a save.

## Spooks removed from the game

**Entities and creatures**
- Zombies of every kind (also during Halloween) and the zombie horde
- Krampus, gore slithers, angry Ariral pranksters (shooter, pig beater, gun thief)
- Skerfuro walkers, spookers, locker corpses and heads in lockers, screaming corpses
- Ghost car, insomniac, fossil hounds, gray boars and the boar invasion
- Poolwalker figures, the eyer (teeth monster), the dark "figura", the hidden skerfuro watcher
- Funguy (the mushroom man), the walking pine tree, all of the mannequins (even the static ones in the base)
- The meat-locker thief, the hunting void puddle, the knocker behind the metal door
- The murder kerfur, the kerfur possessor and the fire tank (with its UFO drop)
- Killer (yellow) wisps, the wisp swarm and the other coloured wild wisps (the pink wisp stays)
- The flesh monster from the cremator and the creature from the toilet at 3:33
- Vent crawler, the paper alien jumpscare, footsteps that follow you, the black orb (Black Sphere), the walking pyramid
- The antibreather nest and its creatures, the lake entity that pulls you under
- The Corpsewalker (a void figure that teleports around), the Cognition (a rare insomniac variant),
  the Walker, the Red Skeleton, the Mountain People (giant figures on a far mountain)

**Events**
- Falling body, gore/bones apparition, a dark figure that appears when you stand still,
  invisible sky figure
- Radio tower "poof", lake glow on full-moon nights
- Red sky, black fog, the "bad sun", flesh rain, the fossil boar war, the white fog / snowstorm
  with its UFO, the eye in the sky, the lights-out event, the base void
- Light flickering, sus dirt holes, staring at the sun setting you on fire
- Fake "major error" crashes and other objects that really quit the game
- The "have you seen it?" dialogue after six hours of play
- The bed that drops you into an endless maze, the blood splatters and bloody skeleton stain
- The Exit Door that appears after 12 hours of play, the teleporting shadows on June 28,
  a dark figure that appears behind you with a sound

**3 AM scares** (the hour itself plays normally)
- The wandering door (the White Door), the altar portal, the hole to the furfur altar, the sobbing,
  the blinking lamps, the thing on the dish
- The cursed camera, the bio-toilet secret, the endless hallway door and endless stairs at 3:33,
  the glowing freezer door, the "death" variant of the server repair minigame
- The hidden AB plush at 3:33 (you lose that secret)

**Dreams and nightmares**
- No dreams or nightmares at all. Sleeping just passes the time and recovers stamina.

**Scary signals** (they never show up in the signal pool)
- The six "looker" signals (bathroom, basement, generator, forest, stone, entrance): a live camera
  view of a spot something is watching
- evil: processing it fully starts a timer that ends the game (the "evil" ending)
- deer: processing it fully drops a dead deer that raises an undead deer at night, which attacks you
- ker: downloading it makes your Kerfur Omega creepy (it walks up to you in your sleep and hits you)
- process: downloading it leaves a bloody skeleton in the world
- shitDuende: downloading it puts a creature in the base toilet
- The short Ariral teleport: an Ariral teleport chamber appears in the base
- virus: downloading it fills the base computers with virus pop-ups
- trifo: downloading it brings a UFO
- planet eater: an animated creature eating a planet in the sky

**Objects and landmarks**
- The bone figure (boneman), the wandering siren pole, the black void shape at the edge of vision,
  the vanishing log, the rain apparition with bells (Chime Guy)
- The candle ghost, footprints that appear when you look away, the cursed church, moving graffiti,
  the turning dark rock, the watching goat statue, the pentagram, the paranormal wanderer
- The bone ritual box, the "do not look into the locker" locker, the flesh cave
- The strange symbol stones, the Erie plush that rises from the ground or comes alive
  (normal Erie plushes stay normal), the lightning storm and scream of the herb field
- All mannequins, including decorative ones and the one in the store (a bought one is removed on delivery)
- The freezer knocker and the prop it keeps bashing against the freezer door

**Seasonal**
- Christmas: the gift box that appears in front of the main door, the Christmas tree it turns into,
  the tomte gnomes and Krampus. Christmas lights and the gifts from the tomte stay.
- Halloween: the zombies. Decorations stay, and so do Easter and April Fools decorations.

**Meta paranoia**
- The meta paranoia log, its audio, the threat ambience and threat music are switched off.
- Nothing can block pausing, saving or sleeping any more. Exceptions, as in the normal game:
  you can't save while driving the ATV or while a fridge door is open and while in the air.
- EMF readers stay calm.

## Spooks and weird stuff that remain

- Some server noises can be a bit unsettling.
- When you're low on hunger, hamburgers start appearing around you. It's harmless.
- Doors that close on you ragdoll you and make a loud sound.
- Transformer maintenance stays, so if transformers degrades, the power can go out until you repair them.
  (Can be prevented by maintaining transformers before they break)
- The other maintenance stays too: servers breaking, dish drift and calibration, radio tower and radar.
- The antibreather "friend" crystal (it talks and spins, according to the wiki the crystal is unobtainable
  in the current version), the teleporting phone booth
- Sky UFOs and the floating geometry in the sky, satellites, the sky system and the weather
- The shrimp eater (shrimp you leave out vanish), "Argy" (a puzzle item that teleports and leaves shrimp)
- The skull portal secret, the Easter bunny at the well (only at Easter), the wendigo skull
  (you have to go out of your way to trigger these, collecting and microwaving skulls, etc...)
- Hexahives, surveillance cameras and TVs, roaches (from leftover food), the pink wisp
- Normal plushes, including the Erie plush. The stolas herb can still be picked.
- The fridge at the map edge stays in the world but is switched off (see Known limits),
  and the invisible map borders stay.
- Bird and insect ambience, the stepper puzzle
- Lightning during heavy rain can wake you up, like in the normal game. Afterwards the game may show a
  "negative event" debug popup. It's harmless: click it away and keep playing.
- Power lines sway and jerk around on their own. That's just physics and harmless. Sparks running
  along a line mean the transformer it's connected to is broken.
- While you sleep you may hear rustling in the bushes. Time runs 20x faster while you sleep, so the
  game drops piles of fallen leaves more often, with a rustle each time. Nothing is out there.
- Signals that only have creepy text, audio or pictures and trigger nothing (for example angry Ariral,
  coffin, corpse, flesh, monty, tamalan, ironlung). You only notice them if you analyse them.

## Settings

### In-game options menu

With [ModUtils](https://thunderstore.io/c/voices-of-the-void/p/acitulen/ModUtils/) by Acitulen (the mod
manager installs it for you), the main settings can be changed in game. Open the game's Settings and
choose **Mod configs**, or press **Ctrl+Shift+C** in game, then look for **Chilling in the Void**.
Changes apply within a few seconds and are remembered for all saves. The menu has the settings marked
"menu" in the table below. Without ModUtils the mod works the same and uses `main.lua` instead.

**Choose what to block.** A second section, **Chilling in the Void: what to block**, has a checkbox for
every spook the mod removes, sorted into Signals, Creatures, Ghosts and figures, Events, Sky and weather,
3 AM and Objects and places. Checked means blocked (the default). Uncheck one to keep that spook in your
game. Good to know:
- A spook you switch back on can show up again from then on. Some only come back after you reload the
  save, because their timer was already stopped for this session.
- The 3 AM checkboxes only matter while "Block the 3 AM scares" is on.
- Without ModUtils you can do the same with `KEEP_SPOOKS` in `main.lua` (see below).

Not sure what a spook does? The [spook map](https://raw.githubusercontent.com/matla00/ChillingInTheVoid/refs/heads/main/Spook%20map%20Voices%20of%20the%20Void.png)
shows every spook in the same groups as the menu, what causes it, what it does to you and how the mod stops it.

### Settings in main.lua

All settings are in the `CONFIG` table at the top of `Scripts\main.lua`. Edit it with a text editor and
restart the game. If you use the ModUtils menu, the values picked there win over the ones in the file.

Where the file is:
- **r2modman / Thunderstore Mod Manager:** in the mod manager, go to Settings and choose
  "Browse profile folder". Then open `shimloader\mod\<author>-ChillingInTheVoid\Scripts\main.lua`.
  Updating the mod overwrites the file, so note your changes.
- **Manual install:** `...\ue4ss\Mods\ChillingInTheVoid\Scripts\main.lua`

Settings you might want to change (`true` = on, `false` = off):

| Setting | Default | What it does |
|---|---|---|
| `REMOVE_CHRISTMAS` | `true` | Removes the Christmas gift box and tree that appear in front of the main door in December, with its gnomes (menu) |
| `REMOVE_ALL_MANNEQUINS` | `true` | Removes every mannequin, not only the walking ones (those are always removed) (menu) |
| `BLOCK_FREEZER_KNOCKER` | `true` | Stops the knocking from inside the freezer and the prop it bashes against the door (menu) |
| `NEVER_BLOCK_SAVE` | `true` | Nothing can block pausing, saving or sleeping (except the ATV and an open fridge door) (menu) |
| `THREE_AM_BLOCK` | `true` | Blocks the 3 AM scares one by one while the hour plays normally (menu) |
| `THREE_AM_SKIP_CLOCK` | `false` | The old way: the clock jumps from 3:00 to 4:00 (menu) |
| `NO_DREAMS` | `true` | No dreams or nightmares (menu) |
| `BLOCK_SIX_HOUR_DIALOGUE` | `true` | Skips the "have you seen it?" dialogue after six hours of play. This is remembered globally, so it stays seen in Story too (menu) |
| `KEEP_SPOOKS` | `{}` | Spooks to keep instead of block, by id, for example `{ "funguy", "signal_trifo" }`. The ids are in the `SPOOKS` list in `main.lua` (menu: one checkbox each) |
| `KEEP_WISP` | `"wisp"` | The one wisp colour that stays (pink) |
| `ACTIVE_GAMEMODES` | Infinite, Custom, Ambient | Which modes the mod works in. Sandbox can be switched on too (menu) |
| `REPORT_KEY` | `"F8"` | Key that writes the report file (see below). `nil` turns it off |
| `REPORT_RADIUS` | `50` | How far around you (in metres) the report looks (menu) |
| `LOG_BLOCKS` | `true` | One short line in the UE4SS log for every removal or block (menu) |
| `DEBUG` | `false` | Extra technical log lines. Only needed for bug reports (menu) |

Most lists in the file (for example `DESTROY_CLASSES`) can be edited too: remove a line to bring
that thing back.

## Found a spook I missed?

1. Stand near it, in a loaded save, and press **F8**. Wait about 30 seconds after loading a save first:
   the mod only starts removing things 10 seconds after a save has loaded.
2. The mod writes `ChillingInTheVoid_report.txt` to the game's Saved folder: press Win+R, paste
   `%LOCALAPPDATA%\VotV\Saved` and press Enter. It's next to the `SaveGames` folder. The file lists every
   object within 50 m of you and everything on the radar, and it's overwritten each time you press F8.
   The game may freeze for a moment while it's written.
3. Send that file with a short description of what you saw. If you can, add the UE4SS log (`UE4SS.log`).
   With a manual install it's in the `ue4ss` folder.

Please report it on GitHub: https://github.com/matla00/ChillingInTheVoid/issues (choose "Missed spook").
Bugs and crashes go there too.

## FAQ

**Is this AI slop?** Yes

**Isn't the game boring now?**
This mod turns the game from a horror game into a simple job simulator. If you enjoy the base game with
all the spooks, this mod probably isn't for you.

Without most events and spooks you'll probably have more time than you need for base cleanup and
gathering signals. If you finish all your tasks and have time to spare, try raising the difficulty.
Difficulty affects how fast your stats drain, how many daily tasks you have to complete, and how fast the day
goes by (times are real time):

| Difficulty | Daily hashcodes | Signals requested | 1 in-game hour | 1 in-game day |
|---|---|---|---|---|
| Easy++ | 1 | 1 | 4 min | 1 h 36 min |
| Easy | 2 | 1-2 | 3 min 20 s | 1 h 20 min |
| Normal | 3 | 2-3 | ~3 min | 1 h 15 min |
| Hard | 4 | 3-4 | 2 min 48 s | 1 h 7 min 12 s |
| Hard++ | 5 | 4-5 | 2 min 30 s | 1 h |

**Does it touch my saves?**
It never edits save files. But the game saves the world as it is, so anything the mod removed while you
played is saved as gone. One small exception: the "have you seen it?" dialogue is marked as already seen
in the game's global save (`BLOCK_SIX_HOUR_DIALOGUE`).

**Can I remove it in the middle of a save?**
Yes, you can remove it at any time. The spooks come back with their normal timers and triggers. A few
things that were removed and saved as gone (for example bought mannequins) won't come back by
themselves. Back up your save first if you want to be able to go back exactly.

**Does it work with other mods?**
It should work next to other UE4SS Lua mods and most pak mods. A mod that adds new spooks isn't covered,
and a mod that relies on one of the removed objects won't find it.

**Will a game update break it?**
It might. Updates can rename or add things, and new spooks won't be removed until the mod is updated.
Please report them (see above).

## Known limits

- The fridge at the map edge is switched off, not removed: removing it would close the game.
  The invisible border walls still keep you in. If you get past them anyway, nothing happens.
- Story mode isn't supported.
- The June 28 teleporting shadows still show on the title screen (the mod does nothing on the menu),
  and the tutorial's Shadow Spider isn't touched.
- Forbiddens from the wiki that aren't in game version 0.9.0 (Friends from the Past, the Window Bat,
  the Censor Guy, gm_construct) aren't covered.
- Some spooks can show for up to about a second before it is removed (about 10 seconds right after loading).
- Tested with game version 0.9.0 and UE4SS 4.0.0 (experimental). Older UE4SS versions, like the one
  bundled with unreal_shimloader, make the game run at low FPS (see Install).

## Credits

- Voices of the Void by EternityDev (MrDrNose).
- UE4SS by the RE-UE4SS team, and unreal_shimloader by Thunderstore.
- The in-game options menu uses ModUtils by Acitulen (a separate mod, installed as a dependency).
- Licence: MIT.

## Planned

A separate add-on mod with calm content and rebalance, which will need this mod.
