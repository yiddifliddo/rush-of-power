---
title: Rush of Power
subtitle: Briefing Manual
---

<!-- Rush of Power manual, v0.3.1. Source for docs/manual/RushOfPower-Manual.pdf.
     Build: GODOT=/path/to/godot python3 tools/build_manual.py
     The action and research tables are generated from the game's rules. -->

# 1. The world in 2026 {#world}

It is the first of January 2026. The old order is gone. Three great powers compete
for the loyalty of some two hundred countries: through trade and aid, alliances and
arms, propaganda and sabotage, and, when they collide, through brinkmanship.

You lead one of them for ten years, forty quarters, to the end of 2035:

- **The United States** of President **Ronald Klump**: the richest and best-connected
  power, with alliances on every continent.
- **China** of President **Xu Jinpeng**: the world's workshop and banker, rising fast.
- **Russia** of President **Vladimir Rutin**: poorer than its rivals, but with energy,
  arms and a talent for the information war.

Your goal is **influence**. The game measures it as **Standing**: how much the world's
countries like you, weighted by how much each country matters. You win by gaining more
Standing than your rivals, measured against what each power can expect to gain.

There is one way for everybody to lose. Every move can provoke a rival, and a standoff
can climb all the way to nuclear war. If that happens the game ends at once, and
**nobody wins**.

> **About the names.** The world, its countries and their economies are real (as of
> 1 January 2026). Its leaders appear only under light parody names. Everything that
> happens in the game is simulated: it is not a prediction, and not a claim about real
> people.

# 2. Quick start {#quickstart}

Your first ten minutes:

1. Choose **New Game** and pick a power. Each has strengths and a weakness (chapter 10).
2. Read the **briefing**. Every story says *why* it happened. **A** on a story takes you
   to that country.
3. Press **B** to reach the map. Move between countries with the **D-pad**. The map
   shows how much each country likes you.
4. Press **A** on a friendly but poor country to open its **dossier**, then choose
   **Act here**.
5. In the action wheel pick **Economic > Investment & aid**, level 1, and confirm. The
   forecast shows what it will do before you commit.
6. Press **Start > End quarter**. Rivals move, the world turns, and the next briefing
   tells you what changed.
7. Not sure what to do? **Start > Advisory board**: three advisors each suggest two
   moves, with their reasons. **A** makes the move.

Three habits win games:

- **Spend every quarter.** Unspent Influence is wasted.
- **Look before you push.** Sanctions and arms to rebels make enemies fast, and pressed
  countries drift to your rivals.
- **Know when to back down.** A quiet word costs nothing; a lost public standoff costs a
  great deal.

# 3. Controls {#controls}

Rush of Power is made for a controller on a television. A keyboard and mouse also work.

## On the map

| Action | Controller | Keyboard / mouse |
|---|---|---|
| Hop to the next country | D-pad | Arrow keys / WASD |
| Free cursor | Left stick | Mouse |
| Pan the map | Right stick | Right- or middle-drag |
| Zoom | LT / RT | + / - or mouse wheel |
| Previous / next region | LB / RB | Q / E |
| Open a dossier | A | Enter / click |
| Back, deselect | B | Esc |
| Whole world | X | C / Home |
| Change map view | Y | Tab |
| Diplomacy screen | Select | G |
| Menu | Start | P |
| Quit to Batocera | Select + Start | Alt+F4 |

## On the other screens

- **Dossier:** LB / RB switch tabs; **Act here**, **Ask the advisors**, and the
  **Challenge** row when a rival's new move can be challenged.
- **Action wheel:** LB / RB change group, D-pad up and down pick an action, left and
  right set the level, A confirms.
- **Research:** the D-pad picks a node, A researches it or makes it your target.
- **Standoff:** the D-pad picks *Stand firm*, *Back down* or *Accept mediation*; A
  chooses. You cannot walk away from a standoff.
- **Briefing and Diplomacy:** the D-pad scrolls, A jumps to a country, LB / RB switch
  rival.
- **How to play** (title screen and menu): LB / RB turn the pages.

# 4. The screens {#screens}

**The map.** The heart of the game. Press **Y** to change what it shows:

- *Your alignment:* how each country feels about you;
- *Spheres of influence:* which power each country leans to;
- *Stability* and *Conflict:* where governments are weak and wars are burning;
- *Regions, Population, Economy* and *Wealth per person.*

The top bar shows the date, your Standing (and what you have gained since 2026), your
Influence budget, your covert fund, your research points and **World Tension**.

**The dossier** (A on a country) has five tabs:

- *Overview:* leaders, government, stability, economy, and how the country feels about
  each power;
- *Relations:* why it feels that way about you, item by item;
- *Security:* conflict, government and rebel strength, foreign backing, cyber defences;
- *Economy:* growth, trade, resources;
- *Actions here:* who is doing what in this country, and what your espionage has
  learned.

