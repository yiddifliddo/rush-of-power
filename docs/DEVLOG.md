# Rush of Power - development log

The detailed record of every version: what changed, why, how it was tuned and tested.
A one-line summary of each version is in the main [README](../README.md).


## v0.3.4 (the first public release: licence, credits, clean repository)

Yiddifliddi's decisions for the public release:

- **Licence:** free to play.
  - **The source code** (game scripts and scenes, tools, the Batocera launcher) is GPL-3.0
    or later. The full text is in `COPYING`.
  - **Everything else** (name, logo, artwork, manual, text, data) is © 2026 Yiddifliddi,
    all rights reserved, free to play and to share unmodified at no charge. The terms are
    in `LICENSE.md`.
  - **The package** now includes `LICENSE.md` and `COPYING`.
- **Credit:** "Created by Yiddifliddi" in the README and the manual. The design notes
  and this log use the same name.
- **The original 1980s game files:** the reference game and its two manuals are deleted
  from the repository.
- **Clean history:** `main` is published as a fresh history. It starts from this
  version, with no earlier development commits and no reference files.
- **`releases/`** holds only the current package and its checksum.

**Version 0.3.4:** in `VERSION`, `game/project.godot`, the title screen, the launcher, the
manual and the build script.

## v0.3.3 (preparing the public release)

Requested:
- a proper README;
- the project made ready for a public release;
- no leftover development-tool references in the game, the package or the repository
  files.

**Checked**

- **No leftover references:** the repository files, the package (game, README, manual,
  licences, artwork) and the manual's metadata all came back clean.
- **Package contents:** it ships no development or test code (the export excludes
  `tests/`), and the game file contains no local paths.

**New**

- **`README.md` rewritten for players:** what the game is, features, screenshots,
  requirements, installing on Batocera, running on a Linux desktop, how to play,
  controls, troubleshooting, known limitations, a one-line version history, and credits
  and licences.
- **`docs/DEVELOPMENT.md`:** building, the manual and logo tools, tests, the project
  layout, the detailed known limitations, and a "Releasing a version" checklist. These
  sections moved out of the README.
- **`docs/DEVLOG.md`:** this detailed history, moved out of the README unchanged.
- **Release notes,** ready to paste into a release page.
- **`docs/screenshots/`:** six screenshots for the README.
- **Checksums:** `tools/build_linux.sh` writes a `.sha256` file next to the package.

## v0.3.2 (the logo; Batocera artwork and manual)

You chose logo 2, the Escalation ladder, after seeing all three drafts in use (on the
title screen, the manual cover, a Batocera-style list, and at icon sizes). You also chose
to have the launcher register the artwork.

**Research.** I read Batocera's source code
(`batocera-linux/batocera.linux` and `batocera-emulationstation`) to find how Ports get
artwork:

- **Where Ports live:** `/userdata/roms/ports`, which shows `.sh` and `.squashfs` files.
- **Artwork must be named in the game list:** `<image>`, `<thumbnail>`, `<marquee>`,
  `<manual>`. Files found by name alone are used only if "Search for local art" is on,
  and that is off by default.
- **How Batocera's own tools do it:** its Steam and Flatpak tools add entries through
  EmulationStation's local service, `127.0.0.1:1234/addgames/<system>`, which adds or
  updates entries and refreshes the list.
- **File names:** `images/<name>-image.png`, `-thumb.png`, `-marquee.png` and
  `manuals/<name>-manual.pdf`.

**New**

- **The logo:**
  - six rising steps, the escalation ladder, with the last one red;
  - "RUSH" in heavy condensed letters;
  - "OF POWER" reversed out of a red bar;
  - "GEOPOLITICS ON THE BRINK" underneath.

  The files are in `docs/logo/`: `logo-dark.svg` (cream and red, for dark backgrounds),
  `logo-light.svg` (ink and red, for paper) and `icon.svg`. They are drawn by
  `tools/logo/make_logo.py`.
- **Title screen:** the logo replaces the old text title.
- **Manual cover:** the logo replaces the red band and title. The manual is rebuilt for
  v0.3.2.
- **Batocera artwork:** the package has new `images/` and `manuals/` folders:
  - the logo as a banner (`RushOfPower-marquee.png`, 1200 x 420);
  - the icon (`RushOfPower-thumb.png`, 512 x 512);
  - a screenshot of the map (`RushOfPower-image.png`, 1280 x 720);
  - the manual (`RushOfPower-manual.pdf`).
- **The launcher registers them:** on the first start of each version, it sends this
  game's entry to EmulationStation's local service, in the background:
  - the name "Rush of Power", a description, the genre, players and release date;
  - the artwork and the manual it finds.

  It gives up after 5 seconds and tries again at the next launch if the service doesn't
  answer. Only this game's entry is touched.

**Tests:**

- **Launcher:**
  - with a stand-in for EmulationStation's service, one entry is sent;
  - the XML is valid;
  - the game starts within about 0.01 s;
  - a second launch sends nothing;
  - with no service, the game still starts at once and no marker is written.
- **Checks:** `sim_checks.gd` (48 checks) and the 25 map checks pass.
- **Screenshot tour:** shows the new title screen.

**Version 0.3.2:** in `VERSION`, `game/project.godot`, the title screen, the launcher
and the script headers.

## v0.3.1 (manual, How to play, dramatic war ending, logo drafts)

You agreed to choices 1-5 from v0.3.0. Your other answers:

- **Manual:** both a printable manual and an in-game guide.
- **Logo:** Cold War retro, drawn here as vectors rather than with Canva, then used on
  the title screen and in Batocera.
- **War ending:** more drama.

**New**

- **The briefing manual** (`docs/manual/RushOfPower-Manual.pdf`, 25 A5 pages, also in
  the package). Its look is a Cold War briefing book on cream paper, with a stamped
  cover. The chapters:
  1. The world in 2026
  2. Quick start
  3. Controls
  4. The screens
  5. How influence works
  6. Actions
  7. The shadow war
  8. Research and signature moves
  9. Standoffs and brinkmanship
  10. The three powers
  11. Strategy notes
  12. Appendix

  The action, research and par tables are generated from the game's rules
  (`tools/build_manual.py`), so they stay correct as the rules change.
- **How to Play** on the title screen and in the menu. It covers the same ground as the
  manual in eight short pages:
  1. The goal
  2. The map
  3. Your turn
  4. How countries feel
  5. The shadow war
  6. Research
  7. Standoffs
  8. Winning
- **The war ending:** a nuclear war now plays out over the world map (about 12
  seconds; A or B skips ahead):
  1. **Alert:** a pulsing red alert, and an amber teletype: "FLASH FLASH FLASH ...
     STANDOFF OVER PAKISTAN HAS FAILED ... LAUNCHES DETECTED ... ALL STRATEGIC FORCES
     RELEASED".
  2. **Launches:** missile tracks arc between the two sides' homelands and their
     closest allies.
  3. **Impacts:** flashes and shock rings, with a running count of confirmed impacts.
  4. **Ash:** the map drains to grey, leaving only glowing embers.
  5. **The verdict:** "NUCLEAR WAR. Nobody wins.", with what happened, how many targets
     were struck in how many countries, and what was lost. Then back to the title.
- **Three logo drafts** in `docs/logo/drafts/` (SVG, with PNG previews):
  1. **Radar globe:** a green phosphor radar console with a wireframe globe, a sweep and
     three blips in the powers' colours, and the name in a vector stroke alphabet
     drawn for the game.
  2. **Escalation ladder:** a propaganda-poster style in cream, black and red, with six
     rising steps (the last one red), sunburst rays, and "OF POWER" reversed out of a
     red bar.
  3. **Tension gauge:** an olive instrument plate with screws, engraved lettering, and
     a World Tension dial as the "O" in POWER, its needle in the red zone.

**Other changes**

- **Title screen:** a How to Play button; the version line now says what v0.4.0 brings.
- **Font:** JetBrains Mono Bold is bundled for the teletype, with its Apache 2.0
  licence in `licenses/`.
- **Results screen:** shows only the end-of-decade results now; the war has its own
  ending (`ui/war_ending.gd`).
- **No rule changes:** the pars stay US +6, China +29, Russia -3.

**Tests:**

- `sim_checks.gd` (48 checks) and the 25 map checks all pass.
- The screenshot tour adds How to Play and four moments of the war ending.

**Version 0.3.1:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

