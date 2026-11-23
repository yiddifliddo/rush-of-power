# Rush of Power - development guide

How to build, test and work on Rush of Power. Players only need the main
[README](../README.md). The game's full design is in [DESIGN.md](DESIGN.md), and the
detailed history of every version is in [DEVLOG.md](DEVLOG.md).

## Building from source

You need Linux, `python3`, `zip` and internet access to GitHub.

```bash
tools/build_linux.sh
```

The script:

1. downloads Godot 4.7.1 and only the Linux export template (about 100 MB rather than
   1.3 GB), using `tools/fetch_godot.py`;
2. rebuilds the map from Natural Earth (`tools/build_map.py`);
3. runs the automated checks;
4. exports the game;
5. packages `build/RushOfPower-v<version>-batocera.zip`.

If you already have Godot 4.7.1 with its Linux template installed, point the script at
it with `GODOT=/path/to/godot tools/build_linux.sh`.

### The manual

The manual's source is `docs/manual/MANUAL.md`. The action and research tables are
generated from the game's rules, so the manual never drifts from the game. To rebuild
`docs/manual/RushOfPower-Manual.pdf` you need pandoc, Node with Playwright (Chromium),
and Python with pypdf:

```bash
GODOT=/path/to/godot python3 tools/build_manual.py
```

### The logo

```bash
python3 tools/logo/make_logo.py          # the chosen logo, its PNGs and the Batocera artwork (needs fontTools, node + Playwright)
python3 tools/logo/make_logo_drafts.py                                            # the three drafts (needs fontTools)
node tools/logo/render_png.js "$PWD/docs/logo/drafts/1-radar.svg" docs/logo/drafts/1-radar.png   # PNG preview
```

### Tests

```bash
godot --headless --path game --script res://tests/run_checks.gd   # map data and navigation checks
godot --headless --path game --script res://tests/sim_checks.gd   # simulation checks
godot --headless --path game --script res://tests/balance_stats.gd -- 8   # averages over 8 AI-only games
godot --headless --path game --script res://tests/style_test.gd -- 2 6    # Russia plays misinformation for 6 games vs normal play
python3 tools/mechanics_sim.py                                    # relationship formula test bench
```

To watch a whole game play itself, run the self-play report tool. All three powers are
played by the game's AI, through the real screens. It writes `report.json` with every
move and event each quarter, plus screenshots of the start, middle and end maps and of
the results screen:

```bash
godot --path game -- --autoplay=/tmp/rop-report --power=0 --seed=2026
```

`run_checks.gd` verifies that:

- 200 countries load;
- every country outline can be drawn;
- clicks land on the right country (including enclaves such as Lesotho and tiny states
  such as Singapore);
- the D-pad moves sensibly (USA up to Canada, Egypt left to Libya and so on);
- every country can be reached with the D-pad alone;
- each region frames properly on screen.

`sim_checks.gd` verifies that:

- the game's formulas give exactly the same results as `tools/mechanics_sim.py`;
- the starting budgets match the design;
- a world left alone stays stable;
- a full 10-year game with three computer-run powers completes with valid values;
- turns are fast (under 0.4 s each; about 0.1 s on the build machine);
- the advisory board gives three advisors, each with a suggestion;
- covert funds stay between 0 and 20, and trade wars hit budgets;
- the great powers are only targeted by trade wars, hacking and cyber theft;
- grey-zone events happen, and few countries stay close to two rival powers at once;
- standoffs work as designed (v0.3.0):
  - who objects, and that moves on a power's own soil start none;
  - the computer backs down where it cares little and never chooses war;
  - the costs of backing down, and credibility;
  - mediation and its consent;
  - war at a strategic alert, and accidents only with you;
  - World Tension;
  - the computer objects to your troops, and you get one challenge a quarter.

---

## Releasing a version

1. **Bump the version** in `VERSION`, `game/project.godot`, `game/scripts/main.gd`
   (`VERSION`), `batocera/RushOfPower.sh` (the header and `VERSION`) and the header of
   `tools/build_linux.sh`.
2. **Rebuild the manual** if anything in it changed:

   ```bash
   GODOT=/path/to/godot python3 tools/build_manual.py
   ```
3. **Build the package:**

   ```bash
   tools/build_linux.sh
   ```

   This writes `build/RushOfPower-v<version>-batocera.zip` and its `.sha256`.
4. **Publish the package:** copy both files into `releases/`.
5. **Write the release notes** as `docs/RELEASE_NOTES_v<version>.md`.
6. **Update the docs:** the version history in `README.md`, and an entry at the top of
   `docs/DEVLOG.md`.

## Project layout

