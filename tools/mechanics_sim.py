#!/usr/bin/env python3
"""Rush of Power v0.1.0 - relationship model test bench.

A stand-alone simulation of the PROPOSED relationship formulas in
docs/DESIGN.md (section 4). It is not the game: it exists so the formulas can
be tested and tuned before they are written into the game in v0.2.0.

    python3 tools/mechanics_sim.py              # run every scenario
    python3 tools/mechanics_sim.py --scenario 2 # one scenario, full table

Each turn is one quarter (3 months). Alignment runs from -100 (hostile) to
+100 (close ally) and is tracked separately for every country/power pair.
"""
import argparse

# ---------------------------------------------------------------------------
# Tunable constants (keep in sync with docs/DESIGN.md section 4)
# ---------------------------------------------------------------------------
DRIFT = 0.06                     # share of the gap to the structural target closed per quarter
WEIGHTS = {                      # structural target weights (sum to 1.0)
    "values": 0.20, "trade": 0.20, "security": 0.20,
    "threat": 0.15, "memory": 0.15, "camp": 0.10,
}
GRIEVANCE_WEIGHT = 0.35          # negative memory counts for more than goodwill does
PATRON_TERM = 15.0               # target bonus towards a patron per patronage level (0-3)
PATRON_CAMP = 0.25               # clients follow their patron's line: camp pull x(1 + 0.25 x level)
RESENTMENT = 1.0                 # memory lost per quarter per level above 1 (foreign boots breed backlash)
MEMORY_DECAY = 0.96              # per quarter: half-life ~4 years
MEMORY_GAIN_POS = 0.35           # how much of a positive impulse is remembered
MEMORY_GAIN_NEG = 1.0            # negatives are remembered in full
FATIGUE_POS = 0.10               # repeat aid loses 10% a quarter (it becomes expected)...
FATIGUE_POS_FLOOR = 0.5          # ...down to half strength
FATIGUE_NEG = 0.05               # sanctions etc. lose 5% a quarter (the target adapts)...
FATIGUE_NEG_FLOOR = 0.7          # ...down to 70%

BANDS = [(-60, "Hostile"), (-30, "Cold"), (-10, "Cool"), (10, "Neutral"),
         (30, "Cordial"), (60, "Warm"), (101, "Close ally")]

# Positive and negative actions: base impulse per quarter, and which "need"
# multiplier applies. Levels are 1..3 (small, medium, large commitment).
ACTIONS = {
    "aid":          {"base": [3, 6, 9],    "need": "economic"},
    "trade_deal":   {"base": [5, 5, 5],    "need": "trade"},
    "visit":        {"base": [3, 3, 3],    "need": None},
    "arms_govt":    {"base": [4, 8, 12],   "need": "security"},
    "partnership":  {"base": [6, 6, 6],    "need": None},
    "pressure":     {"base": [-5, -5, -5], "need": None},
    "sanctions":    {"base": [-4, -8, -12], "need": None},
    "destabilise":  {"base": [-6, -12, -18], "need": None},
    "arms_rebels":  {"base": [-8, -16, -24], "need": None},
    "cyber":        {"base": [-5, -5, -5], "need": None},
}
NEED = {
    "economic": {"low": 1.5, "lower_middle": 1.2, "upper_middle": 0.9, "high": 0.6},
    "trade": {"low": 1.0, "lower_middle": 1.0, "upper_middle": 1.0, "high": 0.8},
}


def band(a):
    for limit, name in BANDS:
        if a < limit:
            return name
    return BANDS[-1][1]


def trust_up(a):
    """Positive actions land softer on a hostile country:
    0.15x at -100, 0.20x at -70, 0.33x at -30, 0.45x at 0, 0.79x at +65, 1.0x at +100."""
    return 0.15 + 0.85 * ((a + 100.0) / 200.0) ** 1.5


def headroom(a, positive):
    """Beyond +/-40 each further step towards +100 (or -100) gets harder:
    1.0x up to 40, 0.8x at 60, 0.6x at 80, 0.4x at 100."""
    edge = max(0.0, a - 40.0) if positive else max(0.0, -a - 40.0)
    return 1.0 - edge / 100.0