## v0.3.0 (standoffs, credibility, mediation and World Tension)

You agreed to the v0.2.12 points and asked for v0.3.0: standoffs and escalation,
credibility and World Tension (design section 6).

**New**

- **Standoffs:**
  - **Rivals object:** before a quarter ends, a rival that cares about a country may
    object to your new provocative move there. The Standoff screen then opens.
  - **You object:** you can challenge one rival move a quarter, from the dossier's new
    **Challenge** row.
  - **The ladder** runs 1 Quiet word, 2 Public objection, 3 Sanctions threat, 4 Forces
    on alert, 5 Strategic alert, 6 War. Backing down costs 0 / 25 / 50 / 75 / 100% of
    the Standing at risk (5 + the country's weight).
  - **Public standoffs** tilt the world towards the winner.
- **The Standoff screen:**
  - the ladder, what is at risk and what backing down would cost you now;
  - both sides' credibility, World Tension and the accident risk;
  - the rival's message ("Beijing considers this a serious provocation.");
  - your advisors' read: Defence on what the rival will do next, with a confidence
    figure, and Diplomacy on mediation;
  - war needs a second press, and the cursor starts on Back down at a strategic alert.
- **Credibility** (0-100, starts at 60): +3 for winning at step 3 or above, +5 for
  standing firm for a treaty partner, -10 for backing down once public (-15 for
  abandoning a defence-pact ally).
- **Mediation:** from step 3, a regional mediator may offer a compromise. The move is
  scaled back one level, both sides pay 30%, and World Tension falls by 10. If you
  accept, the computer agrees unless it is too determined. If the computer accepts, you
  decide.
- **World Tension** (0-100, starts at 25):
  - shown in the top bar and on the Diplomacy screen;
  - troops +5, border clashes +8, coups +2, revolutions +4, each standoff step above
    2 +3;
  - falls 4 a quarter down to a floor of 10;
  - makes coups up to 50% more likely, raises the accident risk, and brings mediators
    in more often.
- **War:** standing firm at a strategic alert, or an accident there (2% + World Tension
  / 10 per exchange), starts a nuclear war. The game ends at once on a "Nuclear war.
  Nobody wins." screen.
- **The computer's rules:**
  - **When it objects:** only when it cares enough, and only when it expects to
    prevail.
  - **How it judges you:** by your stake in the country and your credibility, since it
    can't read your mind.
  - **Calling your bluff:** at Forces on alert it may go to a strategic alert when its
    interest is strong.
  - **No war by choice:** it never chooses war.
  - **Avoiding standoffs:** it skips provocative moves where it would be challenged and
    lose.
- **Other changes:**
  - Diplomacy lists credibility, World Tension and the last two standoffs.
  - The briefing tells you when a rival's new move can be challenged.
  - The stale "arrives in v0.3.0" captions are gone.

**Choices made while building it**

- **Computer against computer:** both sides read each other perfectly, so the side
  that would lose sees it coming and backs down at once. They no longer climb to
  Forces on alert only to back down there.
- **Accidents:** only possible in standoffs you are part of. Two computer powers can't
  end your game by mistake (in testing, one did).
- **The three powers' own countries:** moves there (rare-earth bans, energy cut-offs,
  tariffs on a rival) never start a standoff. They are answered by retaliation
  (v0.2.12), and a "quiet word" was cancelling China's rare-earth ban on the US.
- **One challenge a quarter** for you, like the computer powers.
- **World Tension floor of 10:** it used to decay to 0 by the end of every test game.

**Tuning while testing** (24 AI-only games each)

| Version | Standoffs a game | Problem |
|---|---|---|
| Challenge threshold 0.3 | 63 | nearly all ended at the quiet word |
| Threshold 0.45, minimum care, deterrence | 0 | nothing happened |
| Thresholds US 0.25, China 0.28, Russia 0.22 | 4.9 | 3 wars in 24 games, Russia -32 |
| The computer reads the other side; strategic alert only for vital interests | fewer | China kept losing, its credibility fell to 25 |
| Challenge only when expecting to prevail | 1.2-1.9 | most ended at Forces on alert with the challenger backing down; 1 accidental war in 48 games |
| **Chosen:** foresight between computers, accidents only with you, no standoffs over the powers' own countries | **0.3** | settled at the quiet word |

**Results** (48 AI-only games):

- **Wars:** 0.
- **Per game:** about 1.4 revolutions and 2.5 coups.
- **Pars:** US +6, China +29, Russia -3 (were +7, +28, -2). Averages US +6.3, China
  +28.4, Russia -2.6. Wins come out 15 / 17 / 16.

**Fix:** news from standoffs you play during your turn (as challenger, or before the
quarter ends) used to be wiped when the quarter ran. It now appears in the next
briefing.

**Tests:** `sim_checks.gd`, 9 new checks (all 48 pass, plus 25 map checks):

- who objects;
- the computer backs down where it cares little, and at a strategic alert;
- the cost of backing down at Sanctions threat (Standing, credibility, the world tilt,
  the move called off);
- mediation;
- a refused mediation;
- war at a strategic alert;
- accidents (none between computers, 43 of 300 with you at World Tension 100);
- World Tension;
- a challenge to your troops, and one challenge a quarter.

The screenshot tour adds the Standoff screen, a dossier with a Challenge row, and the
war ending.

**Version 0.3.0:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

## v0.2.13 (regional backers of rebels act for themselves)

You agreed to the v0.2.12 points: the pars, the detection speed and the retaliation
tools. You asked me to give rebels their own regional backers, so revolutions happen
about once a game again.

**Regional backers**

- **Who they are:** the starting data names 12 regional patrons of armed groups. Among
  them: Rwanda behind M23 in DR Congo, the UAE behind the RSF in Sudan, Iran behind the
  Houthis and Hezbollah, and the UAE and Egypt behind Haftar in Libya.
- **What's new:** they now act on their own. Once a year a backer whose side is in the
  fight but not yet winning may **step up** its support, at most one level above where
  it started. This is a little more likely if it has its own drone programme.
- **Proxy wars:** the government's own regional backers may **answer**, for example
  Saudi Arabia in Yemen, or Uganda and Burundi in DR Congo.
- **Scaling back:** a backer eases off when the fighting dies down, or when a great power
  sanctions it.
- **After a revolution:** the winners' regional backers switch to backing the new
  government, and the news names them ("Rebels backed by Rwanda took power").
- **News:** "Rwanda steps up support for M23/AFC rebels in DR Congo", and "Uganda answers
  with more support for the government of DR Congo".
- **The Security tab** already lists foreign backing, including regional patrons.

**Tuning while testing** (24 AI-only games each)

