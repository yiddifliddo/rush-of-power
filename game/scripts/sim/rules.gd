extends RefCounted
## Rush of Power v0.3.0 - the rules.
##
## Every number here comes from docs/DESIGN.md (sections 4-9) and matches the
## test bench in tools/mechanics_sim.py. Change them here and in the design
## document together.

const POWERS := ["USA", "CHN", "RUS"]
const POWER_NAMES := ["United States", "China", "Russia"]
const POWER_SHORT := ["US", "China", "Russia"]
const POWER_COLORS := [Color("4f86c6"), Color("d9534f"), Color("9b7bd1")]
const POWER_REGIME := ["democracy", "autocracy", "autocracy"]
## How much each pair of powers are rivals (US-China and US-Russia full rivals;
## China and Russia are partners with only a little rivalry).
const RIVALRY := [[0.0, 1.0, 1.0], [1.0, 0.0, 0.35], [1.0, 0.35, 0.0]]
const START_ASSERTIVENESS := [45.0, 40.0, 70.0]
## Covert fund (v0.2.3): money for grey-zone operations, separate from Influence.
const FUND_INCOME := [4, 4, 5]
const FUND_CAP := 20
## Base economic growth of the powers themselves (%/year), hit by trade wars.
const POWER_GROWTH := [2.0, 4.3, 1.0]
## Par: the Standing each power's AI gains in an average 10-year game. The winner
## is whoever beats their par by the most, so every power has a fair chance
## despite very different real-world starting positions.
## v0.2.3: US 7, China 15, Russia 6 (12 games).
## v0.2.4: US 16, China 15, Russia 4 (48 games, after the US AI stopped wasting
## its intelligence budget on sanctions).
## v0.2.5: re-measured over 48 AI-only games (tests/balance_stats.gd -- 24 100 and
## -- 24 200) after information campaigns gained a nudge and fake news and
## counter-disinformation arrived: medians US 14.8, China 15.9, Russia -2.6
## (means 14.0 / 15.6 / -3.0); pars 15 / 16 / -3 gave wins of 15 / 17 / 16.
## v0.2.6: re-measured over 48 games after coups were made slightly rarer and
## revolutions slightly likelier: means US 13.8, China 15.1, Russia -3.4; these
## pars (the rounded means) gave wins of 17 / 16 / 15 (US 14, China 15, Russia -3).
## v0.2.7: re-measured over 48 games after the power profiles and China's
## trade-war escalation (which costs both the US and China): means US 6.3,
## China 12.8, Russia -2.7; these pars (within 1 of the means) give wins of
## 15 / 17 / 16 (US 6, China 12, Russia -2).
## v0.2.8: re-measured over 48 games with research (the US and China research
## about 12 nodes, Russia 4): means US 14.1, China 21.7, Russia -1.3; these pars
## give wins of 15 / 17 / 16 (US 14, China 22, Russia 0).
## v0.2.9: re-measured over 48 games with signature moves (China's port deals and
## digital yuan bloc are strong; Russia's research reaches only two of its three):
## means US 9.5, China 27.3, Russia -10.0; pars 10 / 27 / -10 gave wins of 16 / 17 / 15.
## v0.2.10: re-measured over 48 games after the AI started shutting down exposed
## operations and Russia gained +1 research a quarter: means US 7.9, China 28.9,
## Russia -1.7; pars 8 / 29 / 0 gave wins of 13 / 18 / 17 (and 15 / 16 / 17 in v0.2.11).
## v0.2.12: re-measured over 48 games with warning signs, AI defence and
## retaliation: means US 7.9, China 28.5, Russia -1.7; these pars give wins of
## 17 / 16 / 15 (US 8, China 28, Russia -2).
## v0.2.13: re-measured over 48 games with active regional rebel backers: means
## US 6.8, China 27.8, Russia -1.6; these pars (the rounded means) give wins of
## 14 / 18 / 16.
## v0.3.0: re-measured over 48 games with standoffs (computer powers settle them early
## and never go to war): means US 6.3, China 28.4, Russia -2.6; these pars give wins
## of 15 / 17 / 16.
const PAR := [6.0, 29.0, -3.0]
## Shared headroom (v0.2.3): a country's warmth is limited in total. Positive moves
## shrink as the sum of its positive alignment to the OTHER powers approaches 140.
const SHARED_HEADROOM := 140.0
## Landlocked countries cannot have undersea cables cut.
const LANDLOCKED := ["AFG", "AND", "ARM", "AUT", "AZE", "BDI", "BFA", "BLR", "BOL", "BTN", "BWA", "CAF", "CHE", "CZE",
	"ETH", "HUN", "KAZ", "KGZ", "KOS", "LAO", "LIE", "LSO", "LUX", "MDA", "MKD", "MLI", "MNG", "MWI", "NER", "NPL", "PRY",
	"RWA", "SMR", "SRB", "SDS", "SVK", "SWZ", "TCD", "TJK", "TKM", "UGA", "UZB", "VAT", "ZMB", "ZWE"]
