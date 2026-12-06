# Changelog

## 1.5.1

- Fixed fishing food being counted twice in the Fishing skill total, and being shown as part of the bait bonus when bait was applied

## 1.5.0

- Added Camper's Lure (+60 Fishing) to the bait buttons
- Added more fishing foods to the food button: Filet of Redgill, Spinefin Halibut, Rockscale Cod, Fillet of Frenzy and Loch Frenzy Delight. The button shows the best one in your bags that your level lets you eat

## 1.4.2

- Fixed sound sometimes not playing while another window is in front. Sound in background is now on the whole time a fishing pole is equipped, not just during each cast, and set back to your own setting when you unequip the pole or log out. The config option is renamed "Sound in background"

## 1.4.1

- The Stats list shows at most 7 items, so the window no longer grows down the screen. Scroll through the rest with the mouse wheel or the small scroll bar at its right edge. It's back at the top whenever the window is opened again

## 1.4.0

- Auto loot while fishing: while a fishing pole is equipped, the game's Auto Loot is on or off as chosen in the config, whatever your own Auto Loot setting is. It's set back to your own setting when you unequip the pole or log out. On by default
- Window opacity: a slider in the config sets how see-through the windows' background is, from fully see-through to fully solid. It changes both the main window and the Global stats window
- Fish/hour is now also shown per hour spent fishing. "Fish/hour" still counts the whole session, including time logged out or away, which made it look low over long sessions. The new "Fish/hour fishing" line counts each break between casts as at most 5 minutes, and "Fishing" shows that time. Both are in the advanced stats
- Priests: auto recast Levitate. When Levitate is on with less than 25 seconds left, the fishing hotkey casts it again first, and the next press casts. Off by default; shows in the config from level 34

## 1.3.1

- Auto apply bait skips bait your fishing skill is too low for, and applies the strongest one you can use. Before, the fishing hotkey kept trying to apply such bait and never cast

## 1.3.0

- Auto apply bait: with no bait on the fishing pole, the fishing hotkey applies the strongest bait in your bags first, and the next press casts. On by default; turn it off in the config

## 1.2.1

- The same as 1.2.0, released again because 1.2.0 didn't reach CurseForge's release channel

## 1.2.0

- Fishing hotkey: cast Fishing with a double right-click, with a key of your choice, or not at all. Choose it at the top of the config. With the same key as reel in, one key both casts and reels in
- The config is reordered: casting and reeling in first, then sound and stats, with the Show options on one row

## 1.1.0

- Reel in with right-click while fishing, no need to aim at the bobber. The key can be changed in the config

## 1.0.2

- The fishing skill total now includes all fishing gear and enchants, such as a fishing hat, boots and gloves, not just the fishing pole. The breakdown shows them as "Gear"

## 1.0.1

- Share your fishing skill in chat with the "Share skill" button in the Global stats window, including the breakdown of rank, bait, fishing pole and buffs
- Fixed catches not being recorded when a quick loot addon is used

## 1.0.0 - Initial release

### Fishing
- Boosts the volume while fishing so the bobber splash is easy to hear, with an adjustable volume slider
- Keeps sound playing while alt-tabbed during a cast (optional)
- Double right-click to cast Fishing while a fishing rod is equipped; right-clicking the bobber still loots it
- The window opens automatically when a fishing rod is equipped, and `/fishy` toggles it

### Bait and food
- Shows your total fishing skill, with a breakdown on hover: rank, bait, fishing pole and buffs
- Shows the applied bait's bonus and time left
- Buttons to apply bait and fishing food buffs from your bags with a click
- Shows the time left on your food buff and on other fishing buffs such as Uncommon Fishing

### Stats
- Session stats: catches, share of each item, fish per hour, catch rate and seconds per catch
- History of your latest catches and unsuccessful casts, with an optional graph of when you fish
- Zones panel with the most fished area in each zone
- Global stats window with all-time totals: bait used, catches grouped into fish, treasure and junk, and a loot table for each zone and area
- Share your stats in chat
- Start a new session at any time; global stats are kept

### Customisable
- Show or hide each panel, and turn advanced stats on or off