def hurt_down(a):
    """Negative actions hit harder on friends (betrayal, up to 1.6x) and
    softer on countries that are already hostile (0.7x below -60)."""
    if a > 0:
        return 1.0 + 0.6 * a / 100.0
    if a < -60:
        return 0.7
    return 1.0


class Relation:
    """One country's attitude to one power."""

    def __init__(self, alignment, memory, income="lower_middle", values=0.0, trade=20.0,
                 security=0.0, threat=0.0, camp=0.0, security_need=1.0, patronage=0):
        self.a = float(alignment)
        self.m = float(memory)
        self.income = income
        self.values = values          # -60 opposite system .. +60 same system
        self.trade = trade            # 0..80 from trade share, minus sanctions
        self.security = security      # treaty level, bases, troops
        self.threat = threat          # 0..100 how threatening this power looks
        self.camp = camp              # pull from the country's other friendships
        self.security_need = security_need
        self.patronage = patronage    # 0 none, 1 supported, 2 client, 3 dependent client
        self.streak = {}              # consecutive quarters each action has run

    def target(self, sanctions_level=0):
        trade = self.trade - 25.0 * sanctions_level
        w = WEIGHTS
        memory_w = w["memory"] if self.m >= 0 else GRIEVANCE_WEIGHT
        camp = self.camp * (1.0 + PATRON_CAMP * self.patronage)
        return (w["values"] * self.values + w["trade"] * trade + w["security"] * self.security
                - w["threat"] * self.threat + memory_w * self.m + w["camp"] * camp
                + PATRON_TERM * self.patronage)

    def step(self, actions):
        """Advance one quarter. `actions` is a list of (name, level)."""
        sanctions = max([lvl for name, lvl in actions if name == "sanctions"], default=0)
        impulse = 0.0
        running = set()
        for name, lvl in actions:
            spec = ACTIONS[name]
            base = spec["base"][lvl - 1]
            n = self.streak.get(name, 0)
            if base > 0:
                fatigue = max(FATIGUE_POS_FLOOR, 1.0 - FATIGUE_POS * n)
            else:
                fatigue = max(FATIGUE_NEG_FLOOR, 1.0 - FATIGUE_NEG * n)
            need = 1.0
            if spec["need"] == "security":
                need = self.security_need
            elif spec["need"]:
                need = NEED[spec["need"]][self.income]
            if base > 0:
                impulse += base * need * fatigue * trust_up(self.a) * headroom(self.a, True)
            else:
                impulse += base * fatigue * hurt_down(self.a) * headroom(self.a, False)
            running.add(name)
        self.streak = {k: (self.streak.get(k, 0) + 1 if k in running else 0) for k in set(self.streak) | running}
        drift = DRIFT * (self.target(sanctions) - self.a)
        self.a = max(-100.0, min(100.0, self.a + drift + impulse))
        gain = MEMORY_GAIN_POS if impulse > 0 else MEMORY_GAIN_NEG
        backlash = RESENTMENT * max(0, self.patronage - 1)
        self.m = max(-100.0, min(100.0, self.m * MEMORY_DECAY + gain * impulse - backlash))
        return impulse, drift


# ---------------------------------------------------------------------------
# Scenarios
# ---------------------------------------------------------------------------
def run(rel, plan, quarters):
    rows = []
    for q in range(1, quarters + 1):
        acts = plan(q)
        imp, dr = rel.step(acts)
        rows.append((q, rel.a, rel.m, imp, dr, band(rel.a), acts))
    return rows


def first(rows, test):
    for q, a, *_ in rows:
        if test(a):
            return q
    return None


def describe_q(q):
    if q is None:
        return "not reached"
    years = q / 4.0
    return f"{q} quarters ({years:.1f} yrs)"


SCENARIOS = []


def scenario(title, question):
    def deco(fn):
        SCENARIOS.append((title, question, fn))
        return fn
    return deco


@scenario("1. Cool -> Hostile under sustained pressure",
          "A neutral-minded country starts Cool (-20). The power applies medium sanctions "
          "plus diplomatic pressure every quarter.")
def s1():
    rel = Relation(-20, -10, values=0, trade=25, security=0, threat=10)
    rows = run(rel, lambda q: [("sanctions", 2), ("pressure", 1)], 16)
    return rows, {"to Cold (<= -30)": first(rows, lambda a: a <= -30),
                  "to Hostile (<= -60)": first(rows, lambda a: a <= -60)}


