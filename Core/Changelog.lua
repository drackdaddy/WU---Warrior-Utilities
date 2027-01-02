local _, ns = ...

--------------------------------------------------------------------------------
-- Change log
-- Every version's changes, newest first, shown by the Change Log button on
-- the options page (see Options.lua). Addons can't read files from disk in
-- game, so the history lives here; CHANGELOG.md in the repo has the same
-- text. Add a new version at the top of both on each release.
-- Each version: version, date (YYYY-MM-DD) and its added, changed, removed
-- and fixed lists (any may be left out).
--------------------------------------------------------------------------------
ns.CHANGELOG = {
  { version = "3.17.0", date = "2027-01-02",
    added = {
      "Languages: WU can now be shown in French, Spanish or Russian. Pick one under General > Options window > Language and reload when asked. English stays the default, and the choice is saved per character.",
      "It covers the options, the Edit Mode panels, alerts and labels on the screen, tooltips, chat messages, key binding names and the RP emotes. Abilities, items and zones use the game's own names in each language.",
      "The voice clips, this change log and the /wu range commands' output stay in English.",
      "Spot a wrong or odd translation? Tell us on the WU Discord.",
    },
    changed = {
      "The options window is wider in French, Spanish and Russian, as the same text is longer there.",
    },
  },
  { version = "3.16.1", date = "2027-01-02",
    changed = {
      "The Out of Range alert is now called Not Attacking (Range > Not Attacking) and its text reads NOT ATTACKING!! Your settings and its place on the screen stay.",
    },
    removed = {
      "Not Attacking alert: the curved bars style. The alert is always text now.",
      "Execute alert: the crossed axes, with their rays and shockwave. The blade slashes and bloody screen edges stay.",
    },
    fixed = {
      "Not Attacking alert: it now also shows when your auto attack is on but your main hand's swing is half a second overdue, and stays until you swing. Before, you could stand a yard or more too far away, not attacking, with no alert. It also shows while you face the wrong way.",
      "Slam could be missing from the cooldown bar and the swing timer in Russian, where its ranks have different names. The cooldown bar, swing timer, Execute alert and range zones now find every ability by its ID, so they work in every language.",
      "Fun: extra attacks are now found in every language, not only English. Ironfoe and Windfury Totem, which use other spell names in Forever, should now count too.",
      "Threat: the player name by an enemy's nameplate now uses the game's own font, which has the letters for your game's language (such as Russian).",
    },
  },
  { version = "3.16.0", date = "2026-12-28",
    added = {
      "Out of range alert, off until you turn it on: Range > Out of Range. It flashes while your auto attack is on but your target is too far away to hit, and works with the range display off too.",
      "Two styles: OUT OF RANGE as text, or curved bars on the left, right or both sides of your character.",
      "Pick the flash (Pulse, Blink, Double blink or Swell), its speed, the text and bar colors and the size, with a live preview. Move it in Edit Mode (WU Out of Range Text or WU Out of Range Bars).",
      "Execute alert, off until you turn it on: CDM > Execute. When your target drops to 20% health you get crossed axes that swing in with a shockwave, blade slashes and blood around the screen, all beating like a heart. Turn each effect on or off, set how see-through it is, and pick the color and size. Test shows it all.",
      "Options window: drag its bottom right corner to make the whole window larger or smaller. Your size is remembered.",
    },
  },
  { version = "3.15.2", date = "2026-12-22",
    added = {
      "Cursor ring: two new sizes below Compact, Small and Smallest (Combat > Cursor > Look > Size).",
    },
    changed = {
      "Threat: the whole health bar on an enemy's nameplate is now in your threat color, not just the outline. If Color your target's bar is on, your target's bar keeps that color and its outline shows threat.",
      "Combat > Threat > Nameplates: Color outline is now Color nameplates and turns the bar color and the outline on or off together.",
    },
    fixed = {
      "Threat colors now show on every enemy you or your group is fighting, not only your target. An enemy on someone else that you have no threat on yet counts as lost for a tank and safe for damage.",
    },
  },
  { version = "3.15.1", date = "2026-12-22",
    added = {
      "Spearing Strike on the Abilities sub-tab under CDM: pick a stance, then click it to put it on that stance's cooldown bar. It isn't on any bar until you add it.",
    },
  },
  { version = "3.15.0", date = "2026-12-21",
    added = {
      "Threat, off until you turn it on: Combat > Threat > General > Turn on Threat. Enemy nameplates get an outline in your threat color: as a tank, green while you hold it, yellow while it slips, red once lost and blue while another group tank has it (the other way round for damage). Role is automatic (Tank with the tank role), Tank or Damage.",
      "A threat number left of each enemy nameplate: your threat (100% takes it), or the next highest player's while you hold it. Your target's nameplate also names who has it, or who is next.",
      "A threat list (WU Threat List in Edit Mode) with everyone on your target, highest first. A climber's row shows the seconds until they take aggro at their pace, and flashes red at 90% or 5 seconds out.",
      "Nameplates tab: a Modern health bar like Threat Plates (shaded, thin dark outline, no gold border, level inside the bar), Classic (glossy) or the game's own, a Show level switch, and the game's Nameplate Size (Small, Medium or Large).",
      "Target tab, off by default: a border, glow, arrow, medieval Amazing Arrow or Curved Arrow (from the left or right) on your target's nameplate in a style color, and the target's health bar in a bar color of its own.",
      "Setup (General on druids): Show item and spell IDs on tooltips, off by default.",
    },
    changed = {
      "The Combat Text tab is now Combat, and its Mover sub-tab is now Text Mover.",
      "Text Mover: Target height now goes 200 steps up and 100 down (was 40 each way), so damage numbers over your target can move much further.",
      "Text Mover: Self text's Horizontal and Vertical sliders go twice as far (1024 and 768 each way), so the text reaches the screen's edges at a small UI scale.",
    },
  },
  { version = "3.14.0", date = "2026-12-18",
    added = {
      "A new Abilities sub-tab under CDM: pick a stance, then click any warrior ability to put it on that stance's cooldown bar or take it off. Each stance starts with the abilities it had before, and Concussion Blow, Challenging Shout and Intimidating Shout can now be added too. An ability you add goes at the end of the bar; move it on the Stances tab.",
    },
    changed = {
      "CDM > Stances now lists only the abilities on that stance's bar. Show on bar moved to the Abilities tab: anything you had hidden there stays off the bar.",
    },
  },
  { version = "3.13.7", date = "2026-12-18",
    added = {
      "A third alert voice, Iris (General > Voice). Orion is still the default.",
    },
    changed = {
      "New recordings for every alert voice (Orion, Ara and Iris) for Sunder Armor, Demoralizing Shout and Battle Shout. If you had Ara picked, you keep Ara.",
      "The Rend alert now says \"Rend\" in your chosen voice in place of the raid warning sound. \"Do You Bleed?\" still replaces it when ticked.",
    },
  },
  { version = "3.13.6", date = "2026-12-18",
    added = {
      "Rend on the debuff tracker, off until you turn it on: CDM > Debuffs > Track Rend. It shows the time left on Rend on your target, with a dimmed icon while it is missing.",
      "A Rend audio alert, off until you turn it on: CDM > Debuffs > Rend alert. Like Sunder Armor and Demoralizing Shout, it plays in combat a set number of seconds before Rend falls off your target (default 5), timed from your casts when the game hides the target's debuffs, and a dodged, parried or missed Rend is taken back when you're solo.",
      "Slam on the Battle Stance and Berserker Stance cooldown bars (CDM > Stances), after Mortal Strike and Bloodthirst, and Berserker Rage on the Battle Stance and Defensive Stance bars, before Victory Rush. If you had changed a bar's order, they go at the end; move or hide them on the same tab.",
      "Play \"Do You Bleed?\" for Rend (off by default): the Rend alert plays a \"Do You Bleed?\" clip in place of the raid warning sound. Test plays it.",
    },
    fixed = {
      "The ability grid on CDM > Stances had room for only 10 icons, so an 11th ability in a stance couldn't be picked there. It now fits every ability.",
    },
  },
  { version = "3.13.5", date = "2026-12-15",
    added = {
      "A swing timer, off until you turn it on: General > Swing Timer > Turn on Swing Timer. A bar for each hand shows how far its swing is and the seconds left. It follows parries, weapon changes and Slam (unless you have Improved Slam). In combat, a change in haste shows from your next swing.",
      "Set it up in Edit Mode (WU Swing Timer): snap it to the top or bottom of the rage bar or give it its own spot, size and text size, hide it with a two-hander, two weapons or one weapon, show the off hand as a bar, as a spark on the main-hand bar or not at all, fill up or empty, names and time, only show it in combat, and its opacity in and out of combat.",
      "Its colors and effects are on the Swing Timer sub-tab: the bars change color while Heroic Strike or Cleave is queued, and the end of the main-hand bar is marked where a Slam started then would land with or after your swing, with a line a global cooldown before it. Plus a spark, a border and fading out when you aren't attacking.",
    },
    changed = {
      "On warriors, the General tab now has two sub-tabs: Setup (what was on General) and Swing Timer.",
    },
  },
  { version = "3.13.4", date = "2026-12-15",
    fixed = {
      "Abilities with more than one rank, such as Intercept, Bloodthirst and Pummel, went missing from the stance cooldown bars once you trained a higher rank. The bars now show the rank you have.",
    },
  },
  { version = "3.13.3", date = "2026-12-12",
    added = {
      "Hyjal Postal Clasp while swimming on Trinket > Auto, under Mount Trinket (off by default): while you swim and aren't mounted, the Hyjal Postal Clasp (5% running and swimming speed) goes in the mount trinket's slot, and the trinket it replaced goes back when you leave the water. Needs Mount Trinket on.",
    },
  },
  { version = "3.13.2", date = "2026-12-04",
    changed = {
      "Audio alerts now use WU's own recorded voices, Orion (male, default) or Ara (female), in place of Windows text-to-speech, at about the loudness of the game's own sounds. A voice or sound picked before becomes Orion.",
      "Volume under Audio alert voice is now Sound channel (Master, Music, Effects, Ambience, Dialog (default)): that game volume slider (Esc > Options > Audio) sets how loud alerts are.",
    },
    removed = {
      "The Raid Warning, Ready Check and Alarm Clock sounds from the alert Voice list.",
    },
    fixed = {
      "The Voice list only showed the three game sounds when the game reported no text-to-speech voices, and alerts played Raid Warning instead of a voice.",
    },
  },
  { version = "3.13.1", date = "2026-11-30",
    added = {
      "A Cursor sub-tab under Combat Text, off until you turn it on: a ring around your mouse cursor, adapted from Hello Cursor without its Retail-only parts. It shows in combat (default), always, or always and in combat even where it is hidden; it can be hidden in the open world, in dungeons and raids or battlegrounds, and while game menus are open. While you turn the camera with the right mouse button it stays put, and can show and shrink. Modern or Classic style, four sizes, a global cooldown sweep or pulse with a pop at the end, a picked, class or target reaction color, and an optional red highlight on a hostile target or while you have threat. It shows while the sub-tab is open, so you can see your changes.",
    },
    changed = {
      "Fun sounds are now LightsaberCrit's lightsaber sounds: Random (default), Saber proc, Saber crit, Saber swing 1 and Saber swing 2. A sound picked before goes back to Random.",
      "The addon's files are sorted into folders (Core, Modules, Assets, Licenses). Delete the old WU folder before installing this version.",
    },
    removed = {
      "WU's synthesized sword and swing sounds, and the tool that built them.",
    },
    fixed = {
      "The trinket and gear swap list closed while you moved the mouse from the slot to the list. It now stays open for a moment after the mouse leaves both.",
    },
  },
  { version = "3.13.0", date = "2026-11-29",
    added = {
      "Argent Dawn Trinket on Trinket > Auto (off by default): in Western and Eastern Plaguelands, Stratholme, Scholomance and Naxxramas your best Argent Dawn trinket goes in the chosen slot (Seal of the Dawn, then Rune of the Dawn, then Argent Dawn Commission), and the trinket it replaced goes back when you leave.",
      "A Fun tab, off until you turn it on: when the Weaponmaster talent, Hand of Justice, Ironfoe, Thrash Blade, Flurry Axe or Windfury Totem gives you an extra attack, it plays one of WU's own sword or swing sounds (made for WU, not taken from the game or any film; Random swing picks one of five humming energy-blade swings), shows one of that source's RP emotes in your chat (only you see it: the game blocks chat sent by addons) and counts the proc. All of it is on one Extra Attack sub-tab: the sound (or Random), the game sound channel it plays on (Effects by default) and a quiet time, with a Test button; Show RP emotes (off by default) and how often one may show (0 to 120 seconds, default 10); and Sources, with each source's Sound and Emote boxes, its icon to hover for its emotes, its proc count, the total and Reset counts.",
    },
    changed = {
      "The Trinket tab has two sub-tabs: General (the trinket and gear bars) and Auto (Mount, Argent Dawn and Rotation).",
    },
  },
  { version = "3.12.2", date = "2026-11-29",
    added = {
      "List opens on the Trinket tab: the swap list opens above the slot (to its right on a vertical bar), as before, or below it (to its left on a vertical bar).",
    },
    fixed = {
      "Trinket swaps and the trinket rotation kept trying, and failing, while you were dead. Nothing swaps while you're dead or a ghost now: a pick made then, or one queued in a fight you died in, waits on the slot and goes on when you're alive.",
    },
  },
  { version = "3.12.1", date = "2026-11-27",
    changed = {
      "The options window now uses the Standard theme by default (new installs and after /wu reset; pick it under Options window > Colors to switch now).",
      "The mount option is now \"Mount Trinket\".",
    },
    removed = {
      "The /wuutil command (use /wu).",
    },
    fixed = {
      "Taking a flight path put on your riding trinket. Flight paths no longer count as mounting.",
    },
  },
  { version = "3.12.0", date = "2026-11-27",
    added = {
      "Vertical in Edit Mode for WU Trinket Bar and WU Gear Bar: shows the bar as a column instead of a row, with the swap list opening beside the slot.",
      "Show tooltips on the Trinket tab turns off the item tooltips on the trinket and gear bars and the swap list.",
      "The options window has a new look: a sidebar on the left lists every tab with its sub-tabs under it, and it comes in four themes, Standard (the game's own menu look), Arms (leather and bronze), Fury (blackened steel and blood red) and Protection (cold iron and blue), picked under Options window > Colors on the General tab.",
      "The trinket rotation now works in combat too: when your trinket goes on cooldown in a fight, the next one on the list is queued and shown on the slot (gold border and icon), and goes on when combat ends.",
      "Getting off your mount in combat now queues the swap back like a pick made in combat: the slot shows the gold border and your trinket's icon, and it goes on when combat ends.",
      "A swap waiting for combat to end now shows a small icon of the incoming item in the bottom left corner of the slot, along with the gold border.",
      "The Desert Rose as a riding trinket: it goes on when you mount in a sandy zone (Tanaris and Silithus), with Carrot on a Stick or Riding Crop elsewhere, and swaps as you ride in or out.",
    },
    changed = {
      "The mount option is now \"Riding trinket when mounted\".",
      "The options are now their own window instead of a page in Esc > Options > AddOns, so /wu and the minimap icon open them in combat too. Drag it to move it; /wu, the icon, Esc or the X close it.",
    },
    removed = {
      "The WU page in Esc > Options > AddOns (now its own window).",
    },
    fixed = {
      "After a swap back failed once, the riding trinket could stay on for good, as the addon forgot which trinket it had replaced. It now always remembers the trinket you wear in that slot off the mount.",
      "Mining, crafting or any other cast that took you off your mount made the swap back fail. It now waits until the cast and any loot window are done, then swaps at once.",
      "Getting off your mount in combat could fill the screen with \"You can't do that right now\" (the swap back was tried twice a second while you looted or swung) and sometimes left the riding trinket in the other slot, as the rotation took your own trinket first. The swap back now tries every 3 seconds, and the rotation leaves your trinket alone until it is back on.",
      "The trinket and gear bar tooltips, and the swap list's, now show in the game's usual tooltip spot instead of over the swap list.",
      "Getting off your mount didn't always put back the trinket the riding trinket replaced. It now keeps trying until the trinket is back, and the trinket rotation no longer takes that trinket while you ride.",
    },
  },
  { version = "3.11.0", date = "2026-11-25",
    added = {
      "Debuff tracker: Sunder Armor (stacks and time left) and Demoralizing Shout (Demoralizing Roar and Curse of Weakness count too) on your target, from any caster. Moved in Edit Mode (WU Debuffs); set up on CDM > Debuffs.",
      "Debuff countdown position (middle, above or below the icon), font and color.",
      "Audio alerts when Sunder Armor or Demoralizing Shout is about to fall off your target, or Battle Shout is about to run out (or missing as combat starts). Each alert has its own switch and warning time.",
      "Alert voice (your installed Windows voices or game sounds) and volume (High, Medium, Low) on the General tab, with a Test button.",
      "Custom cooldown bar (CDM > Custom): track any spell or item, such as a trinket, by its ID. Moved in Edit Mode (WU Custom Bar).",
      "Appearance tab (CDM > Appearance): glow style (pulsing border, marching sparks, static border), color, speed, thickness and glow out of combat, and how icons look on cooldown (normal, greyed out, faded, hidden), with a preview.",
      "Each ability can have its own glow type.",
      "Trinket tab, adapted from Forever Trinket Menu by sk0lu (MIT): a trinket bar (click or a key to use, cooldowns), a list of the trinkets in your bags to swap in, picks made in combat put on when it ends, a trinket rotation per slot and your riding trinket while mounted.",
      "Usable gear bar (off by default) for other on-use gear: engineering helms, cloaks, rings and weapons, with the same swap list.",
      "Border around the trinket and gear bars: none, thin line, dark panel, tooltip or gold.",
      "Right-click the minimap icon to unlock the trinket bars and drag them (out of combat), and again to lock them.",
      "Combat Text tab with a Mover sub-tab, adapted from SCT Mover by KidMoxie (MIT): sliders to lift or lower the game's damage numbers above your target (clear of nameplates), and draw the numbers near your character above other UI or move them anywhere, with sliders or by dragging a box with sample text.",
      "This change log, from the Change Log button on the options page.",
    },
    changed = {
      "Battle Shout settings moved under CDM.",
      "The three stance tabs are now one Stances page with a stance dropdown.",
      "Abilities show as icons: click one to set it up, drag it to move it.",
    },
    removed = {
      "The top-level Battle Shout tab.",
      "The Battle, Defensive and Berserker sub-tabs (now the Stances page).",
      "The ability checkboxes and Up/Down buttons (now the icons).",
    },
    fixed = {
      "Victory Rush, Overpower and Revenge looked ready before their trigger. Icons now grey out whenever the game says they can't be used.",
    },
  },
  { version = "3.7.0", date = "2026-11-23",
    added = {
      "Range display adapted from Good Range by artand: distance to your target, colored by what you can reach it with, with Tape, Label + Number, Label Only and Number Only looks.",
      "Range on your target's nameplate, focus and mouseover labels, an option for friendly players, zones set by hand and /wu range debug commands.",
      "Minimap icon that opens the options.",
      "A glow switch for each ability on the cooldown bars.",
      "Cooldown icons grey out while you don't have the rage for them.",
    },
    changed = {
      "The stance tabs moved under a CDM tab.",
    },
    removed = {
      "The OUT OF RANGE melee warning (replaced by the range display).",
    },
  },
  { version = "3.6.2", date = "2026-11-23",
    added = {
      "A third rage mark. 0 turns a mark off, and the highest mark glows brightest.",
    },
  },
  { version = "3.6.1", date = "2026-11-18",
    added = {
      "Cooldown bar for each stance, with a ready glow and a tab per stance.",
      "Each stance's abilities can be reordered.",
      "Only Show in Combat in the cooldown bar's Edit Mode settings.",
      "Victory Rush on every stance's bar, and Reckless Swings on Berserker Stance's.",
    },
    changed = {
      "Icons only glow when the ability can be used (enough rage, Victory Rush's window).",
    },
  },
  { version = "3.6.0", date = "2026-11-17",
    added = {
      "Battle Shout timer on the player frame: a bar and countdown behind your name, drawn by the game so it works in combat.",
      "A red flash and a \"Battle Shout Missing\" warning (with a text size setting) while Battle Shout is missing in combat.",
      "Battle Shout bar color.",
    },
    changed = {
      "The General tab is in two columns so it fits the window.",
    },
    removed = {
      "The CDM tab and the Cooldown Manager layouts (WU-Fury).",
    },
    fixed = {
      "The missing-Battle-Shout flash stayed on after recasting it in combat.",
    },
  },
  { version = "3.5.8", date = "2026-10-28",
    added = {
      "OUT OF RANGE melee warning, set up in Edit Mode.",
    },
  },
  { version = "3.5.7", date = "2026-10-28",
    fixed = {
      "The CDM layout wasn't created for characters with only the default Cooldown Manager layout.",
    },
  },
  { version = "3.5.6", date = "2026-10-20",
    added = {
      "The rage bar works for druids in Bear Form and Dire Bear Form.",
    },
  },
  { version = "3.5.5", date = "2026-10-12",
    added = {
      "WU-Fury Cooldown Manager layout, with only its buffs, and a CDM tab with a section per layout.",
      "The General tab explains the addon, with slash commands and a Discord link to copy.",
    },
    removed = {
      "Unused textures and the options sync.",
    },
    fixed = {
      "The CDM tab pointed to Tracked Buffs in the wrong place (it is under the Buffs tab).",
    },
  },
  { version = "3.5.0", date = "2026-10-11",
    added = {
      "Border choice for the Rage style: eight borders or none.",
      "Molten cracks frame art for the Rage style.",
    },
    removed = {
      "The minimap compartment entry.",
    },
    fixed = {
      "New border textures weren't drawn correctly.",
    },
  },
}