| Version | Revolutions a game | Problem |
|---|---|---|
| v0.2.12 | about 0.7 | below the target you approved |
| Backers with a drone-supply bonus | 6.4 | the same countries fell again and again: the winners' backers kept arming "rebels" against their own new government |
| Fixed hand-over, smaller bonus | 3.5, then 2.0 | Yemen fell in every game |
| Step-ups only when the rebels are close to winning | 1.8 | still Yemen every game, because its rebels start near victory |
| **Chosen:** step-ups only while the rebels are in the fight (half to nine-tenths of the government's strength), capped at one level, with the government's backers answering | **1.3** | spread across DR Congo, Yemen, Lebanon and Palestine |

**Results** (48 games):

- **Per game:** about 1.3 revolutions and 2.3 coups.
- **Pars:** US +7, China +28, Russia -2 (were +8, +28, -2). Averages US +6.8, China
  +27.8, Russia -1.6. Wins come out 14 / 18 / 16.

**Tests:** `sim_checks.gd`, 1 new check (all 39 pass, plus 25 map checks): Rwanda steps
up for M23 in DR Congo by at most one level, and after a revolution backs the new
government.

**Version 0.2.13:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

## v0.2.12 (warning signs of disinformation; the computer defends and retaliates)

This is the second half of your request (v0.2.11 fixed cyber defence). It covers:

- **warning signs** before a campaign is traced;
- **computer powers that react** when they are targeted.

**Warning signs**

- **Suspicion:** while a hidden information or fake news campaign erodes a power in a
  country, that power builds up suspicion each quarter: 8 for an information campaign,
  16 for the noisier fake news.
- **What speeds it up:**
  - within a year of an election, x1.5;
  - with its own counter-disinformation there, x1.5;
  - with its own cyber defence there, x1.5;
  - with the country's own cyber units, +10% per level.
- **At 30:**
  - **News:** "Signs of a disinformation campaign in Germany: bot networks and cloned
    news sites ... Who is behind it is unknown."
  - **Your dossier's Relations tab:** "Suspected disinformation: unexplained loss of
    about -4 a quarter - source unknown".
  - **The diplomacy advisor:** lists the countries.
  - **Fading:** suspicion drops by 10 a quarter once the campaigns stop.
- **The advisors** count suspected campaigns when weighing counter-disinformation.

**The computer defends**

- **When:** it sees warning signs in a country.
- **What it does:** starts counter-disinformation there, or espionage if that country
  won't accept it. It starts with the most important country, one a quarter, and frees
  up Influence if needed.
- **China and Russia** now defend themselves. Before, they never did (Russia now
  starts about 2 counter-disinformation programmes a game).

**The computer retaliates once the culprit is exposed**

- **What it remembers:** an exposed campaign is held against the attacker for two years.
- **How it hits back,** with its own strength:
  - **US:** a hacking strike, then tariffs;
  - **China:** tariffs (up to its level-3 trade-war cap), then a hacking strike;
  - **Russia:** a counter-campaign where the attacker is strongest, then a hacking
    strike.
- **Repeat offences** (two or more in two years) get a second tool.
- **The news:** "China retaliates against US disinformation". It shows whenever you are
  the attacker or the victim. The computer retaliates against you too.
- **Tested and changed:** the first version let every power fall back on
  counter-campaigns. The US kept retaliating with information campaigns, which suit it
  badly and kept getting exposed, and its average fell from +8 to -5. Each power now
  uses only tools that suit it.

**Results** (48 AI-only games):

- **Retaliations a game:** US about 6, Russia 2, China 1.
- **Warning signs the US sees:** about 5 a game.
- **Averages:** US +7.9, China +28.5, Russia -1.7, almost unchanged.
- **Pars:** US +8, China +28, Russia -2 (were +8, +29, 0). Wins come out 17 / 16 / 15.

**Tests**

- `sim_checks.gd`, 3 new checks (all 38 pass, plus 25 map checks):
  - a hidden fake news campaign is noticed within a year;
  - the AI defends against warning signs;
  - the AI retaliates with its strength (China: tariffs 1 -> 2 -> 3 plus a hacking
    strike on a repeat; the US: a hacking strike).
- `balance_stats.gd`: counts warning signs and retaliations.

**Version 0.2.12:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

**For Yiddifliddi to confirm:**

- **The detection numbers:** 8 / 16 a quarter, threshold 30;
- **The retaliation tools per power;**
- **The pars:** US +8, China +28, Russia -2.

## v0.2.11 (cyber defence fix)

You asked me to fix the cyber-defence bug first, then build the disinformation warning
signs (v0.2.12).

**The bug**

- **What happened:** cyber defence in a country protected it against *every* power,
  including the one running it. So your own cyber defence:
  - made your own covert operations there 50% more likely to be exposed;
  - halved your own hacking, jamming, cable and crypto operations there.
- **Fix:** cyber defence now works only against the *other* powers. Your own operations
  are unaffected, and the same goes for the computer powers.
- **North Korea's crypto theft** is still blocked by anyone's cyber defence.
- **The dossier's Security tab** now says who runs the cyber defence there.

**Balance:** checked over 48 AI-only games. The current pars (US +8, China +29, Russia 0)
still give even wins (15 / 16 / 17), so they are unchanged.

**Tests:** `sim_checks.gd`, 1 new check (all 35 pass, plus 25 map checks): cyber
defence protects against the other powers, never against its own sponsor.

**Version 0.2.11:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

## v0.2.10 (Russia no longer fades late in the game)

You asked whether more research would make Russia stronger later in the game, and agreed
to my suggestion: tackle the real cause of Russia's late-game fade, plus a small research
boost.

**What the test showed first** (24 AI-only games each, scratch copies, no game changes):

- **The fade:** Russia led all three powers in 2027, peaked around 2029, then slid to -11
  by 2035.
- **The cause:** it lost about 30 Standing a game to exposed covert operations.
- **Research alone didn't fix it:**
  - +2 points a quarter only doubled Russia's signature moves, which mostly cost the US;
  - matching China's research helped by about 6 points, but no more.

**Changes**

- **The computer shuts down exposed operations.** Before, once a computer power's covert
  operation was exposed and pinned on it, it kept running and could be caught again and
  again.
  - Now the AI shuts it down at once.
  - It doesn't restart that operation in that country for a year.
  - This applies to all three computer powers. Your own operations are unaffected.
- **Russia +1 research point a quarter** (3 → 4), for its defence and space research
  base. This lets it reach its third signature move, the expeditionary corps, by the end
  of the decade.

**Result** (24 games, Russia's Standing gained):

| | 2031 | 2033 | 2035 | Lost to exposures |
|---|---|---|---|---|
| v0.2.9 | +4.3 | -4.9 | -11.3 | -30 |
| v0.2.10 | +8.4 | +1.5 | -4.1 | -26 |

Almost all of the gain comes from shutting down exposed operations. The research boost
mainly buys more signature moves (about 7 a game instead of 4).

**Pars re-measured** over 48 games: US +8, China +29, Russia 0 (were +10, +27, -10).

- Averages: US +7.9, China +28.9, Russia -1.7.
- Wins with these pars: 13 / 18 / 17.
- **Exposures** fall to about 33 a game (from 40). The computer now starts more fresh
  operations instead.

**Tests**

- `sim_checks.gd`, 1 new check (all 34 pass, plus 25 map checks): the AI shuts down an
  exposed operation and leaves it for a year, and Russia earns 4 research a quarter.

**Version 0.2.10:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

**For Yiddifliddi to confirm:** the new pars (US +8, China +29, Russia 0).

## v0.2.9 (signature moves with cooldowns)

You confirmed:

- **The v0.2.8 points:** the pars, the research income and the tree;
- **Per-power trees:** go ahead. You asked for the "heavy hitters" to cool down for a
  number of moves, so choices become tactical as well as strategic.

**Signature branches**

- **What they are:** each power has a fifth research branch (American power, Chinese
  statecraft, Russian leverage) of three nodes. Each node unlocks a heavy hitter only
  that power can use.
- **Cost:** signature nodes cost 25% less to research: 15 / 26 / 41 points.

| Power | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| US | **Dollar swap lines** (3 IP): a friend's growth +1% for 4 quarters, stability +8, goodwill +8. Recharge 6 | **Cyber Command strike** (4 IP): a rival power loses 3 IP and 0.5% growth for 2 quarters, or another country loses 10 stability and 2 government strength for 4 quarters. 25% traced. Recharge 8 | **Five Eyes surge** (4 IP, with a close ally): see every rival covert operation for 8 quarters; they are exposed 50% more often where you have strong treaties. Recharge 12 |
| China | **Rare-earth export ban** (3 IP): a rival power loses 1% growth and 3 IP a quarter for 4 quarters; China's growth -0.3%. Recharge 8 | **Belt and Road port deal** (5 IP, coastal): goodwill +10, trade +10 points, growth +0.5% for 6 quarters. Recharge 6 | **Digital yuan bloc** (4 IP): for 8 quarters every country with 25%+ of its trade with China drifts its way, and China gains +2 IP a quarter. Recharge 12 |
| Russia | **Energy cut-off** (2 IP): a customer loses 1.5% growth and 1.5 government strength for 2 quarters and 8 stability. It resents Russia (-8). Recharge 6 | **Shadow tanker fleet** (2 IP): +3 IP a quarter for 6 quarters, but 15% a quarter a tanker is seized (Standing -1). Recharge 10 | **Expeditionary corps** (4 IP): a shaky friendly regime gets government strength +5 and no coups for 8 quarters, plus goodwill +10. 15% scandal risk. Recharge 10 |

**Cooldowns**

- **How they work:** a heavy hitter recharges for its cooldown after use. The action
  wheel shows "signature move: ready" or "recharging: N quarters", and the detail panel
  shows "Recharges for N quarters after use".
- **Undersea cables:** cutting them now also recharges for 4 quarters.
- **Where else you see them:** the Diplomacy screen shows each rival's signature moves
  and when they will be ready. The diplomacy advisor lists yours.
- **Lasting effects:** signature moves can last several quarters. These are tracked per
  country and per power.

**The computer uses its signature moves.** It fires them when they are ready and have a
good target, and frees up Influence by ending its most worn-out commitments.

| Per game (48 games) | Tier 1 | Tier 2 | Tier 3 |
|---|---|---|---|
| US | swap lines 6 | cyber strike 4, aimed at the rival doing best against its par | Five Eyes 2 |
| China | rare-earth ban 5 | port deals 5 | digital yuan 2 |
| Russia | energy cut-off 3 | shadow fleet 1 | not reached by 2035 |

**Russia's AI** now researches AI-driven influence before its signature tiers 2-3. Its
campaigns were being exposed too often (its average gain went from -17 to -10).

**Bugs found and fixed while testing**

- **Fatigue reset exploit:** stopping an action and starting it again made it "fresh"
  (full effect again). The AI was doing this by accident, starting loans 44 times a
  game. Fatigue is now remembered for 4 quarters after you stop an action.
- **Action wheel:** a long cost line ("... · your strength: 25% cheaper, 50% stronger")
  could stretch the panel off the right of the screen. Strength, weakness and recharge
  notes now sit on their own line.
- **Forecasts for one-off moves:** they counted the goodwill every quarter and said "if
  kept up". They now count it once and say "one-off boost".
- **AI target choice:** the AI only picked targets for signature moves that it could
  already afford, so some moves never fired.

**Pars re-measured:** US +10, China +27, Russia -10 (were +14, +22, 0).

- Averages over 48 games: US +9.5, China +27.3, Russia -10.0.
- Wins with these pars: 16 / 17 / 15.
- **Per game:** about 0.55 revolutions, 1.85 coups and 40 exposures.

**Screens:**

- **Research screen:** a fifth column for your signature branch.
- **Action wheel:** your researched signature moves, with their status.
- **Diplomacy:** your rival's signature moves and recharge timers.

**Tests:**

- `sim_checks.gd`, 3 new checks (all 33 pass, plus 25 map checks):
  - signature moves belong to one power, need research and recharge (6 quarters for
    swap lines);
  - China's rare-earth ban cuts the US budget;
  - each AI power fires its signature moves.
- `balance_stats.gd`: counts the signature moves.
- `screenshot_tour.gd`: shows Dollar swap lines on the action wheel.

**Version 0.2.9:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

**For Yiddifliddi to confirm:**

- **The nine signature moves:** their strength, costs and cooldowns (above);
- **The pars:** US +10, China +27, Russia -10;
- **China's signature moves are the strongest.** Should I tone them down, or strengthen
  Russia's?

## v0.2.8 (research skill tree; regional capabilities)

You asked for a branch where countries can research new capabilities, like an RPG skill
tree. You chose:

- **1A:** research points from the economy;
- **2A:** four shared branches, with unique per-power trees planned for later;
- **3B:** regional powers gain capabilities too;
- **4A:** built on this branch as v0.2.8.

**Research points**

- **Income:** each power earns 2 + the square root of its GDP in trillions of dollars a
  quarter: US 7, China 6, Russia 3. It grows with the economy and is separate from
  Influence.
- **Spending:** points are banked. A node you can't afford yet becomes your target and
  unlocks by itself once you have enough.

**The skill tree** (Start > Research)

| Branch | Tier 1 (15 points) | Tier 1 (15) | Tier 2 (30) | Tier 3 (50) |
|---|---|---|---|---|
| Economic | Supply-chain mapping: tariffs and sanctions 25% stronger | Development bank: aid and loans 1 IP cheaper | **Export controls:** new action against a rival power (growth -0.25%, budget -1 IP a quarter) | Alternative payment system: tariffs and export controls against you do half the damage |
| Security | Drone programme: arms to governments and rebels 25% stronger | Rapid-reaction logistics: troops and advisers 25% cheaper | **Regime protection:** new action for friendly governments (strength +1, coups half as likely) | Satellite constellation: your jamming 50% stronger; rivals' jamming against governments you back halved |
| Diplomatic | Summit diplomacy: up to 6 visit programmes (was 4), each 25% stronger | Media freedom fund: your counter-disinformation leaves rival campaigns 35% of their effect (was 50%) | **Mediation:** new action in war zones (15% a quarter to calm the fighting by a level) | Alliance network: treaties 25% cheaper; rival campaigns erode your partners a quarter as much |
| Shadow | Zero-day arsenal: cyber and hacking 25% stronger and harder to trace | Bot farms: information and fake news campaigns 25% stronger | Attribution unit: see rivals' covert moves in countries that like you (+30), and expose them 25% more often | AI-driven influence: campaigns 25% stronger and 25% harder to expose |

- **Prerequisites:** each tier-2 node needs a tier-1 node in its branch, and each tier 3
  needs the node above it (AI-driven influence needs Bot farms).
- **Strengths:** a node linked to one of your strengths costs 25% less (for example 11
  instead of 15).
- **New actions:** they show as "Needs research" on the action wheel until unlocked.
- **The new Research screen:**
  - four columns, one per branch, with D-pad navigation;
  - a detail panel for each node;
  - your points, income and target, plus how many nodes your rivals have.
- **Top bar:** shows your research points.
- **Diplomacy advisor:** tells you when a node is ready to research.

**The computer researches too,** following its profile:

- **The US:** cyber, diplomacy and drones first.
- **China:** the economic branch first, then cyber.
- **Russia:** bot farms, drones and AI-driven influence.
- **By 2035:** the US and China research about 12 of the 16 nodes, Russia 4.
- **Trade war:** once researched, the US and China both add export controls once the
  trade war reaches level 2.

**Regional powers build their own capabilities** (`data_src/capabilities_2026.json`, new)

- **Who:** 13 countries start with drone and cyber levels (0-3) and a ceiling: Turkey,
  Iran, Israel, Ukraine, North Korea, India, Pakistan, Saudi Arabia, UAE, South Korea,
  Japan, Azerbaijan and Taiwan. Each has a one-line source note.
- **Growth:** each year a country below its ceiling has a 30% chance to go up a level,
  with news ("Turkey unveils a new generation of armed drones"). In a test game there
  were about 15 upgrades in a decade.
- **Effects:**
  - drones add government strength (+0.75 per level);
  - cyber units make great powers' covert operations there more likely to be exposed
    (+10% per level).
- **The dossier's Security tab** shows both.

**Balance changes found while testing**

- **Bot farms** first made campaigns 1 IP cheaper. That cut fake news to 1 IP, Russia's
  AI ran 18 campaigns a game and lost about 43 Standing to exposures. Bot farms now make
  campaigns 25% stronger instead.
- **Fake news** is capped at 3 campaigns at once for every power ("your troll farms are
  stretched").
- **Regime protection and mediation** cost 2 IP.
- **Pars re-measured** over 48 games: US +14, China +22, Russia 0 (were +6, +12, -2).
  Research lifts the US and China more than Russia because of their bigger economies.
  - Averages: US +14.1, China +21.7, Russia -1.3.
  - Wins with these pars: 15 / 17 / 16.
- **Per game:** about 0.6 revolutions and 1.75 coups.

**Tests**

- `sim_checks.gd`: 4 new checks, and the visit-cap check now allows 6 with Summit
  diplomacy. All 30 pass, plus the 25 map checks. The new checks cover:
  - research points, prerequisites, saving-up targets and cheaper nodes for strengths;
  - unlocking new actions and upgrades;
  - the AI researching and regional powers improving.
- `balance_stats.gd`: research nodes per power and the new actions.
- `screenshot_tour.gd`: a Research screen shot.

**Data:** `tools/build_countries.py` merges `capabilities_2026.json`.

**Version 0.2.8:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

**For Yiddifliddi to confirm:**

- **The pars:** US +14, China +22, Russia 0;
- **The research income:** about US 7, China 6, Russia 3 points a quarter;
- **The tree contents and costs** above;
- **Unique per-power trees (your option B):** I'll draft a design when you're ready.

## v0.2.7 (power profiles)

You asked for each power to be profiled by what it is good at: China at trade wars,
Russia at misinformation, the US at cyber and arming rebels. You chose:

- **cheaper and stronger:** strengths cost 25% less and work 50% better, covert ones are
  25% harder to expose, and the computer favours them;
- **the researched profiles,** which combine your examples with each power's earlier
  speciality and give each power one weakness.

**Power profiles** (they apply to you and to the computer alike)

| Power | Strengths | Weakness (25% weaker; covert ones 25% easier to expose) |
|---|---|---|
| United States | cyber operations, state hacking, arming rebels, treaty upgrades | fake news |
| China | trade wars (tariffs), loans, resource deals, state hacking (cyber espionage) | fake news, arming rebels |
| Russia | information and fake news campaigns, security contractors, arms to governments, cutting undersea cables, jamming | aid, trade deals, loans |

- **"50% better" means the action's own effect:**
  - goodwill impulse;
  - strength added to a government or rebels;
  - damage from cyber operations, hacking, cable cuts and jamming;
  - erosion, nudge, unrest and election tilt from campaigns;
  - espionage's chance to expose rivals;
  - the growth and budget damage from tariffs.
- **Unchanged:** backlash and exposure penalties.
- **They replace the old specialities:** the US treaty, China loan and resource-deal,
  and Russia contractor and arms discounts are now part of these strengths.

**Trade wars** (approved as "PERFECT")

- **The problem:** the AI used to answer tariffs only tit for tat, up to level 2, so
  China never escalated.
- **Now:**
  - every power that uses tariffs matches a rival's level;
  - China, strong at trade wars, matches up to level 3 and escalates one step above the
    US, at most once a year;
  - when a rival drops its tariffs, the other side eases off one step a year.
- **Cost:** China's tariffs hit the target's budget harder: 1 / 3 / 4 IP a quarter at
  levels 1-3 (capped from 5).
- **In practice:** China reaches level 3 and the US matches at level 2. Both end the
  decade with smaller budgets (US 18 IP, China 19; v0.2.6: 23 and 22).

**What the computer does with its strengths** (per game, 48 games)

- **US:** 2.6 cyber operations, 2 hacking operations, 11 counter-disinformation
  programmes, but only 0.2 rebel-arming. Arming rebels needs a major insurgency in a
  country leaning to a rival, which is rare.
- **China:** about 9 espionage operations and 12 loans, plus the trade war.
- **Russia:** about 9 fake news campaigns, 1.3 cable cuts and 1.7 jamming operations.
  It loses about 22 Standing a game to exposures, because China's espionage catches
  more of its operations.
- **Exposures** rise to about 36 a game (v0.2.6: 23).

**Coups and revolutions:**

- **The shift:** they tipped back towards coups. Russia now spends its covert budget
  on its stronger fake news rather than arming rebels, and its arms to governments now
  prop regimes up 50% more.
- **Nudge applied:** revolution chance 45% a quarter after a year of rebel advantage
  (was 35%), coup chance x0.0045 (was x0.005).
- **Per game:** 0.65 revolutions and 1.9 coups. Coups are back to the v0.2.6 level, but
  revolutions stay below the 1 a game you approved, because rebels are now weaker.

**Pars re-measured:** US +6, China +12, Russia -2 (were +14, +15, -3).

- The trade war costs both the US and China.
- Averages over 48 games: US +6.3, China +12.8, Russia -2.7.
- Wins with these pars: 15 / 17 / 16.

**Screens**

- **Power cards:** "Strong at" and "Weak at" for each power.
- **Action wheel:** labels "your strength: 25% cheaper, 50% stronger" or "your
  weakness: 25% weaker".
- **Diplomacy screen:** shows the rival's strengths and weakness, and puts
  assertiveness on one line.
- **Advisors:** they mention when a suggestion is one of your strengths.

**Tests**

- `sim_checks.gd`, 2 new checks (all 26 pass):
  - profiles: strengths cheaper and 50% stronger, weaknesses weaker, covert strengths
    harder to expose;
  - China escalates the trade war to level 3, and the US matches to 2.
- `balance_stats.gd`: counts the profile actions.

**Version 0.2.7:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

**For Yiddifliddi to confirm:**

- **The new pars:** US +6, China +12, Russia -2;
- **Revolutions:** they are still lower than you asked for. A real fix would give
  rebels weight of their own, for example regional backers such as Rwanda acting
  independently, rather than depending on great-power arms.

## v0.2.6 (coups and revolutions rebalanced; misinformation style tested)

You asked for three things:

- **Rebalance** the v0.2.5 side effect slightly (fewer revolutions, more coups);
- **Answer** how the AI reacts in a single-player game if you concentrate on
  misinformation as an attack, by playing one style against the AI;
- **Explain** how a country would know a fake news campaign is aimed at it, and what
  the key indicators are.

**Coups and revolutions rebalanced (slightly)**

- **Cause confirmed:** in v0.2.5 Russia's covert budget went on fake news instead of
  arming rebels. Russia armed rebels 0.4 times a game (v0.2.4: 1.2), so DR Congo
  switched from revolutions to coups.
- **First attempt, rejected:** moving "arms to rebels" out of the covert budget made the
  AI stop arming rebels entirely.
- **Change:**
  - once rebels have had the upper hand for a year, a revolution is now 35% likely a
    quarter (was 25%);
  - the coup chance is now (40 - stability) x 0.005 (was x 0.006).
- **Result, per game over 48 AI-only games:** 0.95 revolutions (v0.2.5: 0.65) and 1.95
  coups (v0.2.5: 2.6). DR Congo now splits about evenly between revolutions (29) and
  coups (25).

**Pars re-measured:** US +14, China +15, Russia -3 (were +15, +16, -3).

- Averages over 48 games: US +13.8, China +15.1, Russia -3.4.
- Wins with these pars: US 17, China 16, Russia 15.

**Misinformation style test** (new tool `game/tests/style_test.gd`)

- **What it does:** one power puts up to 60% of its budget into fake news campaigns in
  the biggest countries where its rivals are ahead. It drops any campaign that is
  exposed and moves on. The rest of its budget is played normally.
- **Comparison:** each power played this way for 6 games, against 6 normal games on the
  same seeds.

| Misinformation player | Its Standing gain (vs normal) | Main rival | Third power | Fake news started / exposed | Who won |
|---|---|---|---|---|---|
| United States | -34.4 (-47.7) | Russia -6.3 | China +1.2 | 38 / 21 | China 4, Russia 2 |
| China | +2.9 (-6.3) | US -8.1 | Russia +8.8 | 17 / 8.5 | Russia 6 of 6 |
| Russia | -11.5 (-7.5) | US -6.1 | China +9.3 | 12 / 6 | China 6 of 6 |

**How the AI reacts**

- **The US AI defends.** When you attack as China or Russia, it starts 10-13
  counter-disinformation programmes a game (8 normally), mostly in the countries you
  target. That halves your campaigns there and makes them 50% more likely to be exposed.
- **China and Russia don't defend.** Their budgets are almost fully committed and they
  rate counter-disinformation below their usual moves (loans, arms). So when you attack
  as the US, they never counter (0 programmes).
- **No AI retaliates.** They don't target countries that like you any more than usual,
  don't protest and don't sanction. They barely use espionage to find you (under 2
  operations a game).
- **The real defence is exposure.** Half or more of your campaigns are caught, and each
  costs you goodwill there and Standing.
- **Bottom line:** going all-in on misinformation costs you more than your target, and
  the power that stays out of it wins.

**Tools**

- `game/tests/style_test.gd` (new): `-- <power 0-2> <games> [first_seed]`.
- `balance_stats.gd`: also counts arms to rebels and coup backing.

**Version 0.2.6:** in `VERSION`, `game/project.godot`, the title screen and the script
headers.

**For Yiddifliddi to confirm:**

- **The new pars:** US +14, China +15, Russia -3;
- **The coup and revolution change** above;
- **The proposed AI threat response and warning signs,** in `docs/DESIGN.md` section
  15e. Not built yet.
- **A small fix found while testing:** your own cyber defence currently makes your own
  covert operations there easier to expose. Only a rival's cyber defence should count.

## v0.2.5 (the information war)

You asked for three things:

- information campaigns that stay hidden should nudge the country towards you;
- espionage should reveal rivals' plans and give your advisors better advice;
- fake news campaigns, with a way to counter them (you chose "attack and defence").

**Information campaigns**

- **Nudge:** each quarter it isn't exposed, the country warms to you (+2 a quarter,
  fading as the campaign wears on, like other repeated moves). It still erodes your
  rivals (-2 a quarter) and tilts elections (+6).
- **Action wheel:** shows how big the nudge will be.

**New: Fake news campaign** (Shadow, 2 IP a quarter)

- **Effects:** erodes your rivals twice as fast as an information campaign (-4 a
  quarter), stirs unrest (stability -1.5 a quarter) and tilts the next election (+10).
- **Risk:** it never wins you friends. It is exposed twice as often (20% a quarter), with
  a bigger backlash (-9 there, Standing -1.5).
- **Cost:** cheaper than an information campaign, because bot networks are cheap.
  (At 3 IP the AI never chose it.)

**New: Counter-disinformation** (Diplomatic, 2 IP a quarter)

- **What it is:** fact-checking, support for independent media and exposing bot networks,
  in friendly countries only (alignment +10 or more).
- **Effects:**
  - rivals' information and fake news campaigns there have half the effect (erosion,
    nudge, election tilt, unrest);
  - they are 50% more likely to be exposed;
  - goodwill +2 a quarter.
- **Where it shows:** the dossier's Security tab, and the action wheel warns when your
  own campaign would be blunted.

**Espionage** (State hacking, level 1)

- **Hidden moves:** rivals' Shadow moves are now hidden from you unless they have been
  exposed or you run espionage in that country. Before, the dossier and Diplomacy screen
  simply never showed them.
- **With espionage running:**
  - the dossier's *Actions here* tab and the Diplomacy screen show rivals' covert
    operations there;
  - a new *Intelligence* section shows each rival's likely next move in that country;
  - the briefing reports new rival operations there ("Intelligence: China starts a fake
    news campaign in ...");
  - the briefing gives intelligence reports on rivals' likely moves in your 3 most
    important spied countries;
  - there is still a 30% chance each quarter to expose one rival operation.
- **Advisors:**
  - they now only use what your intelligence knows; before, they could see hidden rival
    operations;
  - with espionage they recommend counter-disinformation against known rival campaigns,
    and give "get in first" advice where a rival is about to move;
  - every suggestion for a country you spy on carries an *Intel:* line;
  - Gen. Hale lists the intel found;
  - without espionage, he warns that rivals' covert operations are hidden from you, and
    values espionage where a rival leads you.

**AI**

- **The rival AIs use the new moves** (per game, 48 games):
  - Russia: 3 fake news and 4 information campaigns;
  - China: 0.5 fake news and 7 information campaigns;
  - the US: about 9 counter-disinformation programmes and 5 information campaigns.

  Fake news is election interference. In 8 test games every fake news campaign
  started within a year of an election: Russia's in the UK and Germany, China's in
  India. The US countered in Germany, India, the UK, France and Japan.
- **Fake news** joins the intelligence budget. The AI values information campaigns
  including the nudge, and counter-disinformation by the rival campaigns it blunts.

**Balance and pars**

- **New pars:** US +15, China +16, Russia -3 (were +16, +15, +4).
- **Averages over 48 AI-only games:** US +14.0, China +15.6, Russia -3.0.
- **Wins with the new pars:** US 15, China 17, Russia 16.
- **Why Russia fell:** the US now blunts its campaigns with counter-disinformation and
  exposes more of them. Russia loses about 15 Standing a game to exposures (was about 10).
- **Per game:** about 23 exposures (was 17), 0.6 revolutions (was 1.5) and 2.6 coups
  (was 1.5). Rivals now spend their intelligence budgets on campaigns rather than arming
  rebels, so DR Congo usually has a coup rather than a revolution.

**Screens**

- **Action wheel:** with 8 Shadow actions the list is tighter, and the button hints now
  sit in two rows under the wheel, so they no longer run into the detail panel.
- **State hacking description:** explains what espionage now reveals.
- **Advisory board footer:** says that advisors only know what your intelligence knows.

**Tests and tools**

- `sim_checks.gd`, 5 new checks (all 24 pass):
  - a hidden information campaign nudges the country towards you;
  - counter-disinformation halves a rival campaign's damage (1.0 alignment saved a
    quarter in Mexico);
  - rival covert moves stay hidden from you and your advisors until espionage reveals
    them;
  - espionage reveals rivals' likely next moves;
  - with espionage the advisors recommend countering a known rival campaign.

  The AIs must also use fake news and counter-disinformation.
- `balance_stats.gd`: optional first seed (`-- 24 200`), counts of the new actions, and
  per-game gains.
- `screenshot_tour.gd`: new shots of the fake news action, espionage, the dossier's
  Intelligence section, and the advisory board with intel.
- **Version 0.2.5:** in `VERSION`, `game/project.godot`, the title screen and the script
  headers.

**For Yiddifliddi to confirm:**

- **The new pars:** US +15, China +16, Russia -3;
- **Fake news at 2 IP,** with a -9 / Standing -1.5 backlash and a +10 election tilt;
- **Side effect:** more coups and fewer revolutions (above).

## v0.2.4 (the US AI uses Shadow moves; pars re-measured)

**Why the US AI never used Shadow moves**

- **Sanctions filled its "intelligence budget".** Each power keeps part of its budget
  (US 15%, about 3.5 IP a quarter) for hostile moves. Sanctions counted as hostile moves
  and the US rated them highly. Unlike Shadow moves they were never rotated out, so the
  budget stayed full of sanctions for the whole game.
- **Its grey-zone options fell short.** The US doesn't steal crypto, and espionage
  (about 0.25) and jamming (about 0.10) fell below the AI's 0.30 bar.
- **Shadow moves suit a challenger.** Most of the world already likes the US, so its
  Influence earns more spent on friends. Information campaigns only hurt rivals; they
  never add to your own Standing. Russia, disliked almost everywhere and with a small
  budget, gains more from them.
- **Tested over 12 games each:**
  - v0.2.3: US gain +7.2, 0.2 Shadow moves;
  - sanctions out of the budget: US +16.0, 4.8 Shadow moves;
  - no hostile moves at all: US +31.1.

  So the sanctions were costing the US far more than its rivals.

**Changes**

- **Sanctions** no longer use the intelligence budget. They compete with ordinary
  moves, and the AI stops them only when they no longer pay. The AIs now rarely start
  new sanctions. Real sanctions in force on 1 January 2026 are built into each
  country's starting attitudes, so they are unaffected.
- **The US AI now runs about 5 information campaigns a game,** where both rivals are
  gaining ground. In the seed-2026 self-play game these were Brazil, Indonesia, Brazil,
  Indonesia and Colombia; two were exposed.
- **Pars re-measured** over 48 AI-only games: **US +16, China +15, Russia +4** (were
  +7, +15, +6).
  - Averages: US +16.9, China +15.0, Russia +3.8.
  - Wins: US 16, China 15, Russia 17 out of 48.
  - You approved raising Russia's par to about +8, but that was based on the v0.2.3
    games. With US information campaigns now eroding Russia, its average fell to +3.8,
    so +4 keeps it winnable.
- **Tried and rejected** (details in `docs/DESIGN.md` section 15c):
  - releasing the unused intelligence budget (little effect);
  - a US espionage doctrine. It kept exposing Russia (average -3), and each side's
    spying fed the other's.
- **Documentation fix:** v0.2.3 had also lowered Russia's intelligence budget from 30%
  to 25%. That is now recorded in the code and the design.

**Fixes found while testing**

- **Title screen:**
  - the version line overlapped the button hints;
  - it said advisors were still to come, when they arrived in v0.2.3. It now reads
    "standoffs, World Tension and saves arrive in later versions".
- **Self-play tool (`autoplay.gd`):** it left the title screen showing behind the game,
  so its results screenshot showed both screens at once. It now hides the title, as a
  real New Game does.

**Tests and docs**

- `sim_checks.gd`: the Shadow-move check now requires the US to use them too (US 5,
  China 2, Russia 11 in the test game). All 19 checks pass.
- `docs/DESIGN.md`: new section 15c covers the diagnosis, the test results, the new
  pars and an open design question. The roadmap is updated.
- **Version 0.2.4:** in `VERSION`, `game/project.godot`, the title screen and the script
  headers.

**For Yiddifliddi to confirm:** the new pars, US +16, China +15, Russia +4.

## v0.2.3 (grey zone, trade wars, advisory board, China balance)

**New: covert fund**

- A second budget, just for grey-zone operations. It earns 4 a quarter (Russia 5), up to
  20, plus whatever crypto theft brings in.
- **Shown in:** the top bar ("Fund"), the action wheel and the Diplomacy screen.
- If it runs short, your newest operations stop.

**New: grey-zone operations (Shadow group)**

- **Cut undersea cables:** costs 4 from the fund, once. It cuts growth by 1% for 2
  quarters and stability by 4, and nearby coastal states suffer too. 30% chance it is
  traced. Levels 2-4 stage a **false flag** (cost 6) that blames China, Russia or the US
  (whichever are your rivals), or the target's least friendly neighbour.
- **Jam satellite internet:** 2 a quarter, in war zones only. The side you pick, rebels
  or government, loses 2 strength while it lasts.
- **Cyber theft (crypto heists):** 1 a quarter. It pays 1-4 into your fund (more from
  rich targets) and costs the target growth. It also works against the rival powers.
- **State hacking:**
  - **Espionage:** a 30% chance a quarter to uncover rival operations in that country;
  - **Disruption:** stability -3, and against a great power, its budget -1 IP.
- **New in the Security group: Cyber defence** (3 IP a quarter, friendly countries only).
  It halves grey-zone damage there and makes hostile operations 50% more likely to be
  caught.

**New: blame and tension between countries**

- **Misattribution:** about a third of exposed grey-zone operations are pinned on the
  wrong party.
- **False flags:** they work 60% of the time. If uncovered, the penalty is doubled.
- **Tensions:** blaming a neighbour raises tension between the two countries.
  - **At 50+:** both lose stability;
  - **At 80+:** border clashes break out.
- The dossier's Security tab shows tensions, cyber defence, cut cables and cyber theft
  capability.

**New: state cyber theft by smaller countries**

- North Korea starts with a strong cyber theft capability. Its hackers stole a reported
  ~$2 billion in crypto in 2025.
- Every quarter it steals from a hostile power or that power's close allies, with "Crypto
  heist" news.
- Sanctions and cyber defence reduce the take.

**New: trade wars between the powers**

- **Fixed:** sanctions on a great power used to do nothing.
- **Growing economies:** the powers' economies now grow (US 2.0%, China 4.3%, Russia
  1.0% a year).
