<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/logo-dark.svg">
    <img src="docs/logo/logo-light.svg" alt="Rush of Power" width="620">
  </picture>
</p>

<p align="center">
  <b>A new cold war in a multipolar world.</b><br>
  Strategy for one player · made specifically for Batocera · version 0.3.4 (preview)<br>
  Created by Yiddifliddi
</p>

![The world map, showing spheres of influence](docs/screenshots/map.png)

## About

It is 1 January 2026. The old world order is gone, and three powers are racing to fill
the gap.

Take charge of the **United States**, **China** or **Russia** and spend the next ten
years winning the world over: two hundred countries, each with its own leaders,
economy, friends and grudges. Trade and aid, treaties and arms, quiet influence
campaigns, and a few moves you would rather nobody traced back to you. Your rivals are
doing the same, and they are watching.

Every bold move has a price. Push too hard in the wrong place and a rival will object,
and once a standoff starts, someone has to blink. In Rush of Power, a nuclear war has no
winner.

Rush of Power is made specifically for **Batocera**. It installs as a Port, plays from
the sofa with a controller, and is designed for the TV in your living room.

## Features

- **Three great powers,** each with its own strengths, weaknesses and signature moves.
- **The real world of 2026:** 200 countries with their economies, governments, conflicts
  and alliances (real leaders appear only under light parody names).
- **Many ways to win friends:**
  - trade, aid and loans;
  - treaties and arms;
  - covert operations and grey-zone sabotage;
  - the information war.
- **A living world:** elections, coups, revolutions and regional powers with their own
  agendas.
- **Research:** a skill tree with a signature branch for each power.
- **Brinkmanship:** standoffs on an escalation ladder, credibility, mediators and World
  Tension. Stand firm or back down.
- **Fair scoring:** every power is measured against its own par, so every power can
  win.
- **Built for a TV:** controller-first. It comes with a printed-style briefing manual,
  an in-game How to Play guide, and its own artwork in Batocera's Ports list.

| | | |
|---|---|---|
| ![Title screen](docs/screenshots/title.png) | ![A country dossier](docs/screenshots/dossier.png) | ![The action wheel](docs/screenshots/actions.png) |
| ![Research](docs/screenshots/research.png) | ![A standoff](docs/screenshots/standoff.png) | ![Spheres of influence](docs/screenshots/map.png) |

## Requirements

- **Batocera** on a 64-bit PC (x86_64). It does not run on ARM boards such as the
  Raspberry Pi.
- **Graphics:** OpenGL 3.3 or newer.
- **Controls:** a game controller is recommended. A keyboard and mouse also work.
- **Disk space:** about 80 MB.

It also runs on 64-bit Linux desktops (see below).

## Install on Batocera

1. **Download** `RushOfPower-v0.3.4-batocera.zip` from the [`releases/`](releases/)
   folder and unzip it on your computer. It contains:

   ```
   RushOfPower.sh                       the launcher that appears in Ports
   .data/RushOfPower/                   the game (a hidden folder: its name starts with a dot)
   images/RushOfPower-*.png             logo, icon and screenshot for the Ports list
   manuals/RushOfPower-manual.pdf       the manual, for the Ports list
   ```

   macOS and Linux hide `.data` because its name starts with a dot. Turn on "show hidden
   files" if you can't see it.
2. **Copy all four items** into Batocera's `ports` folder, merging `images` and `manuals`
   if they already exist there:
   - **Windows:** `\\BATOCERA\share\roms\ports\` in File Explorer;
   - **macOS:** Finder > Go > Connect to Server > `smb://batocera/share/roms/ports/`;
   - **Linux:** `smb://batocera/share/roms/ports/`;
   - **on the Batocera machine itself:** `/userdata/roms/ports/`.

   Keep the layout as it is: the launcher at the top of `ports`, and the game in
   `.data/RushOfPower/`. This is the layout Batocera's own wiki recommends for native
   Linux games.
3. **On Batocera:** press **Start** and go to **Game Settings > Update Gamelists**.
4. **Play:** open **Ports** and start **RushOfPower**.

**Artwork:** after the first launch, the entry shows as **Rush of Power** with its logo,
icon, screenshot and manual. To see the artwork straight away, turn on **System Settings
> Frontend Developer Options > Search for Local Art**.

**Your settings** (and saved games, when they arrive) are kept in
`/userdata/roms/ports/.data/RushOfPower/userdata/`.

**Checking the download (optional):** each package in `releases/` has a matching
`.sha256` file:

```bash
sha256sum -c RushOfPower-v0.3.4-batocera.zip.sha256
```

## Run on a Linux desktop

Unzip the package, then run the game from its folder:

```bash
./.data/RushOfPower/RushOfPower.x86_64
```

It opens in a window; **F11** switches to full screen.

## How to play

- **Your goal:** gain the most **Standing** (influence over the world's countries,
  weighted by how much each country matters), measured against your power's par, by
  the end of 2035.
- **Your turn:** every quarter opens with a briefing. Open a country with **A** to read
  its dossier, choose **Act here** to make a move, then press **Start > End quarter**.
- **Standoffs:** some moves provoke a rival. Stand firm or back down, but remember that
  a war means everybody loses.
- **Help:** **How to Play** on the title screen and in the menu explains everything in
  eight short pages. The full **briefing manual** (`RushOfPower-Manual.pdf`) is in the
  package, and in Batocera's Ports list once the artwork is registered.

