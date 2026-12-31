# TFMGE 1.0.3

1v1 duels for Project Rediscovered 1.6.6, in the style of MGE from Team Fortress 2. You fight on ten closed-off spots of SYS$HORIZON, and every round both players get the same random class, gun and specialization.

## Download and update

**[Download the newest version](../../releases/latest)**: take the `TFMGE-....zip` file under Assets.

To update, close the game and the server, delete the old `TFMGE` folder in `<game folder>\Discovery\Mods`, and copy
in the new one. Do not copy over the old one: leftover files make the game reject the mod. Your settings are kept.
To hear about new versions, choose Watch > Custom > Releases at the top of this page.

## Install

The host and every player need the same version.

1. Close the game and any running server.
2. Copy `Mods/TFMGE` into `<game folder>\Discovery\Mods\`. Do not change files inside it: the game rejects a changed mod.
3. In the launcher, check that TFMGE is on in the Mods tab.

Players who do not have it can also join first: the game then shows "Server Mods Required" and offers **Download & Join**.

## Start a server

1. In the server settings, choose the **preset** `TFMGE (SYS$HORIZON)`. It is in the preset list, not in the map list.
2. Start the server and leave the launcher open: closing it stops the server.
3. In the game, open the Servers tab and join. On your own PC the address is `127.0.0.1` with the port the server shows.

From a command line, in the folder with the launcher:

    .\RediscoveredLauncher-0.5.1.exe --server --game-dir "<game folder>" --preset tfmge --port 7777

Add `--public` to show it in the server browser, and `--hostname "My duels"` to name it. Up to 12 players can join.

## How it works

- Anybody without an opponent gets one as soon as somebody else is free. Until then you can walk around your spot.
- Every round starts with a new class, gun and specialization, always the same for both. Nobody can be hurt in the first 2 seconds.
- After 90 seconds, whoever has more of their health left wins the round.
- The first to win 5 rounds wins the match. If somebody is waiting, the winner stays and plays them next. If not, the two of you play again at another spot.
- Leaving a spot is not possible: stairs, windows, ladders and other ways out are closed. You can climb and vault whatever stands inside.
- Nothing can be destroyed except the glass in doors and some low windows. It is whole again for the next match.

| Key | What it does |
|---|---|
| F2 | Previous free spot |
| F3 | Next free spot |

Your opponent comes along, and the score stays.

The panel in the top left corner shows the score, the gun, and whether your opponent plays on a controller or on mouse and keyboard (MNK).

The spots: Blue Room, Roof Garden, Red Hall, Museum, Orange Office, Terrace, Green Room, Ladder Room, Big Office and Alley.

Left out are shotguns, the MGL32, the minigun, the flamethrower, bows, throwing knives and melee weapons, and specializations that open walls, leave things behind or do nothing in a duel.

## Hits

The server checks every hit against where it thinks the target was. The game's own limits drop hits on fast players that were good on the shooter's screen, so TFMGE makes them wider, the same way as TFDuels. The server log shows every 10 seconds how many hits were seen and how many counted (`[TFMGE] Hits by`).

## Walking while aiming

Rediscovered 1.6.6 does not slow you down while you aim with most of the guns: the server never learns that you are aiming. TFMGE fixes that, so every gun with an aim button walks at the speed of its class: Light 2.5 m/s, Medium 2.0 m/s, Heavy 1.8 m/s and 1.38 m/s with the M134. The Heavy values are those of the real game since update 12.7.0; Rediscovered still has 1.5 m/s. Only this mode changes; other modes stay as they are.

## Settings (host)

In the launcher's Mods tab, under Settings for TFMGE:

| Setting | Normally | What it does |
|---|---|---|
| Rounds to win | 5 | 1 to 20 |
| Specializations | on | Both players also get the same random specialization |
| Gadgets | off | Both players also get the same three random gadgets |

## Optional: your own sights (TFDuelsSights)

Without it you only see your own sights on the class you last selected in the game. With it, every gun gets the sights, skins and charms from your own contestant of that class. Only the host needs it. Players set their sights in the game's own loadout menu, on a Light, a Medium and a Heavy contestant.

1. Close the game and the server, and copy `Optional/TFDuelsSights` into `<game folder>\Discovery\Mods\`. If you have it from TFDuels or TFPractice, replace it: TFMGE needs version 1.1.1, and that one works for all three.
2. **Before you start the server**, press **Trust** for TFDuelsSights in the launcher's Mods tab. The server does not start while the mod is on but not trusted.

A trusted mod can do anything your user account can do. It needs this because contestants are account data. Read its one short script first: `Script/TFDuelsSights.as`. TFMGE works without it.

## Update or remove

To update, close the game and the server and replace the whole `TFMGE` folder. To remove it, delete the folder.

## Source

`Source/TFMGE` and `Source/TFDuelsSights` are what the mods are built from. You do not need them to play. The scripts are
AngelScript (`.as`). To build, close the game and the server and run this in the game folder, which has the mod kit in `Authoring`:

    .\Authoring\Tools\Build-Mod.ps1 <path>\Source\TFMGE\mod.json -Install

After building TFDuelsSights, copy its `capabilities.json` into the built mod folder; the build does not do that.

The `make_` scripts and `ui` generate files in `Assets` and some of the scripts. Run them from the `Source` folder.