**The action wheel** (Act here) lists every move you can make in that country, grouped
into Economic, Security, Diplomatic and Shadow. For each it shows the cost, the levels,
and a forecast of the effect.

**The briefing** opens every quarter with the news, most important first. Each story
has a *why* line.

**Diplomacy** (Select) sets you against each rival in turn:

- Standing and Influence budgets;
- assertiveness, credibility and World Tension;
- the trade war between you;
- where you compete, and the rival's known moves;
- its signature moves and their recharge timers.

**The advisory board** gathers three advisors (Diplomacy, Defence and intelligence,
Economy). They only know what your intelligence knows.

**Research** is your skill tree (chapter 8). **The Standoff screen** opens whenever a
standoff involves you (chapter 9).

# 5. How influence works {#influence}

## Standing

Every country has a **weight**: its economy, population, military spending and strategic
assets (resources, chokepoints, nuclear weapons). The weights of all countries add up to
1,000.

Every country also has an **alignment** towards each power, from -100 to +100:

| Alignment | Band |
|---|---|
| below -60 | Hostile |
| -60 to -30 | Cold |
| -30 to -10 | Cool |
| -10 to +10 | Neutral |
| +10 to +30 | Cordial |
| +30 to +60 | Warm |
| +60 and above | Close ally |

Your **Standing** is the sum of every country's weight x its alignment to you / 100,
plus prestige won and lost (in standoffs and scandals). Hostile countries count
*against* you.

## Why countries feel as they do

Each country's alignment drifts slowly towards a **natural level**:

- shared values and political system;
- trade;
- neighbours and history;
- treaties;
- fear of an assertive power;
- the company it keeps ("my friend's rival");
- foreign backing of its government.

Your actions push it away from that level. The **Relations** tab of the dossier lists
every part of the reckoning.

Four rules make relationships feel real:

1. **Trust.** Good deeds land softly on a country that dislikes you, at as little as a
   fifth of full strength when it is Hostile.
2. **Memory.** Bad deeds are remembered in full, good deeds only partly. Grievances
   linger for years.
3. **Fatigue.** Repeating the same action loses effect. Aid becomes expected, and
   sanctions are adapted to.
4. **Headroom.** Beyond +40, every further step is harder, and a country's warmth is
   shared: the closer it is to your rivals, the less room it has for you.

**Going sour is fast:** about a year of sustained pressure takes a Cool country to
Hostile. **Coming back is slow:** with a determined effort, about two years from
Hostile to Cool; left alone, about five.

## Your budgets

- **Influence (IP).** Your main budget, from 5 to about 30 points a quarter. It grows
  with your economy and with the Standing you have gained. Trade wars and hacking can
  cut it.
- **Covert fund.** Pays for grey-zone operations. It refills by 4 a quarter (5 for
  Russia), up to 20, and crypto theft adds to it.
- **Research points.** Earned by your economy every quarter: about 7 for the US, 6 for
  China, 4 for Russia.

Actions **keep running**, and cost you every quarter, until you stop them. One-off
moves (treaties and signature moves) are paid once.

## The living world

The other countries are not passive:

- **Economies** grow and shrink.
- **Unrest** builds in unstable states, and **elections** change governments.
- **Coups** and **revolutions** happen, and regional powers arm their own clients. When
  a government falls, part of every relationship is reset.

Neighbours fall out over false-flag incidents, and sometimes come to blows.

# 6. Actions {#actions}

Every action has a group, a cost in Influence (or covert fund) per quarter, and one or
more levels.

- **Some need a minimum alignment:** you cannot upgrade a treaty with a country that
  dislikes you.
- **Some can't target a great power:** a rival power's homeland can only be hit by trade
  wars, state hacking and cyber theft.
- **Some need research** (chapter 8), and **signature moves** belong to a single power.
- **Strengths and weaknesses:** your strengths cost 25% less and work 50% better (covert
  ones are also harder to expose). Your weaknesses work 25% worse.

The full list, generated from the game's rules:

<!-- ACTIONS -->

# 7. The shadow war {#shadow}

**Covert actions** (the Shadow group) are deniable, until they are not. Each quarter
they run they may be **exposed**. An exposed operation costs you goodwill in that
country and Standing in the world. When something is exposed, the news says so.

**Grey-zone operations** are paid from your covert fund:

- cutting undersea cables;
- jamming satellite internet;
- crypto theft;
- state hacking.

About a third of the time, when one is traced, **someone else gets the blame**. A
**false flag** lets you choose who. Blame a neighbour and the two countries fall out,
and can even come to blows.

**The information war:**

- **Information campaigns** win sympathy. While a campaign stays hidden, it also nudges
  the country a little towards you.
- **Fake news** hits a rival harder, but never wins you friends and is exposed twice as
  often.