- **Trade war (tariffs),** Economic group, levels 1-3:
  - cuts the target's growth and its budget by 1-3 IP;
  - at levels 2-3 it also costs you growth and 1 IP;
  - partners that trade heavily with the target are hurt too.
- **Start:** the game begins with US-China tariffs at level 1 both ways. The US and China
  AIs answer tariffs tit for tat.
- **Targets:** the great powers can now only be targeted by tariffs, state hacking and
  cyber theft, and the action wheel says so.

**New: advisory board**

- **Where:** **Start > Advisory board**, or **Ask the advisors** in a country dossier.
- **Who:**
  - Dana Whitlock, Diplomacy;
  - Gen. Marcus Hale, Defence & intelligence;
  - Priya Raman, Economy.
- **Advice:** each suggests up to two moves with a reason. A makes the move.

**Balance: China no longer wins every game**

- **China's speciality:** loans and resource deals only (aid is no longer discounted).
- **Shared headroom:** goodwill has less effect in a country that already likes the other
  powers. This stops countries warming to everyone at once, as India did.
- **Treaty cohesion:** information campaigns erode rivals half as much where the rival
  has a strong treaty. Erosion is now 2 a quarter.
- **Rivalry:** China and Russia compete with each other far less than with the US.
- **Par scoring:** the winner is the best Standing gained against each power's par (US
  +7, China +15, Russia +6). The results screen and the power cards explain it.