@scenario("2. Hostile -> Cool with a strong engagement package",
          "The same country, now Hostile (-70) with a long grievance (memory -50). The power stops "
          "all hostile actions and gives medium aid, a trade deal and regular visits every quarter.")
def s2():
    rel = Relation(-70, -50, values=0, trade=10, security=0, threat=25)
    rows = run(rel, lambda q: [("aid", 2), ("trade_deal", 1), ("visit", 1)], 32)
    return rows, {"to Cold (> -60)": first(rows, lambda a: a > -60),
                  "to Cool (> -30)": first(rows, lambda a: a > -30),
                  "to Neutral (> -10)": first(rows, lambda a: a > -10)}


@scenario("3. Hostile -> Cool, doing nothing",
          "Hostile (-70), memory -50, and the power simply stops provoking it.")
def s3():
    rel = Relation(-70, -50, values=0, trade=10, security=0, threat=25)
    rows = run(rel, lambda q: [], 32)
    return rows, {"to Cold (> -60)": first(rows, lambda a: a > -60),
                  "to Cool (> -30)": first(rows, lambda a: a > -30)}


ALLY = dict(values=60, trade=70, security=90, threat=0, camp=40, income="high")
UPKEEP = [("partnership", 1), ("visit", 1)]


@scenario("0. Baseline: a looked-after ally stays an ally",
          "A treaty ally with shared values and strong trade (+65, memory +50) gets the normal "
          "upkeep: a partnership programme and visits every quarter.")
def s0():
    rel = Relation(65, 50, **ALLY)
    rows = run(rel, lambda q: UPKEEP, 24)
    return rows, {"after 6 years": f"{rows[-1][1]:.0f} ({band(rows[-1][1])})",
                  "lowest point": f"{min(r[1] for r in rows):.0f}"}


@scenario("4. Betrayal: sanctioning a friend",
          "The same ally is hit with medium sanctions for 2 quarters (no upkeep), then normal upkeep resumes.")
def s4():
    rel = Relation(65, 50, **ALLY)
    rows = run(rel, lambda q: [("sanctions", 2)] if q <= 2 else UPKEEP, 32)
    low = min(rows, key=lambda r: r[1])
    return rows, {"lowest point": f"{low[1]:.0f} ({band(low[1])}) in quarter {low[0]}",
                  "back to Warm (>= 60)": first(rows[2:], lambda a: a >= 60),
                  "after 8 years": f"{rows[-1][1]:.0f} ({band(rows[-1][1])})"}


@scenario("5. Winning over a rival's close friend",
          "A country close to a rival power (camp pull -40, opposite system -40) gets "
          "medium aid and a trade deal every quarter.")
def s5():
    rel = Relation(-15, 0, values=-40, trade=15, security=0, threat=10, camp=-40)
    rows = run(rel, lambda q: [("aid", 2), ("trade_deal", 1)], 24)
    return rows, {"best reached": f"{max(r[1] for r in rows):.0f} ({band(max(r[1] for r in rows))})",
                  "to Cordial (>= 10)": first(rows, lambda a: a >= 10)}


@scenario("6. Arming rebels in a Cool country",
          "Cool (-20). The power arms rebels at medium level for 4 quarters, then stops.")
def s6():
    rel = Relation(-20, -5, values=0, trade=20, security=0, threat=15)
    rows = run(rel, lambda q: [("arms_rebels", 2)] if q <= 4 else [], 24)
    low = min(rows, key=lambda r: r[1])
    return rows, {"lowest point": f"{low[1]:.0f} ({band(low[1])}) in quarter {low[0]}",
                  "back above Cold (> -30)": first(rows[4:], lambda a: a > -30)}


CAMP_PULL = 0.6   # "my friend's rival" / "my enemy's enemy" strength


@scenario("8. Foreign-backed state: propping up a client, then pulling out",
          "A weak government (stability 35, insurgency growing, Neutral to the patron). The patron "
          "arms it, sends advisers and contractors for 12 quarters (patronage rises 1 -> 2 -> 3), "
          "then withdraws everything.")