## Controls

| Action | Controller | Keyboard / mouse |
|---|---|---|
| Move between countries | D-pad | Arrow keys / WASD |
| Free cursor | Left stick | Mouse |
| Pan the map | Right stick | Right- or middle-drag |
| Zoom | LT / RT | + / - (or mouse wheel) |
| Previous / next region | LB / RB | Q / E |
| Open a country's dossier | A | Enter / click |
| Back | B | Esc |
| Whole-world view | X | C / Home |
| Change map view | Y | Tab |
| Diplomacy screen | Select | G |
| Menu (End quarter, Advisors, Research, How to play) | Start | P |
| Quit | Hotkey (Select) + Start | Alt+F4 |
| Full screen on/off (desktop) | - | F11 |

On the other screens, LB / RB switch tabs or pages, the D-pad chooses, **A** confirms
and **B** goes back.

## Troubleshooting

- **Rush of Power doesn't appear in Ports:**
  - check that `RushOfPower.sh` sits directly in `ports`, not in a subfolder;
  - then run **Update Gamelists** again.
- **It doesn't start:** Batocera writes the reason to two log files. Open them from your
  computer:
  - `\\BATOCERA\share\system\logs\es_launch_stderr.log`
  - `\\BATOCERA\share\system\logs\es_launch_stdout.log`
- **The game is in the wrong place:** check that `.data/RushOfPower/` contains
  `RushOfPower.x86_64` (about 74 MB).
- **Quitting:** press **Hotkey (Select) + Start** at any time, or choose **Quit to
  Batocera** from the title screen or the menu.

## Known limitations (preview)

- **No saved games yet:** a game (40 quarters) has to be played in one sitting. Saves
  arrive in version 0.4.0.
- **No sound or music yet.**
- **The map doesn't spin** east to west yet.
- **The advisors** have no portraits yet.
- **The data:** the 2026 political data was compiled from public sources and may contain
  mistakes. Corrections are welcome.

## Version history

- **0.3.4:** the first public release: licence, credits and a clean repository.
- **0.3.3:** preparing the public release: new README, release notes and package
  checksums.
- **0.3.2:** the game's logo; artwork and manual in Batocera's Ports list.
- **0.3.1:** the briefing manual, the How to Play guide, and the nuclear-war ending.
- **0.3.0:** standoffs and escalation, credibility, mediation and World Tension.
- **0.2.13:** regional powers back rebels and governments on their own.
- **0.2.12:** warning signs of disinformation; rivals defend and retaliate.
- **0.2.11:** cyber defence fix.
- **0.2.10:** smarter covert play by the computer; Russia stays competitive to the end.
- **0.2.9:** signature moves with recharge times.
- **0.2.8:** the research skill tree; regional drone and cyber capabilities.
- **0.2.7:** power profiles and trade wars.
- **0.2.6:** coups and revolutions rebalanced.
- **0.2.5:** the information war: fake news, counter-disinformation and espionage.
- **0.2.4:** rivals' covert moves; scoring re-measured.
- **0.2.3:** the grey zone, the covert fund, trade wars and the advisory board.
- **0.2.2:** balance fixes.
- **0.2.1:** a self-play testing tool.
- **0.2.0:** the first playable version: a full ten-year game.
- **0.1.0:** the first build: the world map, controller navigation and the Batocera
  launcher.

**Full details:**
- **What changed in each version, and why:** [docs/DEVLOG.md](docs/DEVLOG.md).
- **Building the game yourself:** [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).
- **The game design:** [docs/DESIGN.md](docs/DESIGN.md).

## Credits and licences

- **Map data:** [Natural Earth](https://www.naturalearthdata.com/) v5.1.2. Public domain.
- **Economic data:** World Bank World Development Indicators, used under CC BY 4.0 (see
  `licenses/WORLD_BANK.txt`).
- **Political starting data:** compiled for this game from public sources as of
  1 January 2026.
  - **Leaders:** real leaders appear only under light parody names.
  - **Events:** everything that happens in the game is simulated. It is not a prediction,
    and not a claim about real people.
- **Engine:** [Godot Engine](https://godotengine.org/) 4.7.1, MIT licence (see
  `licenses/GODOT_LICENSE.txt` and `licenses/GODOT_COPYRIGHT.txt`).
- **Map projection:** Equal Earth (Šavrič, Patterson and Jenny, 2018).
- **Fonts:** JetBrains Mono (Apache 2.0, `licenses/JETBRAINS_MONO_LICENSE.txt`), plus
  Caladea (Apache 2.0) and Inter (SIL Open Font Licence) in the manual and the logo.
- **Original work:** Rush of Power is inspired by the influence-and-brinkmanship
  strategy games of the 1980s. Its design, art, text and data are its own.
- **Created by** Yiddifliddi.

## Licence

Rush of Power is **free to play**. © 2026 Yiddifliddi.

- **The source code** is free software under the **GNU GPL, version 3 or later** (see
  [`COPYING`](COPYING)).
- **Everything else** (the name, logo, artwork, manual, text and data) is **all rights
  reserved**. You may download and play the game, and share the unmodified package for
  free.

The full terms are in [`LICENSE.md`](LICENSE.md). Third-party material keeps its own
licence (see `licenses/`).