- **AI grey-zone pacing:**
  - at most one new operation every other quarter;
  - at most 2-3 running at once;
  - hacking a great power is softened to -1 IP.
- **Results over 12 AI-only games:** wins US 4, China 3, Russia 5. Average Standing
  gained: US +7.2, China +15.8, Russia +8.6.
  - **Per game:** 1.4 revolutions and 1.9 coups, 12.1 exposures, 1.4 cable cuts, 2.2
    false blames of a rival power, 1.5 neighbour accusations and 6.4 North Korean
    heists.

**Controls and screens**

- **Quitting:** Alt+F4 now quits, so Batocera's hotkey exit works.
- **Action wheel:**
  - shows the covert fund and level names ("False flag: blame China", "Jam the rebels",
    "Espionage");
  - costs read "4 from your covert fund, once";
  - the list is more compact, so all seven Shadow actions fit;
  - for actions that don't move alignment directly, it explains this instead of showing
    a forecast.
- **Diplomacy screen:** shows the trade war levels with each rival and your covert fund.
- **Results screen:** shows gain, par and score for each power.
- **Pause menu:** new *Advisory board* entry.

**Fixes found while testing**

- **Starting strengths:** the dossier's Security tab showed government and rebel
  strength as 0.0 until the first quarter ended. They are now worked out from the
  start. This also stops the AI misjudging rebel prospects in its first quarter.

