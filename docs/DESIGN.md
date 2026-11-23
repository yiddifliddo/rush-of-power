# Rush of Power - Game Design (proposal for approval)

Document version: 0.3.4 · Status: **approved by Yiddifliddi (12 Nov 2026); v0.2.0 implements sections 2-5, 7 and 9 - see section 15a; v0.2.3 adds the grey zone, trade wars and the advisory board - see section 15b; v0.2.4 fixes the US AI's Shadow moves and re-measures the pars - see section 15c; v0.2.5 adds the information war - see section 15d; v0.2.6 rebalances coups and revolutions and tests a misinformation strategy - see section 15e; v0.2.7 adds power profiles and trade-war escalation - see section 15f; v0.2.8 adds the research skill tree and regional capabilities - see section 15g; v0.2.9 adds signature branches with recharging heavy hitters - see section 15h; v0.2.10 fixes Russia's late-game fade - see section 15i; v0.2.12 adds warning signs of disinformation and AI defence and retaliation - see section 15j; v0.2.13 lets regional backers act - see section 15k; v0.3.0 adds standoffs, credibility, mediation and World Tension - see section 15l; v0.3.1 adds the manual, How to Play, the dramatic war ending and logo drafts - see section 15m; v0.3.2 adds the logo and Batocera artwork - see section 15n**

This document describes how Rush of Power will play: the rules, the formulas, how each
factor is weighted, and the screens. Every number here is a starting point that has been
run through a test bench (`tools/mechanics_sim.py`, results in section 4.6) and will be
tuned again once the full game loop exists.

---

## 1. What the game is

A turn-based geopolitical strategy game for Linux and Batocera, played with a controller.
You lead one great power in a multipolar world from early 2026. You compete for influence
over about 200 countries through economic, security, diplomatic and covert means. Every
move can trigger a **standoff** with a rival, and standoffs can escalate towards war. You
win by being the most influential power at the end without the world being destroyed.

**Pillars**

1. **Serious, readable simulation.** Every outcome has a visible cause. The game always
   shows *why* something happened and *what is likely* before you commit.
2. **Brinkmanship is the heart of it.** Most influence is won or lost in standoffs, not in
   the slow grind of aid and trade.
3. **Today's world, today's levers.** Resources, chokepoints, sanctions, export controls,
   cyber operations, security contractors, migration and debt sit next to the classic
   levers of aid and arms.
4. **Controller-first.** Everything can be done from the sofa with a gamepad; nothing
   needs a keyboard.
5. **Approachable depth.** Advisors, forecasts and a tutorial replace "read the 90-page
   manual first", which reviewers of the 1980s classics named as their biggest barrier.

### 1.1 Originality rules

Rush of Power is inspired by the 1980s geopolitical-strategy genre (influence competition
and crisis brinkmanship), but it is a **new game**:

- new name, new look, new text, our own formulas and our own data;
- nothing is taken from the original programs, manuals or screens in the repo. Those
  files are kept as background reading only;
- no copied level structure (the old Beginner/Intermediate/Expert/Multipolar ladder is
  replaced by our own difficulty settings in section 12).

### 1.2 Real world, handled carefully

- **Countries and borders** are real: Natural Earth de facto borders (section 14).
  Places with limited international recognition (Taiwan, Kosovo, Palestine, Western
  Sahara, Northern Cyprus, Somaliland) appear as separate entities and say so in their
  dossier.
- **Leaders** use lightly altered parody names (section 13), with a setting to switch to
  fully fictional names.
- **Events** are simulated. The starting situation reflects real conditions in early 2026
  as closely as sources allow, but nothing after the first turn is a prediction or a
  claim about real people.
- **Tone** is neutral: the game does not take a side. All powers use the same rules.

---

## 2. Sides

| Side | Role | Character (proposal) |
|---|---|---|
| **United States** | playable | Largest economy and alliance network. Defence pacts cost 25% less. Weak spot: domestic approval reacts strongly to troop casualties. |
| **China** | playable | Trade and investment giant. Investment and resource-deal actions cost 25% less, and its loans create debt leverage. Weak spot: export dependence, so sanctions on China hurt its growth more. |
| **Russia** | playable | Military and energy power with a smaller economy. Security-contractor and energy-leverage actions cost 25% less. Weak spot: low budget and sanctions exposure. |
| European Union | AI bloc | Acts through its member states. Strong in trade and mediation, cautious militarily. |
| India | AI power | Independent "multi-aligned" swing power. Often offers mediation. |
| Regional powers | AI | Turkey, Saudi Arabia, UAE, Iran, Israel, Brazil, Japan, South Korea, Indonesia, Nigeria, South Africa, Egypt, Pakistan and others pursue their own agendas (section 7.6). |

Playing as the EU or India could be added later; see the open questions in section 16.

*v0.2.7: the specialities above are replaced by full power profiles, with strengths and
weaknesses. See section 15f.*

---

## 3. A turn (one quarter, three months)

1. **Briefing.** News of what happened last quarter, each item with a one-line "why".
2. **Your moves.** Spend your Influence budget on actions in countries.
3. **Rival moves.** The AI powers act; their visible actions are shown.
4. **Standoffs.** Anyone who objects to a move challenges it; standoffs are resolved.
5. **World update.** Economies, unrest, elections, coups, wars, commodity prices,
   alignment drift.
6. **Results.** Standing changes, with a breakdown of where they came from.

**Game length:** 2026 Q1 to 2035 Q4 (40 turns). There is also a short game of 20 turns.

---

## 4. Relationships: the core model

Every country has an **alignment** towards every power, from -100 to +100. This is the
number the whole game revolves around.

| Alignment | Band | Map colour (Alignment view) |
|---|---|---|
| +60 to +100 | Close ally | strong colour of that power |
| +30 to +59 | Warm | medium |
| +10 to +29 | Cordial | light |
| -9 to +9 | Neutral | grey |
| -10 to -29 | Cool | light rival tint |
| -30 to -59 | Cold | medium rival tint |
| -60 to -100 | Hostile | strong rival tint |

### 4.1 The quarterly update

Each quarter, for every country-power pair:

```
new alignment = alignment
              + 0.06 x (structural target - alignment)       <- slow drift
              + sum of this quarter's action impulses         <- what powers did
```

So with no actions a relationship closes 6% of the gap to its "natural" level each
quarter. Actions push it away from that level.

### 4.2 The structural target (where a relationship settles if left alone)

```
target = 0.20 x Values      (-60 .. +60)
       + 0.20 x Trade       (  0 .. +80, minus 25 per sanctions level)
       + 0.20 x Security    (-80 .. +100)
       - 0.15 x Threat      (  0 .. 100)
       + 0.15 x Memory      (when goodwill, 0 .. +100)
       + 0.35 x Memory      (when grievance, -100 .. 0)   <- grudges weigh more than gratitude
       + 0.10 x Camp x (1 + 0.25 x patronage level)
       + 15 x patronage level (0..3, towards the patron only; section 7.5)
```

