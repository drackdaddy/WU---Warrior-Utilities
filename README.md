# WU - Warrior Utilities

A lightweight rage bar, range display, Battle Shout timer, debuff tracker, swing timer, stance cooldown bar and threat display for warriors on **World of Warcraft: Forever**.

WU keeps your rage on screen with marks at the amounts you care about, shows how far your target is and what you can reach it with, shows how long your Battle Shout has left on the player frame, tracks Sunder Armor, Demoralizing Shout and Rend on your target, can show how long until your next swing, tracks the key cooldowns for the stance you're in, and can show who has each enemy and who is about to take it. The addon loads on warriors and druids, and settings are saved per character.

On druids you get the rage bar only: it shows in Bear Form and Dire Bear Form and hides in other forms (in Edit Mode it always shows so you can place it). The range display, Battle Shout timer, debuff tracker, swing timer and cooldown bar are warriors only.

## Install

1. Unzip the addon zip.
2. Delete any older `WU - Warrior Utilities` folder from `Interface\AddOns`.
3. Copy the `WU - Warrior Utilities` folder into
   `World of Warcraft\_classic_beta_\Interface\AddOns`.
4. Restart WoW or `/reload`.
5. Log in on a warrior or druid (the addon stays off on other classes).

Settings are saved per character.

## Rage bar in Edit Mode

Open Edit Mode (**Esc > Edit Mode**) and drag the bar, or click it and use the arrow keys (**Shift** moves 10). Clicking the bar opens its Edit Mode panel:

| Setting | Notes |
| --- | --- |
| Disable Rage Bar | Hides the bar (it shows faded in Edit Mode so you can turn it back on) |
| Only Show in Combat | |
| Bar Size (%) | 50 to 200 |
| Style | Modern, Classic, Rage (default Rage) |
| Border | Rage style only: Iron, Riveted Plate, Spiked, Bloodied Bronze, Chain Link, Molten Cracks, Lava Rock, Blade Ends, None (default Molten Cracks) |
| Color | Red, Blue, Yellow, Green (default Red) |
| Disable Marks | Hides all marks and the glow |
| Mark I / Mark II / Mark III | 0 to 99, 0 turns that mark off (default 30 / 60 / 0) |
| Hide Mark Values | |

Plus **Reset To Default** and **Reset To Default Position**.

- These settings are per character and the same in every Edit Mode layout.
- The position is per layout; copying, renaming or deleting a layout carries it along.
- Outside Edit Mode the bar can't be moved and clicks pass through it.
- The bar does not snap to the Edit Mode grid or to other frames.

## Range display (warriors only)