**Data, tests and tools**

- `data_src/cyber_2026.json` (new): state cyber theft capability, with sources.
  `tools/build_countries.py` merges it into the starting data.
- `game/tests/sim_checks.gd`: new checks for the advisory board, covert funds, trade-war
  budget hits, legal targets for actions on great powers, grey-zone events and shared
  headroom. All 19 checks pass.
- `game/tests/balance_stats.gd`: also reports grey-zone events, prestige and end budgets.
- `game/tests/screenshot_tour.gd`: new shots of the false-flag menu, the dossier Security
  tab and the advisory board.
- `docs/DESIGN.md`: new section 15b covers everything in this version, and the roadmap
  is updated.
- **Version 0.2.3:** in `VERSION`, `game/project.godot`, the title screen and the script
  headers.

**For Yiddifliddi to confirm:**

- **Par scoring and the par values.** Russia now averages +8.6 against a par of +6, so
  its par may need to rise to about +8.
- **The grey-zone numbers:** costs, exposure chances, 35% misattribution and 60%
  false-flag success.

## v0.2.2 (balance fixes from the first self-play)

**State visits**

- At most **4 visit programmes** can run at once, for you and for the rivals. The AI
  had been picking visits almost every time.

**Shadow moves**

- The rival AIs now use Shadow moves, about 5 per power per game. They are valued by
  their expected payoff minus the risk of exposure, paid from an "intelligence budget"
  (US 15%, China 15%, Russia 30%), and rotated every 6 quarters or so.
