# [REP+] reHUD [Forked]
Fork of [reHUD](https://steamcommunity.com/sharedfiles/filedetails/?id=1906405707) by wofsauge updated to Repentance+. Obviously use only one of two.

Adds a more customizable smaller version of the "Extra HUD", which displays the gametime and a list of collected items on the screen.

## What this fork changes
- **Runs on Repentance+**. The original targets Afterbirth+.
- **Settings through [Yet Another Mod Config Menu](https://steamcommunity.com/sharedfiles/filedetails/?id=3844329336)** ([Mod Config Menu Impure](https://steamcommunity.com/sharedfiles/filedetails/?id=3701683951) and [Mod Config Menu Pure](https://steamcommunity.com/sharedfiles/filedetails/?id=2681875787) work too; enable only one), saved in reHUD's own save.
- **Follows the HUD Offset option.**
- **Shows as many items as fit on screen**, newest first, grouped by floor.
- **Repentance floor names, in every game language**: Russian, Japanese, Korean and Chinese floor names no longer show up blank.
- **New filters**: active items, and temporary items (Lemegeton wisps, Zodiac, 3 Dollar Bill), which are marked with a small clock.
- **One icon per copy**: an item held twice (picked up twice, owned plus a character's innate copy like Cain's Lucky Foot, owned plus a Lemegeton wisp) shows twice. Each wisp, Zodiac or 3 Dollar Bill copy gets its own clock; when a copy goes, the oldest icon of that kind leaves.
- **Timer** shows hundredths of a second.
- **Move the timer and the item list** (floor names move with it): Timer X/Y offset shift the timer; Items X/Y show and set the item list's anchor point, in screen pixels, and Flow picks which way it grows (top to bottom, bottom to top, left to right, right to left). The Timer preset and Items preset rows (Top right, Bottom left for the items) show "Custom" once you change any of these, until you pick a preset again. Settings are split into General, Timer and Items tabs.
- **Co-op and Jacob and Esau**: lists every character's items, grouped by player within each floor and marked with a character number when there is more than one; Jacob and Esau share one number as 1a and 1b, and so do Tainted Lazarus and Dead Tainted Lazarus. Items of players who leave stay hidden unless **Show items of players who left** is on.

## Features of original
- **Display your last collected items on the screen**. over 100 of them instead of the last 10 in the normal game.
- **Customize the display**: Position (Right, Bottom), Amount of Coloumns, Size, Transparency,..
- **Display a more accurate ingame Timer!** Precise up to milliseconds ;)
- **Filter your items**. Display Passives or only Familiars.
- **Sort your items**. Order them by the floor they are collected on.

## Support
Bugs, questions, ideas: [Discord](https://discord.gg/5KvKaUpsvR)

## Special Thanks
- wofsauge for the original reHUD!
- Piber for the Mod config menu!
- Skojanza for helping bugfix the original mod
- _Kilburn for the screen-size helper in the original mod

<details>
<summary>Original description (Afterbirth+)</summary>

Adds a more customizable smaller version of the "Extra Hud", which displays the gametime and a list of collected items on the screen.

### Features
- **Display your last collected items on the screen**. over 100 of them instead of the last 10 in the normal game
- **Customize the display**: Position (Right, Bottom), Amount of Coloumns, Size, Transparency,... (Requires [Mod Config Menu](https://steamcommunity.com/sharedfiles/filedetails/?id=1603631350)!)
- **Display a more accurate ingame Timer!** Precise up to milliseconds ;)
- **Filter your items**. Display Passives or only Familiars.
- **Sort your items**. Order them by the floor they are collected on.

**Disable "Extra HUD" in the Options menu when using this mod**

**You need ["Mod config Menu"](https://steamcommunity.com/sharedfiles/filedetails/?id=1603631350) to customize this mod!**

**This mod does *not* disable achievements!**

#### Special Thanks
to Piber for the Mod config menu!
to Skojanza for helping me bugfix this mod
</details>