Shows how far your target is, in yards, colored by what you can do from there. Adapted from [Good Range](https://www.curseforge.com/wow/addons/good-range-target-distance-range-finder) by Andrii Zolotarenko (MIT).

| Color | Meaning |
| --- | --- |
| Green | Melee range (0 to 5 yd) |
| Blue | Charge, Intercept, Throw or Shoot range, while you can use it right now (enough rage, the right stance and weapon, off cooldown); the label names it |
| Red | Dead zone: too close for those, too far for melee |
| Grey | Out of range, or a friendly player (**FRIENDLY**: a warrior has no heals or buffs to reach them with) |

- The game only answers "in range or not" at fixed ranges (range-check items, interact distances and your own spells). WU checks the ones around the last reading many times a second and estimates the distance smoothly between them from how fast you and the target move.
- Answers the game hides in combat are skipped, never read. If none are left, the display turns grey and says **no data**. On friendly players in combat the game allows no item or interact checks, so expect **no data** there.
- It only reads range answers; it never casts or targets anything.

Set it up on the **Range** tab of the options page (`/wu`), which has three sub-tabs for it.

**Display**

| Setting | Notes |
| --- | --- |
| Show range display | Turns the whole feature on or off (default on) |
| Show out of combat | (default on) |
| Show on friendly players | Friendly NPCs never show (default off) |
| Show "yd" after the number | (default on) |
| Look | Tape (a sliding ruler), Label + Number, Label Only, Number Only (default Tape) |
| Font | Changa Bold, Skurri, Arial Narrow, 2002 Bold, Friz Quadrata, Nimrod, Morpheus (default Changa Bold) |
| Font size | 12 to 64 (default 32) |
| Opacity (%) | 10 to 100 (default 100); also used by the labels |
| Width, Height, Pixels per yard | Tape look only (default 130, 31 and 20) |

**Nameplate & Labels**

| Setting | Notes |
| --- | --- |
| Show on | Screen, Nameplate, Screen and Nameplate (default Screen). Nameplate uses the screen spot while the target has no nameplate |
| Height above nameplate | 0 to 60 (default 4) |
| Nameplate size (%) | 50 to 150 (default 100) |
| Focus label | A small label with the distance to your focus (default off). With nameplates on, it sits on the focus's nameplate |
| Mouseover label | A small label beside the cursor with the distance to the unit under it, when that isn't your target (default off) |
| Label size (%) | 50 to 200 (default 100) |

**Zones**

| Setting | Notes |
| --- | --- |
| Automatic zones | Zones follow what you can use right now (default on) |
| Melee (green) to, Dead zone (red) to, Ranged (blue) to | With automatic zones off: the zones run in a row from 0 yd, each ending where you set it, 0 to 50 (default 5, 8, 25). Set one to the same as the zone before it to leave it out |
| Colors | Melee, Ranged, Dead zone and Out of range colors. **Default** puts one back |

In Edit Mode, click **WU Range Display** to move the screen display, or **WU Range Focus** to move the focus label (positions are per Edit Mode layout). Each can be turned off there too. In Edit Mode they show sample values when there's nothing to measure.

### Out of range alert

Flashes while your auto attack is on but your target is too far away to hit. Off until you turn it on, on the **Out of Range** sub-tab under **Range**. It works with the range display off too.

| Setting | Notes |
| --- | --- |
| Show out of range alert | (default off) |
| Style | Text (**OUT OF RANGE**) or Curved bars (default Text) |
| Type | Pulse, Blink, Double blink, Swell (default Pulse) |
| Speed | Slow, Medium, Fast (default Medium) |
| Text size, Text color | 16 to 96 (default 48), red. **Default** puts the color back |
| Show on | Curved bars: Both sides, Left, Right (default Both sides) |
| Height, Distance from character | Curved bars: 100 to 600 (default 260) and 20 to 400 (default 110) |
| Bar color | Red. **Default** puts it back |

The game's own melee range answer is used; when it gives none, nothing shows. In Edit Mode, click **WU Out of Range Text** or **WU Out of Range Bars** (whichever style is picked) to move it.

## Battle Shout timer (warriors only)

Shown on Blizzard's player frame, behind your name. It hides and scales with the player frame.

- A bar empties as your Battle Shout runs down. It is hidden while you don't have the buff.
- A countdown at the right end of your name shows the time left.
- Your name flashes red while Battle Shout is missing in combat, and **Battle Shout Missing** shows above the player frame.
- The game tracks the buff itself through Blizzard's aura containers and draws the bar, countdown, flash and warning, so it all works in combat. It sees any Battle Shout on you, including another warrior's, and notices when it's cancelled or removed.
- It only attaches to Blizzard's player frame.

Set it up on the **Battle Shout** sub-tab under **CDM** on the options page (`/wu`):

| Setting | Notes |
| --- | --- |
| Show Battle Shout timer | Turns the whole timer on or off (default on) |
| Show countdown | The time left next to your name (default on) |
| Flash when missing in combat | (default on) |
| Show "Battle Shout Missing" text | The warning above the player frame (default on) |
| Text size | Size of that warning, 10 to 30 (default 14) |
| Bar color | Opens the color picker, with opacity. **Default** puts back orange |

## Debuff tracker (warriors only)

A row of icons for the debuffs you keep on an enemy target. It shows while you target something you can attack.

- **Sunder Armor**: the stack count (the game shows it from 2 stacks up) and the time left.
- **Demoralizing Shout**: the time left. **Demoralizing Roar** (druid) and **Curse of Weakness** (warlock) fill the same slot.
- **Rend**: the time left. Off until you turn on **Track Rend**.
- A dimmed icon means that debuff is missing from the target. Every player's debuffs count, not just yours.
- The game tracks the debuffs itself through Blizzard's aura containers and draws the icons, stacks and countdowns, so it works in combat without the addon reading the target's debuffs.
- In Edit Mode, click **WU Debuffs** to move it, set **Icon Size** (24 to 64, default 36) and turn on **Only Show in Combat** (default off). Its position is per Edit Mode layout.

Set it up on the **Debuffs** sub-tab under **CDM** on the options page (`/wu`):

| Setting | Notes |
| --- | --- |
| Show debuff tracker | Turns the whole tracker on or off (default on) |
| Track Sunder Armor | (default on) |
| Track Demoralizing Shout | (default on) |
| Track Rend | (default off) |
| Position | Where the countdown goes: Middle, Above the icon, Below the icon (default Middle) |
| Font | The countdown's font: Changa Bold, Skurri, Arial Narrow, 2002 Bold, Friz Quadrata, Nimrod, Morpheus (default Friz Quadrata) |
| Color | The countdown's color. **Default** puts back white |

## Audio alerts (warriors only)

In combat, WU says the name out loud when **Sunder Armor** or **Demoralizing Shout** is about to fall off your target (and, if you turn it on, **Rend**), or when your **Battle Shout** is about to run out. Battle Shout also alerts when you enter combat without it.

- Each aura is tracked the way Ultimate Warrior does it. WU reads the target's debuffs (or your buffs) whenever the game allows, from any caster; when the target's list is hidden in combat it tries the same mob's nameplate. Anything the game hides is skipped, never read.
- While the list is hidden, your own casts time it: casting Sunder, Rend, Demoralizing Shout or Battle Shout restarts that timer (Rend for that rank's duration). A Sunder or Rend that is dodged, parried or misses is taken back when you're solo (in a group the dodge could be someone else's attack).
- An empty list only ends a timer early once WU has seen that debuff on the target and you're solo; in groups and instances the game can return an empty list for a mob that has the debuff. Sunder and Rend are timed per target; Demoralizing Shout once, as it hits everything around you.
- Sunder, Rend and Demoralizing Shout only alert while you target an enemy.
- Rend says "Rend" in the chosen voice, or plays a "Do You Bleed?" clip (`Assets\Voices\do_you_bleed.ogg`) when that option is on.

| Setting | Where | Notes |
| --- | --- | --- |
| Sunder Armor alert, Demoralizing Shout alert | CDM > Debuffs | (default on) |
| Battle Shout alert | CDM > Battle Shout | (default on) |
| Rend alert | CDM > Debuffs | (default off) |
| Play "Do You Bleed?" for Rend | CDM > Debuffs | Plays the "Do You Bleed?" clip for the Rend alert (default off). **Test** plays the Rend alert |
| Seconds left | Next to each alert | When it plays, 0 to 10 (default 5); 0 plays when it runs out |
| Voice | General | Orion (default), Ara or Iris, recorded clips in `Assets\Voices`. **Test** plays it |
| Sound channel | General | Master, Music, Effects, Ambience, Dialog (default): the game volume slider (Esc > Options > Audio) that sets how loud |

## Execute alert (warriors only)

Effects on the screen while your target is in Execute range (20% health or less), and a "Finish Him!" sound. **Off until you turn it on**: tick **Show Execute alert** on the **Execute** sub-tab under **CDM** on the options page (`/wu`).

- The game hides the target's health from addons in combat. WU never reads it: the game itself turns it into the effects' opacity, so they show at 20% in any stance and at any rage.
- The sound, and the axes swinging in, wait until the game says Execute can be used, so in combat they also take the right stance and enough rage. They play once per enemy each fight.
- You need to have learned Execute.
- In Edit Mode, click **WU Execute** to move the axes and slashes (per Edit Mode layout).

| Setting | Notes |
| --- | --- |
| Show Execute alert | (default off) |
| Crossed axes, Blade slashes, Bloody screen edges | Each effect on or off (default all on) |
| Color | Red. **Default** puts it back |
| Strength (%) | 20 to 100 (default 100) |
| Size of axes and slashes (%) | 50 to 200 (default 100) |
| Play a sound | (default on) |
| Sound | Finish Him! (WU's clip, `Assets\Voices\finish_him.ogg`) or My own clip |
| Test | Hides the window and shows the effects with the sound for a few seconds |

**My own clip** plays `Assets\Voices\my_finish_him.mp3` in the addon folder. WU doesn't come with that file: add your own and restart the game. Without it WU's clip plays. Keep a copy, as installing a new version by replacing the folder removes it.

## Swing timer (warriors only)

A bar for your main hand and one for your off hand, showing how far each hand's swing is and the seconds left. **Off until you turn it on**: tick **Turn on Swing Timer** on the **Swing Timer** sub-tab under **General** on the options page (`/wu`).

- The game tells WU when each swing starts and how long it takes. Between swings a bar shows **Ready**.
- The game hides your attack speed from addons in combat, so a change in haste shows from your next swing. Out of combat it shows right away.
- Parrying an attack speeds up your main-hand swing, as the game does (40% of the swing, down to 20% left).
- Slam restarts both swings when it finishes, unless you have Improved Slam.
- Changing a weapon restarts both swings. In combat WU can't read the new weapon's speed, so it uses the last one it saw with that weapon since you logged in. A weapon it hasn't seen yet shows **Ready** until its first swing.
- The bars change color while Heroic Strike or Cleave waits for your next swing.
- It only shows your swings; nothing is cast, queued or suggested.
- The game has its own swing timer too: search "swing" in the game's options to turn it off.

Where it goes, its size and when it shows are set in **Edit Mode**: click **WU Swing Timer**. It always shows there (faded while it's off). Colors and effects are on the options page.

| Setting | Where | Notes |
| --- | --- | --- |
| Turn on Swing Timer / Disable Swing Timer | Both | The same setting (default off) |
| Only Show in Combat | Edit Mode | Hides the timer out of combat (default off) |
| Snap To | Edit Mode | Edit Mode spot (default), Rage bar top, Rage bar bottom. Snapped, it takes the rage bar's width, moves with it and keeps clear of its border and mark values; dragging it doesn't move it. Its own spot is kept for when you unsnap it |
| Bar Width | Edit Mode | 100 to 500 (default 268); not while snapped |
| Bar Height, Text Size | Edit Mode | 8 to 40 (default 14), 6 to 24 (default 10) |
| Hide With a Two-Hander, Hide While Dual-Wielding, Hide With One Weapon | Edit Mode | One weapon is with or without a shield (default off) |
| Off-Hand | Edit Mode | Its own bar (default), Spark on main hand (a spark moving along the main-hand bar), Hidden |
| Bars | Edit Mode | Fill up (default) or Empty |
| Hide Weapon Names, Hide Time Left | Edit Mode | (default off) |
| In Combat Opacity (%), Out of Combat Opacity (%) | Edit Mode | 0 to 100 (default 100 and 30). The second isn't used with **Only Show in Combat** |
| Main hand, Off hand, Text | Options page | Colors. **Default** puts one back |
| Heroic Strike and Cleave: Color on | Options page | The bars that change color: Both bars (default), Main-hand bar, Off-hand bar, Neither; with a color for each attack |
| Slam: Show | Options page | Marks the end of the main-hand bar, where a Slam started then would land with or after your swing: With a two-hander (default), With any weapon, Never. Not shown without Slam or with Improved Slam |
| Length of the mark (ms) | Options page | 0 to 500 (default 100) |
| Global cooldown line | Options page | A thin line 1.5 seconds before the swing (default on) |
| Mark color | Options page | The mark's and the line's color |
| Spark at the moving edge, Border | Options page | (default on) |
| Fade out when not attacking | Options page | Hides the timer while auto attack is off (default off) |

The settings are per character; the position is per Edit Mode layout.

## Cooldown bar (warriors only)

A row of icons for the stance you're in, each with the cooldown swipe and the time left. Switching stance swaps the bar. Abilities you haven't learned are left off.

Each stance starts with these abilities; change them on the **Abilities** sub-tab (below).

| Stance | Default abilities |
| --- | --- |
| Battle | Charge, Overpower, Thunder Clap, Mocking Blow, Mortal Strike, Slam, Sweeping Strikes, Retaliation, Berserker Rage, Victory Rush, Bloodrage |
| Defensive | Taunt, Shield Block, Revenge, Shield Slam, Shield Bash, Disarm, Last Stand, Shield Wall, Berserker Rage, Victory Rush, Bloodrage |
| Berserker | Intercept, Bloodthirst, Slam, Whirlwind, Reckless Swings, Pummel, Berserker Rage, Death Wish, Recklessness, Victory Rush, Bloodrage |

Set the bars up on the **Stances** sub-tab under **CDM** on the options page (`/wu`). Pick a stance from the **Stance** dropdown at the top to set up its bar:

| Setting | Notes |
| --- | --- |
| Show cooldown bar | Turns that stance's bar on or off (default on) |
| Glow when ready | Turns the ready glow off for that whole bar (default on) |
| Bar order | One icon per ability on the bar, in bar order (top left is leftmost); a gold tick marks the ones that glow. **Click** an icon to select it, then set it up below the icons: **Glow when ready** and **Glow type** (the Appearance setting, or its own: Pulsing border, Marching sparks, Static border). **Drag** an icon onto another to move it |

- The glow only shows when you could cast the ability: it's off cooldown, you have the rage for it, and any trigger it needs has happened (Victory Rush after a kill, Overpower after a dodge, Revenge after a block, dodge or parry). It stays on during the global cooldown, so it doesn't blink after every ability.
- An icon greys out while you can't use it: not enough rage, or a trigger it needs hasn't happened (Victory Rush, Overpower, Revenge). The game answers that itself, so it works in combat too.
- The game draws the swipe and glow from the cooldown itself, so it works in combat without the addon reading cooldown times.
- In Edit Mode, click **WU Cooldown Bar** to move it, set **Icon Size** (24 to 64, default 36) and turn on **Only Show in Combat** (default off). Its position is per Edit Mode layout.
- The icons only display cooldowns; clicking them does nothing.

### Abilities

The **Abilities** sub-tab under **CDM** picks which abilities are on each stance's bar. Pick a stance from the **Stance** dropdown, then **click** an ability to put it on that bar or take it off; a gold tick marks the ones on it. Any of these can go on any stance's bar:

Charge, Overpower, Thunder Clap, Mocking Blow, Mortal Strike, Slam, Sweeping Strikes, Spearing Strike, Retaliation, Concussion Blow, Taunt, Shield Block, Revenge, Shield Slam, Shield Bash, Disarm, Last Stand, Shield Wall, Challenging Shout, Intercept, Bloodthirst, Whirlwind, Reckless Swings, Pummel, Death Wish, Recklessness, Intimidating Shout, Berserker Rage, Victory Rush, Bloodrage

- An ability you add goes at the end of the bar; move it on the **Stances** tab.
- An ability you can't use in that stance shows greyed out on the bar, like one you don't have the rage for.

### Appearance

The **Appearance** sub-tab under **CDM** sets how the icons on every cooldown bar look (each stance's bar and the custom bar), with a preview of an icon that is ready and one on cooldown:

| Setting | Notes |
| --- | --- |
| Glow | Pulsing border, Marching sparks (bright dashes running around the edge) or Static border (default Pulsing border). An ability can have its own on the Stances and Custom tabs |
| Glow color | **Default** puts back gold |
| Speed | Slow, Medium, Fast (default Medium); not for the static border |
| Thickness | 1 to 4 (default 2) |
| Glow out of combat | Off: the glow only shows in combat (default on) |
| While on cooldown: Icon | Normal, Greyed out, Faded, Hidden (default Normal). Hidden icons keep their place on the bar |

- Every effect is drawn by the game from the cooldown itself, so it all works in combat. Items on the custom bar only show their cooldown swipe.

## Custom bar (warriors only)

A bar for any cooldowns you want to watch, such as trinkets. Set it up on the **Custom** sub-tab under **CDM** (`/wu`):

- Type a spell ID or an item ID (for trinkets and other usable items) and press **Add**. A number can be both a spell and an item, so WU picks, in order: an item you have equipped or in your bags, a spell you know, any item, any spell. The row shows which it picked. You can find IDs on Wowhead: it's the number in the page's address.
- Up to 12 entries, shown as icons in bar order (top left is leftmost). **Click** an icon to select it, then set it up below the icons: **Show on bar**, **Glow when ready** and **Glow type** (spells only; items can't glow), or **Remove** it. **Drag** an icon onto another to move it. The bar's icons use the look set on the **Appearance** sub-tab.
- **Show custom bar** turns it on or off (default on).
- Each icon shows the game's cooldown swipe and countdown, so it works in combat without the addon reading cooldown times. The icons only display cooldowns; clicking them does nothing.
- In Edit Mode, click **WU Custom Bar** to move it, set **Icon Size** (24 to 64, default 36) and turn on **Only Show in Combat** (default off). Its position is per Edit Mode layout.

## Trinket bar (warriors only)

Adapted from [Forever Trinket Menu](https://www.curseforge.com/wow/addons/forever-trinket-menu) by sk0lu (MIT). Set it up on the **Trinket** tab of the options page (`/wu`): the bars on **General**, the mount and Argent Dawn swaps and the rotation on **Auto**.

- **Trinket bar**: your two trinkets. Click one, or its key (**Esc > Key Bindings > WU - Warrior Utilities**: Use Trinket 1 and 2), to use it. Each shows its cooldown and key.
- **Swap list**: hover a slot to see the items in your bags that fit it (for a trinket, also the one in the other slot); click one to put it on. In combat or while you're dead the game won't change gear, so the pick waits (gold border, with a small icon of the incoming item in the bottom left corner) and goes on when combat ends or you're alive again.
- **Usable gear bar** (off by default): the same for your other gear with a "Use:" effect, worn or in your bags (engineering helms, cloaks, rings, weapons).
- **Rotation**: **Alt+click** a trinket in the swap list to add it to that slot's list (or take it off). With **Rotate Trinket 1/2** on, when the trinket you wear is on cooldown, the first ready one on the list goes on; in combat it is queued, shown on the slot, and goes on when combat ends. Nothing rotates while you're dead. One with 30 seconds or less left counts as ready, as putting a trinket on starts a 30 second cooldown anyway. A ready trinket stays on until you use it, and one without a "Use:" effect is left alone. Drag icons on Trinket > Auto to change the order; **Remove selected** takes one off.
- **Mount**: with **Mount Trinket** on, your riding trinket goes in the chosen slot when you mount: The Desert Rose in sandy zones (Tanaris and Silithus), otherwise Carrot on a Stick or Riding Crop. Riding into or out of a sandy zone swaps between them, and the trinket it replaced goes back when you get off. Getting off in combat queues the swap back, shown on the slot like a pick made in combat. Flight paths don't count: nothing is swapped while you fly. With **Hyjal Postal Clasp while swimming** also on, the Hyjal Postal Clasp (5% running and swimming speed) goes in the same slot while you swim and aren't mounted, and the trinket it replaced goes back when you leave the water.
- **Argent Dawn**: with **Argent Dawn Trinket** on, your best Argent Dawn trinket goes in the chosen slot in Western and Eastern Plaguelands, Stratholme, Scholomance and Naxxramas: Seal of the Dawn, then Rune of the Dawn, then Argent Dawn Commission. The trinket it replaced goes back when you leave. It waits for combat to end. If **Mount Trinket** uses the same slot, the Argent Dawn trinket wins in those zones: it stays on while you ride there, and your riding trinket goes on once you ride out.
- The buttons only use an item when you click them; nothing is ever used or cast for you. In Edit Mode, **WU Trinket Bar** and **WU Gear Bar** each have **Icon Size**, **Only Show in Combat** and **Vertical** (a column instead of a row; the swap list then opens beside the slot, on the side set by **List opens**).
- **Moving**: in Edit Mode, or **right-click the minimap icon** to unlock the bars (they turn blue) and drag them; right-click again to lock. Out of combat only; combat starting locks them. The spot is saved for your current Edit Mode layout.

| Setting | Notes |
| --- | --- |
| Show trinket bar | (default on) |
| Show the list on hover | The swap list (default on) |
| List opens | Above or right (default), or Below or left: above or below the slot on a row, to its right or left on a vertical bar |
| Show tooltips | Item tooltips on the trinket and gear bars and the swap list (default on) |
| Show usable gear bar | (default off) |
| Bar border | Around both bars: None, Thin line, Dark panel, Tooltip, Gold (default None) |
| Mount Trinket | (default off); **Put it in** Trinket 1 or Trinket 2 (default Trinket 2); **Hyjal Postal Clasp while swimming** (default off) |
| Argent Dawn Trinket | (default off); **Put it in** Trinket 1 or Trinket 2 (default Trinket 1) |
| Rotate Trinket 1, Rotate Trinket 2 | (default off) |

## Combat text (warriors only)

Adapted from [SCT Mover](https://github.com/dbspringer/sct-mover) by KidMoxie (MIT). It moves the game's own combat text; it doesn't draw its own. Set it up on the **Text Mover** sub-tab under **Combat** (`/wu`).

- **Target text**: the numbers above your target (damage you deal, heals, misses). **Target height** (a slider, -100 to 200, default 0) lifts or lowers them, for example clear of nameplates; **Reset height** puts them back. It's a game setting, so it stays even with WU off.
- **Self text**: the numbers near your character (damage you take, heals you get). **Show above other UI elements** draws them on top. The **Horizontal** (-1024 to 1024) and **Vertical** (-768 to 768) sliders move them, or click **Move** for a box with sample text where they start: drag it, then **Done**. **Reset position** puts them back. Not in combat. Greyed out while self text is off in the game's options.
- In Forever, an addon that writes to the game's combat text frame breaks it (the amounts are secret values), so WU only moves it with an animation, and draws the sample text itself.

## Cursor ring (warriors only)

Adapted from Hello Cursor by Daniel Peters (MIT), without its Retail-only parts (player housing, the game's Settings panel entry, the AddOn compartment button and `/hc`). Off until you turn it on (**Turn on Cursor**) on the **Cursor** sub-tab under **Combat** (`/wu`). The ring shows while that sub-tab is open, so you can see your changes.

- A ring around your mouse cursor, so it's easy to find in a busy fight. It only draws: it never clicks, casts or moves the camera.
- While you hold the right mouse button to turn the camera, the ring stays where the cursor was.
- If the game keeps a value secret from addons in combat (the global cooldown, threat, a target's reaction), WU doesn't read it: the ring just doesn't sweep, pulse or turn red for it.

| Setting | Notes |
| --- | --- |
| Turn on Cursor | The ring (default off) |
| Show ring | In combat (default), Always, or Always, force in combat (also in combat where it is hidden) |
| Hide in the open world | (default off) |
| Hide inside | None (default), Dungeons and raids, Battlegrounds, All instances |
| Hide while game menus are open | The game menu and the game's options (default on) |
| Mouselook | While turning the camera: Show and shrink (default), Show, Shrink, Nothing |
| Style | Modern (neon glow, default) or Classic (flat) |
| Size | Smallest, Small, Compact, Standard, Medium (default), Large |
| Global cooldown | The Classic ring sweeps and the Modern ring pulses through the global cooldown, and both pop when it ends (default on) |
| Color | Picked color (default pink), Class color, or Target's reaction |
| Picked color | Used with Picked color (and by Target's reaction when you have no target), with **Default** |
| Aggro | None (default), Hostile target, or Threat on you: the ring turns red |

## Threat (warriors only)

Off until you turn it on (**Turn on Threat**) on the **Threat** sub-tab under **Combat** (`/wu`). The sub-tab has three tabs of its own: **General**, **Nameplates** and **Target**. Everything on them needs Threat on, except the nameplate size, which is a game setting. It brings together ideas from Threat Plates (the colors, the Modern bar and the target highlight), Threat Box (the number on the nameplate) and ThreatClassic2 (the list); the code and art are WU's own.

- **Nameplate color** (**Color nameplates**): each enemy you or your group is fighting has its nameplate's health bar, and an outline around it, in your threat color. If **Color your target's bar** is on, your target's bar keeps its own color and only the outline shows threat.
- **Threat number**: left of each enemy's nameplate, your threat, where 100% is the point you take the enemy (in melee or at range). While you hold it, it shows the next highest player's threat instead, so you see who is closing in. It turns red from the warn percent.
- **Name**: your target's nameplate also names who holds it, or who is next while you do.
- **Threat list**: everyone on your target's threat list, the holder first, then highest first, as bars to 100%. WU follows each climber's pace: under 10 seconds out, their row shows the seconds until they take it, and it flashes red at the warn percent (default 90%) or the warn seconds (default 5). Move it and set it up in Edit Mode (**WU Threat List**): **Disable Threat List**, **Show When Solo** (default off), **Width** (140 to 400, default 200) and **Rows** (2 to 10, default 6).
- Threat is read five times a second in combat. If the game hides a value from addons (a secret value), WU skips it instead of reading it: that number or row doesn't show. The game can hide the numbers on enemies other than your target; their colors still show.
- **Health bar style**: **Modern**, like Threat Plates' bars (a shaded fill, a thin dark outline, no gold target border, and the level inside the right end of the bar in place of its box; nothing is drawn on plates without a bar, such as mailboxes and mining nodes), **Classic** (glossy, like the Classic rage bar) or **Game default** (default), which leaves the bars alone; going back to it from Modern or Classic shows after `/reload`. The game still colors the bars and draws their health text.
- **Show level** (default on): off hides the level on every nameplate (the game's level box, and the level inside Modern bars).
- **Nameplate size**: the game's own Nameplate Size setting (Small, Medium or Large), so it works with Threat off and stays with WU off. Picked in combat, it changes when combat ends.
- **Target highlight** (**Highlight your target**, default off): your target's nameplate gets a **Border** line around the health bar, a soft **Glow** around it, or an **Arrow** or **Amazing Arrow** (a dark steel medieval arrowhead with chipped edges and a raised ridge) pointing down onto the top of the health bar (over the name), or a **Curved Arrow** arcing in from the left or right onto that end of the bar, in the **Style color** (default white; white keeps the Amazing Arrow's own colors, other colors tint it). Border and Glow sit just outside the threat outline, so both show.
- **Target health bar** (**Color your target's bar**, default off): your target's health bar in the **Bar color** (default magenta). WU lays its own texture over the bar's fill (under the health text), so threat colors don't show through (the outline still has them); it goes when you change target.
- What WU sets on the game's nameplates: the health bar's texture, a texture of its own over the target's bar fill and, for Modern, the gold target border and the level box hidden (put back when you leave Modern). Nothing is cast or targeted.

| Color | Tank | Damage |
| --- | --- | --- |
| Safe (green) | You hold it | Below 100% |
| Warning (yellow) | Someone is above you, or you are about to take it back | At or above 100% |
| Danger (red) | You've lost it | It's on you |
| Other tank (blue) | A group member with the tank role or main tank assignment holds it | |

| Tab | Setting | Notes |
| --- | --- | --- |
| General | Turn on Threat | (default off) |
| General | Role | Automatic (default: Tank with the tank role, Damage otherwise), Tank, Damage |
| General | Show threat list | (default on) |
| General | Warn at (%) | 50 to 100 (default 90) |
| General | Warn seconds before | 0 to 10 (default 5) |
| General | Safe, Warning, Danger, Other tank | The colors, each with **Default** |
| Nameplates | Style | Game default (default), Modern, Classic |
| Nameplates | Nameplate size | The game's setting: Small, Medium (the game's default) or Large |
| Nameplates | Show level | (default on) |
| Nameplates | Color nameplates, Threat number, Name on your target's nameplate | (default on) |
| Target | Highlight your target | (default off); **Style** Border (default), Glow, Arrow, Amazing Arrow, Curved Arrow (from left) or Curved Arrow (from right); **Style color** (default white); **Arrow size** 16 to 64 (default 32) |
| Target | Color your target's bar | (default off); **Bar color** (default magenta) |

## Fun: lightsaber sounds, RP emotes and proc counter (warriors only)

Off until you turn it on (**Turn on Fun**). Set it up on the **Fun** tab (`/wu`).

- When you get an extra attack from the Weaponmaster talent, Hand of Justice, Ironfoe, Thrash Blade, Flurry Axe or Windfury Totem, WU plays a lightsaber sound (from LightsaberCrit), shows one of that source's RP emotes in your chat and counts the proc.
- The game keeps the combat log from addons, so WU listens for the proc spells (matched by their English names). An extra attack the game doesn't show as a spell isn't heard or counted. One proc plays one sound and counts once, even one that gives two attacks.
- Nothing is ever cast or used for you.

Everything is on the **Extra Attack** sub-tab. On the left, the switch and the lightsaber sounds:

| Setting | Notes |
| --- | --- |
| Turn on Fun | Sounds, emotes and the counter (default off) |
| Sound | Random (default), Saber proc, Saber crit, Saber swing 1, Saber swing 2 |
| Sound channel | Master, Music, Effects, Ambience, Dialog (default): the game volume slider (Esc > Options > Audio) that sets how loud |
| Quiet time between sounds (seconds) | 0 to 5 (default 0) |
| Test | Plays the chosen sound |

Then the RP emotes:

| Setting | Notes |
| --- | --- |
| Show RP emotes | (default off). Shown in your chat in the emote color, after your name |
| At most one emote every (seconds) | 0 to 120 (default 10). Procs in between still play their sound and count |

Only you see the emotes, and the menu says so: Forever blocks chat an addon sends without a key press (an /emote fails with "Interface action failed because of an AddOn"), so WU shows them in your own chat instead.

On the right, **Sources**: a row for each of Weaponmaster Talent, Hand of Justice, Ironfoe, Thrash Blade, Flurry Axe and Windfury Totem. Hover the icon in front of a source's name to read its emotes (four each, five for Hand of Justice). **Sound** and **Emote** switch each off for that source (default on). **Procs** counts how many times it has procced (kept per character), with the total under the list and **Reset counts**.

## Options

`/wu` or the minimap icon opens the options in their own window, in or out of combat; type `/wu` or click the icon again, press **Esc** or click the **X** to close it. Drag the window to move it, or its bottom right corner to scale it (60% to 200%, and never larger than the screen); the size is saved. The sidebar on the left picks a tab, with its sub-tabs listed under it. **Colors** under **Options window** on the General tab sets the window's theme: Standard (default; the game's own menu look: dialog frame, gold headings, white text), Arms, Fury or Protection.

**Change Log** at the top right shows what changed in each version (new, changed, removed, fixed); pick a version from the **Version** dropdown or show all. The same list is in `CHANGELOG.md`.

The minimap icon opens the options when clicked; on warriors, right-clicking it unlocks or locks the trinket bars for dragging. Drag the icon to move it around the minimap's edge. **Show minimap icon** on the General tab hides it (default on).

**Show item and spell IDs on tooltips** on the General tab (Setup on warriors; default off) adds a grey **Item ID** or **Spell ID** line to item, toy, spell, buff and debuff tooltips, handy for looking things up or setting up other addons.

- **General** — how to use the addon, the minimap icon switch, the slash commands, a Discord link to copy and the audio alert voice and sound channel (warriors). On warriors this is its **Setup** sub-tab, and **Swing Timer** has the swing timer's switch (off by default), colors and effects
- **Range** (warriors only) — the range display settings, in Display, Nameplate & Labels and Zones sub-tabs, and the out of range alert on **Out of Range** (off by default)
- **Combat** (warriors only) — moving the game's combat text, on the **Text Mover** sub-tab, the cursor ring, on the **Cursor** sub-tab (off by default), and threat, the target highlight and the nameplate health bar style, on the **Threat** sub-tab (off by default)
- **Trinket** (warriors only) — the trinket and usable gear bars on **General**; the mount and Argent Dawn swaps and the rotation on **Auto**
- **Fun** (warriors only) — lightsaber sounds, RP emotes and a proc counter on extra attacks, on the **Extra Attack** sub-tab (off by default)
- **CDM** (warriors only) — each stance's cooldown bar on **Stances**, the abilities on each bar on **Abilities**, the Battle Shout timer and its alert on **Battle Shout**, the debuff tracker and debuff alerts on **Debuffs**, the Execute alert on **Execute** (off by default), the custom bar on **Custom**, and the cooldown icons' look on **Appearance**

## Slash commands

| Command | Action |
| --- | --- |
| `/wu` | Open options |
| `/wu 30 60 90` | Set marks (0 turns one off; with only two numbers Mark III is left as is) |
| `/wu range list` | Warriors: prints the range steps, the target's last answer at each, hidden answers counted and the zones |
| `/wu range stats` | Warriors: the estimate's measured error at each step crossing, against the middle of the step |
| `/wu range clear` | Warriors: clears those stats |
| `/wu reset` | Reset all settings (including the Battle Shout timer, debuff tracker, swing timer and cooldown bar settings) and bar, range display, debuff tracker, swing timer and cooldown bar positions in every layout to default |

## Releases

Every push to `main` runs `.github/workflows/release.yml`. If the `## Version:` in the TOC has no release yet, it zips the addon into a `WU - Warrior Utilities` folder, publishes a GitHub release named `v<version>` with that version's notes from `CHANGELOG.md`, and posts the notes and download link to Discord. A push without a new version makes no release. The Discord post needs the repository secret `DISCORD_WEBHOOK_URL` (a channel webhook URL); without it, only the GitHub release is made. The workflow can also be run by hand from the **Actions** tab.

## Files

| File | Contents |
| --- | --- |
| `Libs\LibEditMode` | LibEditMode by p3lim (Edit Mode support), embedded unmodified; see its `LICENSE.txt` |
| `.github\workflows\release.yml` | Makes the GitHub release (and Discord post) for each new version; not part of the addon |
| `Bindings.xml` | Key bindings for Use Trinket 1 and 2 |
| `Core\Core.lua` | Settings, shared aura container and Edit Mode helpers, event dispatch |
| `Core\Changelog.lua` | Every version's changes, shown by the options page's Change Log button (the same as `CHANGELOG.md`) |
| `Core\Minimap.lua` | Minimap icon that opens the options |
| `Core\Options.lua` | Options window (including the CDM sub-tabs), slash commands |
| `Modules\RageBar.lua` | Rage bar, marks, glow, styles, borders, size, Edit Mode position and settings |
| `Modules\TooltipIDs.lua` | Item and spell IDs on tooltips |
| `Modules\Range\Range.lua` | Range display: range checks, zones, nameplate, focus and mouseover, Edit Mode positions and the `/wu range` commands |
| `Modules\Range\OutOfRange.lua` | Out of range alert: flashing text or curved bars and their Edit Mode positions |
| `Modules\Range\RangeEstimator.lua` | Range display: turns range check answers into a smooth distance (from Good Range) |
| `Modules\Range\RangeTape.lua` | Range display: the tape's looks and the focus and mouseover label (from Good Range) |
| `Modules\ShoutTimer.lua` | Battle Shout timer on the player frame |
| `Modules\Debuffs.lua` | Sunder Armor, Demoralizing Shout and Rend tracker on the target and its Edit Mode settings |
| `Modules\Alerts.lua` | Audio alerts for Sunder Armor, Demoralizing Shout, Rend and Battle Shout |
| `Modules\Execute.lua` | Execute alert: effects, sound and Edit Mode position |
| `Modules\SwingTimer.lua` | Swing timer for both hands, its Slam mark, snapping to the rage bar and its Edit Mode settings |
| `Modules\Cooldowns\CooldownLook.lua` | Cooldown icons shared by the cooldown bars: ready glow styles, on-cooldown look |
| `Modules\Cooldowns\CooldownBar.lua` | Cooldown bar for each stance and its Edit Mode settings |
| `Modules\Cooldowns\CustomBar.lua` | Custom cooldown bar for spells and items picked by ID, and its Edit Mode settings |
| `Modules\Trinkets\Trinkets.lua` | Trinket and usable gear bars, swap list and combat queue (from Forever Trinket Menu) |
| `Modules\Trinkets\TrinketAuto.lua` | Trinket rotation, mount swap (from Forever Trinket Menu) and Argent Dawn swap |
| `Modules\CombatText.lua` | Moving the game's target and self combat text (from SCT Mover) |
| `Modules\Cursor.lua` | Ring around the mouse cursor (from Hello Cursor) |
| `Modules\Threat.lua` | Threat color and number on nameplates, the threat list and its Edit Mode settings |
| `Modules\TargetHighlight.lua` | Border, glow or arrow on your target's nameplate, and its health bar color |
| `Modules\NameplateBar.lua` | Modern or Classic nameplate health bars (Modern: outline and level inside the bar) and the nameplate size |
| `Modules\Fun.lua` | Lightsaber sounds, RP emotes and proc counter on extra attacks |
| `Assets` | The addon icon, the Changa Bold font (`Fonts`), rage bar art (`RageBar`), range display and out of range alert art (`Range`), the cursor ring art (`Cursor`, from Hello Cursor), the Execute alert art (`Execute`), the target highlight arrows (`Target`), the Modern nameplate bar (`Nameplates`), the lightsaber sounds (`Fun`, from LightsaberCrit) and the audio alert voice clips (`Voices`, including the "Do You Bleed?" clip for Rend) |
| `Licenses` | Licenses for the code, sounds and font WU uses from others (see Credits) |

## Glow

- Each mark you pass adds more glow; the highest mark gets the brightest glow, whichever slot it is in.
- A mark set to 0 is off and adds no glow.
- Marks are a percent of max rage (100 for warriors).
- Rage bar styles: **Modern** (flat), **Classic** (vanilla gold frame), **Rage** (fiery fill with a choice of eight borders, or none).

## Credits

- The trinket bar, swap list, rotation and mount swap are adapted from Forever Trinket Menu by sk0lu, MIT license; see `Licenses/ForeverTrinketMenu.txt`.
- Combat text moving is adapted from SCT Mover by KidMoxie (Derek Springer), MIT license; see `Licenses/SCTMover.txt`.
- The range display is adapted from Good Range by Andrii Zolotarenko, MIT license; see `Licenses/GoodRange.txt`. Its range-check item list comes from LibRangeCheck-3.0 (MIT).
- The cursor ring and its art in `Assets\Cursor` are adapted from Hello Cursor by Daniel Peters, MIT license; see `Licenses/HelloCursor.txt`.
- The threat display takes its ideas from Threat Plates (Suicidal Katt, Blacksalsify), Threat Box (jonlipin) and ThreatClassic2 (dfherr); no code is taken from them.
- The Execute alert takes its idea from Execute Range by Akira GTX; no code or art is taken from it.
- The "Finish Him!" clip was made for WU with the Kokoro text-to-speech model (Apache 2.0).
- The lightsaber sounds in `Assets\Fun` come from LightsaberCrit by 4rgs (CurseForge project 1365221), MIT license; see `Licenses/LightsaberCrit.txt`.
- The Changa Bold font in `Assets\Fonts` is by The Changa Project Authors, SIL Open Font License 1.1; see `Licenses/OFL-Changa.txt`.

## Disclaimer

This addon was made with the assistance of Claude AI.