- **Information campaigns** now also erode your rivals' standing in that country
  (-3 a quarter). Exposure chance is now 10%, costing -1 Standing.
- **Cyber operations:** exposure chance is now 20%.
- **Backing a coup:** exposure chance is now 15%, costing -3 Standing.

**Revolutions and coups**

- **Breakaway regions are no longer rebels.** Foreign-backed breakaway regions
  (Abkhazia and South Ossetia, Transnistria, Republika Srpska, Polisario and others)
  now lower the country's stability and give their backer a foothold. They can no
  longer topple the government. This ends the unlikely revolutions in Georgia, Moldova
  and Bosnia.
- **No more runaway loop.** Rebel strength now comes from a slow-moving base rather than
  the current conflict level, and government strength includes the size of the economy.
- **Revolutions** need a major insurgency or war, with the rebels stronger for 4
  quarters, then a 25% chance a quarter.
- **Coups** now happen where stability is under 40.
  - A new junta is safe for 8 quarters.
  - Governments with strong foreign backers are 70% harder to overthrow.
  - Democracies only fall to coups when stability is under 25.

**AI housekeeping**

- Once a year the AI drops moves that have worn off and Shadow moves that no longer pay.

**Tests and tools**

- `sim_checks.gd` has new checks:
  - a quiet 10-year world produces no revolutions in peaceful countries;
  - no power runs more than 4 visit programmes;
  - the AIs use Shadow moves.
- **New tool:** `game/tests/balance_stats.gd`, which averages several AI-only games.
- **8-game averages:** 0.4 revolutions (Yemen, Congo) and 2 coups (Congo, Ethiopia,
  Yemen, South Sudan, Nigeria, Niger) per game.

**Known balance issue**

- China won all 8 test games. A fix is proposed for v0.3.0.

## v0.2.1 (self-play report tool, no gameplay changes)

- **New:** `game/tests/autoplay.gd`, started with `--autoplay=<folder>` and optionally
  `--power=` and `--seed=`. It plays a full 10-year game through the real screens, with
  all three powers run by the game's AI. It records each quarter's Standing, budgets,
  spheres of influence, every move and every key event to `report.json`, and saves
  screenshots of the start, mid-game and end maps and of the results screen. It is not
  included in builds.
- `main.gd` recognises the new `--autoplay=` option (next to `--tour=`).
- Version numbers raised to 0.2.1.

**First self-play results, seed 2026** (charts were sent separately)

