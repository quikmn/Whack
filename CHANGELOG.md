# Changelog

## v0.8.6 (2026-12-08)
- The settings window no longer jumps when you drag or resize it: it follows your mouse and stays where you put it.

## v0.8.5 (2026-12-08)
- The Done box while moving the text areas looks the same as in every EverlookDB addon, and it is there right after login if you left the areas unlocked.

## v0.8.4 (2026-12-08)
- Moving the text areas now shows a small "Done" box at the top of the screen, so there is always a way out, even with the settings window closed. Escape locks the areas too.
- Locking while you still hold an area with the mouse lets go of it and leaves it where it was.

## v0.8.3 (2026-12-08)
- "Move areas" on the /edb page is now a link at the top, so opening the page never unlocks the text areas by itself.

## v0.8.2 (2026-12-08)
- A picture at the top of the window and of its page in the EverlookDB window (/edb): a strike landing under a red moon.

## v0.8.1 (2026-12-08)
- The settings window has a slim title bar like all our addons: drag it to move the window; close sits on the right.

## v0.8.0 (2026-12-08)
- Has its own page in the EverlookDB window (/edb): which areas are on, every settings page, Move areas and a Test button in one click.

## v0.7.3 (2026-12-07)
- Ragnarok style moves like in the game: every hit lands big on your target and holds a moment, then shrinks into a small stack above it as the next one lands. No more jumping and falling. Crits keep their red star (now turned a little differently each time) and have more streaks of light.

## v0.7.2 (2026-12-07)
- Weapon procs: pick how they show in one place (settings, Weapon procs page): the big splash, a named hit like "Fiery Weapon 40" in your numbers, the same without sound, or off as a normal number. Also from chat: `/whack proc.show named` (or splash, quiet, off).

## v0.7.1 (2026-12-07)
- Ragnarok crits: the red star is raised like a badge, the streaks of light glow gold and violet and are quicker, and at the end the number and its star drop and shrink away together instead of fading.

## v0.7.0 (2026-12-07)
- Ragnarok style looks like the real thing: round, chunky numbers, and crits in yellow on a red star with streaks of light flying out.
- Crits stand still and sharp instead of wobbling.
- The new font can also be picked for any area under Font.

## v0.6.5 (2026-12-04)
- Ragnarok style: crits are bigger and fatter, on a bigger starburst. If you never changed the crit size, it grows by itself.

## v0.6.4 (2026-12-04)
- Your numbers now use the game's colours: swings white, spells, abilities and effects like Thorns yellow. Want fire orange and nature green back? Turn on "Colour by spell school" in settings. Hits on you keep their school colours.

## v0.6.3 (2026-12-03)
- Hits show up the moment they land: no more small wait before the number and the sound.
- Ragnarok style: bigger numbers, and each hit pops hard the instant it lands. If you already had it on, the numbers grow by themselves.

## v0.6.2 (2026-12-03)
- Hiding the game's own damage numbers also finds them under the other names newer game versions use.
- `/whack fct`: lists the game's own floating text settings and whether each is on.

## v0.6.1 (2026-12-03)
- Ragnarok style: numbers over your target always draw on top of its nameplate, and a hit lands back where it started instead of falling down through the nameplate.
- The game's own damage numbers are hidden on newer game versions too, and in Ragnarok style its heal numbers as well.

## v0.6.0 (2026-12-03)
- Ragnarok style (`/whack ro`, or the switch in the settings): numbers like in Ragnarok Online. No icons anywhere, your hits jump up from your target and fall, crits pop big on a fiery starburst, heals rise in green, and the game's own numbers are hidden. Weapon procs like Fiery Weapon still go boom, just the words. Turn it off and everything is back the way you had it.
- Hit sounds: a smack on every hit you land and a crunch on crits, 20 slightly different versions of each so it never sounds the same twice in a row. On with Ragnarok style, or on its own in the settings.
- New area setting "Where the numbers show": where you put it, or over your target (needs nameplates on).

## v0.5.4 (2026-11-27)
- Whichever window you click now comes to the front.

## v0.5.3 (2026-11-26)
- Unlock areas: the Notifications box now starts under the weapon proc box instead of on top of it. If you never moved it, it moves there by itself.
- Settings search: the sidebar lights the page of the top result while you search.

## v0.5.2 (2026-11-26)
- Weapon procs page: the splash setting's description is shown in full (it was cut off with "...").