def s8():
    rel = Relation(0, 0, values=0, trade=20, security=30, threat=10, security_need=1.4)
    stability, rows, peak = 35.0, [], 0
    for q in range(1, 29):
        supporting = q <= 12
        old_level = rel.patronage
        rel.patronage = (1 if q <= 3 else 2 if q <= 8 else 3) if supporting else 0
        if old_level > rel.patronage:
            stability -= 10.0 * old_level          # withdrawal shock
        stability += 2.5 * rel.patronage - 2.5       # support props it up; insurgency erodes it
        stability = max(0.0, min(100.0, stability))
        acts = [("arms_govt", 2), ("partnership", 1)] if supporting else []
        rel.security = 30 + (10 * rel.patronage if supporting else 0)
        rel.step(acts)
        peak = max(peak, rel.a)
        rows.append((q, rel.a, rel.m, 0.0, 0.0, band(rel.a), acts, stability))
    return rows, {"alignment at peak": f"{peak:.0f} ({band(peak)})",
                  "stability while backed (Q12)": f"{rows[11][7]:.0f}",
                  "stability right after withdrawal (Q13)": f"{rows[12][7]:.0f}",
                  "memory at Q12 (resentment builds under level 3)": f"{rows[11][2]:.0f}",
                  "alignment 4 years after withdrawal": f"{rows[-1][1]:.0f} ({band(rows[-1][1])})"}


@scenario("7. Pushing a country into the rival's arms (two powers)",
          "A Neutral swing state (0 to both powers). Power A sanctions it hard and arms its rebels "
          "for 6 quarters; Power B just keeps visiting. The camp effect links the two relationships.")
def s7():
    to_a = Relation(0, 0, values=0, trade=40, security=0, threat=20)
    to_b = Relation(0, 0, values=0, trade=30, security=0, threat=10)
    rows = []
    for q in range(1, 25):
        to_a.camp = -CAMP_PULL * to_b.a
        to_b.camp = -CAMP_PULL * to_a.a
        to_a.step([("sanctions", 2), ("arms_rebels", 1)] if q <= 6 else [])
        to_b.step([("visit", 1)])
        rows.append((q, to_a.a, to_a.m, 0.0, 0.0, band(to_a.a), []))
        rows[-1] = rows[-1] + (to_b.a,)
    return rows, {"towards Power A after 6 quarters": f"{rows[5][1]:.0f} ({band(rows[5][1])})",
                  "towards Power B after 6 quarters": f"{rows[5][7]:.0f} ({band(rows[5][7])})",
                  "towards Power B after 6 years": f"{rows[-1][7]:.0f} ({band(rows[-1][7])})",
                  "B reaches Cordial (>= 10)": first([(r[0], r[7]) for r in rows], lambda a: a >= 10)}


def print_rows(rows):
    print("   Q   align  memory  impulse  drift   band        actions")
    for q, a, m, imp, dr, b, acts, *rest in rows:
        act = ", ".join(f"{n}{'' if l == 1 else ' L' + str(l)}" for n, l in acts) or "-"
        print(f"  {q:2d}  {a:6.1f}  {m:6.1f}  {imp:+6.1f}  {dr:+6.1f}   {b:<10}  {act}")


def chart(rows, width=40):
    """A small text chart of alignment over time (-100 .. +100)."""
    lines = []
    for q, a, *_ in rows:
        pos = int((a + 100) / 200 * width)
        bar = [" "] * (width + 1)
        mid = width // 2
        bar[mid] = "|"
        bar[pos] = "*"
        lines.append(f"  {q:2d} {''.join(bar)} {a:6.1f} {band(a)}")
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--scenario", type=int, help="run one scenario and print every quarter")
    ap.add_argument("--chart", action="store_true", help="add a text chart per scenario")
    args = ap.parse_args()
    for title, question, fn in sorted(SCENARIOS, key=lambda s: int(s[0].split('.')[0])):
        i = int(title.split('.')[0])
        if args.scenario is not None and args.scenario != i:
            continue
        rows, results = fn()
        print(f"\n{title}\n  {question}")
        for k, v in results.items():
            print(f"  -> {k}: {describe_q(v) if isinstance(v, int) or v is None else v}")
        if args.scenario is not None:
            print_rows(rows)
        if args.chart:
            print(chart(rows))


if __name__ == "__main__":
    main()