- **Counter-disinformation** in a friendly country halves rivals' campaigns there and
  makes them easier to expose.

**Hidden moves.** Your rivals' Shadow moves are hidden from you until they are exposed,
or until you run **espionage** (State hacking, level 1) in that country. Espionage also
shows each rival's likely next move there, and your advisors use what it finds.

**Warning signs.** A hidden campaign against you is often noticed before anyone is
named: *"Signs of a disinformation campaign in ..."*. The Relations tab shows the
unexplained loss. Counter-disinformation or espionage there helps.

**Retaliation.** The computer powers answer *your* exposed campaigns, each with its own
tool:

- China with tariffs;
- the United States with a hacking strike;
- Russia with a counter-campaign.

If you do it again within two years, they add a second tool.

**Trade wars.** Only trade wars, hacking and cyber theft can touch a rival power's
homeland.

- **Tariffs** hurt both sides at levels 2 and 3.
- **China** escalates trade wars, up to level 3, which costs your budget 4 IP a quarter.
- **Easing off:** drop your own tariffs and China eases off one step a year.

# 8. Research and signature moves {#research}

Every quarter your economy earns **research points**. Spend them on a skill tree of
four branches, Economic, Security, Diplomatic and Shadow, with three tiers each.

- **Unlocks:** some nodes unlock new actions (export controls, regime protection,
  mediation).
- **Upgrades:** others make your existing tools cheaper, stronger or harder to trace.
- **Strengths:** nodes linked to your strengths cost 25% less.
- **Saving up:** a node you cannot afford yet becomes your target, and unlocks by
  itself when you have the points.

Each power also has a fifth, **signature branch** with three heavy hitters that only it
can use. A signature move costs Influence once, then **recharges** for 6 to 12 quarters,
so timing matters. The Diplomacy screen shows your rivals' recharge timers.

<!-- RESEARCH -->

# 9. Standoffs and brinkmanship {#standoffs}

Influence is won quietly, quarter by quarter. It is lost loudly, in standoffs.

## What starts a standoff

These moves can provoke a rival that **cares** about the country:

- troops, an expeditionary force, arms to rebels;
- a cyber strike, a rare-earth ban, an energy cut-off;
- a treaty upgrade, security contractors, arms to the government, military advisers,
  sanctions.

A power cares about a country through its alignment, treaties, nearness, troops and
the clients it protects there.

- **When rivals object:** when you end the quarter, a rival may object to one of your
  new moves. The **Standoff screen** opens before the turn runs.
- **When you object:** you can **challenge** a rival's new move yourself, from the
  dossier's Challenge row, one move a quarter.
- **Not over a power's homeland:** moves inside the three powers' own countries never
  start a standoff; they are answered by retaliation.

## The ladder

| Step | Name | Cost to the side that backs down |
|---|---|---|
| 1 | Quiet word | nothing (but the move is called off if it is the mover who backs down) |
| 2 | Public objection | 25% of the Standing at risk, -10 credibility |
| 3 | Sanctions threat | 50%, -10 credibility |
| 4 | Forces on alert | 75%, -10 credibility |
| 5 | Strategic alert | 100%, -10 credibility |
| 6 | War | the game ends, and nobody wins |

- **Standing at risk** is 5 + the country's weight.
- **If the mover backs down,** its move is called off.
- **Once a standoff is public** (step 2 and up), every country in the world also tilts
  towards the winner, by up to 2.5 points.

On your turn you **Stand firm** (one step up), **Back down**, or, when a mediator
offers, **Accept mediation**.

## How the computer decides

The computer cannot read your mind. It weighs **its stake** (how much it cares, how
provocative the move is, how much the country matters) against **yours**, discounted by
your **credibility**.

- **When its stake is clearly bigger,** it pushes on.
- **When its stake is clearly smaller,** it backs down while that is cheap.
- **In between,** it gambles.
- **At Forces on alert** it may go to a **strategic alert** when its interest is strong.
  It calls your bluff.
- **It never chooses war:** at a strategic alert it backs down.

Your advisors read the rival for you: how likely it is to push on, and whether a
mediator is near.

## Credibility

Credibility runs from 0 to 100 and starts at 60:

| Event | Change |
|---|---|
| You win a standoff at Sanctions threat or higher | +3 |
| You stand firm for a treaty partner | +5 |
| You back down after a standoff has gone public | -10 |
| You abandon a defence-pact ally | -15 |

High credibility makes rivals believe your threats; a record of climb-downs invites
challenges. A treaty with a country makes your stand over it believable.

## Ways out

- **Mediation.** From Sanctions threat, a third party may offer a compromise: the EU,
  India, Turkey, Qatar, ASEAN, the African Union, Brazil or the UN.
  - **The deal:** the move is scaled back one level, both sides pay 30% of the cost,
    and World Tension falls by 10.
  - **If you accept,** the rival agrees unless it is too determined.
  - **If the rival accepts first,** the choice is yours.
