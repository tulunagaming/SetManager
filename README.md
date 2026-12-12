# Set Manager

Presets of gear, specialization and talent loadout for Mythic+ keys and raid bosses – equipped with one click.
Optionally, a small Windows app reads your own combat log and shows which preset did the most damage where.

## What it does

* **Presets:** drag items from your bags onto the 16 slots or take over what you are wearing, pick one of your saved talent
  loadouts, done. A preset belongs to a key or to a raid boss.
* **Equip with one click:** outside of combat. If the preset needs another specialization, the first click switches the
  specialization, the second one equips talents and gear (Blizzard only allows one change per click).
* **Lock:** lock the combination you decided on. A locked preset cannot be changed by accident; if an item changes, Set Manager
  asks before anything is overwritten.
* **Reminder when entering a dungeon:** if you enter with a different set than the one chosen for this key, a small bar
  offers to equip it.
* **One set per specialization:** tick the box and every specialization gets exactly one set – your sets per key stay saved
  and come back when you untick it.
* **Raid bosses:** all raids of the current season, taken from the Adventure Guide.
  The entry "General" holds sets that belong to no boss, for example for trash; the key list has the same entry
  for sets that belong to no dungeon.

## DPS tab (optional, needs the Set Manager app)

* For every key all levels below each other, for raid bosses the difficulties (Mythic, Heroic, Normal, LFR).
* On top of each level the benchmark – the preset chosen for this key – and below every other combination you ran, with its
  best result, the difference in percent and the number of runs. Only the same key and level are compared.
* Pick any key or boss at the top without changing your current set.

### The Set Manager app (Windows)

Addons cannot read files, and the damage is only in the combat log. The app does exactly that, on your own PC:

* reads only the combat log folder (including the archive folders of Warcraft Logs/Archon and Raider.IO) and the Set Manager settings,
* writes only to the Set Manager data folder in your AddOns directory,
* sends nothing – no account, no server, no statistics,
* shows itself as an icon in the notification area, where you can close it.

Windows warns on the first start because the app is not signed. The source code is public in this repository and the app is
built from exactly this code by GitHub Actions, with a SHA-256 checksum for every release. If you do not trust it, just leave it
out – the addon works without it, only without damage values. The app is Windows-only for now; the addon works everywhere.

Download: `SetManager.exe` with its checksum and the license texts is attached to every release on the
[Releases page](https://github.com/tulunagaming/SetManager/releases).

## Performance & stability

* No updates during combat: 1000 events in combat → 0 updates.
* No OnUpdate handler and no permanent timer; short timers only while equipping.
* Protected actions (equipping, switching talents) only from a click and never in combat or in a running key.
* No slash commands; settings under Options → AddOns → Set Manager.
* 715 automated checks, each new check tested against a deliberately broken version.

## Feedback

Bugs and ideas: [Issues](https://github.com/tulunagaming/SetManager/issues). The window has a "Copy error report" button that collects version, game build and the last
Set Manager errors – nothing is sent automatically.

Set Manager is made by Tuluna, who also made [RealStats](https://www.curseforge.com/wow/addons/realstats) and
[KeyBar](https://www.curseforge.com/wow/addons/keybar).

## License

MIT, see [LICENSE](LICENSE). The app bundles third-party components; their licenses are listed in
[app/LIZENZEN.md](app/LIZENZEN.md) and [app/lizenzen](app/lizenzen).
