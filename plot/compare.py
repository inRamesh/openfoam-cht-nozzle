"""Compares finished cases with the measurements and prints a short summary.

python3 plot/compare.py cases/1-hot-gas [more cases ...]      plots go into the case folder as compare.png
The JPL test and the tube heat flux are read from the case itself.
"""
import argparse, csv, glob, os, re
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

L = 0.150495  # nozzle length, m
HERE = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser(); ap.add_argument("cases", nargs="+")
arg = ap.parse_args()


def rows(name, key):
    f = [l for l in open(os.path.join(HERE, "..", "data", name)) if l[0] != "#"]
    return np.array([[float(v) if v else np.nan for v in r[1:]] for r in csv.reader(f) if r[0] == key])


def used(case, field, word):
    """a number the case was run with, for example p0 in 0/p"""
    f = next(q for q in (case + "/0/" + field, case + "/processor0/0/" + field, case + "/0.orig/" + field) if os.path.exists(q))
    return float(re.search(word + r"\s+(?:uniform|constant)\s+([\d.e+]+)", open(f).read()).group(1))


def last(case, pattern):
    f = glob.glob(case + "/postProcessing/" + pattern) + glob.glob(case + "/postProcessing/*/" + pattern)
    if not f: raise SystemExit("no results in " + case + ": run ./Allrun there first")
    a = np.loadtxt(max(f, key=lambda q: float(q.split(os.sep)[-2]))); return a[a[:, 0].argsort()]


def monitor(case, name, patch=None):
    """history of one monitored value: iteration, value"""
    out = {}
    for f in sorted(glob.glob(case + "/postProcessing/" + name + "/*/*.dat") + glob.glob(case + "/postProcessing/*/" + name + "/*/*.dat"), key=lambda q: float(q.split(os.sep)[-2])):
        for q in map(str.split, open(f)):
            if q and q[0][0] != "#" and (not patch or q[1] == patch): out[float(q[0])] = float(q[4] if patch else q[-1])
    t = np.array(sorted(out)); return t, np.array([out[i] for i in t])


def settled(t, v):
    d = 100 * np.ptp(v[t >= t[-1] - 500]) / abs(v[-1])
    return "heat changed %.2f %% over the last 500 iterations: %s" % (d, "settled" if d < 0.5 else "NOT settled, run longer")


def panel(ax, x, y, xm, ym, what, unit):
    k = ~np.isnan(ym); e = np.interp(xm[k], x, y) / ym[k] - 1
    ax.plot(x, y, color="#2a78d6", lw=2.2, label="Calculated"); ax.plot(xm, ym, "o", color="#0b0b0b", ms=6, label="Measured")
    ax.set_title("%s, average error %.1f %%" % (what, 100 * abs(e).mean()), loc="left", fontweight="bold", fontsize=12)
    ax.set_ylabel(unit, color="#52514e"); ax.grid(axis="y", color="#e1e0d9"); ax.spines[["top", "right"]].set_visible(False); ax.legend(frameon=False)
    print("  %s: average error %.1f %%, worst %+.0f %% at %.2f" % (what, 100 * abs(e).mean(), 100 * e[abs(e).argmax()], xm[k][abs(e).argmax()]))


for c in arg.cases:
    c = c.rstrip("/"); n = os.path.basename(os.path.abspath(c)); print(n)
    if os.path.exists(c + "/tube2d.geo"):
        flux = "%.0f" % (used(c, "T", "q") / 1e3); a, m = last(c, "wall/*/heated.xy"), rows("tube.csv", flux)
        f, ax = plt.subplots(figsize=(7.5, 4.6)); panel(ax, a[:, 0] / 0.3, a[:, 3], m[:, 0], m[:, 1], "Tube wall temperature, %s kW/m²" % flux, "K"); ax.set_xlabel("Position along the heated length")
    elif os.path.exists(c + "/gas2d.geo"):
        test = min({"262": 518486, "268": 1038350, "273": 1385846}.items(), key=lambda q: abs(q[1] - used(c, "p", "p0")))[0]; a, m = last(c, "wallTable/*/nozzle.xy"), rows("jpl.csv", test); print("  " + settled(*monitor(c, "wallHeat", "nozzle")))
        f, ax = plt.subplots(figsize=(7.5, 4.6)); panel(ax, a[:, 0] / L, -a[:, 3] / 1e3, m[:, 1], m[:, 2], "Heat flux, JPL test " + test, "kW/m²"); ax.set_xlabel("Position along the nozzle (throat at 0.60)"); ax.set_ylim(0)
    elif os.path.exists(c + "/jplwall2d.geo"):
        a, m = last(c, "gasWall/*/gas_to_steel.xy"), rows("jpl.csv", "262"); print("  " + settled(*monitor(c, "heatGas", "gas_to_steel")))
        f, ax = plt.subplots(1, 2, figsize=(13, 4.6)); panel(ax[0], a[:, 0] / L, a[:, 3], m[:, 1], m[:, 3], "Gas-side wall temperature", "K"); panel(ax[1], a[:, 0] / L, -a[:, 4] / 1e3, m[:, 1], m[:, 2], "Heat flux", "kW/m²"); ax[1].set_ylim(0)
        for q in ax: q.set_xlabel("Position along the nozzle (throat at 0.60)")
    else:
        tg, g = monitor(c, "heatGas", "gas_to_steel"); _, w = monitor(c, "heatCoolant", "coolant_to_steel"); half = 80
        a, b = last(c, "gasWall/*/gas_to_steel.xy"), last(c, "coolantWall/*/coolant_to_steel.xy"); mc = abs(monitor(c, "coolantIn")[1][-1])
        print("  " + settled(tg, g)); print("  heat into the steel %.2f W, into the coolant %.2f W (half a channel); whole nozzle %.1f kW" % (abs(g[-1]), abs(w[-1]), abs(g[-1]) * half / 1e3))
        print("  hottest gas-side wall %.0f K, hottest coolant-side wall %.0f K, coolant flow %.2f kg/s" % (a[:, 3].max(), b[:, 3].max(), mc * half))
        f, ax = plt.subplots(figsize=(7.5, 4.6))
        for d, l, col in ((a, "Gas-side wall", "#c8321f"), (b, "Coolant-side wall", "#2a78d6")):
            e = np.linspace(0, L, 100); i = np.digitize(d[:, 0], e); k = [j for j in range(1, 100) if (i == j).any()]
            ax.plot((e[k] - e[1] / 2) / L, [d[i == j, 3].max() for j in k], color=col, lw=2.2, label=l)
        ax.set_title("Hottest wall temperature at each position, " + n, loc="left", fontweight="bold", fontsize=12); ax.set_ylabel("K"); ax.set_xlabel("Position along the nozzle (throat at 0.60)"); ax.legend(frameon=False); ax.grid(axis="y", color="#e1e0d9"); ax.spines[["top", "right"]].set_visible(False)
    f.tight_layout(); f.savefig(c + "/compare.png", dpi=130); plt.close(f)