- **Backing down** early is cheap; backing down late is expensive.

## Accidents and World Tension

At a **strategic alert**, each exchange risks an **accident**: a false warning, a
misread order. The chance is 2% plus World Tension / 10 (in %). An accident means war.

**World Tension** runs from 0 to 100 and starts at 25.

- **Rises with:**
  - troop deployments (+5);
  - border clashes (+8);
  - coups (+2) and revolutions (+4);
  - every standoff step above 2 (+3).
- **Falls** by 4 a quarter, but not below 10.
- **When it is high:**
  - coups are more likely;
  - accidents are more likely;
  - mediators step in more often;
  - rivals challenge less often, but harder.

## War

If a standoff reaches step 6 the world ends in a nuclear exchange. The game stops.
Every alliance, every vote and every point of Standing is gone. **Nobody wins.**

# 10. The three powers {#powers}

| Power | Strong at | Weak at |
|---|---|---|
| United States | cyber operations and state hacking, arming rebels, alliances (treaties) | fake news |
| China | trade wars (tariffs), loans and resource deals, cyber espionage | fake news, arming rebels |
| Russia | information and fake news campaigns, security contractors and arms, cable sabotage and jamming | aid, trade deals, loans |

**The United States.**

- **Starting position:** the richest power and the largest network of friends: the
  biggest budget, the most allies, the most to lose.
- **Signature moves:** Dollar swap lines, a Cyber Command strike, a Five Eyes surge.
- **Play it:** defend what you have; use treaties to make your threats believable; use
  cyber and arms where rivals are weak.

**China.**

- **Starting position:** the second-largest economy and the world's lender. China's
  influence grows fastest when it trades and lends.
- **Signature moves:** a rare-earth export ban, a Belt and Road port deal, a digital
  yuan bloc.
- **Play it:** wage the trade war, buy friendship with loans and resource deals, and
  keep away from arming rebels.

**Russia.**

- **Starting position:** the smallest budget and many enemies, but with energy, arms
  and the information war.
- **Signature moves:** an energy cut-off, a shadow tanker fleet, an expeditionary
  corps.
- **Play it:** pick your battles; sow doubt among your rivals' friends; protect weak
  governments with contractors and arms. Russia earns one extra research point a
  quarter.

## Pars: why every power can win

The three powers start in very different places, so the game does not compare raw
Standing. It compares **Standing gained since 2026** with each power's **par**: what
the computer typically gains when it plays that power. The current pars are:

<!-- PARS -->

Russia usually loses a little Standing, so as Russia you win by losing less than that.
The pars are re-measured over 48 computer-only games every time the rules change.

# 11. Strategy notes {#strategy}

- **Build before you need it.** A treaty takes time but makes the country yours to
  defend, and your threats over it credible.
- **Spend where it counts.** A country's weight decides how much it adds to your
  Standing. Aid to a poor, heavy country (a large population, resources or a
  chokepoint) goes a long way.
- **Do not push your rivals' friends too hard.** Pressure pushes them further into your
  rivals' arms. Win them over slowly, or leave them be.
- **Watch the briefing.** A rival's new provocative move can be challenged during the
  next quarter, and a quiet word sometimes makes it go away at no cost.
- **Choose your standoffs.** Fight where you care more than your rival. Back down early
  when you do not. A lost public standoff costs Standing, credibility and the world's
  respect.
- **Mind World Tension.** Troops and crises raise it, and with it the risk that a
  strategic alert goes wrong.
- **Use espionage** before a covert campaign: it shows you what rivals are doing and
  planning, and your advisors become sharper.
- **Use your signature moves at the right moment.** They recharge slowly.

# 12. Appendix {#appendix}

## Version

This manual describes **Rush of Power v0.3.1**. Later versions add saves, sound,
resources and chokepoints, the map spin and more; the README lists every change.

## Data and credits

- **Map:** Natural Earth (public domain). **Economic data:** World Bank (CC BY 4.0).
- **Political data and leaders:** compiled for this game from public sources as of
  1 January 2026. Real leaders appear only under parody names.
- **Engine:** Godot Engine (MIT licence).
- **Fonts:** JetBrains Mono (Apache 2.0), Caladea (Apache 2.0) and Inter (SIL Open Font
  Licence).

Rush of Power is an original game, inspired by the influence-and-brinkmanship strategy
games of the 1980s. Its design, art, text and data are its own.

## Licence

Rush of Power is created by **Yiddifliddi** and is **free to play**. © 2026 Yiddifliddi.

- **The source code** is free software under the GNU GPL, version 3 or later.
- **Everything else**, this manual included, is all rights reserved. You may play the
  game and share the unmodified package free of charge.

The full terms are in `LICENSE.md`, which comes with the game.