| Term | Weight | What it measures | How it is worked out |
|---|---|---|---|
| **Values** | 20% | How similar the political systems are. It describes system similarity and makes no judgement. | Same family (democracy/democracy or autocracy/autocracy) +60; hybrid regime vs either +20; opposite families -60. |
| **Trade** | 20% | Economic dependence | 80 x (trade with this power ÷ trade with the country's biggest partner), minus 25 per level of sanctions this power has on it. |
| **Security** | 20% | Treaties and soldiers | Treaty level: none 0, cooperation 30, strategic partnership 60, defence pact 90. +10 if this power's forces support the government. -80 if this power arms or fights for rebels there. |
| **Threat** | 15% | Fear of this power | Projected power (proximity, nearby bases, troops next door, 0-1) x this power's **assertiveness** reputation (0-100). |
| **Memory** | 15% / 35% | History between them | Running total of past impulses. It loses 4% a quarter (half-life of about 4 years), keeps 35% of each good deed and 100% of each harm. Grievances count at 35% weight, goodwill at 15%. |
| **Camp** | 10% | "My friend's rival" | -0.6 x the country's alignment to this power's main rival. If a country is close to China, the US starts from behind there, and vice versa. If it is hostile to China, the US gets a bonus. Clients follow their patron's line more strongly: x(1 + 0.25 per patronage level). |
| **Patronage** | +15 per level | Foreign-backed states | Applies only towards the patron that props the government up. Level 0 none, 1 supported, 2 client, 3 dependent client. See section 7.5. |

### 4.3 Action impulses (how a single action moves alignment)

```
impulse = base strength x need x fatigue x trust (or hurt) x headroom
```

- **Base strength:** from the action table in section 5 (for example medium aid +6,
  medium sanctions -8).
- **Need:** aid matters more to poor countries. Economic aid x1.5 for low income, x1.2
  lower-middle, x0.9 upper-middle, x0.6 high income. Arms to a government are multiplied
  by its security need (insurgency and threat), from x0.5 to x1.5.
- **Fatigue:** repeating the same action loses effect. Positive actions lose 10% for each
  consecutive quarter, down to 50% (aid becomes expected). Negative actions lose 5% a
  quarter, down to 70% (the target adapts to sanctions).
- **Trust (positive actions only):** goodwill lands softer on a country that dislikes
  you:

  | Alignment | -100 | -70 | -30 | 0 | +65 | +100 |
  |---|---|---|---|---|---|---|
  | Trust multiplier | 0.15 | 0.20 | 0.33 | 0.45 | 0.79 | 1.00 |

  Formula: `0.15 + 0.85 x ((alignment + 100) / 200) ^ 1.5`
- **Hurt (negative actions only):** harm hits friends hardest, because it feels like
  betrayal. For a friend, x(1 + 0.6 x alignment / 100), up to x1.6. Neutral to Cold
  countries take x1.0. Countries already Hostile take x0.7, because there is little
  goodwill left to lose.
- **Headroom:** beyond ±40 each further step is harder: x1.0 up to 40, x0.8 at 60, x0.6
  at 80, x0.4 at 100. This stops anyone becoming everyone's best friend through aid alone.

### 4.4 Why trust is slow to build and quick to lose

Four things stack up against a power trying to repair a relationship:

1. Low trust shrinks good deeds (0.20x at Hostile).
2. Bad deeds are remembered in full but good deeds only 35%.
3. Grievance memory pulls the structural target down at 35% weight, against 15% for
   goodwill.
4. Negative actions fade more slowly than positive ones (fatigue floor 70% vs 50%).

### 4.5 Related effects

- **World reaction:** after a public standoff, every country moves +1 to +3 towards the
  winner and away from the loser (section 6).
- **Government change:** a revolution, coup or election resets part of the relationship
  (section 7).
- **Hedging:** a frightened country tilts towards the power it fears (section 7.4).

### 4.6 Test results (tools/mechanics_sim.py)

Each scenario runs the formulas above quarter by quarter for one country.

| # | Scenario | Result |
|---|---|---|
| 0 | **Steady ally.** Treaty ally, shared values and strong trade, starting +65. Normal upkeep (partnership programme and visits). | Never drops below 70. **Close ally (+88)** after 6 years. |
| 1 | **Cool to Hostile.** Country starts Cool (-20). Medium sanctions plus diplomatic pressure every quarter. | **Cold in 1 quarter, Hostile in 4 quarters (1 year).** |
| 2 | **Hostile to Cool, with effort.** Starts Hostile (-70) with a strong grievance. All hostile acts stop; medium aid, a trade deal and visits every quarter. | **Cold in 2 quarters, Cool in 9 quarters (2.25 years), Neutral in 15 quarters (3.75 years).** |
| 3 | **Hostile to Cool, left alone.** The same, but the power simply stops provoking it. | Cold in 4 quarters, **Cool in 20 quarters (5 years).** |
| 4 | **Betrayal.** The ally from #0 is sanctioned for 2 quarters, then upkeep resumes. | Falls to +42 in 2 quarters (Close ally to Warm). Takes 6 quarters to get back above +60. |
| 5 | **Courting a rival's friend.** Opposite system, close to the rival. Medium aid and a trade deal every quarter. | **Cordial after 8 quarters, levelling off around +35 (Warm).** The rival AI would contest this in the full game. |
| 6 | **Arming rebels.** Country starts Cool (-20). Medium arms to rebels for 4 quarters, then stop. | **Hostile (-68) in 4 quarters. 5.5 years to climb back above Cold.** |
| 7 | **Pushing a country into the rival's arms.** A neutral swing state. Power A sanctions it and arms its rebels for 6 quarters; Power B only keeps visiting. | Towards A: **Hostile (-69)**. Towards B: drifts up to **Cordial within 2.5 years**, even though B did very little. |
| 8 | **Foreign-backed state.** A weak government (stability 35, growing insurgency) is propped up for 3 years, with patronage rising from level 1 to 3. Then the patron withdraws. | **Close ally (+76)** at the peak, and stability rises to 68. On withdrawal stability **crashes back to 35 and keeps falling**. Resentment of foreign forces keeps goodwill memory low (+9). Alignment fades to Warm (+34) 4 years later. |

The answer to "how does a country turn cool against a power, and back again?":

- **Going sour is fast:** about a year of sustained pressure takes a Cool country to
  Hostile, and a few quarters of arming its rebels does the same.
- **Coming back is slow:** with a determined engagement package it takes about 2 years
  to get from Hostile to Cool. Left alone it takes about 5.
- **Hostility does not stay contained:** pressing a country pushes it towards your rival
  (scenario 7). In standoffs that rival will then defend it.
- **Watch in tuning:** the steady ally reaching +88 and the rival's friend reaching
  Warm (+35) may be generous. In the full game, rival counter-moves and the upkeep cost
  will hold both back.

Run it yourself: `python3 tools/mechanics_sim.py`, or `--scenario 2` to see every quarter.

---

## 5. Actions

Each quarter you get an **Influence budget** (IP) to spend:

- **Budget:** 10 + 2 x (your GDP share of the three powers x 10) + 0.02 x Standing,
  rounded. That is about 24 IP for the US, 22 for China and 14 for Russia at the start.
- **Overspending:** you may borrow up to 5 IP, but every borrowed point costs 1 domestic
  approval.

Most actions have three levels: **1** small, **2** medium, **3** large. An action runs
until you change it, and its cost is paid every quarter.

| Group | Action | Levels | IP per quarter | Base impulse | Other effects |
|---|---|---|---|---|---|
| Economic | Investment and aid | 1-3 | 2 / 4 / 6 | +3 / +6 / +9 (x need) | +0.3 / 0.6 / 1.0% growth |
| | Trade agreement | 1 | 3 | +5 | Trade term rises 5 per year |
| | Resource deal (mine or energy concession) | 1 | 4 | +4 | You gain resource access (section 8); can be nationalised later |
| | Resource-backed loan | 1-2 | 3 / 5 | +4 / +6 | Debt leverage; a default risk triggers resentment |
| | Sanctions | 1-3 | 2 / 3 / 4 | -4 / -8 / -12 | Target growth -0.5 / -1 / -2%; your own trade -0.2% |
| | Export controls (on a resource you dominate) | 1 | 4 | -6 to target | Prices up; target's industry hit over 4 quarters |
| Security | Arms to the government | 1-3 | 2 / 4 / 6 | +4 / +8 / +12 (x need) | Government strength +; assertiveness +1 at level 3 |
| | Military advisers and training | 1 | 4 | +5 | Government strength + |
| | Security contractors | 1 | 3 | +4 | Deniable; 15% chance a year of an abuse scandal (-2 Standing) |
| | Deploy troops for the government | 1-3 | 6 / 8 / 10 | +6 / +8 / +10 | Big government strength boost; assertiveness +3; casualties hit approval |
| | Arms to rebels | 1-3 | 3 / 5 / 7 | -8 / -16 / -24 | Insurgency strength +; assertiveness +2 |
| Diplomatic | State visit or summit | 1 | 1 | +3 | At most **4 visit programmes** running at once (v0.2.2) |
| | Treaty step (cooperation, partnership, defence pact) | - | 5 once | +6 | Needs alignment of at least +10, +30 or +50. Creates a **commitment** (credibility, section 6.3) |
| | Diplomatic pressure | 1 | 1 | -5 | May extract a concession (an action of theirs reduced by one level) |
| | Mediation offer (between two minor countries) | 1 | 2 | +2 to both | Lowers World Tension if accepted |
| Shadow | Information campaign | 1 | 3 | 0 (rivals there -3 a quarter; next election +6 your way) | 10% exposure chance a quarter: -6 alignment, -1 Standing (v0.2.2) |
| | Activate a proxy (a group you back) | 1 | 4 | -4 to the target | Harass a chokepoint, raid or tie down forces; 25% exposure chance (section 7.5) |
| | Cyber operation | 1 | 3 | 0 (-5 if exposed) | Stability -2, growth -0.3%; 20% exposure chance a quarter (v0.2.2) |
| | Back a coup | 1 | 5 | 0 | Coup chance +5% a quarter; 15% exposure chance: -20 alignment, -3 Standing (v0.2.2) |
| Global | Strategic stock release, alert level, UN initiative | - | varies | - | Prices, tension and legitimacy |

---

## 6. Standoffs (crises)

### 6.1 Who objects

When you make a move, every other power (and the target country) asks how much it
cares:

```
Stake  = Hurt x Care x sqrt(country weight / average weight)
Care   = 0.30 x max(0, its alignment with the country) / 100
       + 0.20 x its treaty level with the country / 90
       + 0.15 x proximity (neighbour 1.0, same region 0.5, otherwise 0.1)
       + 0.15 x (1 if its troops are in the country, else 0)
       + 0.20 x its patronage level over the country / 3        <- patrons defend their clients
Hurt   = size of your action's effect against its interests (impulse size, scaled 0-1)
```

An AI power challenges your move if its Stake is above its challenge threshold. The
threshold is lower for hawkish personalities and when World Tension is low.

### 6.2 The escalation ladder

| Step | Name | Public? | Cost to the side that backs down |
|---|---|---|---|
| 1 | Quiet word | no | none |
| 2 | Public objection | yes | 25% of the prestige at risk |
| 3 | Sanctions threat | yes | 50% |
| 4 | Forces on alert | yes | 75% |
| 5 | Strategic alert (nuclear forces readied) | yes | 100% |
| 6 | War | - | **Game over: nuclear exchange, nobody wins** |

**Prestige at risk** = 5 + the country's weight (section 9). A 30-weight country such as
Japan puts 35 Standing points at risk. Once a standoff goes public (step 2 or higher),
every country in the world also shifts 1 to 3 points towards the winner, scaled by the
step reached.

### 6.3 How the AI decides: bluff and credibility

The AI cannot read your mind. It judges how much *you* care from your record:

```
Your estimated stake = Hurt x Your Care x (Credibility / 100)
Ratio r = AI stake / your estimated stake
r >= 1.4  -> the AI escalates
r <= 0.7  -> the AI backs down
otherwise -> it escalates with probability (r - 0.7) / 0.7
```

Each AI power's temperament adds ±0.15 to r (hawkish or cautious).

**Credibility** (0-100) starts at 60:

| Event | Change |
|---|---|
| You stand firm for a treaty partner | +5 |
| You win a standoff at step 3 or higher | +3 |
| You back down after a standoff has gone public | -10 |
| You abandon a defence-pact ally | -15 |
| You abandon a client under threat (patronage drops 2 or more levels while it is challenged) | -10 |

So if you never build ties with a country, threats over it look like bluffs. If you have
a treaty and a record of defending your partners, the AI believes you.

### 6.4 Ways out

- **Mediation.** From step 3, a third party may offer a compromise: the EU, India, Turkey,
  Qatar, the UN or the region's own heavyweight. The chance is 10% plus World Tension /
  4. If both sides accept, the action drops one level, both sides pay 30% of the cost,
  and World Tension falls by 10. It's a face-saving exit and needs no win.
- **Accident risk.** At step 5 there is a (2% + World Tension / 10) chance of an accident
  each exchange, which goes straight to step 6.

### 6.5 World Tension (0-100)

- **Raised by:**
  - +3 for each standoff step above 2;
  - +5 for each troop deployment;
  - +8 for each war between minor countries;
  - +10 when a chokepoint closes.
- **Falls** by 4 per quarter on its own.
- **High tension:**
  - more coups and minor-country wars;
  - higher accident risk;
  - AIs that challenge less often but escalate harder.

---

## 7. Inside countries

### 7.1 What each country tracks

- **Economy:** population, GDP, growth.
- **Politics:**
  - regime type (democracy, hybrid, autocracy);
  - government orientation;
  - **stability** (0-100);
  - **insurgency strength**;
  - election calendar.
- **Military:** military strength and nuclear status.
- **Strategic assets:** resource tags (section 8) and chokepoint tags.
- **Memberships:** NATO, EU, CSTO, SCO, BRICS, ASEAN, AU, GCC, OPEC and similar.
- **Relationships:** alignment and memory towards every power.

### 7.2 Stability and unrest

Stability moves each quarter with:

- growth against expectations (people expect about +2% living standards a year);
- insurgency;
- sanctions;
- refugee inflows;
- commodity price shocks (both exporters and importers feel them);
- foreign support for the government.

Autocracies resist unrest better, but when they fall the swing is bigger.

### 7.3 Changes of government

- **Elections (democracies, on schedule).** The new government's orientation shifts
  every alignment by up to 25% towards its leaning. Information campaigns can move the
  odds by ±5% (with exposure risk).
- **Coup (hybrid regimes and autocracies).** As built in v0.2.2:
  - **Chance per quarter:** (40 - stability) x 0.6% when stability is below 40, plus 5%
    per level of foreign coup backing.
  - **Democracies:** only below stability 25, at a tenth of that rate.
  - **Coup-proofing:** governments with strong foreign backers (two or more levels in
    total) face 30% of the risk.
  - **Settling-in:** a new junta is safe from another coup for 8 quarters.
  - **Aftermath:** the new regime moves its alignments towards its backers.
  - **Calibration:** about 2 coups per 10-year game, in fragile states such as Congo,
    Ethiopia, Yemen, South Sudan, Nigeria and Niger.
- **Revolution or civil war.** Each quarter the insurgency and the government fight it
  out. As built in v0.2.2:
  - **Government strength:** military spending, economy size, foreign backing and
    stability.
  - **Rebel strength:** a slow-moving base set by the country's starting conflict, which
    rises while stability is under 30 and falls above 60, plus foreign arms to the
    rebels. The current conflict level no longer feeds rebel strength, which ends the
    runaway loop.
  - **When rebels win:** the conflict must be a major insurgency or war, with the rebels
    stronger for 4 quarters running. After that there is a 25% chance each quarter.
  - **Aftermath:** powers that backed the rebels gain +40; powers that backed the
    government lose 40, and memory changes too.
  - **Calibration:** about 0.4 revolutions per 10-year game, in war-torn states such as
    Yemen and Congo.

### 7.4 Hedging

A country hedges towards a power when:

- it fears that power (threat above 60), and
- its friends cannot protect it: the best protector's credibility x projected power is
  below the threat.

Its structural target then moves +30 towards the feared power and -15 away from its
protector. On the map it shows a "Hedging" marker. Acting assertively everywhere makes
neighbours hedge towards you, but it also makes rivals more aggressive.

A client state (patronage level 2 or more) does not hedge away from its patron while
the patron's credibility is 50 or above.

### 7.5 Foreign-backed states and proxies

Some governments, armed groups and breakaway regions survive because an outside power
backs them. This holds for the playable powers and for regional powers such as Iran,
Turkey, the UAE or Rwanda.

**Patronage level** (0-3) is worked out each quarter from how much of a government's
strength comes from one foreign backer:

```
support share = backer's support (arms, advisers, contractors, troops, loans)
              / the government's own military and economic capacity
level 0: under 10%   level 1 "supported": 10-25%   level 2 "client": 25-50%   level 3 "dependent client": over 50%
```

The level feeds into these formulas:

| Where | Effect |
|---|---|
| Structural target (4.2) | +15 per level towards the patron. The camp pull is x(1 + 0.25 per level), so clients follow their patron's line. |
| Stability (7.2) | +2.5 per level each quarter while support lasts. **Withdrawal shock:** -10 x the old level at once if the patron pulls out. |
| Insurgency (7.3) | Backers' arms and troops add to the government's strength, or the rebels' if they back a foreign-backed armed group. |
| Standoff care (6.1) | Patronage is worth 20% of Care, so moving against a client brings its patron into the standoff. |
| Credibility (6.3) | Abandoning a client under threat costs -10. |
| Hedging (7.4) | Clients at level 2 or more don't hedge away from a credible patron. |
| Resentment | At level 2 or more, foreign boots breed backlash: memory towards the patron loses 1 per level above 1 each quarter. Autocracies hide it (half), but when the regime falls the backlash lands at once (-40, as in 7.3). |
| Change of government | If a client government falls, the patron takes the full "backed the losers" hit (-40 alignment and memory) and loses its patronage. |

**Proxies and breakaway regions.** A patron can back armed groups or breakaway
territories inside another country (for example militias, separatist enclaves or
rebel-held provinces):

- **Activate a proxy** (a Shadow action) to harass a chokepoint, raid a neighbour or tie
  down a government's forces. It is deniable, with a 25% exposure chance. If exposed, it
  is treated as arms to rebels for standoffs.
- A **breakaway region** is a flag on the parent country, because Natural Earth draws
  most of them inside their parent's borders. The parent's stability takes -10, the
  patron counts as having troops nearby (raising its Threat term towards the parent),
  and talks or a reintegration deal can remove the flag.

Test bench result: scenario 8 in section 4.6.

### 7.6 Domestic approval (your home front)

Approval runs from 0 to 100 and starts at 55.

- **Lowered by:**
  - borrowing beyond your budget;
  - troop casualties;
  - sanctions hurting your own economy;
  - losing public standoffs;
  - energy price spikes.
- **Raised by:**
  - winning standoffs;
  - growth;
  - avoiding war.

**Below 20 for two quarters, you are replaced (game lost).**

### 7.7 Regional powers act for themselves

Regional powers make moves at the "small" levels: aid, arms, mediation, security
contracts, resource deals. They can start minor wars with neighbours, which you may be
dragged into defending. They can also challenge your moves in their own neighbourhood,
but those are diplomatic standoffs only and can never become a nuclear war.

---

## 8. Resources, trade routes and chokepoints (new in this genre)

Background research with sources: `docs/RESEARCH.md`.

### 8.1 Resource tags

Each country carries tags for what it produces, for example:

- **Energy:** oil, gas/LNG, uranium.
- **Metals:** gold, cobalt, copper, lithium, rare earths, bauxite, manganese, platinum.
- **Other:** grain, semiconductors.

The tags:

- raise the country's **strategic weight** (section 9), so the Congo's cobalt or the
  Gulf's oil really matter;
- let you sign resource deals for **access**, which feeds your economy and budget;
- make the country sensitive to commodity prices (exporters gain, importers suffer).

### 8.2 Commodity prices

Prices move each quarter for oil, gas, gold, battery metals, rare earths and grain.
They respond to:

- wars;
- sanctions;
- export controls;
- chokepoint status;
- strategic stock releases.

Price shocks overshoot the actual shortage and recover slowly.

### 8.3 Chokepoints

| Chokepoint | Main traffic |
|---|---|
| Strait of Hormuz | oil and LNG |
| Bab el-Mandeb / Red Sea | oil and container traffic |
| Suez Canal | world trade |
| Strait of Malacca | oil and container traffic |
| Panama Canal | world trade |
| Bosporus | oil and grain |
| Taiwan Strait | container traffic |

Each one has a state: **Open, Harassed, Contested or Closed**. States can change because
of powers, insurgent groups or the weather. Bypass routes (pipelines, the Cape route)
soften closures at a cost.

### 8.4 Shadow economy and pressure points

- **Smuggling routes** (gold, minerals, drugs) fund insurgencies. Powers can pay to
  interdict them or quietly tolerate them.
- **Security-for-resources deals** prop up a client government in exchange for mine
  rights. They carry scandal and backlash risks.
- **Resource nationalism:** coups, high prices or new mining laws can seize or force
  renegotiation of concessions.
- **Migration pressure:** wars and collapses push refugees into neighbours and further
  afield. This lowers stability where they arrive and is a bargaining card for transit
  countries.
- **Drug-trafficking networks** erode governance and fund armed groups. They also open
  coercive options, such as interdiction strikes, at a cost in legitimacy.

---

## 9. Scoring: Standing

```
Standing = sum over all countries of  weight x alignment / 100
         + prestige won and lost in standoffs
```

Hostile countries subtract from your Standing. Each country's **strategic weight** is:

```
raw    = 0.45 x sqrt(GDP / largest GDP)
       + 0.20 x sqrt(population / largest population)
       + 0.20 x sqrt(military strength / largest military)
       + 0.15 x strategic value (0..1 from resources and chokepoints)
weight = 1000 x raw / (sum of raw over all scored countries)
```

The three playable powers are not scored. Together the other 197 countries are worth
1,000 points.

**Illustrative weights,** using only the 2019 GDP and population data that ships with
the map. Military strength is approximated by GDP, and strategic value is not in yet:

| Country | Weight | Country | Weight |
|---|---|---|---|
| Japan | 31.5 | Iran | 10.8 |
| India | 30.5 | Venezuela | 10.2 |
| Germany | 27.3 | Vietnam | 8.9 |
| United Kingdom | 23.5 | Israel | 8.8 |
| Brazil | 20.8 | Ukraine | 6.6 |
| Indonesia | 17.5 | DR Congo | 5.1 (will rise with cobalt) |
| Taiwan | 14.7 | Panama | 3.8 (will rise with the canal) |
| Turkey | 13.4 | Sudan | 3.8 |
| Saudi Arabia | 12.8 | Malta | 1.7 |
| Nigeria | 12.0 | Fiji | 1.2 |

The median country is worth about 3 points; the top ten average 23.

**Winning:**

- The highest Standing at the end of the last turn wins.
- **Nuclear war** (standoff step 6) means everyone loses.
- Your **approval below 20** for two quarters means you lose.

---

## 10. Screens and controller layout

The world map, title screen and pause menu are built in v0.1.0. The screens below are
proposals for v0.2.0 and v0.3.0.

### 10.1 World map (built)

| Control | Action |
|---|---|
| D-pad | Hop between countries |
| Left stick | Free cursor |
| Right stick | Pan |
| LT / RT | Zoom |
| LB / RB | Jump between regions |
| A | Select a country, or zoom to it |
| B | Back |
| X | Whole world |
| Y | Cycle map views |
| Start | Menu |
| Select + Start | Quit to Batocera |

Map views to add with gameplay:

- **Alignment to you**;
- **Rival influence** (who leans to whom);
- **Stability**;
- **Insurgency**;
- **Resources**;
- **Hotspots and tension**;
- **Your active actions**.

### 10.2 Country dossier (A on a country)

LB / RB switch between tabs:

```
+-- NIGERIA ------------------------------------------ [LB] Overview  Relations  Security  Economy  Actions [RB] --+
|  Relations                                                                                                     |
|  United States   ######......  +22 Cordial   (up)   treaty: cooperation                                         |
|  China           ########....  +38 Warm      (up)   resource deal: oil                                          |
|  Russia          ###.........  -12 Cool      (=)    security contractors: none                                  |
|                                                                                                                |
|  Stability 54 (falling)   Insurgency: major (growing)   Hedging: no   Weight 12.0                               |
+-- [A] Act here   [Y] Compare powers   [B] Back -----------------------------------------------------------------+
```

### 10.3 Action wheel (A, then "Act here")

```
                 Diplomatic
                     |
     Shadow ----  NIGERIA  ---- Economic
                     |
                  Security

  > Investment & aid      Level:  <  0  1  [2]  3  >      Cost 4 IP / quarter
    Forecast: alignment +4 next quarter (Cordial -> Warm in about 3 quarters)
    Advisors: "China is likely to object (60%)."   "Worth it: Nigeria counts 12 points."
  [A] Confirm   [B] Back   [D-pad left/right] Level
```

- The stick or D-pad picks a group, then an action.
- D-pad left/right sets the level.
- The forecast and the advisors' warnings update live before you confirm.

### 10.4 Relations screen (power against power)

- A World Tension meter.
- Credibility for each power.
- Treaties and commitments.
- The history of standoffs.
- A "who backs whom" map overlay.

### 10.5 Standoff screen

```
  STANDOFF over Nigeria: China objects to your arms shipments
  6 War                          .
  5 Strategic alert              .
  4 Forces on alert              .
  3 Sanctions threat         <-- now      prestige at risk: 17 x 50% = 8.5
  2 Public objection             x
  1 Quiet word                   x
  Their message: "Beijing considers this a serious provocation and will respond accordingly."
  Advisors: Defence 70% "they will push to 4"   Diplomacy "Mediation from India likely"
  [A] Stand firm   [B] Back down   [X] Accept mediation (offered)
```

### 10.6 Briefing and news

- The quarter's news, with "why" lines.
- LB / RB filter by region.
- A on an item jumps to that country.

### 10.7 Advisors

Three advisors cover Diplomacy, Defence and Economy. They are fictional characters,
each with a portrait and a voice line. Each gives a one-line judgement with a confidence
figure. Their accuracy depends on difficulty.

*v0.2.3 builds a first version of this screen (section 15b): three fictional advisors,
each suggesting up to two moves with a plain reason, which A applies. Portraits, voice
lines, confidence figures and difficulty come later.*

---

## 11. Regional storylines (starting conditions and event chains)

Starting data and event chains are built from `docs/RESEARCH.md` and reviewed by you
before use.

- **Middle East:**
  - Israel-Iran confrontation;
  - Gulf states' own agendas;
  - Red Sea and Hormuz shipping;
  - Syria's transition;
  - oil-price swings.
- **Africa:**
  - minerals and the eastern conflict in the DR Congo;
  - Sahel governments and their security partners;
  - the war in Sudan and the gold trade;
  - oil and gas from Nigeria to Mozambique.
- **Latin America:**
  - Venezuela's crisis and transition;
  - migration and remittances;
  - cartels;
  - the lithium triangle;
  - Panama Canal ports;
  - Chinese ports and trade.
- **Europe:** the war in Ukraine, alliance cohesion and energy.
- **Indo-Pacific:**
  - the Taiwan Strait and chips;
  - the South China Sea;
  - the Korean peninsula.

**Start date decision:** two big events fall in early 2026:

- January 2026: US operation in Venezuela;
- from late February 2026: war involving Iran and disruption of the Strait of Hormuz.

These are reported in the research brief and still need checking against primary
sources. We can start the default game before, between or after them, or offer them as
separate scenarios (section 16).

---

## 12. Difficulty and learning

| Setting | Forecasts | Advisors | Rival AI |
|---|---|---|---|
| **Briefing** | exact | always right | forgiving; tutorial prompts on |
| **Standard** | ±20% noise | usually right | normal |
| **Realpolitik** | ranges only | sometimes wrong | tough; more random events |

There is also a guided tutorial scenario: one region, one rival, eight turns.

---

## 13. Leaders: parody names

Real heads of state and government appear under **lightly altered names**. Your example
is **Ronald Klump** for the US president.

**Rules:**

- one or two letters changed, or a sound-alike in the same language;
- no insults, and no jokes about ethnicity, religion or appearance;
- every country is treated the same way;
- leaders are never shown doing real-world crimes or atrocities. They only appear in
  neutral roles: news headlines ("Klump announces sanctions"), standoff messages and
  summits;
- a setting switches to **fully fictional names**.

**Proposed for approval** (to be checked against who actually holds office on the
chosen start date):

| Country | Role | Parody name |
|---|---|---|
| United States | President | Ronald Klump *(your example)* |
| China | President | Xu Jinpeng |
| Russia | President | Vladimir Rutin |
| India | Prime Minister | Narendra Moti |
| France | President | Emmanuel Macaron |

The rest of the roster will be proposed the same way when the start-date data is built.

---

## 14. Data and licences

| Data | Source | Licence | Status |
|---|---|---|---|
| Borders, names, 2019 population and GDP | Natural Earth v5.1.2 | Public domain | in v0.1.0 |
| Population, GDP, growth, trade | World Bank Open Data | CC BY 4.0 (credit required) | v0.2.0; needs the network host allowed |
| Military spending and strength | SIPRI and others | check terms | v0.2.0 |
| Minerals and energy | USGS, EIA | US public domain | v0.4.0 |
| Regime type | to be chosen (V-Dem, Polity and others) | check terms | v0.2.0 |
| Background research | `docs/RESEARCH.md` | our summary, with links | draft |

---

## 15. Roadmap

| Version | Content |
|---|---|
| v0.1.0 (done) | World map, controller navigation, title and pause screens, Batocera launcher, this design, the test bench |
| v0.2.0 (done) | Country model and data, relationships (section 4), actions and the action wheel, dossier, turn loop, simple rival AI, Standing |
| v0.2.1-v0.2.2 (done) | Self-play report tool; balance fixes (visits, Shadow moves, revolutions, coups) |
| v0.2.3 (done) | Grey zone (cables, satellite jamming, crypto theft, state hacking, cyber defence), covert fund, false flags and tensions between countries, trade wars between the powers, advisory board, China balance and par scoring, Alt+F4 quit |
| v0.2.4 (done) | US AI uses Shadow moves (sanctions no longer fill its intelligence budget); pars re-measured over 48 games |
| v0.2.5 (done) | Information war: campaign nudge, fake news, counter-disinformation, espionage that reveals hidden moves and rivals' plans, advisors limited to your intelligence |
| v0.2.6 (done) | Coups and revolutions rebalanced; misinformation style test; pars re-measured |
| v0.2.7 (done) | Power profiles (strengths and weaknesses), AI trade-war escalation, pars re-measured |
| v0.2.8 (done) | Research skill tree (4 shared branches, 16 nodes, 3 new actions), research points from the economy, AI research plans, regional drone and cyber capabilities |
| v0.2.9 (done) | Signature research branch for each power (9 heavy hitters with cooldowns), recharging undersea-cable cuts, fatigue memory fix, pars re-measured |
| v0.2.10 (done) | AI shuts down exposed operations; Russia +1 research a quarter; pars re-measured |
| v0.2.11 (done) | Fix: cyber defence protects only against other powers, not its sponsor |
| v0.2.12 (done) | Warning signs of disinformation, AI defence against them, AI retaliation for exposed campaigns |
| v0.2.13 (done) | Regional backers of rebels and governments act for themselves; revolutions about 1.3 a game |
| v0.3.0 (done) | Standoffs and escalation, credibility, mediation, World Tension, advisor confidence in standoffs, the nuclear-war ending (advisor portraits moved to v0.4.0) |
| v0.3.1 (done) | Printable manual, How to Play screen, dramatic nuclear-war ending, three Cold War retro logo drafts |
| v0.3.2 (done) | The Escalation ladder logo on the title screen and the manual cover; Batocera Ports artwork and manual, registered by the launcher |
| v0.3.3 (done) | Public release preparation: player README, development guide and log, release notes, package checksums |
| **v0.3.4** (now) | First public release: GPL-3.0 code, all-rights-reserved content (free to play), credits, clean repository history |
| v0.4.0 | Resources, prices and chokepoints, regional storylines, saves and continue, settings, sound and music, east-west map spin on the shoulder buttons, advisor portraits |
| v0.5.0 | Balance pass, tutorial, difficulty settings, regional powers' agendas |
| v1.0.0 | Complete game, tested on your Batocera PC |

---

## 15a. What v0.2.0 implements, and where it differs

**Built in v0.2.0**

- **Your power:** choose the US, China or Russia, with the specialities and 25%
  discounts from section 2.
- **Turns:** quarterly turns from 2026 Q1 to 2035 Q4, then a results screen.
- **Relationships:** the full model from section 4, using exactly the same numbers as
  `tools/mechanics_sim.py` (checked automatically). That covers drift, impulses, trust,
  betrayal, headroom, fatigue, grievance memory, camp pull, patronage and resentment.
- **Actions:** 16 actions in 4 groups (section 5). Proxies, mediation, export controls
  and global actions come later.
- **Inside countries** (section 7):
  - growth;
  - stability;
  - government and rebel strength, conflict level and revolutions;
  - coups;
  - elections, with information campaigns tilting them;
  - covert actions exposed by chance, and contractor scandals;
  - patronage, with a withdrawal shock when support is pulled.
- **Scoring:** Standing and strategic weights (section 9), and Influence budgets.
- **Rival AI:** each power plays to its style. The US favours alliances and aid, China
  trade and investment, Russia security and covert tools.
- **Screens:** the screens from section 10. The action wheel, country dossier,
  diplomacy screen (without standoff options, which come in v0.3.0), briefing and
  results all match the approved mockups.
- **Starting data for 1 January 2026, all 200 countries:**
  - World Bank GDP and population;
  - political systems, alliances, trade shares, foreign backing and forces, conflicts,
    military spending, resources, chokepoints, elections and starting attitudes
    (`data_src/politics_2026.json`);
  - leaders with parody names (`data_src/leaders_2026.json`).

**Implementation choices for you to confirm**

1. **Score = Standing gained since 2026, not total Standing.** The real starting
   positions are very unequal: US +309, China +125, Russia −110. Measured on total
   Standing, Russia could never win, so the results screen ranks powers by gain. Easy
   to switch back.
2. **Budget bonus.** Section 5 gave budgets a bonus of 0.02 x total Standing. That
   handed the US a 31 IP start, so the bonus is now 0.05 x Standing *gained*. Starting
   budgets: US 24, China 21, Russia 13 IP.
3. **Calibration.** Each relationship gets a fixed "history and other ties" term, so
   that on 1 January 2026 it sits exactly at its researched value. Without it the world
   would drift on its own. The dossier shows this term openly. Tested: a world left
   alone moves less than 1 point in 2 years.
4. **Existing foreign backing.** Backing that already existed on 1 January 2026 (for
   example Russia in Belarus, or US support for Israel and Ukraine) is part of the
   starting situation. It is fixed for now and costs nobody budget. Your new actions add
   on top of it.
5. **Security contractors** are only accepted by governments facing unrest or with
   stability under 55.
6. **Rival AI pacing.** Each rival makes at most 3 new moves a quarter, at most one per
   country. Each commitment it already has in a country makes further ones there less
   attractive.

**v0.2.2 fixes (approved 12 Nov 2026)**

- **State visits:** at most 4 programmes at once for everyone. Visits had been worth
  1.5 to 1.8 times anything else per Influence point, so the AI chose them almost
  exclusively.
- **Shadow and hostile moves:** the AI now values them by their expected payoff over a
  year, minus the expected cost of exposure.
  - **Rival losses** count at 60% of a gain, because the score is a race.
  - **Where:** the AI considers them anywhere a rival leads it.
  - **Intelligence budget ("doctrine"):** each power keeps a share of its budget for
    these moves (US 15%, China 15%, Russia 30%), starts at most one a quarter, and
    rotates operations after about 6 quarters.
  - **Information campaigns** now also erode rivals' standing (-3 a quarter) and are
    exposed less often (10%).
- **Breakaway regions** such as Abkhazia, South Ossetia, Transnistria, Republika Srpska
  and Polisario are a flag, as section 7.5 always intended:
  - stability -10;
  - the backer counts as having a foothold next door;
  - they **cannot** topple the government.
- **Yearly clean-up:** the AI stops moves whose effect has worn off and Shadow moves
  that no longer pay.
- **Results over 8 test games:**
  - about 5 Shadow moves per power per game;
  - at most 4 visits running;
  - 0.4 revolutions and 2 coups per game, all in plausible places.
- **Balance finding:** China won all 8 test games (Standing gained: China +32, US +20,
  Russia +6). A fix is proposed for v0.3.0.

## 15b. What v0.2.3 adds (approved by Yiddifliddi, 12 Nov 2026)

Yiddifliddi asked for "Gorella" (grey-zone) tactics, a covert fund, ways to turn countries on
each other, North Korea-style crypto theft, trade wars with sanctions that actually bite,
an advisory board, and a fix for China winning every test game. The 20-turn short game
was **not** wanted yet.

### Covert fund

- A second currency, separate from Influence (IP). It pays only for grey-zone
  operations.
- **Income per quarter:** US 4, China 4, Russia 5. **Cap:** 20. Crypto theft adds to it.
- Shown in the top bar ("Fund"), on the action wheel and on the Diplomacy screen.
- If the fund can't cover running operations, the newest ones stop.

### Grey-zone actions (Shadow group)

| Action | Cost (fund) | Effect | Exposure |
|---|---|---|---|
| **Cut undersea cables** | 4 once; 6 with a false flag | Growth -1% for 2 quarters, stability -4; nearby coastal states are hit too. Coastal targets only. | 30% (impulse -15, Standing -2) |
| **Jam satellite internet** | 2 a quarter | In a war zone (conflict 2+): the side you pick, rebels or government, loses 2 strength while it lasts | 20% a quarter (impulse -6) |
| **Cyber theft (crypto heists)** | 1 a quarter | Pays your fund 1-4 a quarter (more from rich targets) and costs them growth. Can target the rival powers. | 15% a quarter (impulse -8, Standing -1) |
| **State hacking: espionage** | 3 a quarter | 30% a quarter to uncover rivals' covert operations there | 20% a quarter (impulse -8, Standing -1) |
| **State hacking: disruption** | 3 a quarter | Stability -3, government strength -1; against a great power, its budget -1 IP | 20% a quarter |
| **Cyber defence** (Security group, IP) | 3 IP a quarter | Friendly countries only (alignment 10+). Halves grey-zone damage and makes hostile operations there 50% more likely to be caught | - |

Cyber defence pays in goodwill too (base impulse +4).

### Blame, false flags and tensions between countries

This is how operations "turn countries on each other".

- **Misattribution:** when a grey-zone operation is exposed, 35% of the time the
  wrong party is blamed. Half the time that is a rival power, half the time a
  neighbouring country.
- **False flags** (undersea cables, levels 2-4) pin the blame on rival A, rival B or
  the target's least friendly neighbour (the "scapegoat"). They work 60% of the time.
  If they are uncovered, the penalty is **doubled**.
- **Tension between countries** (0-100) builds when one country is blamed for an attack
  on another (+25 each time). It falls by 3 a quarter.
  - **At 50+:** both countries lose 1.5 stability a quarter.
  - **At 80+:** border clashes. Both countries go to conflict level 2 at least.
- The dossier's Security tab lists each country's tensions.

### State cyber theft by smaller countries

- **North Korea** starts with a level 3 capability (`data_src/cyber_2026.json`). Its
  hackers stole a reported ~$2 billion in crypto in 2025, including ~$1.5 billion from
  Bybit, which the FBI attributed to North Korea.
- Each quarter it steals from a great power it is hostile to, or from one of that
  power's close allies. Victims lose a little growth, the thief gains military funding
  and stability, and big heists make the news.
- Sanctions on the thief, and cyber defence in the victim, reduce the take.

### Trade wars between the great powers

v0.2.1 found that sanctions on a great power did nothing. Powers now have economies
that grow (US 2.0%, China 4.3%, Russia 1.0% a year), and a trade war hits them.

- **Trade war (tariffs)**, Economic group, levels 1-3, cost 1/2/3 IP a quarter. Only
  a rival great power can be targeted.

| Level | Target's growth | Target's budget | Your growth | Your budget |
|---|---|---|---|---|
| 1 | -0.15% | -1 IP | -0.10% | 0 |
| 2 | -0.30% | -2 IP | -0.20% | -1 IP |
| 3 | -0.50% | -3 IP | -0.35% | -1 IP |

- Countries that send 25% or more of their trade to the target lose 0.05% growth per
  level (collateral damage).
- **The game starts with US-China tariffs at level 1 in both directions,** as in 2025.
- **Tit for tat:** the US and China AIs match a rival's tariffs, up to level 2.
  Russia rarely uses tariffs.
- **Great powers can only be targeted** by tariffs, state hacking and cyber theft. All
  other actions say: "Great powers respond only to trade wars, state hacking and cyber
  theft."

### Advisory board

- **Open it from** the Start menu, or from **Ask the advisors** in a country dossier
  (which then gives advice about that country only).
- **The advisors** are fictional:
  - Dana Whitlock, Diplomacy;
  - Gen. Marcus Hale, Defence & intelligence (Security and Shadow moves);
  - Priya Raman, Economy.
- **What they suggest:** each advisor offers up to two moves, with a plain reason, for
  example "Cyber theft (crypto heists) - China". The suggestions use the same
  valuation as the rival AI. A on a suggestion applies it.

### China balance and par scoring

In v0.2.2 China won all 8 test games. Changes:

- **China's speciality** now covers loans and resource deals only (25% off). Aid is
  no longer discounted.
- **Shared headroom:** positive moves have less effect in a country that already likes
  the other powers.
  - Factor: `clamp(1 - others_positive / 140, 0.25, 1)`.
  - `others_positive` is the sum of the country's positive alignment with the other two
    powers.
  - This stops a country warming to everyone at once, as India did.
- **Treaty cohesion:** information campaigns erode rivals half as much in a country
  with a level 2+ treaty with that rival. Erosion is now 2 a quarter.
- **Rivalry:** China and Russia count each other's losses at 35%, not 100%. They
  compete with each other far less than either competes with the US.
- **Par scoring:** the winner is the power with the highest **Standing gained minus its
  par**.
  - **Pars:** US +7, China +15, Russia +6.
  - Par is the average gain of each power when the AI plays all three. It allows for
    China's growing economy.
  - The results screen shows gain, par and score.

> **For Yiddifliddi to confirm:** par scoring and the par values, and the grey-zone numbers
> above.

### Other

- **Alt+F4** quits the game, which is how Batocera's hotkey exit closes ports.
- The action wheel says when an action works through the economy, stability or
  intelligence, rather than through alignment. In that case it shows no alignment
  forecast.
- **Fix:** government and rebel strength are now worked out at the start of the game.
  Before, the dossier showed 0.0 until the first quarter ended, and the AI misjudged
  rebel prospects in its first quarter.

### Results: 12 AI-only games (`balance_stats.gd`)

| | US | China | Russia |
|---|---|---|---|
| Average Standing gained | +7.2 | +15.8 | +8.6 |
| Wins with par scoring | 4 | 3 | 5 |
| Shadow moves per game | 0.2 | 2.8 | 8.9 |

**Per game:**

- **Turmoil:** 1.4 revolutions and 1.9 coups;
- **Exposures and blame:** 12.1 exposures, 2.2 times a rival power blamed, 1.5
  neighbour accusations;
- **Grey-zone events:** 1.4 cable cuts and 6.4 North Korean heists;
- **Border clashes:** 0 (rare by design).

**Open points:**

- **Par values:** Russia now averages +8.6 against its par of +6, so its par may need to
  rise to about +8. Not changed without Yiddifliddi's approval.

- **US AI:** it almost never uses Shadow moves. Its doctrine favours alliances, and
  grey-zone ops rarely beat a treaty for it.
- **Test bench:** `tools/mechanics_sim.py` does not model shared headroom. The parity
  checks are unaffected because they use countries with no other friends.

## 15c. What v0.2.4 changes (approved by Yiddifliddi, 12 Nov 2026)

Yiddifliddi confirmed par scoring, the grey-zone numbers, and that the US AI should use Shadow
moves. He also asked why it didn't.

### Why the US AI never used Shadow moves

Measured over AI-only games with a diagnostic of the AI's own valuations:

1. **Sanctions filled its intelligence budget.** Each power keeps part of its budget for
   hostile moves (US 15%, about 3.5 IP a quarter). Sanctions counted as hostile moves,
   and the US rates sanctions highly (style 1.1), so they took that budget every time.
   Unlike Shadow moves, they were never rotated out, so the budget stayed full for the
   whole game.
2. **Its grey-zone options fell short.** The US doesn't do crypto theft (style 0).
   Espionage scored about 0.25 against the 0.30 bar, and jamming about 0.10.
3. **Shadow moves are a challenger's tool.** Most of the world already likes the US,
   so its Influence earns more when spent on friends. Information campaigns only erode
   rivals; they never add to your own Standing. Exposure costs most where a country
   likes you. Russia is disliked almost everywhere, with a small budget, so the same
   moves suit it.

**Test: what each US choice was worth (12 AI-only games each)**

| US AI | US Shadow moves | US gain | Russia gain |
|---|---|---|---|
| v0.2.3 (sanctions fill the budget) | 0.2 | +7.2 | +8.6 |
| Sanctions out of the budget (v0.2.4) | 4.8 | +16.0 | +4.7 |
| No hostile moves at all (test only) | 0 | +31.1 | +10.6 |

**Finding:** the AI's sanctions cost the US far more Standing than they cost its rivals.
And under the current rules, information campaigns cost the US more than they gain. A
US player who avoids hostile moves does best.

**Two other variants were rejected:**

- **Releasing the unused budget to ordinary moves:** little effect (US +17.5).
- **Making the US favour espionage:** Russia's operations kept being uncovered, and its
  average fell to -3. Espionage also fed on itself, because each side's spying counted
  as a target for the other side's spying.

### The change

- **Sanctions** no longer count towards the intelligence budget. They compete with
  ordinary moves, and the yearly clean-up stops them only when they no longer pay. In
  practice the AIs now rarely start new sanctions. Real sanctions in force on 1 January
  2026 are built into each country's starting attitudes, so they are unaffected.
- **Result:** the US AI now runs about 5 information campaigns a game, where both rivals
  are gaining ground (mainly Brazil and Indonesia).
- **Documentation fix:** v0.2.3 also lowered Russia's intelligence budget from 30% to
  25%. That is now recorded here and in the code.
- **Also fixed:**
  - the title screen's version line overlapped the button hints, and still said
    advisors were to come;
  - the self-play tool left the title screen showing behind the game.

### Pars re-measured

Changing the AI changes what an average game looks like, so the pars were measured
again.

- **New pars:** US +16, China +15, Russia +4 (were US +7, China +15, Russia +6).
- **Averages:** US +16.9, China +15.0, Russia +3.8, over 48 AI-only games with seeds
  100-123 and 200-223.
- **Wins with the new pars:** US 16, China 15, Russia 17 out of 48.
- **Russia's par:** Yiddifliddi approved raising it to about +8, based on the v0.2.3 games. With
  the US now running information campaigns, Russia's average fell to +3.8. A par of +8
  would let it win only rarely, so +4 is used instead.

> **For Yiddifliddi to confirm:** the new pars (US +16, China +15, Russia +4).

**Per game, over 24 games with seeds 200-223:**

- **Shadow moves started:** US 5.0, China 2.3, Russia 9.1;
- **Turmoil:** 1.4 revolutions, 1.6 coups;
- **Exposures:** 16.6;
- **Grey-zone events:** 1.2 cable cuts and 6.3 North Korean heists.

### Open design question

- **Problem:** Shadow moves have no upside for your own Standing. That makes them weak
  for any power that is already liked, and for a human playing the US.
- **Possible fixes, for a later version:**
  - information campaigns that aren't exposed also nudge the country towards you;
  - espionage reveals rivals' plans, or gives the advisors better advice.

## 15d. What v0.2.5 adds: the information war (approved by Yiddifliddi, 12 Nov 2026)

Yiddifliddi chose both fixes proposed in section 15c, and asked for fake news campaigns "to
counter". He picked the "attack and defence" option: a fake news action plus a defence
against it.

### Information campaign: a nudge while hidden

- **Nudge:** each quarter the campaign is not exposed, the sponsor gets
  `impulse(2.0, need 1, streak, alignment, others_positive)`. That is the normal
  positive impulse (section 4.3), with trust, headroom, shared headroom and fatigue, so
  it fades the longer the campaign runs.
- **Unchanged:** erosion of rivals (-2 a quarter), the election tilt (+6), the cost (3 IP)
  and exposure (10%).
- **Size:** in Mexico (US +25) the first quarter is worth +1.06 to the US.

### Fake news campaign (new, Shadow)

| | Information campaign | Fake news campaign |
|---|---|---|
| Cost | 3 IP a quarter | 2 IP a quarter |
| Erodes rivals | -2 a quarter | -4 a quarter |
| Nudge towards you | +2 (while hidden) | none |
| Unrest | - | stability -1.5 a quarter |
| Election tilt | +6 | +10 |
| Exposure | 10% a quarter | 20% a quarter |
| Backlash | -6 there, Standing -1 | -9 there, Standing -1.5 |

- **Intelligence budget:** fake news counts as a hostile move, so it is paid from it
  (section 15c).
- **Testing note:** at 3 IP the AI never chose fake news, because an information
  campaign always scored higher and Russia's budget (about 3 IP) only covers one
  campaign at a time. At 2 IP, Russia uses it about 3 times a game. In 8 test games
  all 27 fake news campaigns started within a year of an election: Russia's in the UK
  and Germany, China's in India. The US answered with counter-disinformation in
  Germany, India, the UK, France and Japan.

### Counter-disinformation (new, Diplomatic)

- **Terms:** 2 IP a quarter, base impulse +2. Countries with alignment +10 or more;
  not the great powers.
- **Effects:** rivals' information and fake news campaigns in that country:
  - have **half** the effect (`COUNTER_EFFECT` 0.5): erosion, nudge, election tilt and
    unrest;
  - are **50%** more likely to be exposed (`COUNTER_EXPOSE` 1.5). This stacks with
    cyber defence.
- **AI valuation:** goodwill plus protection, `w x 0.5 x (rival campaign erosion) x 3 / 100`.

### Espionage: hidden moves, rivals' plans, better advisors

- **Hidden moves:** rivals' Shadow moves are hidden from you. You know of one only if:
  - it was exposed and pinned on the right power (`known`); or
  - you run espionage (State hacking level 1) in that country.

  Functions: `knows()`, `known_ops()`.
- **Rivals' plans:** `rival_plans(p, i)` returns, for each rival, the move its AI rates
  highest in that country right now (`Ai.likely_move`). It uses the same valuation and
  thresholds as the real AI, so it is a good but not certain forecast. It shows:
  - in the dossier's *Intelligence* section;
  - as briefing reports for your 3 most important spied countries.

  New rival operations in spied countries are also reported.
- **Advisors:**
  - **Knowledge:** they use only your knowledge (`_value(..., know = true)`). Espionage
    is valued from known operations, plus suspicion where a rival leads you by 10+
    (0.25 per rival).
  - **Counters:** counter-disinformation is valued only against rival campaigns you
    know about.
  - **Get in first:** where espionage shows a rival planning a goodwill move, your
    goodwill moves there are rated 25% higher.
  - **What you see:** suggestions for spied countries carry an *Intel:* line, and
    Gen. Hale's note lists what espionage found.
- **Limit:** rival AIs still see everything; knowledge limits apply only to you and your
  advisors.

### Results: 48 AI-only games (seeds 100-123 and 200-223)

| | US | China | Russia |
|---|---|---|---|
| Average Standing gained | +14.0 | +15.6 | -3.0 |
| Median | +14.8 | +15.9 | -2.6 |
| Shadow moves per game | 5.5 | 8.4 | 12.6 |
| Information campaigns per game | 4.8 | 6.8 | 4.1 |
| Fake news campaigns per game | 0 | 0.5 | 3.0 |
| Counter-disinformation per game | 8.6 | 0 | 0 |
| Standing lost to exposures | -4.5 | -5.3 | -15.5 |

- **New pars:** US +15, China +16, Russia -3, the rounded medians. With these, wins are
  US 15, China 17, Russia 16 out of 48. The rounded means (14 / 16 / -3) would give
  20 / 15 / 13.
- **Per game:** 0.65 revolutions, 2.6 coups and 22.8 exposures (v0.2.4: about 1.5, 1.5
  and 17).
- **Fewer revolutions:** rivals now spend their intelligence budgets on campaigns rather
  than arming rebels. DR Congo now usually ends in a coup rather than a revolution.

> **For Yiddifliddi to confirm:**
> - the new pars (US +15, China +16, Russia -3);
> - fake news at 2 IP;
> - the side effect on coups and revolutions.

## 15e. v0.2.6: coups and revolutions, and a misinformation strategy tested

### Coups and revolutions (approved by Yiddifliddi: "balance it slightly")

- **Cause, measured:** v0.2.4 vs v0.2.5 over 16 games each. Russia armed rebels 1.2
  times a game in v0.2.4 and 0.4 in v0.2.5, because its covert budget now went on fake
  news. In DR Congo, revolutions fell from 16 to 6 and coups rose from almost none to 15.
- **Rejected:** taking arms to rebels out of the covert budget. In the ordinary pool it
  never beat goodwill moves, so the AI stopped arming rebels altogether.
- **Change:**
  - revolution chance 35% a quarter once rebels have led for 4 quarters (was 25%);
  - coup chance `(40 - stability) x 0.005` (was 0.006).
- **Result over 48 games:**
  - per game: 0.95 revolutions and 1.95 coups (v0.2.5: 0.65 and 2.6);
  - DR Congo: 29 revolutions and 25 coups.
- **Pars:** US +14, China +15, Russia -3, the rounded means of 13.8, 15.1 and -3.4.
  Wins come out 17 / 16 / 15.

### Test: one power plays misinformation against the AI

Yiddifliddi asked how the AI reacts in a single-player game if you concentrate on
misinformation.

**Method.** `tests/style_test.gd` makes one power:

- put up to 60% of its budget into fake news campaigns in the biggest countries where a
  rival leads it;
- drop an exposed campaign and pick a new target;
- play the rest of its budget normally.

Each power was tested for 6 games (seeds 300-305), against the same seeds played
normally.

| Misinformation player | Its gain (change) | US | China | Russia | Fake news started / exposed | Its Standing lost to exposures |
|---|---|---|---|---|---|---|
| (normal play) | - | +13.3 | +9.2 | -4.0 | - | - |
| US | -34.4 (-47.7) | - | +10.4 | -10.3 | 38.2 / 20.8 | -35.1 (normal -5.0) |
| China | +2.9 (-6.3) | +5.2 | - | +4.8 | 16.7 / 8.5 | -15.2 (normal -7.2) |
| Russia | -11.5 (-7.5) | +7.2 | +18.5 | - | 12.3 / 6.2 | -18.2 (normal -14.2) |

**AI reaction**

| Reaction | US AI | China AI | Russia AI |
|---|---|---|---|
| Counter-disinformation | 10.5-12.8 a game (8.0 normally), 7.7-11.5 of them in the attacker's targets | 0 | 0 |
| Espionage in the attacker's targets | up to 1.8 a game | under 1 | under 1 |
| Retaliation (campaigns in countries that like the attacker) | no change | no change | no change |
| Diplomatic pressure or sanctions on the attacker | none | none | none |

**Why China and Russia don't defend**

- **Budgets:** they keep their budgets almost fully committed, with about 2 IP free a
  quarter.
- **Ratings:** they rate counter-disinformation at 0.1-0.5 per IP, against 0.46 for
  their best ordinary move (China: loans) and 1.18 (Russia: arms to governments).
- **No threat logic:** the AI has no "we are under attack" rule that would move money
  to defence.

**Findings**

1. **All-out misinformation is a losing strategy for every power.** It cost the
   attacker 6 to 48 Standing, against 6 to 8 for its main target. The power that stayed
   out of it gained most and won every game in the China and Russia tests.
2. **The defence is mostly exposure, not the AI.** Half or more of the campaigns were
   caught, and each one costs goodwill there and Standing.
3. **AI responses are lopsided.** Only the US defends, and nobody retaliates.

### How a country knows it is being targeted: key indicators

These are the warning signs that real monitors look for:

- **monitors:** platforms' takedown reports, independent researchers (for example
  DFRLab, Graphika, EU DisinfoLab), government agencies (for example France's VIGINUM,
  the EU's EEAS) and intelligence services;
- **result:** attribution to a sponsor often takes months.

| Indicator | What it looks like |
|---|---|
| Coordinated inauthentic accounts | Clusters of new or hijacked accounts posting the same words, images or links within minutes; round-the-clock posting; AI-generated profile photos |
| Unnatural spikes | A story or hashtag suddenly trends with many shares but little genuine discussion, often on several platforms and in several languages at once |
| Laundering | A claim starts on an obscure site, a fake "local news" site or a cloned copy of a real outlet, then is picked up by foreign state media and paid or sympathetic influencers. Example: Russia's "Doppelganger" operation copied the websites of European newspapers |
| Timing | Surges just before elections or referendums, or during a crisis |
| Content fingerprints | Forged documents, deepfakes, material recycled from earlier campaigns, translation errors, divisive wedge issues pushed on both sides at once |
| Money and infrastructure | Undeclared paid promotion; domains and ad accounts registered together; hosting shared with known operations. Example: Romania's Constitutional Court annulled the first round of the November 2024 presidential election after declassified intelligence described a coordinated TikTok campaign and undeclared funding |
| Effects | Opinion on one issue shifts sharply without a matching real event |

**In the game today** there is no warning stage. A campaign is either hidden or exposed:

- **Exposure chance:** 10% a quarter for an information campaign and 20% for fake news,
  x1.5 with counter-disinformation, x1.5 with cyber defence, plus a 30% chance a quarter
  from a rival's espionage.
- **The only clue before that:** your alignment there falls while the dossier says its
  natural level is drifting *up*.

### Proposed for v0.2.7 (built in v0.2.11-v0.2.12, see section 15j)

**1. Warning signs before attribution**

- **Detection:** each quarter a campaign runs, each power it erodes builds up detection
  in that country.
  - **Base rate:** fake news is noisier than an information campaign.
  - **Multipliers:** x1.5 within a year of an election, x1.5 with its own
    counter-disinformation there, x1.5 with cyber defence.
- **Stage 1: warning signs, no culprit named.**
  - **Briefing:** "Signs of a disinformation campaign in Germany: bot networks and
    cloned news sites. Source unknown."
  - **Dossier (Relations tab):** "Unexplained erosion: -4 a quarter (suspected
    disinformation)".
  - **Response:** you can counter or start espionage before you know who is behind it.