## The advisory board (fictional characters).
const ADVISORS := [
	{"name": "Dana Whitlock", "role": "Diplomacy", "initials": "DW", "color": Color("9cc4ff"), "groups": ["diplomatic"]},
	{"name": "Gen. Marcus Hale", "role": "Defence & intelligence", "initials": "MH", "color": Color("ffb38a"), "groups": ["security", "shadow"]},
	{"name": "Priya Raman", "role": "Economy", "initials": "PR", "color": Color("9be0b5"), "groups": ["economic"]},
]

# --- relationship model (DESIGN 4) ---------------------------------------------
const DRIFT := 0.06
const W_VALUES := 0.20
const W_TRADE := 0.20
const W_SECURITY := 0.20
const W_THREAT := 0.15
const W_MEMORY := 0.15
const W_GRIEVANCE := 0.35
const W_CAMP := 0.10
const CAMP_PULL := 0.6
const PATRON_TERM := 15.0
const PATRON_CAMP := 0.25
const RESENTMENT := 1.0
const MEMORY_DECAY := 0.96
const MEMORY_GAIN_POS := 0.35
const MEMORY_GAIN_NEG := 1.0
const FATIGUE_POS := 0.10
const FATIGUE_POS_FLOOR := 0.5
const FATIGUE_NEG := 0.05
const FATIGUE_NEG_FLOOR := 0.7
const TREATY_SECURITY := [0.0, 30.0, 60.0, 90.0]
const TREATY_NAMES := ["None", "Cooperation", "Strategic partnership", "Defence pact"]
const TREATY_MIN_ALIGN := [0, 10, 30, 50]

const BANDS := [[-60, "Hostile"], [-30, "Cold"], [-10, "Cool"], [10, "Neutral"],
	[30, "Cordial"], [60, "Warm"], [101, "Close ally"]]
const BAND_COLORS := [Color("c0392b"), Color("e06a5a"), Color("e8a07a"), Color("5b6b82"),
	Color("8fc7a0"), Color("4fb37a"), Color("2e8b57")]

const CONFLICT_NAMES := ["Peaceful", "Unrest", "Insurgency", "Major insurgency", "War"]
const NEED_ECONOMIC := {"low": 1.5, "lower_middle": 1.2, "upper_middle": 0.9, "high": 0.6}