```
game/                 Godot 4.7 project
  project.godot         settings (1920x1080, scales to any screen; OpenGL 3.3 "Compatibility" renderer)
  export_presets.cfg    Linux x86_64 export (single file, map data embedded)
  scenes/main.tscn      entry scene
  scripts/
    main.gd             flow: title -> map -> pause
    game_input.gd       controller/keyboard/mouse bindings, Select+Start quit (autoload "GameInput")
    map_data.gd         loads the map; hit-testing, D-pad neighbour search, regions
    world_map.gd        draws the map, camera, cursor, selection, map views, labels
    hud.gd              top bar, country panel, legend, button hints, notices
    title_screen.gd     title screen
    pause_menu.gd       pause menu
    ui_theme.gd         colours, fonts, button styles
    sim/rules.gd        every formula and the action list (matches docs/DESIGN.md)
    sim/game_state.gd   the world on 1 Jan 2026 and the quarterly turn
    sim/ai.gd           rival powers' decisions
    sim/standoffs.gd    standoffs: who objects, the ladder, the computer's choices, mediation, war
  assets/logo/          the logo for the title screen (generated by tools/logo/make_logo.py)
    ui/                 power select, dossier, action wheel, briefing, diplomacy, advisory board, research, standoff,
                        how to play, war ending, results
  data/world.json       generated map (do not edit by hand; rebuild with tools/build_map.py)
  data/countries_2026.json  generated starting data (rebuild with tools/build_countries.py)
data_src/               source data: World Bank figures, politics_2026.json, leaders_2026.json, cyber_2026.json, capabilities_2026.json
  tests/                headless checks and the screenshot tour (not shipped in builds)
batocera/RushOfPower.sh Batocera Ports launcher (also registers the artwork and manual, v0.3.2)
batocera/media/         Batocera artwork: RushOfPower-image.png, -thumb.png, -marquee.png
tools/                  build_map.py, build_countries.py, fetch_godot.py, build_linux.sh, mechanics_sim.py
docs/DESIGN.md          full game design: mechanics, formulas, weights, screens, roadmap
docs/RESEARCH.md        sourced background research (Middle East, Africa, Latin America, resources)
docs/manual/            the manual: MANUAL.md (source), manual.css, template.html, RushOfPower-Manual.pdf
docs/logo/              the logo (logo-dark.svg, logo-light.svg, icon.svg); drafts/ holds the three drafts
game/fonts/             JetBrains Mono Bold (teletype text in the war ending)
licenses/               third-party licences shipped with the game
VERSION                 current version number
LICENSE.md, COPYING     the licence: GPL-3.0 for the source code, all rights reserved for the rest
README.md               the public README (players)
docs/DEVELOPMENT.md     this guide; docs/DEVLOG.md the detailed history of every version
docs/RELEASE_NOTES_*.md release notes for each public release
docs/screenshots/       screenshots used in the README
releases/               the ready-to-install Batocera package for the current version
```

---

## Known limitations (detailed)

- **Batocera artwork not tested on a real Batocera yet:**
  - **Tested here:** the registration was checked against a stand-in for
    EmulationStation's service. It sends one valid entry, never delays the game, and
    retries at the next launch if the service doesn't answer.
  - **Please check:** that the logo, icon, screenshot and manual show in the Ports list
    after the first launch.

- **Standoffs between computer powers are rare:**
  - **How often:** about one every three games.
  - **How they end:** they read each other perfectly, so the side that would lose backs
    down at the quiet word, out of sight.
  - **What you see:** most standoffs involve you.
- **Advisors:** no portraits yet. In a standoff their read of the rival is exact;
  difficulty settings (v0.5.0) will make it less reliable.
- **Rival AIs see everything:** hidden moves and espionage limit only you and your
  advisors. The computer-run powers still know every operation.
- **US grey zone:** the computer-run US runs information campaigns and
  counter-disinformation, but rarely grey-zone operations.
- **Rival AIs see everything:** warning signs and espionage limit only you. The
  computer powers react to warning signs, but still value moves knowing every
  operation.
- **An all-out misinformation strategy loses:** in tests it cost the attacker more than
  its target, and the third power won (section 15e).
- **Signature branches are uneven:** China's signature moves are the strongest, and the
  computer-run Russia reaches its third one (the expeditionary corps) only in late 2034.
  The pars account for this.
- **New actions and the AI:** the computer researches export controls and uses them.
  It also researches mediation and regime protection, but rarely uses them, because its
  budget goes to higher-value moves. They are mainly tools for you.
- **No short game:** the 20-turn short game is not planned yet.
- **Not yet modelled:** resources affect strategic weight but not prices, and there are
  no chokepoint events (v0.4.0). Hedging and proxies come later.
- **Existing backing:** foreign backing that existed on 1 January 2026 is fixed. Only
  your new actions can be changed.
- **No saves yet:** a game has to be finished in one sitting. "Continue" arrives in
  v0.4.0.
- **No sound yet.**
- **Flat map:** it doesn't spin yet (planned for v0.4.0).
- **Data checks:** the political data and the research were compiled from public
  sources and search summaries. Spot-checks are welcome; the open points are in
  `docs/DESIGN.md` section 15a and in the data file notes.