- **Stage 2: attribution,** as now, by exposure or espionage.

**2. AI threat response**

- **Defend:** when an AI sees warning signs in a country that matters to it, it rates
  counter-disinformation and espionage there x2. It may drop its weakest move to pay for
  them.
- **Retaliate once the culprit is named,** in proportion to the attack:
  - first, diplomatic pressure and a counter-campaign in a country that likes the
    attacker;
  - for repeated attacks, sanctions.

  This would feed World Tension in v0.3.0.
- **Expected effect:** misinformation becomes risky against all three powers, not just
  the US.

**3. Small fix found while testing** *(done in v0.2.11: `defended(i, against)` now counts only other powers' cyber defence)*

- **Problem:** your own cyber defence in a country also makes your own covert operations
  there 50% more likely to be exposed, because `defended()` counts any power.
- **Proposal:** only a rival's cyber defence should count.

## 15f. v0.2.7: power profiles (approved by Yiddifliddi, 12 Nov 2026)

Yiddifliddi asked for each power to be profiled by what it is good at: China at trade wars,
Russia at misinformation, the US at cyber and arming rebels. He chose "cheaper and
stronger" and the researched profiles.

### Rules (`Rules.STRENGTHS`, `WEAKNESSES`, `effect()`, `expose_mult()`)

| Power | Strengths: cost x0.75, effect x1.5, exposure x0.75 | Weaknesses: effect x0.75, exposure x1.25 |
|---|---|---|
| US | cyber, hack, arms_rebels, treaty | fake_news |
| China | tariffs, loan, resource_deal, hack | fake_news, arms_rebels |
| Russia | info, fake_news, contractors, arms_govt, cables, jamming | aid, trade, loan |

**Why these strengths**

- **US:** the most capable offensive cyber power; a long record of arming partners and
  insurgents; the widest alliance system.
- **China:** the main trading partner of most countries, with a record of import bans
  and export controls used as leverage; Belt and Road lending; large-scale cyber
  espionage.
- **Russia:** sustained information operations; private military companies in Africa
  and the Middle East; suspected sabotage and GPS jamming around the Baltic.

**Why these weaknesses**

- **The US and China:** state disinformation that gains little traction abroad.
- **China:** no history of arming rebels.
- **Russia:** a small economy, so its aid and trade offers carry less weight.

**What "effect" scales**

- **Goodwill:** positive impulses, including the treaty's +6.
- **Military:** government and rebel strength added (`gov` / `reb`).
- **Covert operations:**
  - cyber: growth and stability damage;
  - hacking disruption: stability and government strength;
  - espionage: the chance to expose a rival operation;
  - cable cuts: their damage;
  - jamming: strength lost by the side you jam.
- **Campaigns:** erosion, nudge, unrest and election tilt.
- **Tariffs:** the target's growth and budget hit. The budget hit is `int(level x 1.5)`,
  so 1 / 3 / 4 IP.

Backlash, exposure penalties and the impulses of hostile moves are not scaled.

### AI

- **Valuations:** the AI's values use the same multipliers.
- **Style weights** are raised for strengths and lowered for weaknesses:
  - US: cyber 1.0, arming rebels 0.8, hacking 1.0, fake news 0.1;
  - China: tariffs 1.0, hacking 1.2, fake news 0.3, arming rebels 0.05;
  - Russia: information 1.2, fake news 1.3, cables 1.0, jamming 1.0, aid 0.3, trade 0.5,
    loans 0.4.
- **Trade wars** (`_retaliate`):
  - any power with tariff style 0.3+ matches a rival's tariffs (cap 2);
  - a power strong at trade wars matches up to 3, and escalates one step above the rival
    at most once a year;
  - if the rival has no tariffs, it eases off one step a year.
  - Fixed: until now the AI never weighed tariffs on its own, because the great powers
    are not in its list of target countries.

### Results: 48 AI-only games (seeds 100-123 and 200-223)

| | US | China | Russia |
|---|---|---|---|
| Average gain | +6.3 | +12.8 | -2.7 |
| Budget at the end | 18 IP | 19 IP | 12 IP |
| Standing lost to exposures | -1.0 | -6.8 | -21.8 |

**Strength moves started per game:**

- **US:** cyber 2.6, hacking 2.0, arming rebels 0.2;
- **China:** espionage 8.8, loans 12.4 (plus the trade war: China reaches level 3, the
  US matches at 2);
- **Russia:** fake news 9.1, cables 1.3, jamming 1.7.

**Pars:** US +6, China +12, Russia -2 (within 1 of the means). Wins come out 15 / 17 / 16.

**Side effects**

- **Exposures:** about 36 a game (v0.2.6: 23), mostly Russian operations, many caught
  by Chinese espionage.
- **Coups and revolutions:** they tipped back towards coups, because rebels get less
  outside help. The odds were nudged again (revolution 45% a quarter after a year of
  rebel advantage, coup x0.0045). Result: 0.65 revolutions and 1.9 coups a game.
  Revolutions remain below the approved target of about 1.
- **Arming rebels:** the US AI rarely does it (0.2 a game). The opportunity needs a
  major insurgency in a country leaning to a rival.

> **For Yiddifliddi to confirm:**
> - the pars;
> - whether to give rebels their own regional backers (for example Rwanda and M23),
>   so revolutions don't depend on great-power arms.

## 15g. v0.2.8: research skill tree and regional capabilities (approved by Yiddifliddi, 12 Nov 2026)

Yiddifliddi asked for "a branch where countries can research new capabilities like an RPG style
skill tree". He chose:

- **1A:** research points from the economy;
- **2A:** four shared branches, with unique per-power trees (option B) planned for a later
  version;
- **3B:** regional powers gain capabilities too;
- **4A:** this git branch.

### Research points

- **Income:** `2 + sqrt(GDP / $1 trillion)` a quarter, rounded: US 7, China 6, Russia 3
  in 2026. It grows with the economy and is separate from Influence and the covert fund.
- **Spending:** `research(p, node)` unlocks a node at once if affordable. Otherwise the
  node becomes the target and unlocks automatically at the end of a quarter once the
  points are there.
- **Discount:** a node whose related actions include one of p's strengths costs x0.75.
- **Code:** game state `rp`, `researched`, `research_target`, `tech`.

### The tree (`Rules.RESEARCH`, `RESEARCH_LAYOUT`)

| Branch | Tier 1 (15) | Tier 1 (15) | Tier 2 (30), needs the first tier 1 | Tier 3 (50), needs tier 2 |
|---|---|---|---|---|
| Economic | supply_chains: tariffs, sanctions effect x1.25 | dev_bank: aid, loans -1 IP | export_controls: unlocks Export controls | payments: tariff and export-control damage against you x0.5 |
| Security | drones: arms_govt, arms_rebels x1.25 | logistics: troops, advisers cost x0.75 | regime_security: unlocks Regime protection | satellites: your jamming x1.5; rivals' jamming of governments you back x0.5 |
| Diplomatic | summits: visit cap 6, visits x1.25 | media_fund: your counter-disinformation leaves 35% (was 50%) | mediation: unlocks Mediation | alliances: treaties cost x0.75; erosion of your level 2+ treaty partners x0.25 (was x0.5) |
| Shadow | zero_days: cyber, hack x1.25, exposure x0.75 | bot_farms: info, fake_news x1.25 | attribution (needs zero_days): see rivals' Shadow moves where align >= 30; exposure there x1.25 | ai_influence (needs bot_farms): info, fake_news x1.25, exposure x0.75 |

**How upgrades combine**

- **Calculation:** they multiply with the power profile in `GameState.action_cost`,
  `effect` and `expose_mult`. All simulation and AI code goes through these.
- **Cap:** the tariff budget hit stays capped at `level + 1` (at most 4 IP).

**New actions**

| Action | Group | Cost | Effect |
|---|---|---|---|
| Export controls | Economic | 2 IP | A great power only. Growth -0.25% and budget -1 IP a quarter for the target; your own growth -0.05% |
| Regime protection | Security | 2 IP | Friendly governments (align 20+). Base +3, government strength +1, coups there x0.5 |
| Mediation | Diplomatic | 2 IP | Conflict level 2+, align 0+. Base +3. 15% a quarter to lower the conflict by one level, with stability +3 |

### AI research

- **Plans:** each power follows a fixed order (`Ai.RESEARCH_PLAN`) that matches its
  profile:
  - US: cyber, summits, drones, attribution;
  - China: the economic branch, then cyber;
  - Russia: bot farms, drones, AI-driven influence, regime protection.
- **Export controls:** added in the trade-war step once the rival's tariffs reach
  level 2; dropped when the rival removes them.

### Regional capabilities (`data_src/capabilities_2026.json`)

- **Starting data:** drone and cyber levels (0-3) and ceilings for 13 countries, with a
  source note each: Turkey, Iran, Israel, Ukraine, North Korea, India, Pakistan, Saudi
  Arabia, UAE, South Korea, Japan, Azerbaijan, Taiwan.
- **Growth:** each year (end of Q4) a country below a ceiling has a 30% chance to go up a
  level, with news.
- **Drones:** government strength +0.75 per level.
- **Cyber:** great powers' covert operations there are 10% more likely to be exposed per
  level.

### Testing and balance (48 AI-only games, seeds 100-123 and 200-223)

**Fixes made during testing**

- **Bot farms:** they first cut campaign costs by 1 IP, which made fake news 1 IP.
  Russia's AI then ran 18 fake news campaigns a game and lost 43 Standing to exposures
  (average gain -24). Bot farms now give x1.25 effect instead.
- **Fake news:** gained `max_running` 3.
- **Regime protection and mediation:** cut from 3 IP to 2 IP. This made no difference
  to the AI, which values them at 0.16-0.36 per IP against 0.67-1.11 for its best
  ordinary moves. It researches them but rarely uses them. They are mainly the player's
  tools.

**Results**

| | US | China | Russia |
|---|---|---|---|
| Research nodes by 2035 | 12 | 12 | 4 |
| Average gain | +14.1 | +21.7 | -1.3 |
| Export controls started a game | 1.0 | 1.0 | 0 |

- **Pars:** US +14, China +22, Russia 0. Wins come out 15 / 17 / 16.
- **Per game:** about 0.6 revolutions, 1.75 coups and 37 exposures.

### Planned: unique trees for each power (option B)

Each power would add a signature branch alongside the shared four:

- **China:** rare-earth export controls, a digital yuan, port deals;
- **Russia:** troll farms, a shadow tanker fleet, energy cut-offs;
- **the US:** Cyber Command, dollar swap lines, intelligence-sharing alliances.

These need Yiddifliddi's design approval first.

> **For Yiddifliddi to confirm:**
> - the pars;
> - research income;
> - the tree contents and costs;
> - when to start the per-power trees.

## 15h. v0.2.9: signature moves with cooldowns (approved by Yiddifliddi, 13 Nov 2026)

Yiddifliddi confirmed the v0.2.8 pars, research income and tree, and the per-power trees, and
asked: "for the heavy hitters let's have them cool down for so many moves so the choices
become tactical as well as strategic".

### Signature branches

- **Layout:** a fifth research branch per power (`Rules.SIGNATURE_LAYOUT`), three nodes
  in a chain.
- **Cost:** x0.75, so 15 / 26 / 41 research points.
- **Each node** unlocks a heavy-hitter action with these flags:
  - `owner`: only that power;
  - `one_off`: fires at the end of the quarter it is chosen in;
  - `heavy`: listed only once researched; the AI handles it separately;
  - `cooldown`: quarters before it can be used again.

| Action | Owner | Cost | Cooldown | Effect |
|---|---|---|---|---|
| swap_lines | US | 3 | 6 | Align 20+: growth +1 for 4 quarters, stability +8, base +8 |
| cyber_strike | US | 4 | 8 | Power: budget -3 and growth -0.5 for 2 quarters. Other country: stability -10, government -2 for 4 quarters. Exposure 25% |
| five_eyes | US | 4 | 12 | Ally with treaty 2+: `knows()` everything for 8 quarters; exposure x1.5 where the US has treaty 2+ |
| rare_earth | China | 3 | 8 | Power: budget -3 and growth -1 for 4 quarters (x0.5 if it has `payments`); China growth -0.3 |
| port_deal | China | 5 | 6 | Coastal, align 0+: base +10, trade +10, growth +0.5 for 6 quarters |
| digital_yuan | China | 4 | 12 | Partner with 25%+ trade: for 8 quarters, an extra impulse of 1.5 a quarter in every country with 25%+ trade with China; budget +2 |
| energy_cutoff | Russia | 2 | 6 | Trade with Russia 3%+: base -8, growth -1.5 and government -1.5 for 2 quarters, stability -8 |
| shadow_fleet | Russia | 2 | 10 | Coastal, align 0+: budget +3 for 6 quarters; 15% a quarter Standing -1 |
| expedition | Russia | 4 | 10 | Align 10+, fragile: government +5 and coup-proof for 8 quarters, base +10; 15% scandal (Standing -2) |

**Also**

- **Cables:** the existing one-off "Cut undersea cables" gained `cooldown` 4.
- **Code:** `ready_at[p][aid]` is set when a one-off with a cooldown is cleared at the end
  of its turn. `can_act` returns "Recharging: ready again in N quarters."
- **Lasting effects:** country `timed` and `power_timed[p]` entries hold kind, amount
  and until.

### AI

- **When it fires:** `Ai._signature` runs each quarter after research. A move fires if
  it is researched, recharged and has a target under that move's rule of thumb:
  - cyber strike: the rival power doing best against its par;
  - rare-earth ban: a rival power in a trade war with China;
  - energy cut-off: a dependent, rival-leaning country with stability under 50;
  - the others: the highest-weight valid target.
- **Paying for it:** if short of Influence, it ends its most worn-out ordinary
  commitments (streak 4+).
- **Research plans** include the signature nodes. Russia researches AI-driven influence
  before its signature tiers 2-3, because researching them first left its campaigns
  over-exposed (average gain -17 instead of -10).

### Fixed while testing

- **Fatigue memory:** stopping and restarting an action reset its fatigue. The AI did
  this by accident when freeing Influence, starting loans 44 times a game. Fatigue is
  now remembered for 4 quarters (`stopped[p]`).
- **AI targeting:** signature targets are chosen ignoring affordability, and the budget
  is freed afterwards. Before this fix, three moves almost never fired.
- **Forecasts:** one-off moves are forecast as a single impulse ("one-off boost").
- **Action wheel:** strength, weakness and recharge notes moved to their own line. The
  long cost row could stretch the panel off screen.

### Results: 48 AI-only games

| | US | China | Russia |
|---|---|---|---|
| Signature moves a game | swap lines 6, cyber strike 4, Five Eyes 2 | rare-earth ban 5, port deal 5, digital yuan 2 | energy cut-off 3, shadow fleet 1, expedition 0 |
| Average gain | +9.5 | +27.3 | -10.0 |

- **Pars:** US +10, China +27, Russia -10. Wins come out 16 / 17 / 15.
- **Per game:** about 0.55 revolutions, 1.85 coups and 40 exposures.

> **For Yiddifliddi to confirm:**
> - the nine signature moves (strength, costs, cooldowns);
> - the pars;
> - whether to even out the signature branches. China's are the strongest, and the AI
>   Russia never reaches its third.

## 15i. v0.2.10: Russia's late-game fade (approved by Yiddifliddi, 15 Nov 2026)

Yiddifliddi asked whether more research would make Russia stronger later in the game, and
agreed to tackle the cause, plus a small research boost.

### Diagnosis

The method: `_diag_research.gd` in scratch copies, 24 AI-only games, Standing gained by
year.

**Russia's trajectory in v0.2.9:**

| 2027 | 2029 | 2031 | 2033 | 2035 |
|---|---|---|---|---|
| +10.0 | +11.8 | +4.3 | -4.9 | -11.3 |

- **Exposures:** Russia lost 30 Standing a game to exposed operations.
- **Research alone:**
  - +2 a quarter: -13.3 at the end, with twice the signature moves;
  - +3 a quarter: -5.5.
- **The cause:** the AI left exposed operations running, so they could be exposed again
  each quarter. Each exposure costs Standing and goodwill.

### Changes

- **`Ai._drop_exposed`:** at the start of each plan, the AI ends any running operation
  of its own that has `known` set, meaning it was exposed and pinned on it. It is marked
  `burned_until = turn + 4` in `stopped`, and `Ai._burned` keeps `_best` and `_grey` away
  from that operation in that country until then. The player is unaffected.
- **`Rules.RESEARCH_BONUS`:** `[0, 0, 1]`, so Russia earns 4 research a quarter instead
  of 3.

### Results

**Russia's Standing gained, 24 games:**

| | 2031 | 2033 | 2035 | Exposures |
|---|---|---|---|---|
| Exposed operations dropped, no bonus | +7.8 | +2.5 | -3.3 | -23.7 |
| ... + 1 research a quarter (chosen) | +8.4 | +1.5 | -4.1 | -26.0 |
| ... + 2 research a quarter | +8.7 | +3.6 | -3.6 | -25.2 |

- **Pars,** over 48 games: US +8, China +29, Russia 0. The means are 7.9, 28.9 and -1.7.
  Wins come out 13 / 18 / 17.
- **Exposures:** about 33 a game (v0.2.9: 40).

## 15j. v0.2.12: warning signs, AI defence and retaliation (approved by Yiddifliddi, 16 Nov 2026)

These build the proposal in section 15e: warning signs, then the AI threat response. The
small cyber-defence fix shipped first as v0.2.11.

### Warning signs (`GameState._update_suspicion`)

- **Building suspicion:** each quarter, for each power q and each country where
  `align[q] > 0`, q gains suspicion for every rival campaign it hasn't identified:
  - an information campaign adds 8, fake news 16;
  - x1.5 within 4 quarters of an election in a non-autocracy;
  - x1.5 with q's own counter-disinformation there;
  - x1.5 with q's own cyber defence there;
  - x(1 + 0.1 x the country's cyber level).
- **Limits:** capped at 100, and it fades by 10 a quarter without campaigns.
- **Threshold:** at 30, `suspects(q, i)` is true. The player gets a news item, and the
  dossier shows `hidden_erosion(q, i)` as an unexplained loss.

### AI defence (`Ai._defend`)

- **Where:** the suspected countries, by weight, skipping those already countered or
  spied on.
- **What:** counter-disinformation if allowed (after `_make_room`), otherwise espionage
  (State hacking level 1). One response a quarter.

### AI retaliation (`Ai._answer`)

- **Grievances:** an exposed campaign (truthfully attributed) adds a grievance for every
  power it was eroding, `{by, turn, i, answered}`. Grievances are kept for 8 quarters.
- **Response:** each unanswered grievance gets one tool, or two if there are 2+
  grievances from that attacker in 8 quarters. Tools come from `RETALIATION[q]`:

| Power | First | Second |
|---|---|---|
| US | hack level 2 on the attacker's country | tariffs +1 (cap 2) |
| China | tariffs +1 (cap 3) | hack level 2 |
| Russia | information campaign in the country where the attacker is strongest (align 30+, top weight x align) | hack level 2 |

- **When it runs out:** if a tool is already in use or capped, the next is tried. When
  all are in use, the existing retaliation simply continues.
- **History:** a first version allowed all three tools for everyone. The US then fell
  back on information campaigns, its weakest tool, and its average gain dropped from
  +7.9 to -5.4.

### Results (48 games)

- **Retaliations a game:** US 5.9, China 1.0, Russia 1.8.
- **Warning signs the US sees:** 5.3 a game.
- **Counter-disinformation started a game:** Russia 2.0, China 0.5.
- **Averages:** US +7.9, China +28.5, Russia -1.7.
- **Pars:** US +8, China +28, Russia -2. Wins come out 17 / 16 / 15.

## 15k. v0.2.13: regional backers act for themselves (approved by Yiddifliddi, 18 Nov 2026)

- **Data:** `reg_backers` (rebels) and `reg_gov` (government) lists per country, from the
  starting foreign-backing data for non-great-power patrons.
- **Yearly** (`_regional_backers`, at Q2):
  - **Step up:** a rebel backer steps up by 1 with a chance of 10% + 5% per level of its
    own drone programme. Conditions: conflict 2+, the backer is not sanctioned by a
    great power, the rebels are at 0.5-0.9 of the government's strength, and the backer
    is at most one level above where it started.
  - **Government answers:** each government backer then answers with 50% chance (same
    cap).
  - **Ease off:** a backer drops by 1 with a 30% chance when the conflict is 1 or less,
    or when it is sanctioned.
- **After a revolution:** the rebels' backers become the new government's backers.
- **Dropped:** a drone-supply bonus to rebel strength, tested at 0.5 and 0.25 per level
  of the backer's drones (6.4 and 3.5 revolutions a game).
- **Result (48 games):**
  - **Per game:** 1.3 revolutions (DR Congo, Yemen, Lebanon, Palestine) and 2.3 coups.
  - **Pars:** US +7, China +28, Russia -2.

## 15l. v0.3.0: standoffs, credibility, mediation and World Tension

Section 6 as built, with the choices made while testing.

- **Code:** `game/scripts/sim/standoffs.gd` (static functions on the game state) and
  `game/scripts/ui/standoff.gd` (the screen).
- **Provocative moves and Hurt (6.1):** troops 1.0, arms to rebels 0.9, expedition 0.8,
  cyber strike 0.8, rare-earth ban 0.7, treaty 0.6, contractors 0.5, energy cut-off
  0.5, arms to the government 0.4, advisers 0.4, sanctions 0.4.
- **Who objects:**
  - **Care** as in 6.1. **Stake** = Hurt x Care x sqrt(weight / average weight).
  - **Thresholds:**
    - a rival objects only if its Care is at least 0.25 and its Stake is above its
      threshold (US 0.25, China 0.28, Russia 0.22) x (1 + World Tension / 100);
    - each power objects to at most one move a quarter, you included.
  - **Expecting to prevail:** the challenger reads both ratios (6.3).
    - **Against a computer:** it objects if its ratio is 1.0 or more while the mover
      looks undetermined (ratio below 1.4). If the mover is determined, it objects
      only if it would itself go to a strategic alert (ratio 2.0 or more and Stake
      0.5 or more).
    - **Against you:** it can't read you, so it tests you if its ratio is 1.4 or more,
      or if it is 1.0 or more and you look undetermined.
  - **Never over the three powers' own countries:** pressure there is answered by
    retaliation (15j).
- **The computer's choices (6.3):**
  - **The ratio** r = its stake (+0.15 x Hurt if it is the mover) / the other side's
    stake x the other side's credibility / 100, plus its temperament (US 0, China -0.10,
    Russia +0.15) and World Tension / 200.
  - **At steps 1-3:**
    - **Back down** if r < 1.4 and the other side's ratio is 1.4 or more.
    - **Stand firm** if r is 1.4 or more.
    - **Back down** if r is 0.7 or less.
    - **Otherwise** stand firm with probability (r - 0.7) / 0.7.
  - **Foresight between computers:** when both ratios are 1.4 or more, the side that
    would lose at Forces on alert backs down at its next turn.
  - **At step 4 (going to a strategic alert):**
    - **Against a computer:** only if r is 2.0 or more and Stake is 0.5 or more.
    - **Against you:** always in that case. With r of 1.4-2.0 and Stake 0.35 or more,
      it goes with probability (r - 1.4) / 0.6.
  - **At step 5:** always back down. The computer never chooses war.
  - **Mediation:** it accepts if its ratio is below 1.4.
  - **Deterrence:** it skips a provocative move if a rival would object and its own
    ratio (with temperament) is below 0.85.
- **Mediation (6.4):**
  - **Chance:** 10% + World Tension / 4 (in %) at each step from 3.
  - **Who mediates:** the region's mediator (the EU, Qatar, the African Union, India,
    Brazil, ASEAN, Turkey or the UN).
  - **Terms:** the move drops one level, both sides pay 30% of the current cost, and
    World Tension falls by 10.
  - **Consent:**
    - between computers, one acceptance settles it;
    - if you accept, the computer must agree (ratio below 1.4) or the offer lapses;
    - if the computer accepts, you decide on your turn, and standing firm ends the
      offer.
