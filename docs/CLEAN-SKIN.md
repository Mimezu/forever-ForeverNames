# Clean Forever skin

Theme key `clean`, label "Clean Forever" (All names > Text & tools > Look).
The look of BindCards' Clean Forever theme for Forever Names' own windows:
the settings window, the color picker, the color wheel and the icon picker.
Nameplates are not touched. Legacy (`legacy`) stays the default.

## Tokens (same as BindCards `docs/CLEAN-SKIN.md`)

| Token | Value | Use |
|---|---|---|
| window top / bottom | `#261910` -> `#17100A` | window gradient |
| panel | `#1C130C` | cards |
| well | `#0F0A06` -> `#150E09` | preview strip, choice groups, checkboxes |
| line | `#4A3620` | card and group rims |
| border | `#5A4326` | button and tab rims |
| line strong | `#7A5C2E` | window rim |
| gold | `#F2CC6B` | selection, checks, primary rim, glow |
| bronze | `#6B4A1C` -> `#3F2A10` | picked choice, picked tab, primary button |
| raised | `#2A1D11` | buttons |
| title | `#FFF3D6` | window and page titles |
| text / gold ink / muted / faint | `#F0E2C4` / `#FFE7A6` / `#B8A584` / `#8F7D60` | inks |

## Roles (`CleanSkin.lua`)

| Role | Registered by | Clean look |
|---|---|---|
| window | `OptionsSkin.Frame` | gradient, rim, drop shadow, smooth close (Legacy close hidden) |
| button | `OptionsSkin.Button` | raised plate; pressed: sunk, gold rim; picked: bronze and glow |
| primary | `CleanSkin:Primary` (Done) | bronze, gold rim, gold ink (never a bright gold fill) |
| card | `OptionsModern` cards | panel and thin rim |
| group / cell | `OptionsModern` choices and steppers | inset well; the picked cell bronze with a gold rim |
| tab | `OptionsModern` text tabs | pills; the picked one bronze and gold |
| sidetab | `OptionsWindow` page tabs | raised plate, square icon; picked bronze and gold |
| check | every checkbox | dark box, gold tick and rim when checked |
| well | `OptionsWindow` preview strip | dark inset |

Hover is a rim (and a soft lift) in the HIGHLIGHT layer, so it needs no
OnEnter scripts. Every 9-slice piece is pinned by two anchors to its frame's
edges, never sized. Switching back to Legacy hides every Clean piece and gives
the Legacy textures, frames and inks back as they were.

## Art

`Media\Clean\*.png`, made by `python tools\clean_art.py` (PIL); the shared
pieces are pixel-identical to BindCards' `Assets\Clean\Skin`, plus `check.png`.
`--preview X.png` draws a mock settings window. New or changed PNGs need a
full game restart, not /reload.