# --- actions (DESIGN 5) ----------------------------------------------------------
## cost and base impulse per level; "gov"/"reb" = strength added to the
## government / the rebels; "min_align" = the government must at least tolerate
## you; "expose" = chance per quarter a covert action is exposed.
const GROUPS := ["economic", "security", "diplomatic", "shadow"]
const GROUP_NAMES := ["Economic", "Security", "Diplomatic", "Shadow"]
const ACTIONS := {
	"aid": {"name": "Investment & aid", "group": "economic", "cost": [2, 4, 6], "base": [3, 6, 9], "need": "economic", "min_align": -50,
		"desc": "Money for roads, power and schools. Lifts growth and stability. Worth most to poor countries."},
	"trade": {"name": "Trade agreement", "group": "economic", "cost": [3], "base": [5], "need": "", "min_align": -30,
		"desc": "Opens markets. Slowly deepens trade ties (+5 a year)."},
	"resource_deal": {"name": "Resource deal", "group": "economic", "cost": [4], "base": [4], "need": "", "min_align": -20, "needs_resources": true,
		"desc": "Mine or energy concession. Secures supply; can be nationalised by a later government."},
	"loan": {"name": "Resource-backed loan", "group": "economic", "cost": [3, 5], "base": [4, 6], "need": "economic", "min_align": -30,
		"desc": "Large loans repaid in exports. Builds dependence on you."},
	"sanctions": {"name": "Sanctions", "group": "economic", "cost": [2, 3, 4], "base": [-4, -8, -12], "need": "", "min_align": -100,
		"desc": "Cuts trade and finance. Slows their economy and weakens the government."},
	"arms_govt": {"name": "Arms to the government", "group": "security", "cost": [2, 4, 6], "base": [4, 8, 12], "need": "security", "min_align": -10, "gov": [1.0, 2.0, 3.0],
		"desc": "Weapons for the army. Strengthens the government against rebels."},
	"advisers": {"name": "Military advisers", "group": "security", "cost": [4], "base": [5], "need": "", "min_align": 0, "gov": [1.5],
		"desc": "Training and planning help for the armed forces."},
	"contractors": {"name": "Security contractors", "group": "security", "cost": [3], "base": [4], "need": "", "min_align": -10, "gov": [2.0], "scandal": 0.03,
		"desc": "Deniable private forces. Cheap and effective, but abuse scandals can blow up. Only governments facing unrest or instability take them on.", "fragile_only": true},
	"troops": {"name": "Troops for the government", "group": "security", "cost": [6, 8, 10], "base": [6, 8, 10], "need": "", "min_align": 10, "gov": [3.0, 5.0, 8.0], "assert": 3.0,
		"desc": "Your forces fight for the government. Decisive, but alarming to neighbours and rivals."},
	"arms_rebels": {"name": "Arms to rebels", "group": "security", "cost": [3, 5, 7], "base": [-8, -16, -24], "need": "", "min_align": -100, "reb": [2.0, 4.0, 6.0], "assert": 2.0, "no_powers": true,
		"desc": "Weapons for armed opponents of the government. A route to regime change - if they win."},
	"visit": {"name": "State visits", "group": "diplomatic", "cost": [1], "base": [3], "need": "", "min_align": -60, "max_running": 4,
		"desc": "Regular summits and ministerial visits. Your diplomats can run at most 4 visit programmes at once."},
	"treaty": {"name": "Treaty upgrade", "group": "diplomatic", "cost": [5], "base": [6], "need": "", "min_align": 10, "one_off": true, "no_powers": true,
		"desc": "Raise the treaty one step: cooperation, strategic partnership, defence pact."},
	"counter_info": {"name": "Counter-disinformation", "group": "diplomatic", "cost": [2], "base": [2], "need": "", "min_align": 10, "no_powers": true,
		"desc": "Fact-checking, support for independent media and exposing bot networks. Rivals' information and fake news campaigns here have half the effect and are 50% more likely to be exposed. Goodwill +2 a quarter."},
	"pressure": {"name": "Diplomatic pressure", "group": "diplomatic", "cost": [1], "base": [-5], "need": "", "min_align": -100,
		"desc": "Public demands and démarches. Costs goodwill."},
	"info": {"name": "Information campaign", "group": "shadow", "cost": [3], "base": [0], "need": "", "min_align": -100, "expose": 0.10, "exposed_impulse": -6.0, "exposed_standing": -1.0, "erode_rivals": 2.0,
		"nudge": 2.0, "election_tilt": 6.0, "campaign": true,
		"desc": "Media and online influence. While it stays hidden it nudges the country towards you (+2 a quarter, fading over time). It also erodes trust in your rivals there (-2 a quarter) and tilts the next election your way (+6). 10% chance of exposure each quarter."},
	"fake_news": {"name": "Fake news campaign", "group": "shadow", "cost": [2], "base": [0], "need": "", "min_align": -100, "max_running": 3, "expose": 0.20, "exposed_impulse": -9.0, "exposed_standing": -1.5, "erode_rivals": 4.0,
		"unrest": 1.5, "election_tilt": 10.0, "campaign": true,
		"desc": "Disinformation: invented stories and bot networks. Erodes trust in your rivals there twice as fast as an information campaign (-4 a quarter), stirs unrest (stability -1.5 a quarter) and tilts the next election your way (+10). Cheap but risky, and it never makes them like you. 20% chance of exposure each quarter, with a heavy backlash (-9 there, Standing -1.5). At most 3 at once."},
	"cyber": {"name": "Cyber operation", "group": "shadow", "cost": [3], "base": [0], "need": "", "min_align": -100, "expose": 0.20, "exposed_impulse": -5.0, "exposed_standing": 0.0,
		"desc": "Disrupts their economy and government (stability -2, growth -0.3%). Best against a rival's fragile client. 20% chance of exposure each quarter."},
	"coup": {"name": "Back a coup", "group": "shadow", "cost": [5], "base": [0], "need": "", "min_align": -100, "expose": 0.15, "exposed_impulse": -20.0, "exposed_standing": -3.0, "no_powers": true,
		"desc": "Encourage the army to seize power (+5% coup chance a quarter when unstable). 15% chance of exposure."},
	"tariffs": {"name": "Trade war (tariffs)", "group": "economic", "cost": [1, 2, 3], "base": [0, 0, 0], "need": "", "min_align": -100, "powers_only": true,
		"desc": "Tariffs on a rival great power. Its growth and budget suffer (-1/-2/-3 IP a quarter), but so do yours at higher levels, and partners trading heavily with it lose growth."},
	"cyber_defence": {"name": "Cyber defence", "group": "security", "cost": [3], "base": [4], "need": "", "min_align": 10, "no_powers": true,
		"desc": "Help them protect networks and undersea cables: halves other powers' grey-zone damage there and makes their operations 50% more likely to be caught. Your own operations are unaffected."},
	"cables": {"name": "Cut undersea cables", "group": "shadow", "currency": "funds", "cost": [4, 6, 6, 6], "base": [0, 0, 0, 0], "need": "", "min_align": -100,
		"one_off": true, "coastal": true, "no_powers": true, "cooldown": 4, "expose": 0.30, "exposed_impulse": -15.0, "exposed_standing": -2.0, "false_flag": true, "grey": true,
		"desc": "Sabotage their undersea data cables: growth -1% for 2 quarters, stability -4, and nearby coastal states are hit too. 30% chance it is traced. Higher levels stage a false flag (+2 funds) to pin it on someone else. Recharges for 4 quarters after use."},
	"jamming": {"name": "Jam satellite internet", "group": "shadow", "currency": "funds", "cost": [2, 2], "base": [0, 0], "need": "", "min_align": -100,
		"needs_conflict": 2, "no_powers": true, "expose": 0.20, "exposed_impulse": -6.0, "exposed_standing": 0.0, "grey": true,
		"level_names": ["Jam the rebels", "Jam the government"],
		"desc": "Jam satellite internet (Starlink-type networks) in a war zone. The side you choose loses 2 strength while the jamming lasts. 20% chance of exposure each quarter."},
	"crypto": {"name": "Cyber theft (crypto heists)", "group": "shadow", "currency": "funds", "cost": [1], "base": [0], "need": "", "min_align": -100,
		"allow_powers": true, "expose": 0.15, "exposed_impulse": -8.0, "exposed_standing": -1.0, "grey": true,
		"desc": "Steal crypto and money from their exchanges and banks. Pays your covert fund (more from rich targets) and costs them growth. 15% chance of exposure each quarter."},
	"hack": {"name": "State hacking", "group": "shadow", "currency": "funds", "cost": [3, 3], "base": [0, 0], "need": "", "min_align": -100,
		"allow_powers": true, "expose": 0.20, "exposed_impulse": -8.0, "exposed_standing": -1.0, "grey": true,
		"level_names": ["Espionage", "Disruption"],
		"desc": "Espionage: shows you rivals' covert operations there and their likely next moves (your advisors use this too), and 30% a quarter to expose one. Disruption: stability -3 and government strength -1; against a great power, its budget -1 IP. 20% chance of exposure each quarter."},
	# --- unlocked by research (v0.2.8) ---
	"export_controls": {"name": "Export controls", "group": "economic", "cost": [2], "base": [0], "need": "", "min_align": -100, "powers_only": true, "requires": "export_controls",
		"desc": "Restrict exports of critical minerals, chips or technology to a rival power. Its growth -0.25% and budget -1 IP a quarter; your own exporters lose a little growth too."},
	"regime_security": {"name": "Regime protection", "group": "security", "cost": [2], "base": [3], "need": "security", "min_align": 20, "gov": [1.0], "no_powers": true, "requires": "regime_security",
		"desc": "Guard units, surveillance and training for a friendly government. Government strength +1, and coups there are half as likely."},
	"mediation": {"name": "Mediation", "group": "diplomatic", "cost": [2], "base": [3], "need": "", "min_align": 0, "needs_conflict": 2, "no_powers": true, "requires": "mediation",
		"desc": "Broker talks between the government and armed groups. 15% a quarter to calm the fighting by one level; goodwill +3 a quarter."},
	# --- signature moves (v0.2.9): one power each, one-off "heavy hitters" that recharge ---
	"swap_lines": {"name": "Dollar swap lines", "group": "economic", "cost": [3], "base": [8], "need": "economic", "min_align": 20, "no_powers": true,
		"one_off": true, "heavy": true, "owner": 0, "cooldown": 6, "requires": "swap_lines",
		"desc": "Signature move. The Federal Reserve backstops a friend's currency: growth +1% for 4 quarters, stability +8, goodwill +8. Recharges for 6 quarters."},
	"cyber_strike": {"name": "Cyber Command strike", "group": "shadow", "cost": [4], "base": [0], "need": "", "min_align": -100, "allow_powers": true,
		"one_off": true, "heavy": true, "owner": 0, "cooldown": 8, "requires": "cyber_strike", "expose": 0.25, "exposed_impulse": -10.0, "exposed_standing": -2.0,
		"desc": "Signature move. A major cyber attack. On a rival power: its budget -3 IP and growth -0.5% for 2 quarters. On another country: stability -10, government strength -2 for 4 quarters. 25% chance it is traced. Recharges for 8 quarters."},
	"five_eyes": {"name": "Five Eyes surge", "group": "diplomatic", "cost": [4], "base": [5], "need": "", "min_align": 30, "min_treaty": 2, "no_powers": true,
		"one_off": true, "heavy": true, "owner": 0, "cooldown": 12, "requires": "five_eyes",
		"desc": "Signature move, with a close ally. For 8 quarters you see every rival covert operation worldwide, and in countries where you have a strategic partnership or pact they are 50% more likely to be exposed. Recharges for 12 quarters."},
	"rare_earth": {"name": "Rare-earth export ban", "group": "economic", "cost": [3], "base": [0], "need": "", "min_align": -100, "powers_only": true,
		"one_off": true, "heavy": true, "owner": 1, "cooldown": 8, "requires": "rare_earth",
		"desc": "Signature move against a rival power. Its growth -1% and budget -3 IP a quarter for 4 quarters; your own growth -0.3% (lost sales). An alternative payment system halves the damage. Recharges for 8 quarters."},
	"port_deal": {"name": "Belt and Road port deal", "group": "economic", "cost": [5], "base": [10], "need": "economic", "min_align": 0, "coastal": true, "no_powers": true,
		"one_off": true, "heavy": true, "owner": 1, "cooldown": 6, "requires": "port_deal",
		"desc": "Signature move. A port and infrastructure package: goodwill +10, trade with you +10 points, growth +0.5% for 6 quarters. Coastal countries only. Recharges for 6 quarters."},
	"digital_yuan": {"name": "Digital yuan bloc", "group": "economic", "cost": [4], "base": [5], "need": "", "min_align": 20, "min_trade_owner": 25, "no_powers": true,
		"one_off": true, "heavy": true, "owner": 1, "cooldown": 12, "requires": "digital_yuan",
		"desc": "Signature move, launched with a big trading partner. For 8 quarters every country with 25%+ of its trade with you drifts your way, and your budget gains +2 IP a quarter. Recharges for 12 quarters."},
	"energy_cutoff": {"name": "Energy cut-off", "group": "economic", "cost": [2], "base": [-8], "need": "", "min_align": -100, "min_trade_owner": 3, "no_powers": true,
		"one_off": true, "heavy": true, "owner": 2, "cooldown": 6, "requires": "energy_cutoff",
		"desc": "Signature move against a country that buys your oil or gas. Growth -1.5% and government strength -1.5 for 2 quarters, stability -8. It resents you (-8). Recharges for 6 quarters."},
	"shadow_fleet": {"name": "Shadow tanker fleet", "group": "shadow", "cost": [2], "base": [3], "need": "", "min_align": 0, "coastal": true, "no_powers": true,
		"one_off": true, "heavy": true, "owner": 2, "cooldown": 10, "requires": "shadow_fleet",
		"desc": "Signature move. Sell oil around sanctions through a friendly port: your budget +3 IP a quarter for 6 quarters, but each quarter 15% chance a tanker is seized (Standing -1). Recharges for 10 quarters."},
	"expedition": {"name": "Expeditionary corps", "group": "security", "cost": [4], "base": [10], "need": "security", "min_align": 10, "fragile_only": true, "no_powers": true,
		"one_off": true, "heavy": true, "owner": 2, "cooldown": 10, "requires": "expedition",
		"desc": "Signature move for a shaky friendly regime: government strength +5 and no coups for 8 quarters, goodwill +10. 15% chance of an abuse scandal (Standing -2). Recharges for 10 quarters."},
}