- **Accidents (6.4):** 2% + World Tension / 1000 on reaching step 5, only in standoffs
  with you.
- **Outcomes:**
  - **The loser** pays at risk x the step cost.
  - **A public standoff** (step 2 and up) shifts every country 0.5 + 0.5 x (step - 1)
    towards the winner and half that away from the loser.
  - **Credibility** as in 6.3.
  - **If the mover loses,** its move is called off.
  - **War** sets `nuclear_war` and ends the game.
- **World Tension (6.5):**
  - **Rises:** starts at 25; +5 troops, +8 border clash, +2 coup, +4 revolution, +3 per
    standoff step above 2.
  - **Falls:** -4 a quarter down to a floor of 10.
  - **Coups:** the chance is multiplied by (1 + World Tension / 200).
  - **Not yet:** chokepoint closures (+10) arrive with chokepoints in v0.4.0.
- **Flow:**
  - **Your moves challenged:** when you end the quarter, rivals' objections to your new
    moves are played out first, one per rival, before the turn runs.
  - **Your challenges:** you challenge a rival move made last quarter from the dossier.
  - **News:** standoff news from your turn is carried into the next briefing.
- **Result (48 AI-only games):**
  - **Wars:** 0.
  - **Standoffs between computers:** 0.3 a game, all settled at the quiet word.
  - **Per game:** 1.4 revolutions and 2.5 coups.
  - **Pars:** US +6, China +29, Russia -3; wins 15 / 17 / 16.
