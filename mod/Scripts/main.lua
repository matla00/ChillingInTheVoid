--[[
  Chilling in the Void (no spooks) 1.1.1  -  UE4SS Lua mod for Voices of the Void
  (internal name: ChillSandbox; MIT licence)
  Removes spooks / scary events in Infinite (and Ambient / Custom) mode,
  keeps maintenance (server breaking, dish drift, dish uncalibration),
  food mechanics, wildlife and the harmless "fun" random events.
  Story mode is never touched.

  Everything you may want to change is in the CONFIG table below.
  The README on the mod page explains the settings players usually change.
]]

local CONFIG = {
    ---------------------------------------------------------------------------
    -- General
    ---------------------------------------------------------------------------
    DEBUG      = false,   -- verbose logging (state changes, hook registration, ...)
    LOG_BLOCKS = true,    -- print "[ChillSandbox] blocked <name>" for every block

    -- enum_gamemode (verified from the game's own enum asset):
    --   0 story, 1 infinite, 2 tutorial, 3 custom, 4 sandbox,
    --   5 halloween, 6 ambient, 7 solar
    -- The mod only does anything in the modes set to true here.
    ACTIVE_GAMEMODES = {
        [1] = true,   -- infinite
        [3] = true,   -- custom
        [6] = true,   -- ambient
        -- [4] = true, -- sandbox (uncomment if you want it there too)
    },

    -- v15: the mod uses NO hooks at all. Everything runs from one 250 ms
    -- loop on the game thread. Nothing at all runs until the world is fully
    -- loaded (gamemode + player exist, not the main menu) and then this many
    -- more seconds have passed (lets the save finish loading).
    LOAD_GRACE_SECONDS = 10,
    -- Blocked classes are searched for (FindAllOf) and destroyed in rotation,
    -- a slice per 250 ms tick, so every class is checked about once a
    -- second. A spook can therefore exist for up to ~1 s before removal.
    SWEEP_EVERY_TICKS = 4,
    -- The heavier clean-up (timers, dreams, signals, freezer knocker...)
    -- runs every this many ticks (8 = 2 s).
    SLOW_EVERY_TICKS = 8,
    -- Report key: press it in game to write every actor within REPORT_RADIUS
    -- metres of you (class, full class path, distance) plus every active
    -- radar point to ChillingInTheVoid_report.txt in the game's Saved folder
    -- (%LOCALAPPDATA%\VotV\Saved, next to the SaveGames folder), overwritten
    -- on each press. A UE4SS Key name; set to nil to disable.
    REPORT_KEY = "F8",
    REPORT_RADIUS = 50,   -- metres
    -- Removals and blocks are logged as one short line each; the same thing
    -- is logged at most once per this many seconds.
    LOG_THROTTLE_SECONDS = 30,
    -- (1.1.0) In-game options menu. If the optional ModUtils mod (by
    -- Acitulen) is installed, the settings marked "menu" in the README show
    -- up in the game's Settings under "Mod configs" (or Ctrl+Shift+C in
    -- game), and the values picked there win over the ones in this file.
    -- Without ModUtils nothing changes: this file is used as before.
    MODUTILS_MENU = true,
    -- (1.1.1) Spooks to KEEP (not block), by their id from the SPOOKS list
    -- further down, e.g. { "funguy", "signal_trifo" }. With ModUtils each
    -- spook also has its own checkbox in the menu.
    KEEP_SPOOKS = {},

    ---------------------------------------------------------------------------
    -- 1. Meta paranoia
    ---------------------------------------------------------------------------
    META_PARANOIA_OFF      = true,  -- keep metaPLog empty, useMetaPAudio=false, no threat ambience/music
    -- Release meta paranoia locks held by spooks the mod removes (and by objects
    -- that vanished), without pushing the counter negative.
    CLAMP_ACTIVE_EVENTS    = true,
    -- Never let an event block pause, save or sleep: every 250 ms any lock
    -- that isn't one of VANILLA_LOCKS is released.
    NEVER_BLOCK_SAVE       = true,
    -- Locks from your own harmless actions that are left to the game, exactly
    -- like vanilla: while you drive the ATV or a fridge door is open you can't
    -- save (close it / get off and you can). Keeping these avoids the game's
    -- "negative event" popup when they end. Remove a name to release it too,
    -- but then that popup will show when the action ends.
    VANILLA_LOCKS = { "ATV", "prop_fridgeDoor", "prop_fridgeDoor2" },
    DISABLE_COMP_PARANORMAL = true, -- comp_paranormal.Enabled=false, Strength=0 on every actor

    ---------------------------------------------------------------------------
    -- 2. Tickers (objects/tickers/ticker_*). Listed ones are destroyed as soon
    --    as they begin play. Anything not listed is left alone.
    ---------------------------------------------------------------------------
    BLOCK_TICKERS = {
        "ticker_gost",                -- spawns "poolwalker" figures
        "ticker_insomniacSpawner",    -- insomniac
        "ticker_mannequinSpawner",    -- walking mannequins
        "ticker_eyers",               -- eyer (teeth monster)
        "ticker_eyeburn",             -- sets you on fire for staring at the sun
        "ticker_flickerer",           -- flickers base lights
        "ticker_susHoleSpawner",      -- single "sus" dirt holes
        "ticker_wispSpawner",         -- coloured wisps in the sky
        "ticker_yellowWispSpawner",   -- killer (yellow) wisps
        "ticker_fossilhoundSpawner",  -- fossil hounds
        "ticker_treeSpawner",         -- only spawns walking pines (no tree regrowth)
        "ticker_bp7Spawner",          -- only spawns NewBlueprint7 (hidden skerfuro watcher)
        "ticker_tick",                -- only spawns NewBlueprint17 (fake crash, quits the game)
        "ticker_kerf",                -- (1.0.3) spawned only by downloading the "ker" signal: while it
                                      -- exists your Kerfur Omega turns "spooky" (creepy face, walks to
                                      -- you while you sleep, wakes you up and punches you)
    },
    -- Kept on purpose (documentation only, not used by the code):
    -- serverBreaker, disher, dishUncalib (maintenance), foodHall, foodSleeper,
    -- foodTolerance (food), bushSpawning, deerSpawner,
    -- fireflySpawner, beehiveSpawner, paused, widgetRender,
    -- roachSummoner (= cockroachMaster.summonRoach, the food-roach mechanic),
    -- hexahiveSpawner, surveilanceMaster, egSpawner.

    ---------------------------------------------------------------------------
    -- Gamemode timer events (mainGamemode custom events started with
    -- SetTimerByEvent). Blocked ones are cleared with K2_ClearTimer.
    -- (radiotowerPoof / lockerhead / lakeMonsert are NOT ticker actors, they
    -- are these gamemode timers.)
    ---------------------------------------------------------------------------
    BLOCK_GAMEMODE_TIMERS = {
        "ticker_radiotowerPoof", -- radio tower ladder "poof" event
        "ticker_lockerhead",     -- heads in lockers + locker corpses
        "ticker_lakeMonsert",    -- lake glow event on full moon nights
        "CustomEvent_3",         -- dark "figura" far away in the sky
        "CustomEvent_4",         -- rare gore/bones apparition, "escape" wake-up
        "CustomEvent_6",         -- dark figure that appears when you stand still
        "CustomEvent_7",         -- invisible sky figure (every 6 hours)
        "tickerBody",            -- falling body ("theBody")
        "tickerFunguy",          -- funguy (mushroom man) at night
    },
    -- Kept (documentation only): CustomEvent_5 (geom octahedron / ovoid "eg"
    -- roaming the sky), ufo_ball, ufo_joel, ufo_boo, ufo_pill, ufo_midas (sky UFOs),
    -- CustomEvent / _1 / _2 (anti-piracy check, snowy footsteps, text layout),
    -- CustomEvent_0 (10s housekeeping), threatMusic (made silent by meta paranoia off).

    -- The one-off dialogue ("have you seen it?") that plays after 6 hours of
    -- play is a latent Delay, not a timer. It is skipped by marking it as seen
    -- (save_main.NewVar_1 = true). NOTE: that flag lives in your global save.
    BLOCK_SIX_HOUR_DIALOGUE = true,

    ---------------------------------------------------------------------------
    -- daynightCycle events
    ---------------------------------------------------------------------------
    BLOCK_SKY_EYE = true,   -- the eye in the sky (skysphere:setEye) at noon
    -- red sky, black fog, bad sun, flesh rain, fossil boar war are destroyed
    -- through DESTROY_CLASSES below. Jellyfish, shooting stars, weather stay.

    ---------------------------------------------------------------------------
    -- 3. Classes destroyed when found (searched in rotation, about once a
    --    second each). Short class names, "_C" is added automatically.
    ---------------------------------------------------------------------------
    DESTROY_CLASSES = {
        -- requested
        "npc_krampus",
        "npc_zombie", "npc_zombie_alien", "npc_zombie_alienSummoner", "npc_zombie_bucketHead",
        "npc_zombie_conehead", "npc_zombie_corpse", "npc_zombie_deer", "npc_zombie_erie",
        "npc_zombie_jacko", "npc_zombie_pumpkinhead", "npc_zombie_skele", "npc_zombie_skeleBloody",
        "npc_zombie_skeleVarg", "npc_zombie_skerfuro", "npc_zombie_wheeler",
        "npc_goreSlither", "npc_goreSlither_cheese",
        "npc_angryErieFlesh", "npc_ariral_shooter", "npc_ariral_pigBeater", "npc_arirGunStealer",
        "zombieHordeController", "goreSlithersSpawner",
        "skerfuroWalk", "skerfuroWalk_blue", "skerfuroWalk_pink", "skerfuroWalk_red", "skerfuroWalk_rgbGamer",
        "spooker", "spookpath", "lockerCorpse",
        "screamingCorpse", "screamingCorpseController",
        "ghostcar", "ghostcarSpawner",
        "insomniac", "insomniac_Child",
        "fossilhound",
        -- (1.0.4) grayboarPawn / grayboarPawn_kerfurOnly are NOT removed: they are
        -- invisible pathfinding helpers, and the Kerfur robot uses one to find its way
        "grayboar", "grayboar_overcharged", "grayBoarSpawner",
        "boarInvasion", "event_fossilBoarWar", "event_fleshRain", "grayEventController",
        "basevoid", "greenfireChecker", "ufo_trifo", "triggerBase_skeleChair", "madnessCombatMaster",
        "redSkyEvent", "event_lightsTurnoffer", "mannequinTp",
        "trigger_virus", "trigger_bigmRoar", "trigger_forestMoan",
        -- wisps (all except the pink one, see KEEP_WISP below)
        "killerwisp", "killerWispSpawner", "trigger_wispSwarm",
        -- extra spooks found while reading the blueprints
        "poolwalker",          -- what ticker_gost spawns
        "eyer",                -- what ticker_eyers spawns
        "figura",              -- dark figure (CustomEvent_3)
        "NewBlueprint4",       -- gore/bones apparition (CustomEvent_4)
        -- "NewBlueprint5" (dark figure when standing still) moved to
        -- DESTROY_BY_PATH: the short name also matches a UI/pause manager
        "NewBlueprint19",      -- invisible sky figure (CustomEvent_7)
        "theBody",             -- falling body (tickerBody)
        "radiotowerPoof",
        "npc_funguy",
        "badSun", "blackFog",
        "NewBlueprint7",       -- hidden skerfuro "watcher" (bp7 ticker, ~never)
        "NewBlueprint17",      -- fake "major error" / quit game (tick ticker, ~never)
        "prop_wMannequin", "prop_wAlien", "prop_wAlien1", "prop_wAlien2", "wMannequinSpawn",
        "walkingTree",         -- pine that walks while you don't look (treeSpawner)
        "wendussy",            -- what the toilet spawns at 3:33
        "kocker",              -- metal-door knocking sequence (spawned by trigger_eventer)
        "meatEater",           -- meat locker thief: eats a carcass every ~5 h, leaves blood
        "puddle",              -- hunting void-goop puddle, sinks you into the goop area
        "superFog",            -- "white fog / snowstorm" event: thick fog + a UFO, locks save/pause
        "HoelUfo",             -- the UFO the super fog brings
        "hoelUfoAttack",       -- its attack
        -- hostiles (extreme-combat related)
        "murderKerfur",        -- hostile kerfur (1.75x faster with Extreme combat)
        "murderKerfuroDig",    -- murder kerfuro dug up (rake / kerfusPossessor)
        "kerfusPossessor",     -- possesses a kerfus, spawns murderKerfuroDig
        "firetank",            -- fire tank (/Game/test/firetank)
        "firetankDeploy",      -- fire tank deploy box
        "ufoDropper_tank",     -- UFO that drops a fire tank (event system)
        -- signal events (1.0.3): what a blocked signal would cause if it still
        -- arrives another way (already on a drive in an old save, cheat menu)
        "theEvil",             -- "evil" processed to level 3: 2-min timer, then the evil ENDING (game over) if any copy is left
        "deer_ded",            -- undead deer from the dead-deer carcass ("deer" processed to level 3): walks to you at night, hits you
        "shitDuende",          -- duende figure in the base toilet ("shitDuende" downloaded)
    },

    -- Remove every mannequin, including the static / decorative ones and the
    -- one sold in the store (a bought one is destroyed on delivery).
    REMOVE_ALL_MANNEQUINS = true,
    MANNEQUIN_CLASSES = {
        "prop_mannequin",               -- store / decorative mannequin
        "prop_mannequin1",              -- variant
        "prop_poseableMannequin", "poseableMannequin",
        "prop_kerfurOmega_mannequin", "kerfurOmega_mannequin",
        "mann",                         -- mannequin actor used by the mannequin dream
    },
    -- Plain map decoration (StaticMeshActor / SkeletalMeshActor) using these
    -- meshes is hidden and made non-solid (not destroyed, static actors).
    MANNEQUIN_MESHES = { "mann_s_1", "mann_s_1_n", "mann_s_2", "mann", "mmann_rigg", "mannequinRerigged" },

    -- Christmas event (active in December when "seasonal events" is on).
    -- On every load the game drops a gift box (prop_xmasgift_pine) in front
    -- of the main door; it turns into a Christmas tree, which spawns tomte
    -- gnomes (tomtenisse / nisse_soul) and, with the krampus hat, Krampus.
    -- These are destroyed. Store-bought Christmas lights and the gifts the
    -- tomte hand out are kept (add "prop_xmaslights", "xmaslight",
    -- "prop_xmasgift" below if you want those gone too). Snow/winter weather
    -- is not touched.
    REMOVE_CHRISTMAS = true,
    CHRISTMAS_CLASSES = { "prop_xmasgift_pine", "prop_xmastree", "tomtenisse", "nisse_soul" },

    -- Freezer / meat locker knocker ("thumper"). Lives inside fridgeGlow (the
    -- freezer door). Its knock timers are cleared and the knock sounds muted;
    -- the door and its EMF timer keep working.
    BLOCK_FREEZER_KNOCKER = true,

    ---------------------------------------------------------------------------
    -- 3 AM events. The hour plays normally; each 3 AM event is blocked on its own.
    ---------------------------------------------------------------------------
    THREE_AM_BLOCK = true,
    -- Pure 3 AM spook actors, destroyed like DESTROY_CLASSES (only if THREE_AM_BLOCK):
    THREE_AM_ACTORS = {
        "TheDoor",            -- wandering door that opens for 10 s at 3 AM (not a base door)
        "ABplushSpawner",     -- AB plush at 3:33 (you lose that hidden plush)
        "altarPortal",        -- portal visible 3:30-3:39
        "furfurAltarSpawner", -- hole to the furfur altar at 3 AM
        "sobber",             -- sobbing sound during hour 3
        "lampBlinker",        -- blinks lamps 3:30-3:39
        "NewBlueprint3",      -- what appears on the dish at 3 AM
    },
    -- World oddities destroyed by FULL class path (the short name alone is
    -- ambiguous: there is a second, unrelated /Game/objects/misc/NewBlueprint8).
    DESTROY_BY_PATH = {
        "/Game/objects/NewBlueprint8.NewBlueprint8_C", -- black void shape at the edge of vision (~1 km out)
        "/Game/objects/misc/log.log_C",                -- hollow log that fades out and reappears elsewhere
        "/Game/objects/boneman.boneman_C",             -- bone figure that moves (toward you) while unseen
        "/Game/objects/sirenpost.sirenpost_C",         -- siren pole that wanders the map while unseen
        "/Game/objects/NewBlueprint14.NewBlueprint14_C", -- "palete10" rain apparition with bells
        -- Its NewBlueprint5 shape (/Game/objects/misc/NewBlueprint5) is NOT
        -- listed on purpose: that class puts full-screen widgets on the screen
        -- and pauses the game, which would stay stuck if it were destroyed
        -- mid-effect. With NewBlueprint14 gone it is never spawned from there.
        "/Game/objects/NewBlueprint5.NewBlueprint5_C",   -- void figure that follows your view when you stand still

        -- full spook audit (v15e): things placed in the map
        "/Game/objects/misc/gost.gost_C",                -- candle-light ghost that teleports, only shows when no camera sees it
        "/Game/objects/misc/fprints.fprints_C",          -- footprints that appear while you aren't looking
        "/Game/objects/church.church_C",                 -- cursed church that relocates while unseen and rings its bell
        "/Game/objects/rorGraf.rorGraf_C",               -- graffiti that moves to a new wall while unseen
        "/Game/objects/darkrock.darkrock_C",             -- dark rock that turns/vanishes when not looked at
        "/Game/objects/misc/goat.goat_C",                -- "William the Protector" goat statue that turns to watch you (meta paranoia lock)
        "/Game/objects/NewBlueprint15.NewBlueprint15_C", -- pentagram that only appears at certain hours
        "/Game/objects/NewBlueprint16.NewBlueprint16_C", -- paranormal wanderer (seen through the "bad" camera)
        "/Game/objects/lakeglow.lakeglow_C",             -- lake entity that pulls you under and hurts you
        "/Game/objects/misc/NewBlueprint1.NewBlueprint1_C", -- bone ritual box: spawns a skeleton that QUITS the game
        "/Game/objects/misc/NewBlueprint.NewBlueprint_C",   -- that skeleton (fades in, then quits the game)
        "/Game/objects/triggers/trigger_lockerLooker.trigger_lockerLooker_C", -- "Do not look into the locker" -> black screen + quit
        "/Game/objects/misc/fleshroom.fleshroom_C",      -- flesh cave room that swallows and spits out objects
        "/Game/objects/misc/blackballSpawner.blackballSpawner_C", -- spawns the black orb
        "/Game/objects/npc/npc_orborb.npc_orborb_C",     -- black orb that roams and quits the game on touch
        "/Game/objects/piramidSpawner.piramidSpawner_C", -- spawns the walking pyramid
        "/Game/objects/piramid2.piramid2_C",             -- walking gore pyramid with evil laugh
        -- full spook audit (v15e): things spawned by events
        "/Game/objects/noiser.noiser_C",                 -- unseen footsteps that follow you (alien sounds)
        "/Game/objects/noiser1.noiser1_C",               -- same, other variant
        "/Game/objects/ventCrawler.ventCrawler_C",       -- something crawling through the vents, breaks a vent open
        "/Game/objects/alienJump.alienJump_C",           -- paper alien that jumps out at you
        "/Game/objects/alienJump_instantSpawn.alienJump_instantSpawn_C",
        "/Game/objects/misc/lstskl.lstskl_C",            -- dark figure / skull with screams (fake crash)
        "/Game/objects/misc/NewBlueprint44.NewBlueprint44_C",     -- sobbing bone pile that vanishes when seen
        "/Game/objects/misc/NewBlueprint444.NewBlueprint444_C",
        "/Game/objects/misc/NewBlueprint4444.NewBlueprint4444_C",
        "/Game/objects/misc/blooder.blooder_C",          -- splatters blood decals with a sound
        "/Game/objects/bloodSkeletonSpawner.bloodSkeletonSpawner_C", -- bloody skeleton stain
        "/Game/objects/decal_skeletonBlood.decal_skeletonBlood_C",   -- (1.0.3) the blood decal it leaves (it spawns it on its first tick)
        "/Game/objects/bedEvent.bedEvent_C",             -- bed that drops you into the backrooms when woken
        -- borderline items, removed on request (v15f)
        "/Game/objects/bs_spawner.bs_spawner_C",         -- places the "bs" symbol stones out of sight
        "/Game/objects/bs.bs_C",                         -- the symbol stones themselves (eerie sound)
        "/Game/objects/erieZone.erieZone_C",             -- Erie plush rising out of a dirt hole
        "/Game/objects/eriePlushLive.eriePlushLive_C",   -- Erie plush come alive (laughing)
        "/Game/objects/eriePlushLive_evil.eriePlushLive_evil_C",
        "/Game/objects/eriePlushLive_good.eriePlushLive_good_C",
        "/Game/objects/npc/npc_angryErieFlesh.npc_angryErieFlesh_C", -- flesh monster from a microwaved plush
        "/Game/objects/antibreatherSPawner.antibreatherSPawner_C",   -- antibreather nest
        "/Game/objects/antibreather.antibreather_C",                 -- nest creatures
        "/Game/objects/antibreather_Child.antibreather_Child_C",
        "/Game/objects/centipedeHead.centipedeHead_C",               -- nest centipede
        "/Game/objects/centipedeSegmet.centipedeSegmet_C",
        -- Forbiddens audit (1.0.2): wiki "Forbiddens" not covered before
        "/Game/objects/NewBlueprint2.NewBlueprint2_C",   -- Corpsewalker: void figure placed by the map, teleports every 1-2 min, shows for a frame
        "/Game/objects/NewBlueprint18.NewBlueprint18_C", -- Exit Door: spawned 1 km out after 12 h of play (black screen + QUITS the game)
        "/Game/objects/NewBlueprint41.NewBlueprint41_C", -- Mountain People: giant figures on a far mountain (rare, when you look there)
        "/Game/test/NewBlueprint23.NewBlueprint23_C",    -- dark figure in a trigger box that appears behind you with a sound
        -- NOT here on purpose: the map-edge fridge (/Game/objects/fridge)
        -- QUITS the game when destroyed and the border respawns it; it is
        -- switched off instead (see fixOddities). The herb field and the
        -- ordinary Erie plush are neutralised there too.
    },
    -- Base objects that are NOT destroyed; their 3 AM effect is switched off
    -- only while it would trigger, then restored (watchdog every 250 ms):
    --   prop_camera_cursed : hour 3       -> tick off + active=false
    --   prop_biotoilet     : 3:30-3:39    -> tick off + hidden interaction box off
    --   hallwayDoor        : 3:33         -> collision off (can't be used); its
    --                                         password variable is never touched
    --   stairWall          : 3:33         -> trigger sphere stops generating overlaps
    --   fridgeGlow (freezer door) : 3:30-3:40 -> lights hidden, radial force off
    -- Server repair minigame: the 20 % "death" variant at 3:33 is reset to normal.
    -- Not handled: the special 3 AM dirt-hole dig result.
    -- The cremator's flesh monster and the toilet's wendussy are destroyed via
    -- DESTROY_CLASSES.

    -- Optional old behaviour: move the clock from 3:00 to 4:00 (loses that hour).
    THREE_AM_SKIP_CLOCK = false,

    -- Coloured wisps. wisp_C is the pink one (light colour R255 G63 B234),
    -- wisp_p is PURPLE (R196 G89 B255). Only KEEP_WISP survives.
    KEEP_WISP = "wisp",
    BLOCK_WISPS = { "wisp_b", "wisp_bl", "wisp_blu", "wisp_g", "wisp_o", "wisp_p", "wisp_red", "wisp_w" },
    -- Wisps are also pickable items. A coloured wisp that begins play closer
    -- than WISP_MIN_DISTANCE (Unreal units, 100 = 1 m) to you is assumed to be
    -- one of yours (dropped from the inventory, loaded from the save, in a jar)
    -- and is kept. Wild wisps spawn kilometres away and are removed.
    -- Set PURGE_ALL_COLOURED_WISPS = true to remove them regardless.
    WISP_MIN_DISTANCE = 5000,
    PURGE_ALL_COLOURED_WISPS = false,

    ---------------------------------------------------------------------------
    -- 4. Events
    ---------------------------------------------------------------------------
    -- trigger_eventer:runEvent(event, special) / runSpecialEvent(name).
    -- In Infinite these are only reached through the cheat menu or story data,
    -- but anything not allowed here is replaced by None and logged.
    EVENT_ALLOW = {
        "starRain", "arirSat_0", "arirSat_1", "arirSat_2", "borgRozital", "rozitalHole",
        "morningGay",
    },
    SPECIAL_EVENT_ALLOW = {
        "drive", "expDrive", "atvFuel", "atvFix", "food", "cookiebox", "gascans", "oil",
        "arirGraff_0", "arirGraff_1", "arirGraff_2", "arirGraff_3", "arirGraff_4",
        "arirGraff_5", "arirGraff_6",
    },

    -- Signals that trigger a scary event (or only show scary things). Their
    -- weight in the signal pool is set to 0 so they never show up (the game's
    -- own Ambient mode removes signals the same way).
    -- What each one does, from the game's blueprints:
    --   shitDuende   download    -> duende figure appears in the base toilet
    --   shortArirTp  in the sky  -> Ariral teleport chamber appears in the base
    --   evil         level 3     -> 2-min timer, then the evil ending (game over)
    --   virus        download    -> virus pop-ups on the base computers (event lock)
    --   trifo        download    -> spawns the Trifo UFO
    --   deer         level 3     -> dead deer carcass appears; at night it raises
    --                               an undead deer that walks to you and hits you
    --   process      download    -> bloody skeleton (bones + blood) appears
    --   ker          download    -> your Kerfur Omega turns spooky (ticker_kerf)
    --   looker_*     in the sky  -> live camera view of a spot a looker watches
    --   planeteater  in the sky  -> animated creature eating a planet in the sky
    -- Not blocked (1.0.3): coffin, corpse2, arirAngry, flesh and other signals
    -- that only have creepy text, audio or pictures and trigger nothing; you
    -- only see them if you analyse them. Add a name here to block one.
    SIGNAL_BLOCK = {
        "shitDuende", "shortArirTp", "evil", "virus", "trifo", "planeteater",
        "deer", "process", "ker",   -- 1.0.3
        "looker_bathroom", "looker_basement", "looker_gener", "looker_forest",
        "looker_stone", "looker_entrance",
    },
    -- If true, also zero every signal the game itself flags removeInAmbient,
    -- except the ones in SIGNAL_ALLOW (= what ambient mode does).
    SIGNAL_USE_AMBIENT_FILTER = false,
    SIGNAL_ALLOW = { "tardis", "roz_0", "sat1_0", "sat1_1", "sat1_2", "ufo_0", "lifecrystal" },

    ---------------------------------------------------------------------------
    -- 5. Dreams
    ---------------------------------------------------------------------------
    NO_DREAMS = true,   -- nightmaresEnabled=false, dreamProbability=0, leaveDream() if one starts
}

-------------------------------------------------------------------------------
-- internals
-------------------------------------------------------------------------------
local MOD_VERSION = "1.1.1"
local TAG = "[ChillSandbox] "
-- what the mod is doing, shown in the F8 report
local status = { ticks = 0, readyTicks = 0, removed = 0, lastErr = nil, notReady = "not checked yet" }

local function log(msg) print(TAG .. msg .. "\n") end
local function dlog(msg) if CONFIG.DEBUG then log(msg) end end

-- Concise log: the same message key is printed at most once per
-- LOG_THROTTLE_SECONDS (the same spook class popping up again and again
-- would otherwise flood the log).
local lastLogged = {}
local function throttledLog(key, msg)
    if not CONFIG.LOG_BLOCKS then return end
    local now = os.time()
    local t = lastLogged[key]
    if t and now - t < (CONFIG.LOG_THROTTLE_SECONDS or 30) then return end
    lastLogged[key] = now
    log(msg)
end
local function blocked(name)
    name = tostring(name)
    throttledLog(name, "blocked " .. name)
end

local function toSet(list, suffix)
    local s = {}
    for _, v in ipairs(list or {}) do s[v .. (suffix or "")] = true end
    return s
end

-------------------------------------------------------------------------------
-- (1.1.1) every blocked thing, grouped by the spook it belongs to, so each
-- spook can be kept on its own (KEEP_SPOOKS / the ModUtils menu).
--   cls     short class names (destroyed)      paths   full class paths
--   timers  gamemode timers (cleared)           signals signal names (weight 0)
--   rules   3 AM rule classes                   flags   other special cases
-- Something listed under two spooks is kept if either of them is kept.
-------------------------------------------------------------------------------
local SPOOKS = {
    -- Creatures
    { id = "zombies", group = "Creatures", name = "Zombies and the zombie horde",
      cls = { "npc_zombie", "npc_zombie_alien", "npc_zombie_alienSummoner", "npc_zombie_bucketHead",
              "npc_zombie_conehead", "npc_zombie_corpse", "npc_zombie_deer", "npc_zombie_erie",
              "npc_zombie_jacko", "npc_zombie_pumpkinhead", "npc_zombie_skele", "npc_zombie_skeleBloody",
              "npc_zombie_skeleVarg", "npc_zombie_skerfuro", "npc_zombie_wheeler", "zombieHordeController" } },
    { id = "krampus", group = "Creatures", name = "Krampus", cls = { "npc_krampus" } },
    { id = "goreslithers", group = "Creatures", name = "Gore slithers",
      cls = { "npc_goreSlither", "npc_goreSlither_cheese", "goreSlithersSpawner" } },
    { id = "ariral_pranksters", group = "Creatures", name = "Angry Ariral pranksters",
      cls = { "npc_ariral_shooter", "npc_ariral_pigBeater", "npc_arirGunStealer" } },
    { id = "insomniac", group = "Creatures", name = "Insomniac (ghost eyes when low on stamina)",
      cls = { "insomniac", "ticker_insomniacSpawner" } },
    -- the Cognition is insomniac_Child: a rare (0.1 %) Insomniac that chases
    -- you at once and, if it catches you, saves and crashes the game
    { id = "cognition", group = "Creatures", name = "Cognition (rare, crashes the game)",
      cls = { "insomniac_Child", "ticker_insomniacSpawner" } },
    { id = "fossilhounds", group = "Creatures", name = "Fossil hounds",
      cls = { "fossilhound", "ticker_fossilhoundSpawner" } },
    { id = "grayboars", group = "Creatures", name = "Gray boars and the boar invasion",
      cls = { "grayboar", "grayboar_overcharged", "grayBoarSpawner", "boarInvasion" } },
    { id = "eyer", group = "Creatures", name = "Eyer (teeth monster)", cls = { "eyer", "ticker_eyers" } },
    { id = "funguy", group = "Creatures", name = "Funguy (mushroom man)",
      cls = { "npc_funguy" }, timers = { "tickerFunguy" } },
    { id = "walkingpine", group = "Creatures", name = "Walking pine tree", cls = { "walkingTree", "ticker_treeSpawner" } },
    { id = "meateater", group = "Creatures", name = "Meat locker thief", cls = { "meatEater" } },
    { id = "puddle", group = "Creatures", name = "Hunting void puddle", cls = { "puddle" } },
    { id = "murderkerfur", group = "Creatures", name = "Murder kerfur and kerfur possessor",
      cls = { "murderKerfur", "murderKerfuroDig", "kerfusPossessor" } },
    { id = "firetank", group = "Creatures", name = "Fire tank and its UFO drop",
      cls = { "firetank", "firetankDeploy", "ufoDropper_tank" } },
    { id = "killerwisps", group = "Creatures", name = "Killer (yellow) wisps and wisp swarm",
      cls = { "killerwisp", "killerWispSpawner", "trigger_wispSwarm", "ticker_yellowWispSpawner" } },
    { id = "wildwisps", group = "Creatures", name = "Coloured wild wisps",
      cls = { "ticker_wispSpawner" }, flags = { "wisps" } },
    { id = "fleshmonster", group = "Creatures", name = "Flesh monster (microwaved plush)",
      cls = { "npc_angryErieFlesh" }, paths = { "/Game/objects/npc/npc_angryErieFlesh.npc_angryErieFlesh_C" } },
    { id = "antibreathers", group = "Creatures", name = "Antibreather nest",
      paths = { "/Game/objects/antibreatherSPawner.antibreatherSPawner_C", "/Game/objects/antibreather.antibreather_C",
                "/Game/objects/antibreather_Child.antibreather_Child_C", "/Game/objects/centipedeHead.centipedeHead_C",
                "/Game/objects/centipedeSegmet.centipedeSegmet_C" } },
    { id = "lakeentity", group = "Creatures", name = "Lake entity that pulls you under",
      paths = { "/Game/objects/lakeglow.lakeglow_C" } },

    -- Ghosts and figures
    { id = "skerfurowalkers", group = "Ghosts and figures", name = "Skerfuro walkers",
      cls = { "skerfuroWalk", "skerfuroWalk_blue", "skerfuroWalk_pink", "skerfuroWalk_red", "skerfuroWalk_rgbGamer" } },
    { id = "spookers", group = "Ghosts and figures", name = "Spookers", cls = { "spooker", "spookpath" } },
    { id = "lockercorpses", group = "Ghosts and figures", name = "Locker corpses and heads in lockers",
      cls = { "lockerCorpse" }, timers = { "ticker_lockerhead" } },
    { id = "screamingcorpses", group = "Ghosts and figures", name = "Screaming corpses",
      cls = { "screamingCorpse", "screamingCorpseController" } },
    { id = "ghostcar", group = "Ghosts and figures", name = "Ghost car", cls = { "ghostcar", "ghostcarSpawner" } },
    { id = "poolwalkers", group = "Ghosts and figures", name = "Poolwalker figures", cls = { "poolwalker", "ticker_gost" } },
    { id = "figura", group = "Ghosts and figures", name = "Dark figura far away", cls = { "figura" }, timers = { "CustomEvent_3" } },
    { id = "watcher", group = "Ghosts and figures", name = "Hidden skerfuro watcher", cls = { "NewBlueprint7", "ticker_bp7Spawner" } },
    { id = "walkingmannequins", group = "Ghosts and figures", name = "Walking mannequins",
      cls = { "ticker_mannequinSpawner", "mannequinTp", "prop_wMannequin", "prop_wAlien", "prop_wAlien1",
              "prop_wAlien2", "wMannequinSpawn" } },
    { id = "doorknocker", group = "Ghosts and figures", name = "Knocker behind the metal door", cls = { "kocker" } },
    { id = "ventcrawler", group = "Ghosts and figures", name = "Vent crawler", paths = { "/Game/objects/ventCrawler.ventCrawler_C" } },
    { id = "paperalien", group = "Ghosts and figures", name = "Paper alien jumpscare",
      paths = { "/Game/objects/alienJump.alienJump_C", "/Game/objects/alienJump_instantSpawn.alienJump_instantSpawn_C" } },
    { id = "footsteps", group = "Ghosts and figures", name = "Footsteps that follow you",
      paths = { "/Game/objects/noiser.noiser_C", "/Game/objects/noiser1.noiser1_C" } },
    { id = "blackorb", group = "Ghosts and figures", name = "Black orb (Black Sphere)",
      paths = { "/Game/objects/misc/blackballSpawner.blackballSpawner_C", "/Game/objects/npc/npc_orborb.npc_orborb_C" } },
    { id = "pyramid", group = "Ghosts and figures", name = "Walking pyramid",
      paths = { "/Game/objects/piramidSpawner.piramidSpawner_C", "/Game/objects/piramid2.piramid2_C" } },
    { id = "corpsewalker", group = "Ghosts and figures", name = "Corpsewalker", paths = { "/Game/objects/NewBlueprint2.NewBlueprint2_C" } },
    { id = "mountainpeople", group = "Ghosts and figures", name = "Mountain People", paths = { "/Game/objects/NewBlueprint41.NewBlueprint41_C" } },
    { id = "figurebehind", group = "Ghosts and figures", name = "Dark figure behind you", paths = { "/Game/test/NewBlueprint23.NewBlueprint23_C" } },
    { id = "standstillfigure", group = "Ghosts and figures", name = "Dark figure when you stand still",
      paths = { "/Game/objects/NewBlueprint5.NewBlueprint5_C" }, timers = { "CustomEvent_6" } },

    -- Events
    { id = "fallingbody", group = "Events", name = "Falling body", cls = { "theBody" }, timers = { "tickerBody" } },
    { id = "goreapparition", group = "Events", name = "Gore and bones apparition", cls = { "NewBlueprint4" }, timers = { "CustomEvent_4" } },
    { id = "radiotowerpoof", group = "Events", name = "Radio tower poof", cls = { "radiotowerPoof" }, timers = { "ticker_radiotowerPoof" } },
    { id = "lightsout", group = "Events", name = "Lights-out event", cls = { "event_lightsTurnoffer" } },
    { id = "basevoid", group = "Events", name = "Base void", cls = { "basevoid" } },
    { id = "flicker", group = "Events", name = "Light flickering", cls = { "ticker_flickerer" } },
    { id = "susholes", group = "Events", name = "Sus dirt holes", cls = { "ticker_susHoleSpawner" } },
    { id = "fakecrash", group = "Events", name = "Fake crashes that quit the game",
      cls = { "NewBlueprint17", "ticker_tick" }, paths = { "/Game/objects/misc/lstskl.lstskl_C" } },
    { id = "bedmaze", group = "Events", name = "Bed that drops you into a maze", paths = { "/Game/objects/bedEvent.bedEvent_C" } },
    { id = "blood", group = "Events", name = "Blood splatters and skeleton stain",
      paths = { "/Game/objects/misc/blooder.blooder_C", "/Game/objects/bloodSkeletonSpawner.bloodSkeletonSpawner_C",
                "/Game/objects/decal_skeletonBlood.decal_skeletonBlood_C" } },
    { id = "exitdoor", group = "Events", name = "Exit Door after 12 hours", paths = { "/Game/objects/NewBlueprint18.NewBlueprint18_C" } },
    { id = "smallscares", group = "Events", name = "Small scares (roar, forest moan, skeleton chair, green fire)",
      cls = { "trigger_bigmRoar", "trigger_forestMoan", "triggerBase_skeleChair", "greenfireChecker", "madnessCombatMaster" } },

    -- Sky and weather
    { id = "redsky", group = "Sky and weather", name = "Red sky", cls = { "redSkyEvent" } },
    { id = "blackfog", group = "Sky and weather", name = "Black fog", cls = { "blackFog" } },
    { id = "badsun", group = "Sky and weather", name = "Bad sun", cls = { "badSun" } },
    { id = "sunfire", group = "Sky and weather", name = "Staring at the sun sets you on fire", cls = { "ticker_eyeburn" } },
    { id = "fleshrain", group = "Sky and weather", name = "Flesh rain", cls = { "event_fleshRain" } },
    { id = "boarwar", group = "Sky and weather", name = "Fossil boar war", cls = { "event_fossilBoarWar", "grayEventController" } },
    { id = "whitefog", group = "Sky and weather", name = "White fog or snowstorm with its UFO",
      cls = { "superFog", "HoelUfo", "hoelUfoAttack" }, flags = { "superfog" } },
    { id = "skyeye", group = "Sky and weather", name = "Eye in the sky", flags = { "skyeye" } },
    { id = "skyfigure", group = "Sky and weather", name = "Invisible sky figure", cls = { "NewBlueprint19" }, timers = { "CustomEvent_7" } },
    { id = "lakeglow", group = "Sky and weather", name = "Lake glow on full-moon nights", timers = { "ticker_lakeMonsert" } },

    -- 3 AM (only while "Block the 3 AM scares" is on)
    { id = "3am_door", group = "3 AM", name = "Wandering door (White Door)", cls = { "TheDoor" } },
    { id = "3am_altar", group = "3 AM", name = "Altar portal", cls = { "altarPortal" } },
    { id = "3am_furfur", group = "3 AM", name = "Hole to the furfur altar", cls = { "furfurAltarSpawner" } },
    { id = "3am_sobbing", group = "3 AM", name = "Sobbing", cls = { "sobber" } },
    { id = "3am_lamps", group = "3 AM", name = "Blinking lamps", cls = { "lampBlinker" } },
    { id = "3am_dish", group = "3 AM", name = "Thing on the dish", cls = { "NewBlueprint3" } },
    { id = "3am_toilet", group = "3 AM", name = "Creature from the toilet (3:33)", cls = { "wendussy" } },
    { id = "3am_abplush", group = "3 AM", name = "Hidden AB plush (3:33)", cls = { "ABplushSpawner" } },
    { id = "3am_camera", group = "3 AM", name = "Cursed camera", rules = { "prop_camera_cursed_C" } },
    { id = "3am_biotoilet", group = "3 AM", name = "Bio-toilet secret", rules = { "prop_biotoilet_C" } },
    { id = "3am_hallway", group = "3 AM", name = "Endless hallway door (3:33)", rules = { "hallwayDoor_C" } },
    { id = "3am_stairs", group = "3 AM", name = "Endless stairs (3:33)", rules = { "stairWall_C" } },
    { id = "3am_freezerglow", group = "3 AM", name = "Glowing freezer door", rules = { "fridgeGlow_C" } },
    { id = "3am_minigame", group = "3 AM", name = "Death variant of the server minigame", flags = { "minigame" } },

    -- Signals
    { id = "signal_lookers", group = "Signals", name = "Looker signals (all six)",
      signals = { "looker_bathroom", "looker_basement", "looker_gener", "looker_forest", "looker_stone", "looker_entrance" } },
    { id = "signal_evil", group = "Signals", name = "evil (the evil ending)", signals = { "evil" }, cls = { "theEvil" } },
    { id = "signal_deer", group = "Signals", name = "deer (undead deer)", signals = { "deer" }, cls = { "deer_ded" } },
    { id = "signal_ker", group = "Signals", name = "ker (creepy Kerfur Omega)", signals = { "ker" }, cls = { "ticker_kerf" } },
    { id = "signal_process", group = "Signals", name = "process (bloody skeleton)", signals = { "process" },
      paths = { "/Game/objects/decal_skeletonBlood.decal_skeletonBlood_C" } },
    { id = "signal_duende", group = "Signals", name = "shitDuende (toilet creature)", signals = { "shitDuende" }, cls = { "shitDuende" } },
    { id = "signal_arirtp", group = "Signals", name = "Short Ariral teleport", signals = { "shortArirTp" } },
    { id = "signal_virus", group = "Signals", name = "virus (computer pop-ups)", signals = { "virus" }, cls = { "trigger_virus" } },
    { id = "signal_trifo", group = "Signals", name = "trifo (UFO)", signals = { "trifo" }, cls = { "ufo_trifo" } },
    { id = "signal_planeteater", group = "Signals", name = "planet eater", signals = { "planeteater" } },

    -- Objects and places
    { id = "voidshape", group = "Objects and places", name = "Black void shape at the edge of vision",
      paths = { "/Game/objects/NewBlueprint8.NewBlueprint8_C" } },
    { id = "log", group = "Objects and places", name = "Vanishing log", paths = { "/Game/objects/misc/log.log_C" } },
    { id = "boneman", group = "Objects and places", name = "Bone figure (boneman)", paths = { "/Game/objects/boneman.boneman_C" } },
    { id = "sirenpole", group = "Objects and places", name = "Wandering siren pole", paths = { "/Game/objects/sirenpost.sirenpost_C" } },
    { id = "chimeguy", group = "Objects and places", name = "Rain apparition with bells (Chime Guy)",
      paths = { "/Game/objects/NewBlueprint14.NewBlueprint14_C" } },
    { id = "candleghost", group = "Objects and places", name = "Candle ghost", paths = { "/Game/objects/misc/gost.gost_C" } },
    { id = "footprints", group = "Objects and places", name = "Footprints when you look away", paths = { "/Game/objects/misc/fprints.fprints_C" } },
    { id = "church", group = "Objects and places", name = "Cursed church", paths = { "/Game/objects/church.church_C" } },
    { id = "graffiti", group = "Objects and places", name = "Moving graffiti", paths = { "/Game/objects/rorGraf.rorGraf_C" } },
    { id = "darkrock", group = "Objects and places", name = "Turning dark rock", paths = { "/Game/objects/darkrock.darkrock_C" } },
    { id = "goat", group = "Objects and places", name = "Watching goat statue", paths = { "/Game/objects/misc/goat.goat_C" } },
    { id = "pentagram", group = "Objects and places", name = "Pentagram", paths = { "/Game/objects/NewBlueprint15.NewBlueprint15_C" } },
    { id = "wanderer", group = "Objects and places", name = "Paranormal wanderer", paths = { "/Game/objects/NewBlueprint16.NewBlueprint16_C" } },
    { id = "ritualbox", group = "Objects and places", name = "Bone ritual box (quits the game)",
      paths = { "/Game/objects/misc/NewBlueprint1.NewBlueprint1_C", "/Game/objects/misc/NewBlueprint.NewBlueprint_C" } },
    { id = "lockerlooker", group = "Objects and places", name = "Do not look into the locker (quits the game)",
      paths = { "/Game/objects/triggers/trigger_lockerLooker.trigger_lockerLooker_C" } },
    { id = "fleshcave", group = "Objects and places", name = "Flesh cave", paths = { "/Game/objects/misc/fleshroom.fleshroom_C" } },
    { id = "bonepile", group = "Objects and places", name = "Sobbing bone pile",
      paths = { "/Game/objects/misc/NewBlueprint44.NewBlueprint44_C", "/Game/objects/misc/NewBlueprint444.NewBlueprint444_C",
                "/Game/objects/misc/NewBlueprint4444.NewBlueprint4444_C" } },
    { id = "symbolstones", group = "Objects and places", name = "Strange symbol stones",
      paths = { "/Game/objects/bs_spawner.bs_spawner_C", "/Game/objects/bs.bs_C" } },
    { id = "erieplush", group = "Objects and places", name = "Erie plush that rises or comes alive",
      paths = { "/Game/objects/erieZone.erieZone_C", "/Game/objects/eriePlushLive.eriePlushLive_C",
                "/Game/objects/eriePlushLive_evil.eriePlushLive_evil_C", "/Game/objects/eriePlushLive_good.eriePlushLive_good_C" },
      flags = { "erie" } },
    { id = "herbfield", group = "Objects and places", name = "Herb field storm and scream", flags = { "herbfield" } },
    { id = "edgefridge", group = "Objects and places", name = "Map-edge fridge (quits the game)", flags = { "fridge" } },
}
-- the order the groups appear in the menu
local SPOOK_GROUPS = { "Signals", "Creatures", "Ghosts and figures", "Events", "Sky and weather", "3 AM",
                       "Objects and places" }

-- filled by buildKeep(): what is kept because its spook is set to keep
local KEEP = { cls = {}, paths = {}, timers = {}, signals = {}, rules = {}, flags = {} }
local function buildKeep()
    for _, t in pairs(KEEP) do for k in pairs(t) do t[k] = nil end end
    local keepIds = toSet(CONFIG.KEEP_SPOOKS)
    for _, sp in ipairs(SPOOKS) do
        if keepIds[sp.id] then
            for _, c in ipairs(sp.cls or {}) do KEEP.cls[c .. "_C"] = true end
            for _, p in ipairs(sp.paths or {}) do KEEP.paths[p] = true end
            for _, t in ipairs(sp.timers or {}) do KEEP.timers[t] = true end
            for _, n in ipairs(sp.signals or {}) do KEEP.signals[n] = true end
            for _, r in ipairs(sp.rules or {}) do KEEP.rules[r] = true end
            for _, f in ipairs(sp.flags or {}) do KEEP.flags[f] = true end
        end
    end
end
buildKeep()

-- (1.1.0) filled by buildDestroySet(); rebuilt when a setting changes in the
-- ModUtils menu, so the table itself is kept and only its contents change
local DESTROY = {}
local function buildDestroySet()
    for k in pairs(DESTROY) do DESTROY[k] = nil end
    for k in pairs(toSet(CONFIG.DESTROY_CLASSES, "_C")) do DESTROY[k] = true end
    for k in pairs(toSet(CONFIG.BLOCK_TICKERS, "_C")) do DESTROY[k] = true end
    if CONFIG.THREE_AM_BLOCK then
        for k in pairs(toSet(CONFIG.THREE_AM_ACTORS, "_C")) do DESTROY[k] = true end
    end
    if CONFIG.REMOVE_ALL_MANNEQUINS then
        for k in pairs(toSet(CONFIG.MANNEQUIN_CLASSES, "_C")) do DESTROY[k] = true end
    end
    if CONFIG.REMOVE_CHRISTMAS then
        for k in pairs(toSet(CONFIG.CHRISTMAS_CLASSES, "_C")) do DESTROY[k] = true end
    end
    for k in pairs(KEEP.cls) do DESTROY[k] = nil end
end
buildDestroySet()
local MANN_MESHES = toSet(CONFIG.MANNEQUIN_MESHES)
local WISPS        = {}
local KEEP_WISP    = (CONFIG.KEEP_WISP or "") .. "_C"
local function buildWisps()
    for k in pairs(WISPS) do WISPS[k] = nil end
    if KEEP.flags.wisps then return end
    for k in pairs(toSet(CONFIG.BLOCK_WISPS, "_C")) do WISPS[k] = true end
    WISPS[KEEP_WISP] = nil
end
buildWisps()
local EVENT_OK     = toSet(CONFIG.EVENT_ALLOW)
local SPECIAL_OK   = toSet(CONFIG.SPECIAL_EVENT_ALLOW)
local SIGNAL_BAD   = toSet(CONFIG.SIGNAL_BLOCK)
local SIGNAL_OK    = toSet(CONFIG.SIGNAL_ALLOW)

local AMBIENT_FLAGGED = {   -- rows of list_weightedObject with removeInAmbient = true
    evil=1, tamalan=1, roz_0=1, tamalan_fl=1, mettus=1, monty=1, amogus=1, lifecrystal=1, ha=1,
    dnoose=1, wooshes=1, crisps=1, gargle=1, hisses=1, basser1=1, birbies=1, shiffler1=1, iris=1,
    woowoo=1, flesh=1, sat1_1=1, retroplanet=1, virus=1, poem=1, ironlung=1, fesh=1, eeh=1,
    faces=1, waves=1, wormy=1, wubbes=1, zzzuu=1, lizard=1, hairy=1, arirAngry=1, deer=1,
    shitDuende=1, ufo_0=1, curiosity=1, coffin=1, process=1, shortArirTp=1, looker_bathroom=1,
    looker_basement=1, looker_gener=1, looker_forest=1, looker_stone=1, looker_entrance=1,
    nolisten=1, bcpu=1, mreows=1, corpse2=1, sighisser=1, trifo=1, ker=1, planeteater=1,
}
for i = 1, 19 do AMBIENT_FLAGGED["sigGen7_" .. i] = 1 end
for i = 1, 21 do AMBIENT_FLAGGED["sigGen8_" .. i] = 1 end

local skip3am                   -- forward declaration (defined further down)

local function valid(o)
    if o == nil or type(o) ~= "userdata" then return false end
    local ok, r = pcall(function() return o:IsValid() end)
    return ok and r == true
end

-- UObjects are looked up fresh every time, never kept between ticks
local function getKSL()
    local k = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    if valid(k) then return k end
    return nil
end

local function getGI()
    local gi = FindFirstOf("mainGameInstance_C")
    if valid(gi) then return gi end
    return nil
end

local function currentMode()
    local gi = getGI()
    if not valid(gi) then return nil end
    local ok, m = pcall(function() return gi.GameMode end)
    if ok then return m end
    return nil
end

local function managed()
    local m = currentMode()
    return m ~= nil and CONFIG.ACTIVE_GAMEMODES[m] == true
end

local function className(obj)
    local ok, n = pcall(function() return obj:GetClass():GetFName():ToString() end)
    if ok then return n end
    return nil
end

-- address -> time destroyed (memory can be reused by a new actor later, so
-- an address only counts as "already handled" for a few seconds)
local destroyedAddr = {}
local deadCredited = 0
local function destroyActor(actor, why)
    if not valid(actor) then return end
    -- A destroyed actor stays findable until the engine's garbage collection
    -- (up to ~1 min), so remember it by address + unique object name; a new
    -- actor reusing the same memory has a different name.
    local addr, nm = nil, nil
    pcall(function() addr = actor:GetAddress() end)
    pcall(function() nm = actor:GetFName():ToString() end)
    local key = addr and (tostring(addr) .. "|" .. tostring(nm)) or nil
    if key and destroyedAddr[key] then return end
    local dying = false
    pcall(function() dying = actor:IsActorBeingDestroyed() end)
    if dying then return end
    if key then destroyedAddr[key] = true end

    -- Keep the meta paranoia counter balanced (no hooks needed):
    -- some spooks switched an event on (counter +1) and will never switch it
    -- off once destroyed; others switch it off in their destroy code without
    -- ever having switched it on (that went negative = the popup).
    -- So: count how many "event on" entries this actor holds, lift the
    -- counter by 1 for the duration of the destroy (absorbs a stray "off"),
    -- then set it to exactly what it was minus this actor's entries.
    local gm, n0, mine = nil, nil, 0
    if CONFIG.CLAMP_ACTIVE_EVENTS then
        pcall(function()
            gm = FindFirstOf("mainGamemode_C")
            if not valid(gm) then gm = nil; return end
            n0 = gm.activeEvents
            gm.activeEvents_senders:ForEach(function(_, e)
                local o = e:get()
                if valid(o) and o:GetAddress() == addr then mine = mine + 1 end
            end)
            gm.activeEvents = n0 + 1
        end)
    end

    -- distance to the player, for the log line
    local dist = nil
    pcall(function()
        local p = FindFirstOf("mainPlayer_C")
        if not valid(p) then return end
        local a, b = actor:K2_GetActorLocation(), p:K2_GetActorLocation()
        local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z
        dist = math.sqrt(dx * dx + dy * dy + dz * dz) / 100.0
    end)

    local ok = pcall(function() actor:K2_DestroyActor() end)

    if gm and n0 then
        pcall(function()
            local final = n0 - mine
            if final < 0 then final = 0 end
            gm.activeEvents = final
            -- entries of this actor still in the senders list turn into "dead"
            -- entries once it is garbage-collected; count them as released
            -- already so fixMetaParanoia doesn't release them a second time
            local left = 0
            gm.activeEvents_senders:ForEach(function(_, e)
                local o = e:get()
                if valid(o) and o:GetAddress() == addr then left = left + 1 end
            end)
            deadCredited = deadCredited + left
        end)
        if mine > 0 then blocked("meta paranoia lock held by " .. tostring(why)) end
    end
    -- a super fog removed mid-way would leave its thick fog behind
    if why and tostring(why):find("superFog_C", 1, true) then
        pcall(function()
            local dnc = FindFirstOf("daynightCycle_C")
            if valid(dnc) then dnc.thickFog = 0.0 end
        end)
    end
    if ok then
        status.removed = status.removed + 1
        local c = tostring(why)
        local short = c:match("%.([^%.]+)$") or c   -- full path -> class name
        throttledLog("removed " .. c, string.format("removed %s at %s m", short,
            dist and string.format("%.0f", dist) or "?"))
    else
        dlog("failed to destroy " .. tostring(why))
    end
end

-------------------------------------------------------------------------------
-- 3. remove spooks by polling (v15: NO hooks of any kind)
-------------------------------------------------------------------------------
-- v14 crashed while a save was loading, inside its BeginPlay hook (Lua code
-- ran in the middle of every actor's BeginPlay). Since v15 the mod registers
-- no hooks at all (no BeginPlay, LoadMap, RegisterHook, NotifyOnNewObject).
-- Everything runs from one LoopAsync on the game thread, only once the world
-- is fully loaded plus LOAD_GRACE_SECONDS, and every UObject is found again
-- on each tick (nothing is kept between ticks).

-- safe "obj.prop" for UObject properties: returns nil if anything is invalid
local function getObj(obj, prop)
    if not valid(obj) then return nil end
    local ok, v = pcall(function() return obj[prop] end)
    if ok and valid(v) then return v end
    return nil
end

local function meshNameOf(actor, cls)
    local comp, mesh
    if cls == "StaticMeshActor" then
        comp = getObj(actor, "StaticMeshComponent")
        mesh = getObj(comp, "StaticMesh")
    else
        comp = getObj(actor, "SkeletalMeshComponent")
        mesh = getObj(comp, "SkeletalMesh")
    end
    if not mesh then return nil end
    local ok, n = pcall(function() return mesh:GetFName():ToString() end)
    if ok then return n end
    return nil
end

local function handleWisp(actor, cls)
    if not CONFIG.PURGE_ALL_COLOURED_WISPS then
        local far = false
        pcall(function()
            local p = FindFirstOf("mainPlayer_C")
            if not valid(p) or not valid(actor) then return end
            local a = actor:K2_GetActorLocation()
            local b = p:K2_GetActorLocation()
            local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z
            far = (dx * dx + dy * dy + dz * dz) > (CONFIG.WISP_MIN_DISTANCE ^ 2)
        end)
        if not far then return end   -- probably yours (inventory, jar, save)
    end
    destroyActor(actor, cls)
end

-- rotation over every class to search for
local sweepList = {}
-- short class name -> set of full class paths allowed to be destroyed
local BY_PATH = {}
for _, p in ipairs(CONFIG.DESTROY_BY_PATH or {}) do
    local short = p:match("%.([^%.]+)$")
    if short then
        BY_PATH[short] = BY_PATH[short] or {}
        BY_PATH[short][p] = true
    end
end
local function buildSweepList()
    for i = #sweepList, 1, -1 do sweepList[i] = nil end
    for k in pairs(DESTROY) do table.insert(sweepList, k) end
    for k in pairs(WISPS) do if not DESTROY[k] then table.insert(sweepList, k) end end
    for short, set in pairs(BY_PATH) do
        local any = false
        for p in pairs(set) do if not KEEP.paths[p] then any = true end end
        if any and not DESTROY[short] and not WISPS[short] then table.insert(sweepList, short) end
    end
    table.sort(sweepList)
end
local function classPathOf(a)
    local p = nil
    pcall(function() p = a:GetClass():GetPathName() end)
    if p == nil then
        pcall(function() p = a:GetClass():GetFullName():match("(%S+)$") end)
    end
    return p
end
buildSweepList()
local sweepIdx = 1

local function sweepSlice(count)
    for _ = 1, count do
        if #sweepList == 0 then return end
        if sweepIdx > #sweepList then sweepIdx = 1 end
        local cls = sweepList[sweepIdx]
        sweepIdx = sweepIdx + 1
        local all = nil
        pcall(function() all = FindAllOf(cls) end)
        if all then
            for _, a in ipairs(all) do
                if valid(a) then
                    if DESTROY[cls] then
                        -- FindAllOf also returns subclasses: skip one whose own
                        -- class is kept (e.g. the Cognition is an Insomniac)
                        local real = className(a)
                        if not (real and real ~= cls and KEEP.cls[real]) then
                            pcall(destroyActor, a, cls)
                        end
                    elseif WISPS[cls] then
                        pcall(handleWisp, a, cls)
                    elseif BY_PATH[cls] then
                        local p = classPathOf(a)
                        if p and BY_PATH[cls][p] and not KEEP.paths[p] then pcall(destroyActor, a, p) end
                    end
                end
            end
        end
    end
end

-- mannequins placed in the map: hidden once per world (+ a re-check later),
-- in chunks of 400 actors per tick so there is no hitch
local mann = { pass = 0, cls = 1, pos = 1, nextAt = 0 }
local MANN_SCAN_CLASSES = { "StaticMeshActor", "SkeletalMeshActor" }
local MANN_PASS_DELAYS = { 0, 60 }   -- seconds after the world is ready

local function mannequinSlice(readyAt)
    if not CONFIG.REMOVE_ALL_MANNEQUINS then return end
    if mann.pass >= #MANN_PASS_DELAYS then return end
    if os.time() < readyAt + MANN_PASS_DELAYS[mann.pass + 1] then return end
    local cls = MANN_SCAN_CLASSES[mann.cls]
    local all = nil
    pcall(function() all = FindAllOf(cls) end)
    all = all or {}
    local last = math.min(#all, mann.pos + 399)
    for i = mann.pos, last do
        local a = all[i]
        if valid(a) then
            pcall(function()
                local meshName = meshNameOf(a, cls)
                if meshName and MANN_MESHES[meshName] and valid(a) then
                    local hidden = false
                    pcall(function() hidden = a.bHidden == true end)
                    if not hidden then
                        a:SetActorHiddenInGame(true)
                        a:SetActorEnableCollision(false)
                        blocked("mannequin mesh " .. meshName)
                    end
                end
            end)
        end
    end
    mann.pos = last + 1
    if mann.pos > #all then
        mann.pos = 1
        mann.cls = mann.cls + 1
        if mann.cls > #MANN_SCAN_CLASSES then
            mann.cls = 1
            mann.pass = mann.pass + 1
        end
    end
end

local function clearMetaLog(gm)
    pcall(function()
        local s = gm.metaPLog:ToString()
        if s ~= nil and s ~= "" then
            gm.metaPLog = ""
            dlog("metaPLog cleared")
        end
    end)
end

-------------------------------------------------------------------------------
-- periodic clean-up
-------------------------------------------------------------------------------
local function fixMetaParanoia(gm)
    if CONFIG.META_PARANOIA_OFF then
        clearMetaLog(gm)
        pcall(function() if gm.useMetaPAudio then gm.useMetaPAudio = false; dlog("useMetaPAudio off") end end)
        pcall(function()
            local tl = getObj(gm, "threatAmb")
            if tl and gm.threatAmb_a_3E4EBBC347AD0664443D8FBFE3E75C48 > 0.001 then
                tl:Reverse()
                blocked("threat ambience")
            end
        end)
        pcall(function()
            local au = getObj(gm, "Audio")
            if au then au:SetVolumeMultiplier(0.0) end
        end)
    end
    if CONFIG.CLAMP_ACTIVE_EVENTS then
        -- The counter is never zeroed blindly any more (that is what made
        -- later "event off" calls go negative = the popup). Spooks release
        -- their lock when the mod destroys them (destroyActor). Here only
        -- locks held by objects that no longer exist at all are released,
        -- because those can never switch their event off themselves.
        pcall(function()
            local dead = 0
            gm.activeEvents_senders:ForEach(function(_, e)
                local o = e:get()
                if not valid(o) then dead = dead + 1 end
            end)
            if dead > deadCredited then
                local n = gm.activeEvents
                local nn = n - (dead - deadCredited)
                if nn < 0 then nn = 0 end
                gm.activeEvents = nn
                blocked("meta paranoia lock held by " .. (dead - deadCredited) .. " vanished object(s)")
            end
            if dead > deadCredited then deadCredited = dead end
        end)
    end
    if CONFIG.DISABLE_COMP_PARANORMAL then
        local comps = FindAllOf("comp_paranormal_C")
        if comps then
            for _, c in ipairs(comps) do
                pcall(function()
                    if c.Enabled then c.Enabled = false; c.Strength = 0.0 end
                end)
            end
        end
    end
end

local function fixTimers(gm)
    local ksl = getKSL()
    if not valid(ksl) then return end
    for _, fn in ipairs(CONFIG.BLOCK_GAMEMODE_TIMERS) do
        if not KEEP.timers[fn] then pcall(function()
            if ksl:K2_IsTimerActive(gm, fn) then
                ksl:K2_ClearTimer(gm, fn)
                blocked("timer " .. fn)
            end
        end) end
    end
end

-- freezer knocker: clear its knock timers, mute the knock sounds
local function fixFreezerKnocker()
    if not CONFIG.BLOCK_FREEZER_KNOCKER then return end
    local ksl = getKSL()
    if not valid(ksl) then return end
    local list = nil
    pcall(function() list = FindAllOf("fridgeGlow_C") end)
    for _, f in ipairs(list or {}) do
        if valid(f) then
            for _, fn in ipairs({ "timer_3knock", "timer_removeObscurity" }) do
                pcall(function()
                    if ksl:K2_IsTimerActive(f, fn) then
                        ksl:K2_ClearTimer(f, fn)
                        blocked("freezer knocker " .. fn)
                    end
                end)
            end
            for _, a in ipairs({ "audio_knock1", "audio_knock2", "audio_knock3", "audio_knockObscure" }) do
                local au = getObj(f, a)
                if au then pcall(function() au:SetVolumeMultiplier(0.0) end) end
            end
            -- The "obscurity" knock shoves every physics prop standing in
            -- front of the freezer door (force grows each time) = the
            -- "prop constantly bashing against the fridge". Switch off its
            -- day gates and its trigger zone, and reset its escalation.
            pcall(function()
                local changed = false
                if f.pastDay7 then f.pastDay7 = false; changed = true end
                if f.pastDay14 then f.pastDay14 = false; changed = true end
                if f.goodKnock then f.goodKnock = false end
                if f.knockAmount ~= 0 then f.knockAmount = 0; changed = true end
                local trg = getObj(f, "obscureTrigger")
                if trg and trg:IsCollisionEnabled() then
                    trg:SetCollisionEnabled(0); changed = true
                end
                if changed then blocked("freezer knocker (prop shoving / knocks)") end
            end)
        end
    end
end

local function fixDreams(gm)
    if not CONFIG.NO_DREAMS then return end
    pcall(function() if gm.nightmaresEnabled then gm.nightmaresEnabled = false; dlog("nightmares off") end end)
    pcall(function() if gm.dreamProbability ~= 0.0 then gm.dreamProbability = 0.0 end end)
    pcall(function()
        if gm.dreaming then
            gm:leaveDream()
            blocked("dream")
        end
    end)
end

local function fixDialogue(gm)
    if not CONFIG.BLOCK_SIX_HOUR_DIALOGUE then return end
    pcall(function()
        local sm = gm.save_main
        if valid(sm) and not sm.NewVar_1 then
            sm.NewVar_1 = true
            blocked("six-hour dialogue")
        end
    end)
end

local function fixSky(gm)
    if not CONFIG.BLOCK_SKY_EYE or KEEP.flags.skyeye then return end
    pcall(function()
        local dnc = gm.daynightCycle
        if not valid(dnc) then return end
        local sky = dnc.skysphere
        if valid(sky) and sky.Eye then
            sky:setEye(false)
            dnc.eyeSpawned = false
            blocked("sky eye")
        end
    end)
end

-- move the clock from 3:xx to 4:00 (see THREE_AM_SKIP_CLOCK)
skip3am = function(dnc)
    if not CONFIG.THREE_AM_SKIP_CLOCK or not valid(dnc) then return end
    pcall(function()
        if dnc.Realtime then return end
        if dnc.timeZ.X == 3 then
            dnc.Day = dnc.MaxTime * (4.0 / 24.0) + 0.1
            blocked("3 AM hour (clock moved to 4:00)")
        end
    end)
end

local function signalBlocked(name)
    if KEEP.signals[name] then return false end
    if SIGNAL_BAD[name] then return true end
    if CONFIG.SIGNAL_USE_AMBIENT_FILTER and AMBIENT_FLAGGED[name] and not SIGNAL_OK[name] then
        return true
    end
    return false
end

-- original weights of the signals set to 0, so a signal switched back on in
-- the menu gets its weight back (per gamemode, i.e. per loaded world)
local zeroed = { gmAddr = nil, w = {} }
local function fixSignals(gm)
    pcall(function()
        local a = nil
        pcall(function() a = gm:GetAddress() end)
        if a ~= zeroed.gmAddr then zeroed.gmAddr, zeroed.w = a, {} end
        local names = gm.allObjectsNames
        local weights = gm.allObjectsWeights
        local n = names:GetArrayNum()
        if n == 0 or weights:GetArrayNum() ~= n then return end
        for i = 1, n do
            local nm = names[i]:ToString()
            if signalBlocked(nm) then
                if weights[i] ~= 0.0 then
                    zeroed.w[nm] = weights[i]
                    weights[i] = 0.0
                    blocked("signal " .. nm)
                end
            elseif zeroed.w[nm] and weights[i] == 0.0 then
                weights[i] = zeroed.w[nm]
                zeroed.w[nm] = nil
                dlog("signal " .. nm .. " allowed again")
            end
        end
    end)
end

-------------------------------------------------------------------------------
-- Oddities that must not be destroyed, only switched off (v15f)
-------------------------------------------------------------------------------
local function eachByPath(short, path, fn)
    local list = nil
    pcall(function() list = FindAllOf(short) end)
    for _, a in ipairs(list or {}) do
        if valid(a) and classPathOf(a) == path then pcall(fn, a) end
    end
end

local function fixOddities()
    -- Map-edge fridge: its tick watches for the player outside the map and
    -- then pauses, freezes input and quits. Destroying it quits too, so its
    -- tick is just switched off. The invisible border walls stay.
    if not KEEP.flags.fridge then eachByPath("fridge_C", "/Game/objects/fridge.fridge_C", function(a)
        if a:IsActorTickEnabled() then
            a:SetActorTickEnabled(false)
            blocked("map-edge fridge (tick off)")
        end
    end) end
    -- Stolas herb field: 8 harvests make it "angry" (forest scream, slow-mo,
    -- lightning storm aimed at you). Keep harvests below 8; herbs still grow.
    if not KEEP.flags.herbfield then eachByPath("outsideChurch_C", "/Game/objects/outsideChurch.outsideChurch_C", function(a)
        if (a.harvests or 0) > 6 then a.harvests = 6 end
        if a.angry then
            a.angry = false
            a.initAngryDelay = false
            blocked("herb field storm (calmed)")
        end
    end) end
    -- Ordinary Erie plush: feeding it raises a chance (= fullness) that it
    -- comes alive. A negative fullness makes that chance zero.
    if not KEEP.flags.erie then eachByPath("prop_eriePlush_C", "/Game/objects/prop_eriePlush.prop_eriePlush_C", function(a)
        if (a.fullness or 0) > -0.5 then a.fullness = -1.0 end
    end) end
end

local function slowTick(gm)
    pcall(fixOddities)
    pcall(fixMetaParanoia, gm)
    pcall(fixTimers, gm)
    pcall(fixFreezerKnocker)
    pcall(fixDreams, gm)
    pcall(fixDialogue, gm)
    pcall(fixSky, gm)
    pcall(fixSignals, gm)
end

-------------------------------------------------------------------------------
-- 3 AM watchdog (every tick; sleeping runs the clock 20x faster)
-- Base objects are never destroyed: their 3 AM effect is switched off only
-- inside its time window and restored afterwards.
-------------------------------------------------------------------------------
local function between(m, a, b) return m >= a and m <= b end

local THREE_AM_RULES = {
    {   cls = "prop_camera_cursed_C", label = "cursed camera (3 AM)",
        win = function(h, m) return h == 3 end,
        apply = function(a) a:SetActorTickEnabled(false); a.active = false end,
        restore = function(a, st) if st.tick then a:SetActorTickEnabled(true) end end },
    {   cls = "prop_biotoilet_C", label = "bio-toilet hidden box (3:30)",
        win = function(h, m) return h == 3 and between(m, 30, 39) end,
        apply = function(a)
            a:SetActorTickEnabled(false)
            local b = getObj(a, "Box"); if b then b:SetCollisionEnabled(0) end
        end,
        restore = function(a, st) if st.tick then a:SetActorTickEnabled(true) end end },
    {   cls = "hallwayDoor_C", label = "hallway door (3:33)",
        win = function(h, m) return h == 3 and m == 33 end,
        apply = function(a) a:SetActorEnableCollision(false) end,
        restore = function(a) a:SetActorEnableCollision(true) end },
    {   cls = "stairWall_C", label = "stair wall (3:33)",
        win = function(h, m) return h == 3 and m == 33 end,
        apply = function(a) local s = getObj(a, "Sphere"); if s then s:SetGenerateOverlapEvents(false) end end,
        restore = function(a) local s = getObj(a, "Sphere"); if s then s:SetGenerateOverlapEvents(true) end end },
    {   cls = "fridgeGlow_C", label = "freezer door glow (3:33)",
        win = function(h, m) return h == 3 and m >= 30 end,
        apply = function(a)
            for _, n in ipairs({ "SpotLight", "PointLight", "RectLight" }) do
                local c = getObj(a, n); if c then c:SetVisibility(false, false) end
            end
            local r = getObj(a, "RadialForce"); if r then r:SetActive(false, false) end
        end,
        restore = function() end },
}

-- key (class..address) -> { rule, addr, state }; holds no UObject references
local touched = {}
local inHour3 = false

local function findAll(cls)
    local all = nil
    pcall(function() all = FindAllOf(cls) end)
    return all or {}
end

local function addrOf(a)
    local addr = nil
    pcall(function() addr = a:GetAddress() end)
    return addr
end

local function restoreAll(onlyOutside, h, m)
    local found = {}
    for key, t in pairs(touched) do
        if not onlyOutside or not t.rule.win(h, m) then
            found[t.rule.cls] = found[t.rule.cls] or findAll(t.rule.cls)
            for _, a in ipairs(found[t.rule.cls]) do
                if valid(a) and addrOf(a) == t.addr then pcall(t.rule.restore, a, t.state) end
            end
            touched[key] = nil
            dlog("restored " .. t.rule.label)
        end
    end
end

local function threeAmWatch(dnc)
    local h, m = dnc.timeZ.X, dnc.timeZ.Y
    if h ~= 3 then
        if inHour3 then restoreAll(false); inHour3 = false end
        return
    end
    inHour3 = true
    restoreAll(true, h, m)
    for _, r in ipairs(THREE_AM_RULES) do
        if r.win(h, m) and not KEEP.rules[r.cls] then
            for _, a in ipairs(findAll(r.cls)) do
                if valid(a) then
                    local addr = addrOf(a)
                    local key = r.cls .. tostring(addr)
                    if not touched[key] then
                        local st = {}
                        pcall(function() st.tick = a:IsActorTickEnabled() end)
                        touched[key] = { rule = r, addr = addr, state = st }
                        blocked(r.label)
                    end
                    pcall(r.apply, a)
                end
            end
        end
    end
end

-- server repair minigame: undo the 20 % "death" variant rolled at 3:33
local function fixMinigame(gm, dnc)
    if not CONFIG.THREE_AM_BLOCK or KEEP.flags.minigame then return end
    pcall(function()
        local t = dnc.timeZ
        if not (t.X == 3 and t.Y >= 33) then return end
        local mg = getObj(gm, "serverMinigame")
        if mg and mg.isDeath then
            mg.isDeath = false
            blocked("server minigame death variant (3:33)")
        end
    end)
end

-------------------------------------------------------------------------------
-- NEVER_BLOCK_SAVE: release every save/pause/sleep lock that isn't one of
-- VANILLA_LOCKS (no UI is touched; see README)
-------------------------------------------------------------------------------
local VANILLA_LOCK = toSet(CONFIG.VANILLA_LOCKS, "_C")
local function neverBlock(gm)
    if not CONFIG.NEVER_BLOCK_SAVE then return end
    pcall(function()
        local n = gm.activeEvents
        if n < 0 then gm.activeEvents = 0; return end
        if n == 0 then return end
        local keep, other = 0, {}
        gm.activeEvents_senders:ForEach(function(_, e)
            local o = e:get()
            if valid(o) then
                local c = className(o) or "?"
                if VANILLA_LOCK[c] then keep = keep + 1 else table.insert(other, c) end
            end
        end)
        if keep > n then keep = n end
        if n > keep then
            gm.activeEvents = keep
            blocked("save/pause/sleep lock (" .. (#other > 0 and table.concat(other, ",") or "unknown") .. ")")
        end
    end)
end

local superFogOff = false   -- the mod switched the super fog event off
local function fixSuperFog(dnc)
    pcall(function()
        if KEEP.flags.superfog then
            -- kept in the menu: switch it back on if the mod switched it off
            if superFogOff and not dnc.enable_superfog then dnc.enable_superfog = true end
            superFogOff = false
            return
        end
        if dnc.enable_superfog then
            dnc.enable_superfog = false
            superFogOff = true
            blocked("super fog event (disabled)")
        end
    end)
end

-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- (1.1.0) optional in-game options menu through ModUtils (by Acitulen)
-------------------------------------------------------------------------------
-- ModUtils builds its "Mod configs" menu from ConfigHandler.Configs and keeps
-- every value as a string in the game's Game.ini (VictoryBPLibrary custom
-- config vars). This mod adds its entries to that list and reads the values
-- back every couple of seconds. Nothing here runs if ModUtils isn't installed.
local MU = {
    SECTION = "Chilling in the Void",
    ACTOR_CLASS = "/Game/Mods/ModUtils/ModUtils_ModActor.ModUtils_ModActor_C",
    LIB = "/Game/Mods/ModUtils/ModUtils_FunctionLibrary.Default__ModUtils_FunctionLibrary_C",
    VICTORY = "/Script/VictoryBPLibrary.Default__VictoryBPFunctionLibrary",
    -- field names of the ModUtils_Config struct (a Blueprint struct, so the
    -- names carry their GUIDs)
    F_SECTION = "Section_30_E8DABFC24471169B38B1219B8873021A",
    F_SUB     = "Subsection_34_19573E324E5C774589CAD8BC1EA79690",
    F_NAME    = "Name_36_4122B5224C093BF5803D6B81E4BDD329",
    F_TYPE    = "Type_18_A7A46C38447F821926234B9D6E5A03BF",
    F_VALUE   = "Value_19_82A7E3614420DEA1B816B398E4CA7B48",
    F_LIMITS  = "Limits_26_A6DD72A949116043E9325DB1C7858885",
    TYPE_NAMES = { [0] = "Bool", [1] = "Int", [2] = "Float" },
}
-- the menu entries; get/set move a value between CONFIG and the menu
local MU_ENTRIES = {
    { sub = "Game modes", name = "Active in Infinite", type = 0,
      get = function() return CONFIG.ACTIVE_GAMEMODES[1] == true end,
      set = function(v) CONFIG.ACTIVE_GAMEMODES[1] = v or nil end },
    { sub = "Game modes", name = "Active in Custom", type = 0,
      get = function() return CONFIG.ACTIVE_GAMEMODES[3] == true end,
      set = function(v) CONFIG.ACTIVE_GAMEMODES[3] = v or nil end },
    { sub = "Game modes", name = "Active in Ambient", type = 0,
      get = function() return CONFIG.ACTIVE_GAMEMODES[6] == true end,
      set = function(v) CONFIG.ACTIVE_GAMEMODES[6] = v or nil end },
    { sub = "Game modes", name = "Active in Sandbox", type = 0,
      get = function() return CONFIG.ACTIVE_GAMEMODES[4] == true end,
      set = function(v) CONFIG.ACTIVE_GAMEMODES[4] = v or nil end },
    { sub = "Removals", name = "Remove the Christmas tree and gift box", type = 0, key = "REMOVE_CHRISTMAS", sets = true },
    { sub = "Removals", name = "Remove all mannequins", type = 0, key = "REMOVE_ALL_MANNEQUINS", sets = true },
    { sub = "Removals", name = "Stop the freezer knocker", type = 0, key = "BLOCK_FREEZER_KNOCKER" },
    { sub = "Removals", name = "No dreams or nightmares", type = 0, key = "NO_DREAMS" },
    { sub = "Removals", name = "Skip the six-hour dialogue", type = 0, key = "BLOCK_SIX_HOUR_DIALOGUE" },
    { sub = "3 AM", name = "Block the 3 AM scares", type = 0, key = "THREE_AM_BLOCK", sets = true },
    { sub = "3 AM", name = "Skip 3 AM on the clock (old way)", type = 0, key = "THREE_AM_SKIP_CLOCK" },
    { sub = "Saving", name = "Nothing blocks saving or sleeping", type = 0, key = "NEVER_BLOCK_SAVE" },
    { sub = "Report and log", name = "Report radius in metres", type = 1, key = "REPORT_RADIUS", min = 5, max = 500 },
    { sub = "Report and log", name = "Log removals", type = 0, key = "LOG_BLOCKS" },
    { sub = "Report and log", name = "Debug log", type = 0, key = "DEBUG" },
}
-- (1.1.1) one checkbox per spook, in their own section; checked = blocked
MU.SPOOK_SECTION = "Chilling in the Void: what to block"
for _, g in ipairs(SPOOK_GROUPS) do
    for _, sp in ipairs(SPOOKS) do
        if sp.group == g then
            local id = sp.id
            table.insert(MU_ENTRIES, { section = MU.SPOOK_SECTION, sub = g, name = sp.name, type = 0, keep = true,
                get = function()
                    for _, k in ipairs(CONFIG.KEEP_SPOOKS) do if k == id then return false end end
                    return true
                end,
                set = function(v)
                    local list = {}
                    for _, k in ipairs(CONFIG.KEEP_SPOOKS) do if k ~= id then table.insert(list, k) end end
                    if not v then table.insert(list, id) end
                    CONFIG.KEEP_SPOOKS = list
                end })
        end
    end
end
for _, e in ipairs(MU_ENTRIES) do
    e.section = e.section or MU.SECTION
    if e.key then
        e.get = e.get or function() return CONFIG[e.key] end
        e.set = e.set or function(v) CONFIG[e.key] = v end
    end
    e.default = e.get()   -- the value from this file
end

-- state shown in the F8 report
local mu = { state = "not checked yet", gmAddr = nil, since = nil, spawned = false,
             registered = false, reads = 0, readErr = nil, method = nil }

local function muValueString(e, v)
    if e.type == 0 then return v and "true" or "false" end
    return tostring(v)
end

local function toStr(v)
    if v == nil then return nil end
    if type(v) == "string" then return v end
    local ok, r = pcall(function() return v:ToString() end)
    if ok and type(r) == "string" then return r end
    return tostring(v)
end

local function muLoadClass(path)
    local c = nil
    pcall(function() c = StaticFindObject(path) end)
    if valid(c) then return c end
    pcall(function()
        local helpers = StaticFindObject("/Script/AssetRegistry.Default__AssetRegistryHelpers")
        if valid(helpers) then
            c = helpers:GetAsset({ ObjectPath = FName(path) })
        end
    end)
    if valid(c) then return c end
    return nil
end

local function muEntryNames(handler)
    local names = {}
    pcall(function()
        handler.Configs:ForEach(function(_, el)
            local cfg = el:get()
            local sec = toStr(cfg[MU.F_SECTION])
            if sec == MU.SECTION or sec == MU.SPOOK_SECTION then
                names[sec .. "|" .. (toStr(cfg[MU.F_SUB]) or "") .. "|" .. (toStr(cfg[MU.F_NAME]) or "")] = true
            end
        end)
    end)
    return names
end

local function muConfigTable(e)
    local t = {}
    t[MU.F_SECTION] = e.section
    t[MU.F_SUB] = e.sub
    t[MU.F_NAME] = e.name
    t[MU.F_TYPE] = e.type
    t[MU.F_VALUE] = muValueString(e, e.default)
    t[MU.F_LIMITS] = { X = e.min or 0, Y = e.max or 0 }
    return t
end

-- add our entries to ConfigHandler.Configs; returns true when all are there
local function muRegister(handler)
    local have = muEntryNames(handler)
    local missing = {}
    for _, e in ipairs(MU_ENTRIES) do
        if not have[e.section .. "|" .. e.sub .. "|" .. e.name] then table.insert(missing, muConfigTable(e)) end
    end
    if #missing == 0 then return true end
    -- way 1: the handler's own AddConfigs(array)
    pcall(function() handler:AddConfigs(missing) end)
    have = muEntryNames(handler)
    local ok = true
    for _, e in ipairs(MU_ENTRIES) do if not have[e.section .. "|" .. e.sub .. "|" .. e.name] then ok = false end end
    if ok then mu.method = "AddConfigs"; return true end
    -- way 2: append to the Configs array one by one
    for _, e in ipairs(MU_ENTRIES) do
        if not have[e.section .. "|" .. e.sub .. "|" .. e.name] then
            pcall(function()
                local n = #handler.Configs
                handler.Configs[n + 1] = muConfigTable(e)
            end)
        end
    end
    have = muEntryNames(handler)
    for _, e in ipairs(MU_ENTRIES) do if not have[e.section .. "|" .. e.sub .. "|" .. e.name] then return false end end
    mu.method = "array append"
    return true
end

-- read one value; nil when it can't be read (the file value is kept then)
local function muRead(e)
    local key = (MU.TYPE_NAMES[e.type] or "Bool") .. "_" .. e.sub .. "/" .. e.name
    local raw = nil
    local victory = nil
    pcall(function() victory = StaticFindObject(MU.VICTORY) end)
    if valid(victory) then
        local ok, r = pcall(function() return victory:VictoryGetCustomConfigVar_String(e.section, key, {}) end)
        if ok then raw = toStr(r) else mu.readErr = tostring(r) end
    else
        mu.readErr = "VictoryBPLibrary not found"
    end
    if raw == nil or raw == "" then return nil end
    if e.type == 0 then
        local l = raw:lower()
        if l == "true" then return true end
        if l == "false" then return false end
        return nil
    end
    local n = tonumber(raw)
    if n and e.min and n < e.min then n = e.min end
    if n and e.max and n > e.max then n = e.max end
    return n
end

local function muApply()
    local setsChanged, keepChanged = false, false
    for _, e in ipairs(MU_ENTRIES) do
        local v = muRead(e)
        if v ~= nil and v ~= e.get() then
            local was = e.get()
            e.set(v)
            log("menu: " .. e.name .. " = " .. muValueString(e, v))
            if e.sets then setsChanged = true end
            if e.keep then keepChanged = true end
            if e.key == "THREE_AM_BLOCK" and was == true and v == false and inHour3 then
                pcall(restoreAll, false); inHour3 = false
            end
            if e.key == "REMOVE_ALL_MANNEQUINS" and v == true then
                mann = { pass = 0, cls = 1, pos = 1, nextAt = 0 }
            end
        end
    end
    mu.reads = mu.reads + 1
    if keepChanged then
        buildKeep()
        buildWisps()
        -- 3 AM objects switched off by a rule that is now kept: give them back
        if inHour3 then pcall(restoreAll, false); inHour3 = false end
    end
    if setsChanged or keepChanged then
        buildDestroySet()
        buildSweepList()
        sweepIdx = 1
    end
end

-- runs every 2 s in every world (main menu included), before the mod's own
-- readiness check, so the "Active in ..." options can switch the mod on
local function modUtilsTick()
    if not CONFIG.MODUTILS_MENU then mu.state = "off in main.lua"; return end
    local gm = nil
    pcall(function() gm = FindFirstOf("mainGamemode_C") end)
    if not valid(gm) then return end
    local addr = addrOf(gm)
    if addr ~= mu.gmAddr then   -- new world: its handlers are new too
        mu.gmAddr, mu.since = addr, os.time()
        mu.spawned, mu.registered = false, false
        if mu.state ~= "ModUtils not installed" then mu.state = "waiting for the world to load" end
        return
    end
    if os.time() - mu.since < 5 then return end
    if mu.state == "ModUtils not installed" then return end

    if not mu.registered then
        local handler = nil
        pcall(function() handler = FindFirstOf("ModUtils_ConfigHandler_C") end)
        if not valid(handler) then
            -- no ModUtils mod in this world yet: spawn a plain ModUtils mod
            -- actor once; its BeginPlay sets the ModUtils handlers up
            local main = nil
            pcall(function() main = FindFirstOf("ModUtils_MainHandler_C") end)
            if not valid(main) and not mu.spawned then
                local cls = muLoadClass(MU.ACTOR_CLASS)
                if not cls then mu.state = "ModUtils not installed"; return end
                local okSpawn, err = pcall(function() gm:GetWorld():SpawnActor(cls, {}, {}) end)
                mu.spawned = true
                mu.state = okSpawn and "ModUtils found, starting its menu" or ("spawn failed: " .. tostring(err))
                dlog("ModUtils: " .. mu.state)
            end
            return
        end
        local main = nil
        pcall(function() main = handler.MainHandler end)
        local ready = false
        pcall(function() ready = valid(main) and main.Initialized == true end)
        if not ready then mu.state = "waiting for ModUtils"; return end
        if muRegister(handler) then
            pcall(function() handler:TrySetDefaultConfigs() end)
            mu.registered = true
            mu.state = "menu entries added (" .. tostring(mu.method) .. ")"
            log("ModUtils menu: " .. #MU_ENTRIES .. " options added under Mod configs")
        else
            mu.state = "could not add the menu entries"
            return
        end
    end
    pcall(muApply)
end

-- world readiness (replaces the old LoadMap hook)
-------------------------------------------------------------------------------
local world = { gmAddr = nil, readySince = nil }

local function resetWorldState()
    destroyedAddr = {}
    deadCredited = 0
    touched = {}
    inHour3 = false
    sweepIdx = 1
    mann = { pass = 0, cls = 1, pos = 1, nextAt = 0 }
end

-- returns the gamemode when it is safe to work, else nil
local function readyGm()
    local gm = nil
    pcall(function() gm = FindFirstOf("mainGamemode_C") end)
    local ok = valid(gm)
    if not ok then status.notReady = "no gamemode found" end
    local addr = nil
    if ok then
        addr = addrOf(gm)
        if addr == nil then ok = false; status.notReady = "gamemode has no address" end
    end
    if ok then
        local menu = false
        pcall(function() menu = gm.isMainMenu end)
        if menu == true then ok = false; status.notReady = "main menu" end
    end
    if ok then
        local p = nil
        pcall(function() p = FindFirstOf("mainPlayer_C") end)
        if not valid(p) then ok = false; status.notReady = "no player found" end
    end
    if ok and not managed() then ok = false; status.notReady = "game mode not active for the mod" end

    if not ok then
        if world.gmAddr ~= nil then
            resetWorldState()
            dlog("world not ready / left")
        end
        world.gmAddr, world.readySince = nil, nil
        return nil
    end
    if addr ~= world.gmAddr then   -- a new world (map / save loaded)
        resetWorldState()
        world.gmAddr, world.readySince = addr, os.time()
        dlog("new world, mode=" .. tostring(currentMode()) .. ", waiting " .. tostring(CONFIG.LOAD_GRACE_SECONDS) .. " s")
        return nil
    end
    if os.time() - world.readySince < (CONFIG.LOAD_GRACE_SECONDS or 0) then
        status.notReady = "waiting after load"
        return nil
    end
    status.notReady = nil
    return gm
end

-------------------------------------------------------------------------------
-- the one and only loop (250 ms, game thread)
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- report key (REPORT_KEY, default F8): writes ChillingInTheVoid_report.txt in the
-- game's Saved folder with every actor within REPORT_RADIUS m of the player (class,
-- full class path, distance) and every active radar point. The key callback
-- only sets a flag; the work runs in the game-thread loop. Scanning every
-- actor once can cause a short hitch.
-------------------------------------------------------------------------------
local reportRequested = false

local MODE_NAMES = { [0] = "story", [1] = "infinite", [2] = "tutorial", [3] = "custom",
    [4] = "sandbox", [5] = "halloween", [6] = "ambient", [7] = "solar" }

local REPORT_NAME = "ChillingInTheVoid_report.txt"

-- Candidate places for the report, best first: the game's Saved folder (same
-- for a manual install and a mod manager), then next to this main.lua, then
-- the game's working folder.
local function reportPaths()
    local list = {}
    pcall(function()
        local la = os.getenv("LOCALAPPDATA")
        if la and la ~= "" then table.insert(list, la .. "\\VotV\\Saved\\" .. REPORT_NAME) end
    end)
    pcall(function()
        local src = debug.getinfo(1, "S").source
        if type(src) == "string" and src:sub(1, 1) == "@" then
            local dir = src:sub(2):match("^(.*[/\\])")
            if dir then table.insert(list, dir .. REPORT_NAME) end
        end
    end)
    table.insert(list, REPORT_NAME)
    return list
end

local function writeReport()
    local p = nil
    pcall(function() p = FindFirstOf("mainPlayer_C") end)
    if not valid(p) then log("report: no player (load a save first)"); return end
    local px, py, pz = 0, 0, 0
    pcall(function() local l = p:K2_GetActorLocation(); px, py, pz = l.X, l.Y, l.Z end)
    local function distTo(a)
        local l = a:K2_GetActorLocation()
        local dx, dy, dz = l.X - px, l.Y - py, l.Z - pz
        return math.sqrt(dx * dx + dy * dy + dz * dz) / 100.0
    end
    local radius = CONFIG.REPORT_RADIUS or 50

    -- every actor near the player
    local near, scanned = {}, 0
    local all = nil
    pcall(function() all = FindAllOf("Actor") end)
    for _, a in ipairs(all or {}) do
        scanned = scanned + 1
        pcall(function()
            if not valid(a) then return end
            local d = distTo(a)
            if d <= radius then
                local nm = "?"
                pcall(function() nm = a:GetFName():ToString() end)
                table.insert(near, { d = d, cls = className(a) or "?", path = classPathOf(a) or "?", nm = nm })
            end
        end)
    end
    table.sort(near, function(x, y) return x.d < y.d end)

    -- active radar points, any distance
    local radar, inactive = {}, 0
    local comps = nil
    pcall(function() comps = FindAllOf("comp_radarPoint_C") end)
    for _, c in ipairs(comps or {}) do
        pcall(function()
            if not valid(c) then return end
            local owner = c:GetOwner()
            if not valid(owner) then return end
            if c.Active ~= true then inactive = inactive + 1; return end
            local nm = "?"
            pcall(function() nm = owner:GetFName():ToString() end)
            table.insert(radar, { d = distTo(owner), cls = className(owner) or "?",
                path = classPathOf(owner) or "?", nm = nm })
        end)
    end
    table.sort(radar, function(x, y) return x.d < y.d end)

    -- header
    local mode = currentMode()
    local clock = "?"
    pcall(function()
        local dnc = FindFirstOf("daynightCycle_C")
        if valid(dnc) then clock = string.format("%02d:%02d", math.floor(dnc.timeZ.X), math.floor(dnc.timeZ.Y)) end
    end)
    local out = {}
    local function w(s) table.insert(out, s) end
    w("Chilling in the Void (ChillSandbox) " .. MOD_VERSION .. " - report")
    w("Written:      " .. os.date("%Y-%m-%d %H:%M:%S"))
    w(string.format("Game mode:    %s (%s)%s", tostring(mode), MODE_NAMES[mode] or "?",
        managed() and "" or "  - the mod is NOT active in this mode"))
    w("In-game time: " .. clock)
    w(string.format("Player at:    X=%.0f Y=%.0f Z=%.0f", px, py, pz))
    w(string.format("Mod status:   %s; %s s since the world loaded; %d checks, %d while active; %d removed so far; sweep at %d of %d",
        status.notReady and ("NOT ACTIVE (" .. status.notReady .. ")") or "active",
        world.readySince and tostring(os.time() - world.readySince) or "?",
        status.ticks, status.readyTicks, status.removed, sweepIdx, #sweepList))
    if status.lastErr then w("Last error:   " .. status.lastErr) end
    w(string.format("Options menu: %s; values read %d times%s", mu.state, mu.reads,
        mu.readErr and ("; last read error: " .. mu.readErr) or ""))
    w("")
    w(string.format("== Actors within %g m (%d of %d scanned), nearest first ==", radius, #near, scanned))
    w("distance | class | object name | full class path")
    for _, r in ipairs(near) do
        w(string.format("%6.1f m | %s | %s | %s", r.d, r.cls, r.nm, r.path))
    end
    w("")
    w(string.format("== Active radar points, any distance (%d active, %d inactive) ==", #radar, inactive))
    for _, r in ipairs(radar) do
        w(string.format("%6.0f m | %s | %s | %s", r.d, r.cls, r.nm, r.path))
    end

    local text = table.concat(out, "\n") .. "\n"
    for _, path in ipairs(reportPaths()) do
        local f = nil
        pcall(function() f = io.open(path, "w") end)
        if f then
            f:write(text)
            f:close()
            log(string.format("report written (%d actors within %g m): %s", #near, radius, path))
            return
        end
        log("report: could not write " .. path)
    end
end

if CONFIG.REPORT_KEY and Key and Key[CONFIG.REPORT_KEY] then
    pcall(function()
        RegisterKeyBind(Key[CONFIG.REPORT_KEY], function() reportRequested = true; log("report key pressed") end)
    end)
end

local tickNo = 0

local function mainTick()
    if reportRequested then
        reportRequested = false
        pcall(writeReport)
    end
    status.ticks = status.ticks + 1
    if status.ticks % 8 == 0 then
        local ok, err = pcall(modUtilsTick)
        if not ok then mu.state = "error: " .. tostring(err) end
    end
    local gm = readyGm()
    if not gm then return end
    tickNo = tickNo + 1
    status.readyTicks = status.readyTicks + 1

    pcall(neverBlock, gm)

    local dnc = nil
    pcall(function() dnc = FindFirstOf("daynightCycle_C") end)
    if valid(dnc) then
        pcall(fixSuperFog, dnc)
        if CONFIG.THREE_AM_SKIP_CLOCK then pcall(skip3am, dnc) end
        if CONFIG.THREE_AM_BLOCK then
            pcall(fixMinigame, gm, dnc)
            pcall(threeAmWatch, dnc)
        end
    end

    -- every class about once per SWEEP_EVERY_TICKS ticks
    local every = math.max(1, CONFIG.SWEEP_EVERY_TICKS or 4)
    pcall(sweepSlice, math.ceil(#sweepList / every))

    pcall(mannequinSlice, world.readySince + (CONFIG.LOAD_GRACE_SECONDS or 0))

    if tickNo % math.max(1, CONFIG.SLOW_EVERY_TICKS or 8) == 0 then
        if valid(gm) then slowTick(gm) end
    end
end

LoopAsync(250, function()
    pcall(function()
        ExecuteInGameThread(function()
            local ok, err = pcall(mainTick)
            if not ok then
                status.lastErr = tostring(err)
                dlog("tick error: " .. tostring(err))
            end
        end)
    end)
    return false
end)

log("Chilling in the Void " .. MOD_VERSION .. " loaded (active in modes: infinite/custom/ambient as configured; report key: " .. tostring(CONFIG.REPORT_KEY) .. ")")