## Research (v0.2.8, approved by Yiddifliddi): each great power earns research points
## from its economy every quarter (2 + square root of GDP in trillions of dollars:
## about US 7, China 6, Russia 3) and spends them on a skill tree with four shared
## branches. A node either unlocks a new action or upgrades existing ones. A node
## linked to one of your strengths costs 25% less. Per-power signature trees are
## planned for a later version.
const RESEARCH_BASE := 2.0
const RESEARCH_DISCOUNT := 0.75
## v0.2.10: extra research points a quarter per power (Russia's defence and
## space research base), so its later research isn't starved.
const RESEARCH_BONUS := [0, 0, 1]
const RESEARCH_BRANCHES := ["economic", "security", "diplomatic", "shadow"]
const RESEARCH := {
	"supply_chains": {"name": "Supply-chain mapping", "branch": "economic", "tier": 1, "cost": 15, "requires": "",
		"actions": ["tariffs", "sanctions"], "mods": {"tariffs": {"effect": 1.25}, "sanctions": {"effect": 1.25}},
		"desc": "Know exactly where a rival's economy depends on yours. Tariffs and sanctions 25% stronger."},
	"dev_bank": {"name": "Development bank", "branch": "economic", "tier": 1, "cost": 15, "requires": "",
		"actions": ["aid", "loan"], "mods": {"aid": {"cost_add": -1}, "loan": {"cost_add": -1}},
		"desc": "A lending arm for your foreign policy. Aid and loans cost 1 IP less a quarter."},
	"export_controls": {"name": "Export controls", "branch": "economic", "tier": 2, "cost": 30, "requires": "supply_chains",
		"actions": ["tariffs"], "mods": {},
		"desc": "Unlocks a new Economic action against a rival power: restrict exports of critical minerals, chips or technology."},
	"payments": {"name": "Alternative payment system", "branch": "economic", "tier": 3, "cost": 50, "requires": "export_controls",
		"actions": ["tariffs"], "mods": {},
		"desc": "Your own payment rails and currency swap lines. Tariffs and export controls against you do half the damage."},
	"drones": {"name": "Drone programme", "branch": "security", "tier": 1, "cost": 15, "requires": "",
		"actions": ["arms_govt", "arms_rebels"], "mods": {"arms_govt": {"effect": 1.25}, "arms_rebels": {"effect": 1.25}},
		"desc": "Cheap, effective drones for the forces you arm. Arms to governments and to rebels 25% stronger."},
	"logistics": {"name": "Rapid-reaction logistics", "branch": "security", "tier": 1, "cost": 15, "requires": "",
		"actions": ["troops", "advisers"], "mods": {"troops": {"cost_mult": 0.75}, "advisers": {"cost_mult": 0.75}},
		"desc": "Airlift and forward bases. Troops and military advisers cost 25% less."},
	"regime_security": {"name": "Regime protection", "branch": "security", "tier": 2, "cost": 30, "requires": "drones",
		"actions": ["contractors", "arms_govt"], "mods": {},
		"desc": "Unlocks a new Security action for friendly governments: guard units and surveillance. Government strength +1, coups half as likely."},
	"satellites": {"name": "Satellite constellation", "branch": "security", "tier": 3, "cost": 50, "requires": "regime_security",
		"actions": ["jamming"], "mods": {"jamming": {"effect": 1.5}},
		"desc": "Your own satellite internet network. Your jamming 50% stronger, and rivals' jamming against governments you back is halved."},
	"summits": {"name": "Summit diplomacy", "branch": "diplomatic", "tier": 1, "cost": 15, "requires": "",
		"actions": ["visit"], "mods": {"visit": {"effect": 1.25}},
		"desc": "A bigger diplomatic corps. Up to 6 state-visit programmes at once (was 4), each 25% stronger."},
	"media_fund": {"name": "Media freedom fund", "branch": "diplomatic", "tier": 1, "cost": 15, "requires": "",
		"actions": ["counter_info"], "mods": {},
		"desc": "Support for fact-checkers and independent media. Where you run counter-disinformation, rival campaigns keep only 35% of their effect (was 50%)."},
	"mediation": {"name": "Mediation corps", "branch": "diplomatic", "tier": 2, "cost": 30, "requires": "summits",
		"actions": ["treaty"], "mods": {},
		"desc": "Unlocks a new Diplomatic action in countries at war: broker talks that can calm the fighting."},
	"alliances": {"name": "Alliance network", "branch": "diplomatic", "tier": 3, "cost": 50, "requires": "mediation",
		"actions": ["treaty"], "mods": {"treaty": {"cost_mult": 0.75}},
		"desc": "Treaty upgrades cost 25% less, and rivals' campaigns erode your strategic partners and allies only a quarter as much (was half)."},
	"bot_farms": {"name": "Bot farms", "branch": "shadow", "tier": 1, "cost": 15, "requires": "",
		"actions": ["info", "fake_news"], "mods": {"info": {"effect": 1.25}, "fake_news": {"effect": 1.25}},
		"desc": "Industrial-scale fake accounts. Information and fake news campaigns 25% stronger."},
	"zero_days": {"name": "Zero-day arsenal", "branch": "shadow", "tier": 1, "cost": 15, "requires": "",
		"actions": ["cyber", "hack"], "mods": {"cyber": {"effect": 1.25, "expose": 0.75}, "hack": {"effect": 1.25, "expose": 0.75}},
		"desc": "Stockpiled software flaws. Cyber operations and state hacking 25% stronger and 25% harder to trace."},
	"attribution": {"name": "Attribution unit", "branch": "shadow", "tier": 2, "cost": 30, "requires": "zero_days",
		"actions": ["hack", "counter_info"], "mods": {},
		"desc": "Analysts who trace covert operations. In countries that like you (+30 or more) you see rivals' covert moves without espionage, and they are 25% more likely to be exposed."},
	"ai_influence": {"name": "AI-driven influence", "branch": "shadow", "tier": 3, "cost": 50, "requires": "bot_farms",
		"actions": ["info", "fake_news"], "mods": {"info": {"effect": 1.25, "expose": 0.75}, "fake_news": {"effect": 1.25, "expose": 0.75}},
		"desc": "Generated content at scale. Information and fake news campaigns 25% stronger and 25% harder to expose."},
	# --- signature branches (v0.2.9): one per power; each node unlocks a recharging heavy hitter ---
	"swap_lines": {"name": "Dollar swap lines", "branch": "signature", "owner": 0, "tier": 1, "cost": 20, "requires": "", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: backstop a friend's economy with dollars."},
	"cyber_strike": {"name": "Cyber Command strike", "branch": "signature", "owner": 0, "tier": 2, "cost": 35, "requires": "swap_lines", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: a major cyber attack, even on a rival power."},
	"five_eyes": {"name": "Five Eyes surge", "branch": "signature", "owner": 0, "tier": 3, "cost": 55, "requires": "cyber_strike", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: pool intelligence with close allies and see every rival covert operation for 2 years."},
	"rare_earth": {"name": "Rare-earth export ban", "branch": "signature", "owner": 1, "tier": 1, "cost": 20, "requires": "", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: cut a rival power off from critical minerals."},
	"port_deal": {"name": "Belt and Road port deal", "branch": "signature", "owner": 1, "tier": 2, "cost": 35, "requires": "rare_earth", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: a port and infrastructure package for a coastal country."},
	"digital_yuan": {"name": "Digital yuan bloc", "branch": "signature", "owner": 1, "tier": 3, "cost": 55, "requires": "port_deal", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: settle trade in digital yuan and pull trading partners your way."},
	"energy_cutoff": {"name": "Energy cut-off", "branch": "signature", "owner": 2, "tier": 1, "cost": 20, "requires": "", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: turn off the oil and gas to a dependent country."},
	"shadow_fleet": {"name": "Shadow tanker fleet", "branch": "signature", "owner": 2, "tier": 2, "cost": 35, "requires": "energy_cutoff", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: sell oil around sanctions for extra Influence."},
	"expedition": {"name": "Expeditionary corps", "branch": "signature", "owner": 2, "tier": 3, "cost": 55, "requires": "shadow_fleet", "actions": [], "mods": {},
		"desc": "Unlocks a signature move: send a private expeditionary force to keep a friendly regime in power."},
}
## Layout of the tree on the Research screen: each branch's nodes, top to bottom.
const RESEARCH_LAYOUT := {
	"economic": ["supply_chains", "dev_bank", "export_controls", "payments"],
	"security": ["drones", "logistics", "regime_security", "satellites"],
	"diplomatic": ["summits", "media_fund", "mediation", "alliances"],
	"shadow": ["zero_days", "bot_farms", "attribution", "ai_influence"],
}
const BRANCH_NAMES := {"economic": "Economic", "security": "Security", "diplomatic": "Diplomatic", "shadow": "Shadow", "signature": "Signature"}
## v0.2.9: each power's own fifth branch of recharging heavy hitters (they cost 25%
## less to research, like strengths).
const SIGNATURE_LAYOUT := [["swap_lines", "cyber_strike", "five_eyes"], ["rare_earth", "port_deal", "digital_yuan"], ["energy_cutoff", "shadow_fleet", "expedition"]]
const SIGNATURE_NAMES := ["American power", "Chinese statecraft", "Russian leverage"]

## Regional powers' own capabilities (v0.2.8): drones and cyber, levels 0-3,
## from data_src/capabilities_2026.json. They improve over the decade by
## themselves: each year a country below its ceiling has this chance to go up a level.
const CAPABILITY_GROWTH := 0.30
## v0.2.13: regional backers of rebels: yearly chance to step up (+5% per level of
## the backer's own drones; only when its side is close to winning, and at most one
## level above where it started) or scale back.
const BACKER_STEP_UP := 0.10
const BACKER_STEP_DOWN := 0.30
const CAPABILITY_NAMES := {"drones": "Drone programme", "cyber": "Cyber capability"}

## Warning signs of disinformation (v0.2.12, approved by Yiddifliddi). While an unattributed
## information or fake news campaign erodes a power in a country, that power gathers
## suspicion each quarter (fake news is noisier). x1.5 within a year of an election,
## x1.5 with its own counter-disinformation there, x1.5 with its own cyber defence
## there, +10% per level of the country's own cyber units. At the threshold it sees
## "signs of a disinformation campaign, source unknown". Suspicion fades when the
## campaigns stop.
const SUSPICION_RATE := {"info": 8.0, "fake_news": 16.0}
const SUSPICION_THRESHOLD := 30.0
const SUSPICION_DECAY := 10.0
## How long the computer remembers an exposed campaign against it (quarters).
const GRIEVANCE_MEMORY := 8

# --- standoffs, credibility and World Tension (v0.3.0, DESIGN 6) --------------------
## Moves that can start a standoff, and how much each hurts a rival's interests (0-1).
const PROVOCATIVE := {"troops": 1.0, "arms_rebels": 0.9, "expedition": 0.8, "cyber_strike": 0.8, "rare_earth": 0.7,
	"treaty": 0.6, "contractors": 0.5, "energy_cutoff": 0.5, "arms_govt": 0.4, "advisers": 0.4, "sanctions": 0.4}
const STEP_NAMES := ["", "Quiet word", "Public objection", "Sanctions threat", "Forces on alert", "Strategic alert", "War"]
## Share of the Standing at risk lost by the side that backs down at each step.
const STEP_COST := [0.0, 0.0, 0.25, 0.5, 0.75, 1.0, 1.0]
## A power challenges a move when its stake is above this (higher when World Tension
## is high: x(1 + tension / 100)). Russia is the most hawkish, China the most cautious.
const CHALLENGE_THRESHOLD := [0.25, 0.28, 0.22]
## A power only objects where it has a real foothold (care of at least this).
const MIN_CARE := 0.25
const TEMPERAMENT := [0.0, -0.10, 0.15]
const CREDIBILITY_START := 60.0
const WORLD_TENSION_START := 25.0
const WORLD_TENSION_DECAY := 4.0
## Tension decays towards this background level, not to zero (a tense 2026 world).
const WORLD_TENSION_FLOOR := 10.0
const MEDIATORS := {"Europe": "the EU", "Middle East & North Africa": "Qatar", "Sub-Saharan Africa": "the African Union",
	"South Asia": "India", "Latin America & Caribbean": "Brazil", "East & Southeast Asia": "ASEAN",
	"Russia & Central Asia": "Turkey", "North America": "the UN", "Oceania": "the UN"}

## Counter-disinformation (v0.2.5): rivals' campaigns in a protected country have
## this share of their effect, and are this much more likely to be exposed.
const COUNTER_EFFECT := 0.5
const COUNTER_EXPOSE := 1.5
## Exclusive pairs: you cannot do both in the same country.
const CLASHES := {"arms_govt": ["arms_rebels"], "advisers": ["arms_rebels"], "troops": ["arms_rebels"], "contractors": ["arms_rebels"],
	"arms_rebels": ["arms_govt", "advisers", "troops", "contractors"]}
## Power profiles (v0.2.7, approved by Yiddifliddi): what each power is good and bad at.
## Strengths cost 25% less, work 50% better, and covert ones are 25% harder to
## expose; the AI favours them. Weaknesses work 25% worse, and covert ones are
## 25% easier to expose. They apply to the player and the AI alike.
const STRENGTHS := [
	["cyber", "hack", "arms_rebels", "treaty"],                               # US: cyber, arming rebels, alliances
	["tariffs", "loan", "resource_deal", "hack"],                             # China: trade wars, loans and resource deals, cyber espionage
	["info", "fake_news", "contractors", "arms_govt", "cables", "jamming"],   # Russia: misinformation, contractors and arms, sabotage
]
const WEAKNESSES := [["fake_news"], ["fake_news", "arms_rebels"], ["aid", "trade", "loan"]]
const STRENGTH_COST := 0.75
const STRENGTH_EFFECT := 1.5
const STRENGTH_EXPOSE := 0.75
const WEAK_EFFECT := 0.75
const WEAK_EXPOSE := 1.25
## Plain names for the profile screens.
const PROFILE_TEXT := [
	["Cyber operations and state hacking", "Arming rebels", "Alliances (treaty upgrades)"],
	["Trade wars (tariffs)", "Loans and resource deals", "Cyber espionage (state hacking)"],
	["Information and fake news campaigns", "Security contractors and arms", "Sabotage: undersea cables and satellite jamming"],
]
const WEAKNESS_TEXT := ["Fake news", "Fake news and arming rebels", "Aid, trade deals and loans"]


static func band(a: float) -> String:
	for b in BANDS:
		if a < b[0]:
			return b[1]
	return BANDS[-1][1]


static func band_index(a: float) -> int:
	for i in BANDS.size():
		if a < BANDS[i][0]:
			return i
	return BANDS.size() - 1


static func trust_up(a: float) -> float:
	return 0.15 + 0.85 * pow((a + 100.0) / 200.0, 1.5)


static func hurt_down(a: float) -> float:
	if a > 0.0:
		return 1.0 + 0.6 * a / 100.0
	if a < -60.0:
		return 0.7
	return 1.0


static func headroom(a: float, positive: bool) -> float:
	var edge := maxf(0.0, a - 40.0) if positive else maxf(0.0, -a - 40.0)
	return 1.0 - edge / 100.0


static func fatigue(base: float, streak: int) -> float:
	if base > 0.0:
		return maxf(FATIGUE_POS_FLOOR, 1.0 - FATIGUE_POS * streak)
	return maxf(FATIGUE_NEG_FLOOR, 1.0 - FATIGUE_NEG * streak)


static func values_fit(country_regime: String, power_regime: String) -> float:
	if country_regime == "hybrid":
		return 20.0
	return 60.0 if country_regime == power_regime else -60.0


static func income_key(income: String) -> String:
	var s := income.to_lower()
	if s.begins_with("high"):
		return "high"
	if s.begins_with("upper"):
		return "upper_middle"
	if s.begins_with("lower"):
		return "lower_middle"
	return "low"


## One action's impulse on alignment this quarter (DESIGN 4.3).
static func impulse(base: float, need: float, streak: int, align: float, others_positive: float = 0.0) -> float:
	if base == 0.0:
		return 0.0
	var f := fatigue(base, streak)
	if base > 0.0:
		var shared := clampf(1.0 - others_positive / SHARED_HEADROOM, 0.25, 1.0)
		return base * need * f * trust_up(align) * headroom(align, true) * shared
	return base * f * hurt_down(align) * headroom(align, false)


## The structural target (DESIGN 4.2). `t` holds the terms for one country/power pair.
static func target(t: Dictionary) -> float:
	var mem: float = t.memory
	var mem_w := W_MEMORY if mem >= 0.0 else W_GRIEVANCE
	var camp: float = t.camp * (1.0 + PATRON_CAMP * t.patronage)
	return (W_VALUES * t.values + W_TRADE * t.trade + W_SECURITY * t.security
		- W_THREAT * t.threat + mem_w * mem + W_CAMP * camp
		+ PATRON_TERM * t.patronage + t.residual)


## Memory update after a quarter's impulses (includes resentment of foreign boots).
static func next_memory(memory: float, total_impulse: float, patronage: int, autocracy: bool) -> float:
	var gain := MEMORY_GAIN_POS if total_impulse > 0.0 else MEMORY_GAIN_NEG
	var backlash := RESENTMENT * maxf(0.0, patronage - 1) * (0.5 if autocracy else 1.0)
	return clampf(memory * MEMORY_DECAY + gain * total_impulse - backlash, -100.0, 100.0)


static func action_cost(power: int, action_id: String, level: int) -> int:
	var spec: Dictionary = ACTIONS[action_id]
	var c: int = spec.cost[clampi(level, 1, spec.cost.size()) - 1]
	if STRENGTHS[power].has(action_id):
		c = maxi(1, int(round(c * STRENGTH_COST)))
	return c


## How well power p performs action aid: 1.5 for a strength, 0.75 for a weakness.
static func effect(power: int, action_id: String) -> float:
	if STRENGTHS[power].has(action_id):
		return STRENGTH_EFFECT
	if WEAKNESSES[power].has(action_id):
		return WEAK_EFFECT
	return 1.0


## Exposure-chance multiplier for power p's covert action aid.
static func expose_mult(power: int, action_id: String) -> float:
	if STRENGTHS[power].has(action_id):
		return STRENGTH_EXPOSE
	if WEAKNESSES[power].has(action_id):
		return WEAK_EXPOSE
	return 1.0


static func currency(action_id: String) -> String:
	return ACTIONS[action_id].get("currency", "ip")


static func levels(action_id: String) -> int:
	return (ACTIONS[action_id].cost as Array).size()