- **Open question 6** (the nuclear war ending) is built as a sober "Nuclear war. Nobody
  wins." screen until you choose.

## 15m. v0.3.1: manual, How to Play, war ending, logo drafts (approved by Yiddifliddi, 18 Nov 2026)

- **Manual:** `docs/manual/MANUAL.md` -> `tools/build_manual.py` -> `RushOfPower-Manual.pdf`.
  - **Build chain:** pandoc, then Chromium via Playwright at A5, then pypdf.
  - **Generated tables:** actions, research and pars, written by `tests/dump_rules.gd`.
  - **Packaging:** shipped in `.data/RushOfPower/`.
- **How to Play:** `ui/how_to_play.gd`, eight pages, from the title screen and the menu.
- **War ending:** `ui/war_ending.gd` (answers open question 6, "more drama").
  - **Picture:** a screen-reading shader adds the red alert, the white impact flashes
    and the ash.
  - **Missiles:** tracks are quadratic arcs between points inside each side's homeland
    and the enemy's homeland and closest allies (defence pacts, or alignment 60+; up to
    4).
  - **Teletype:** JetBrains Mono.
  - **Timing:** the ash starts at 6.5 s, the verdict appears at 10 s and the button at
    11.5 s. A or B skips ahead.
- **Logo:** three Cold War retro drafts in `docs/logo/drafts/` (radar globe, escalation
  ladder, tension gauge), drawn as SVG by `tools/logo/make_logo_drafts.py`. Yiddifliddi
  chooses; v0.3.2 puts the choice in the game, the manual and Batocera.

