# Forever Names

Names for the players and NPCs you meet in WoW Forever, in Blizzard's own
nameplate font: friendly players, opposite-faction players and service NPCs
with their real subtitles. Enemy mobs keep Blizzard's plates; Forever Names
adds threat, quest marks and target marks on top.

## Install

Put the `ForeverNames` folder in `World of Warcraft\_forever_\Interface\AddOns\`.

## Use

| Command | Does |
|---|---|
| `/fnames` (`/fnn`) | Opens the settings |
| `/fnames hide` | Hides every name and plate; again: back |
| `/fnames enemynames` | Enemy names on or off |
| `/fnames vendor`, `quest`, `interactive`, `hidenpc`, `auto` | Labels the targeted NPC |
| `/fnames compare` | Blizzard's plates, until used again |
| `/fnames native` | Blizzard's distance and fade back |
| `/fnames enemytest` | Friendly players drawn as enemies (not saved) |
| `/fnames debug`, `plate`, `threat`, `names`, `vitals`, `perf`, `blocked` | Diagnostics |

- Pages: Players, Enemies, NPCs, All names. The minimap button and
  Esc > Options > AddOns open them too.
- Keys (All names > Text & tools, or Key Bindings): hide everything, enemy
  names, levels, the window. Tick Hold, or use Shift, Ctrl or Alt alone.
- With Companion Journal: your people's names and icons. With Ten Minute
  Goblin: vendor coins.

## Data

`WTF\Account\<account>\SavedVariables\ForeverNames.lua`. Close the game
before editing it.

## Tests

From the `_forever_` folder:

```
for f in Interface/AddOns/ForeverNames/tests/*.lua; do lua5.1 "$f" | tail -1; done
```

## Latest: 1.25.5

- Fixes: the real version in the window; boss threat never errors;
  `/fnames enemynames` with a Hold key; Hide while fishing applies at once.
- Less work in crowds; shorter labels.

## More

- [Changes](docs/CHANGELOG.md)