## v0.5.1 (2026-11-23)
- Weapon procs: found by their timing too when the game hides the damage type in combat.
- `/whack debug procs`: for two minutes, a chat line for every hit on your target and what Whack made of it.

## v0.5.0 (2026-11-23)
- Weapon procs go boom: when Fiery Weapon, Crusader, Lifestealing, Demonslaying, Icy Weapon, Unholy Weapon or another weapon enchant goes off, its name and icon pop up big in the middle-top of the screen ("FIERY WEAPON!"), with a short glow in its colour around the edges of the screen and a fitting sound: fiery for fire, icy for frost, dark for shadow, a chime for holy. Both weapons at once make one boom ("x2").
- The proc's own hit stands out in your outgoing text: bigger, in its colour, with its name ("Fiery Weapon 40"), and it blinks a few times as it scrolls.
- `/whack status` tells you which proc your weapons have and how many you had this session (and per minute in combat).
- A new Weapon procs page in the options: the splash, sound and glow on or off, the size, and where it shows (drag it with Unlock areas). From chat: `/whack proc off`, `/whack proc.sound off`, `/whack proc.size 40`; `/whack test proc` shows a fake one.

## v0.4.0 (2026-11-20)
- Settings window: switches, buttons and sliders use a softer shade of the accent colour, an on switch has a dark knob so it stands out, and boxes have cleaner rounded edges.

- Your hits no longer show twice: while Whack shows your outgoing hits, the game's own damage numbers over your target are switched off. A new setting on the General page (`/whack blizzarddamage off`) keeps them. Turning that setting or the outgoing area off, or logging out, gives you back the game's numbers as you had them.
- Solo, other players' hits on your target no longer show as yours. When someone else is fighting your target (it is tapped by them, or it attacks another player), Whack only shows the hits it can match to your own swings and spells. Your damage over time still shows when the target is fighting you.
- A hit that was fully absorbed (a shield, for one) now shows "Absorbed" instead of "-0 (absorbed)". A partly absorbed hit shows how much got through: "Absorbed (-57)".

## v0.3.0 (2026-11-18)

- Settings: an AI help button copies a description of every setting for an AI assistant, and `/whack apply` runs the commands it gives back.
- New **Notifications** area (off until you turn it on: `/whack notify on`, or the Notifications page): loot you get (icon, name in its quality colour, ×count; the same item within a second joins one line), skill-ups ("Mining 112"), and if you tick them money (with coin icons), currencies, reputation ("+25 Stormwind"), XP, honour, level up, quest progress and "Inventory is full". A minimum loot quality, its own place, motion and font, and a mass loot scrolls calmly instead of piling up. From chat: `/whack loot on`, `/whack rep on`, `/whack loot.quality uncommon`, `/whack notify test`, `/whack reset notify`.
- Chat commands now follow one pattern across all EverlookDB addons: `/whack help` (or `?`) lists them; `get` and `set <setting> <value>`; `/whack off outgoing.enabled`; `search <words>`; `status` and `version`; `/whack reset outgoing` asks first (type it again within 10 seconds); a mistyped command suggests the nearest one. `/whack move`, `lock` and `unlock` work as before.
- The settings window has a search box at the top: type to find any setting.

## v0.2.0 (2026-11-17)

- The options window has the new shared look: sections in a sidebar (Outgoing, Incoming, General), it remembers where you put it, and Whack has an entry under the game's Settings > AddOns that opens it. Every setting works from chat too: `/whack settings` lists them, `/whack outgoing.fontsize 20` sets one. New options: the colour of plain hits for each area, the colour of heals, and the most texts on screen per area (40, as before). `/whack reset outgoing|incoming`, `/whack help`.
- Options window: a proper scroll bar you can grab and drag, or click above or below it to jump a page. The mouse wheel no longer changes sliders, so scrolling down the page never changes a setting by accident (type a number in the box beside a slider for exact values). New Text option: Drop shadow behind the text (on by default, as before); turn it off for sharper numbers with an outline.
- `/whack feedback` and a Feedback button in the options show a link for reporting bugs and ideas.
- Fix: Whack could cause an error about a "secret number" in Blizzard windows (for example when closing the character window). Whack no longer touches Blizzard's pop-up dialogs or its Escape-to-close list. The feedback link now opens in a small Whack window, and Escape still closes the options window.
- Settings window: Escape closes an open dropdown list first, then the window; Escape in a text box puts the old text back; a number typed next to a slider snaps to the slider's steps; a Delete or Reset that asks for a second click no longer forgets it early.