## 15n. v0.3.2: the logo and Batocera artwork (approved by Yiddifliddi, 18 Nov 2026)

- **Logo:** draft 2, the Escalation ladder (`tools/logo/make_logo.py`, `docs/logo/`).
  - **Title screen:** a 1520 x 532 PNG with mipmaps, shown at 760 x 266.
  - **Manual cover:** the ink-on-paper version.
- **Batocera** (from its source: `es_systems.yml`; EmulationStation `FileData.cpp`,
  `Gamelist.cpp`, `HttpServerThread.cpp`):
  - **Media:** `images/RushOfPower-{image,thumb,marquee}.png` and
    `manuals/RushOfPower-manual.pdf` sit next to the launcher.
  - **Registration:** `RushOfPower.sh` posts one `<game>` entry with absolute paths to
    `http://127.0.0.1:1234/addgames/ports`.
  - **Safety:** it runs in the background with a 5 s timeout, once per version
    (`userdata/.media-registered-v<version>`, written only on HTTP 200 or 201).

## 16. Open questions for Yiddifliddi

1. **Playable sides:** US, China and Russia to start? Add the EU and/or India later?
2. **Start date:** before or after the January 2026 Venezuela operation and the
   February 2026 Iran war, or several scenarios?
3. **Disputed areas:** keep Natural Earth's de facto map, with places of limited
   recognition shown separately?
4. **Ongoing wars at the start** (Ukraine, Sudan, Myanmar, Gaza and others): start them
   as active conflicts in the simulation?
5. **Turn length:** quarterly turns over 10 years (40 turns) and a 20-turn short game?
6. ~~**Nuclear war ending:** a sober "no winners" screen, or something more dramatic?~~
   Answered: more drama (v0.3.1, section 15m).
7. **Leader names:** approve the parody rules and the first five names?
8. **Map rotation:** keep the flat map, add an endless east-west spin (LB/RB hold), or
   build a 3D globe view (bigger job)?