China won narrowly on Standing gained (+52.6), ahead of the US (+51.8) and Russia
(+40.7). The run exposed balance issues to fix in v0.3.0, pending approval:

- state visits are too efficient, so the AI picks them most of the time;
- countries can warm to every power at once (India did);
- unlikely early revolutions in states affected by breakaway regions;
- the AI never uses covert actions;
- sanctions on a great power currently have no effect.

## v0.2.0 (first playable build)

**New: the game**

- **New Game:** choose the United States, China or Russia. The power cards show each
  side's strengths, speciality, starting Standing, Influence budget, close allies and
  hostile countries.
- **Quarterly turns** from 2026 Q1 to 2035 Q4, followed by a results screen. The winner
  is the power that gained the most Standing.
- **Simulation** (`game/scripts/sim/`):
  - the full relationship model from the approved design, matching the Python test
    bench exactly;
  - 16 actions in 4 groups, with costs, levels and each power's speciality discounts;
  - economy and growth, and stability;
  - government against rebel strength, conflict levels and revolutions;
  - coups, and elections (information campaigns can tilt them);
  - foreign backing (patronage) with a withdrawal shock;
  - covert actions exposed by chance, and contractor scandals;
  - Standing, strategic weights and Influence budgets.
- **Rival AI:** each power plays to its own style, spreads its moves, and prunes weak
  commitments every year.
- **Starting data for 1 January 2026, all 200 countries:**
  - World Bank GDP and population;
  - political systems, alliances, trade shares, foreign backing and forces, conflicts,
    military spending, resources, chokepoints, next elections and starting attitudes to
    each power;
  - leaders under light parody names (for example President Ronald Klump).

**New screens**

- **Opening and quarterly briefing:** news with a "why" for each item, your Standing
  change and the countries behind it. A jumps to a country.
- **Country dossier,** in five tabs:
  - **Overview:** leaders, government, stability, conflict, economy, elections,
    memberships;
  - **Relations:** bars for each power, plus a breakdown of why the country feels as it
    does about you;
  - **Security:** government against rebels, foreign backing and forces;
  - **Economy:** GDP, growth, trade with each power, sanctions, resources, chokepoint;
  - **Actions here:** who is doing what.
- **Action wheel:** groups on a wheel (LB/RB), actions in a list, levels with
  left/right, cost, a live forecast ("Cordial → Warm in about 3 quarters"), and plain
  reasons when an action isn't allowed.
- **Diplomacy:** you against each rival. It shows the Standing scoreboard, budgets and
  assertiveness, where you compete, the rival's moves, and your commitments.
- **Results screen** at the end of 2035.
- **Start menu:** End quarter, Resume, Diplomacy, Last briefing, Return to Title, Quit.

**Map and on-screen info**

- Four new map views: **Your alignment**, **Spheres of influence**, **Stability** and
  **Conflict**. The Population and Economy views now use World Bank figures in a game.
- **Top bar:** date, your power, Standing (and the change since 2026), and Influence
  used against budget.
- **Country panel:** the leader, attitude to each power, weight, stability, conflict and
  economy.
- **Controls:**
  - A opens the dossier and Select opens Diplomacy;
  - LB/RB switch tabs and groups on every screen;
  - A confirms and B cancels in all menus.

**Data and tools**

- `tools/build_countries.py`: merges the map, World Bank figures, political data and
  leaders into `game/data/countries_2026.json`. Real leader names stay in `data_src/`
  and only parody names ship in the game.
- `data_src/worldbank.json`, `data_src/politics_2026.json` and
  `data_src/leaders_2026.json`: the researched source data.
- `game/tests/sim_checks.gd`: simulation checks (all passing).
- The screenshot tour now plays a full turn as the US.
- `tools/build_linux.sh` also rebuilds the starting data and runs the simulation checks.
- `licenses/WORLD_BANK.txt`: added (CC BY 4.0 attribution).
- `docs/DESIGN.md`: new section 15a lists what v0.2.0 implements and six
  implementation choices for approval. The map spin is added to the v0.4.0 roadmap.

**Fixes and balance from testing**

- Rival AIs no longer pile all their moves into one country.
- Security contractors are only accepted by governments facing unrest or instability.
- Budgets are based on Standing *gained*, so the US doesn't start with an inflated
  budget.
- The map's overlay labels are hidden behind full screens, and long headlines are
  trimmed neatly.

## v0.1.0 (first build)

All new. Nothing from the original game files is used.

**Game (Godot 4.7.1 project in `game/`)**

- **Engine settings:** a 1920x1080 base resolution that scales to any screen, the
  OpenGL 3.3 Compatibility renderer, and settings saved in a "RushOfPower" folder.
- **World map:**
  - 200 countries in the Equal Earth projection, with a dark "situation room" look, a
    lat/long grid and country name labels that appear as you zoom in;
  - 40 overseas territories shown as part of their country (for example Greenland under
    Denmark, Hong Kong under China, Puerto Rico under the United States);
  - 33 tiny states shown as selectable markers;
  - places with limited international recognition shown separately and marked as such.
- **Nine geopolitical regions:** North America; Latin America & Caribbean; Europe;
  Russia & Central Asia; Middle East & North Africa; Sub-Saharan Africa; South Asia;
  East & Southeast Asia; Oceania.
- **Four map views:** Regions, Population, Economy (GDP) and Wealth per person, each
  with a legend.
- **Controller navigation:**
  - D-pad hops to the best-placed neighbouring country, with hold-to-repeat;
  - the left-stick cursor shows a reticle;
  - the right stick pans and the triggers zoom smoothly;
  - the bumpers jump between regions and pick each region's largest economy;
  - A zooms to the selected country;
  - X shows the whole world;
  - Y cycles map views.
- **Keyboard and mouse:**
  - arrows/WASD to move;
  - mouse hover and click to select;
  - mouse wheel zooms around the pointer;
  - right- or middle-drag pans;
  - F11 toggles full screen.
- **Country panel:**
  - full and formal name, region and population;
  - GDP and GDP per person;
  - income group and development group;
  - territories and recognition status.
- **Other screens:**
  - title screen over a slowly drifting map, with New, Continue (disabled until saves)
    and Quit;
  - pause menu with Resume, Return to Title and Quit;
  - button hints that switch between controller and keyboard labels.
- **Quit combo:** Select (Hotkey) + Start quits from anywhere, matching Batocera's usual
  combo.
- **Controller A/B:** A confirms and B cancels in all menus.

**Batocera**

- `batocera/RushOfPower.sh`: the Ports launcher. It starts full screen, keeps settings in
  the game folder, and shows "Quit to Batocera" in the menus.

**Tools**

- `tools/build_map.py`: converts Natural Earth into the game's map file.
  - Projects every border with Equal Earth.
  - Simplifies outlines, checking each one for self-crossings and falling back to finer
    detail when needed.
  - Folds territories into the countries they belong to.
  - Assigns regions.
  - Keeps the 2019 population and GDP figures.
- `tools/fetch_godot.py`: downloads Godot 4.7.1 and extracts only the Linux export
  template from the 1.3 GB bundle using partial downloads, with a checksum check.
- `tools/build_linux.sh`: a one-command build (map, checks, export, zip).
- `tools/mechanics_sim.py`: test bench for the proposed relationship formulas. It covers
  nine scenarios, including cool to hostile and back, betrayal of an ally, arming rebels,
  pushing a country towards a rival, and propping up a foreign-backed client state.

**Tests**

- `game/tests/run_checks.gd`: 25 automated map checks (all passing).
- `game/tests/screenshot_tour.gd`: a scripted controller tour that saves screenshots,
  for visual checks.

**Documents**

- `docs/DESIGN.md`: the full game design for approval. It covers:
  - the relationship model with every weight and formula;
  - actions and their costs;
  - standoffs, credibility and mediation;
  - coups, elections and revolutions;
  - hedging;
  - foreign-backed states and proxies;
  - resources, prices and chokepoints;
  - scoring;
  - screen layouts;
  - leader parody names;
  - the roadmap and open questions.
- `docs/RESEARCH.md`: a sourced background brief on the Middle East, Africa (Congo,
  Sahel, Sudan, oil, gold and critical minerals), Latin America (including Venezuela)
  and global chokepoints. It is a draft and its figures need spot-checking.
- `README.md` (this file), `VERSION`, and `licenses/` (Godot licence and third-party
  notices, plus the Natural Earth note).
