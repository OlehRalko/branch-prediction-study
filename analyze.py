import glob
import os
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

N = 32768
SRC = sys.argv[1] if len(sys.argv) > 1 else "results"
OUT = sys.argv[2] if len(sys.argv) > 2 else "analysis"
os.makedirs(OUT, exist_ok=True)

BRANCHY = ["gcc_O0", "clang_O0", "gcc_O2_keepbranch"]
BRANCHLESS = ["gcc_O2", "gcc_O3", "clang_O2", "clang_O3"]
CONFIGS = BRANCHY + BRANCHLESS
COLORS = ["#2a78d6", "#eb6834", "#1baf7a", "#eda100"]
LABELS = {
    "gcc_O0": "GCC -O0: no optimisation, branch kept",
    "clang_O0": "Clang -O0: no optimisation, branch kept",
    "gcc_O2_keepbranch": "GCC -O2 with if-conversion and vectorisation off: branch kept",
    "gcc_O2": "GCC -O2: branch replaced by cmov",
    "gcc_O3": "GCC -O3: loop vectorised (SSE2)",
    "clang_O2": "Clang -O2: loop vectorised (SSE2)",
    "clang_O3": "Clang -O3: loop vectorised (SSE2), same code as -O2",
}
INK = "#0b0b0b"
INK2 = "#52514e"
GRID = "#e4e3df"

frames = [pd.read_csv(f) for f in sorted(glob.glob(os.path.join(SRC, "results_*.csv")))]
df = pd.concat(frames, ignore_index=True)
names = {}
mpath = os.path.join(SRC, "machines.csv")
if os.path.exists(mpath):
    m = pd.read_csv(mpath, dtype=str)
    names = dict(zip(m["id"], m["label"]))
df["machine"] = df["machine"].astype(str)
df["transition_rate"] = df["transitions"] / (N - 1)


def q1(x):
    return x.quantile(0.25)


def q3(x):
    return x.quantile(0.75)


summary = (
    df.groupby(["machine", "config", "pattern", "param"])
    .agg(
        taken_rate=("taken_rate", "first"),
        transitions=("transitions", "first"),
        transition_rate=("transition_rate", "first"),
        longest_run=("longest_run", "first"),
        runs=("ns_per_element", "size"),
        median_ns=("ns_per_element", "median"),
        q1_ns=("ns_per_element", q1),
        q3_ns=("ns_per_element", q3),
        mean_ns=("ns_per_element", "mean"),
        std_ns=("ns_per_element", "std"),
        checksums=("checksum", "nunique"),
    )
    .reset_index()
)
summary["iqr_ns"] = summary["q3_ns"] - summary["q1_ns"]
summary["cv_percent"] = 100 * summary["std_ns"] / summary["mean_ns"]
summary.to_csv(os.path.join(OUT, "summary.csv"), index=False, float_format="%.4f")

baseline = summary[(summary.pattern == "bernoulli") & (summary.param == 0.0)][["machine", "config", "median_ns"]]
baseline = baseline.rename(columns={"median_ns": "baseline_ns"})
summary = summary.merge(baseline, on=["machine", "config"])
summary["slowdown"] = summary["median_ns"] / summary["baseline_ns"]

fits = []
rng = np.random.default_rng(42)
for (machine, config), g in df[df.pattern == "bernoulli"].groupby(["machine", "config"]):
    x = np.minimum(g["param"], 1 - g["param"]).to_numpy()
    y = g["ns_per_element"].to_numpy()
    slope, intercept = np.polyfit(x, y, 1)
    pred = slope * x + intercept
    r2 = 1 - np.sum((y - pred) ** 2) / np.sum((y - y.mean()) ** 2)
    boots = []
    idx = np.arange(len(x))
    for _ in range(2000):
        s = rng.choice(idx, len(idx), replace=True)
        boots.append(np.polyfit(x[s], y[s], 1)[0])
    lo, hi = np.percentile(boots, [2.5, 97.5])
    fits.append(
        dict(
            machine=machine,
            config=config,
            penalty_ns_per_mispredict=slope,
            ci95_low=lo,
            ci95_high=hi,
            intercept_ns=intercept,
            r2=r2,
        )
    )
fits = pd.DataFrame(fits)
fits.to_csv(os.path.join(OUT, "penalty_fit.csv"), index=False, float_format="%.4f")

stats = (
    summary[summary.config == CONFIGS[0]][
        ["machine", "pattern", "param", "taken_rate", "transitions", "transition_rate", "longest_run"]
    ]
    .drop(columns="machine")
    .drop_duplicates()
    .sort_values(["pattern", "param"])
)
stats.to_csv(os.path.join(OUT, "pattern_stats.csv"), index=False, float_format="%.4f")

wide = summary.pivot_table(index=["pattern", "param"], columns=["machine", "config"], values="median_ns")
wide.to_csv(os.path.join(OUT, "median_table.csv"), float_format="%.3f")

plt.rcParams.update(
    {
        "font.family": "DejaVu Sans",
        "font.size": 10,
        "axes.edgecolor": INK2,
        "axes.labelcolor": INK,
        "xtick.color": INK2,
        "ytick.color": INK2,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.grid": True,
        "grid.color": GRID,
        "grid.linewidth": 0.8,
        "legend.frameon": False,
    }
)


def title_of(machine):
    return names.get(machine, f"Machine {machine}")


def style(ax):
    ax.set_axisbelow(True)
    ax.tick_params(length=0)


for machine in summary.machine.unique():
    s = summary[summary.machine == machine]
    b = s[s.pattern == "bernoulli"].sort_values("param")

    fig, axes = plt.subplots(1, 2, figsize=(11, 5.6), sharey=True)
    for ax, group, title in [
        (axes[0], BRANCHY, "Conditional branch present"),
        (axes[1], BRANCHLESS, "Branch removed by compiler"),
    ]:
        for i, cfg in enumerate(group):
            g = b[b.config == cfg]
            if g.empty:
                continue
            ax.fill_between(g.param * 100, g.q1_ns, g.q3_ns, color=COLORS[i], alpha=0.15, linewidth=0)
            ax.plot(g.param * 100, g.median_ns, color=COLORS[i], linewidth=2, marker="o", markersize=5, label=LABELS[cfg])
        ax.set_title(title, color=INK, fontsize=11, loc="left")
        ax.set_xlabel("Probability that the condition is true (%)")
        ax.set_xticks([0, 10, 25, 50, 75, 90, 100])
        ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), fontsize=8.5, ncol=1)
        style(ax)
    axes[0].set_ylabel("Time per element (ns), median")
    axes[0].set_ylim(bottom=0)
    fig.suptitle(f"Execution time vs. branch-outcome probability ({title_of(machine)})", color=INK, x=0.01, ha="left")
    fig.text(0.01, 0.01, "Lines: median of 30 runs; shaded band: interquartile range. Each run = 1000 passes over 32,768 elements.", fontsize=8, color=INK2)
    fig.tight_layout(rect=(0, 0.03, 1, 1))
    fig.savefig(os.path.join(OUT, f"fig1_bernoulli_machine{machine}.png"), dpi=200)
    plt.close(fig)

    pairs = [
        ("bernoulli", 0.5, "Random\n50% true"),
        ("alternating", 0.5, "Alternating\n50% true"),
        ("bernoulli", 0.75, "Random\n75% true"),
        ("period4", 0.75, "T,T,T,F pattern\n75% true"),
        ("bernoulli", 0.0, "Never true\n0%"),
    ]
    fig, ax = plt.subplots(figsize=(10, 4))
    width = 0.8 / len(BRANCHY)
    xs = np.arange(len(pairs))
    for i, cfg in enumerate(BRANCHY):
        vals, lo, hi = [], [], []
        for pat, par, _ in pairs:
            r = s[(s.config == cfg) & (s.pattern == pat) & (np.isclose(s.param, par))]
            vals.append(r.median_ns.iloc[0])
            lo.append(r.median_ns.iloc[0] - r.q1_ns.iloc[0])
            hi.append(r.q3_ns.iloc[0] - r.median_ns.iloc[0])
        ax.bar(
            xs + (i - 1) * width,
            vals,
            width * 0.92,
            color=COLORS[i],
            label=LABELS[cfg],
            yerr=[lo, hi],
            error_kw=dict(ecolor=INK2, elinewidth=1, capsize=2),
        )
    ax.set_xticks(xs)
    ax.set_xticklabels([p[2] for p in pairs])
    ax.set_ylabel("Time per element (ns), median")
    ax.set_title(
        f"Same share of true results, different predictability ({title_of(machine)})", color=INK, fontsize=11, loc="left"
    )
    ax.legend(fontsize=8.5, loc="upper right")
    fig.text(0.01, 0.01, "Bars: median of 30 runs; whiskers: interquartile range. Only configurations in which the conditional branch is present are shown.", fontsize=8, color=INK2)
    style(ax)
    ax.grid(axis="x", visible=False)
    fig.tight_layout(rect=(0, 0.04, 1, 1))
    fig.savefig(os.path.join(OUT, f"fig2_frequency_vs_predictability_machine{machine}.png"), dpi=200)
    plt.close(fig)

    p = s[s.pattern == "partial_random"].sort_values("param")
    fig, axes = plt.subplots(1, 2, figsize=(11, 5.4))
    first = p[p.config == BRANCHY[0]]
    axes[0].plot(first.param * 100, first.transition_rate * 100, color=INK2, linewidth=2, marker="o", markersize=5)
    for x, y in zip(first.param * 100, first.transition_rate * 100):
        axes[0].annotate(f"{y:.1f}%", (x, y), textcoords="offset points", xytext=(4, -12), fontsize=8, color=INK2)
    axes[0].set_xlabel("Elements replaced by random values (%)")
    axes[0].set_ylabel("Outcome changes (% of iterations)")
    axes[0].set_title("Input disorder vs. actual outcome pattern", color=INK, fontsize=11, loc="left")
    style(axes[0])
    for i, cfg in enumerate(BRANCHY):
        g = p[p.config == cfg]
        axes[1].plot(g.transition_rate * 100, g.median_ns, color=COLORS[i], linewidth=2, marker="o", markersize=5, label=LABELS[cfg])
    axes[1].set_xlabel("Outcome changes (% of iterations)")
    axes[1].set_ylabel("Time per element (ns), median")
    axes[1].set_title("Time vs. outcome changes", color=INK, fontsize=11, loc="left")
    axes[1].set_ylim(bottom=0)
    axes[1].legend(loc="upper center", bbox_to_anchor=(0.5, -0.2), fontsize=8.5)
    style(axes[1])
    fig.suptitle(f"Partially randomised sorted input ({title_of(machine)})", color=INK, x=0.01, ha="left")
    fig.text(0.01, 0.01, "Outcome changes = share of consecutive iterations where the branch outcome differs from the previous one.", fontsize=8, color=INK2)
    fig.tight_layout(rect=(0, 0.03, 1, 1))
    fig.savefig(os.path.join(OUT, f"fig3_partial_random_machine{machine}.png"), dpi=200)
    plt.close(fig)

print(fits.to_string(index=False))
print()
print(summary[summary.pattern == "bernoulli"].pivot_table(index="param", columns=["machine", "config"], values="slowdown").round(2).to_string())
print()
print("max CV %:", summary.cv_percent.max().round(2), "| checksum mismatch:", int((summary.checksums > 1).sum()))

machines = sorted(summary.machine.unique())
if len(machines) > 1:
    rows = []
    for machine in machines:
        s = summary[summary.machine == machine]

        def med(cfg, pat, par):
            r = s[(s.config == cfg) & (s.pattern == pat) & np.isclose(s.param, par)]
            return float(r.median_ns.iloc[0])

        f = fits[(fits.machine == machine) & (fits.config == "gcc_O2_keepbranch")].iloc[0]
        branch0 = med("gcc_O2_keepbranch", "bernoulli", 0.0)
        branch50 = med("gcc_O2_keepbranch", "bernoulli", 0.5)
        branch1 = med("gcc_O2_keepbranch", "bernoulli", 1.0)
        cmov0 = med("gcc_O2", "bernoulli", 0.0)
        flat = []
        for cfg in BRANCHLESS:
            b = s[(s.config == cfg) & (s.pattern == "bernoulli")].median_ns
            flat.append(100 * (b.max() - b.min()) / b.min())
        rows.append(
            dict(
                machine=machine,
                label=title_of(machine),
                branch_p0_ns=branch0,
                branch_p1_ns=branch1,
                branch_p50_ns=branch50,
                slowdown=branch50 / min(branch0, branch1),
                cost_ns=f.penalty_ns_per_mispredict,
                cost_ci_low=f.ci95_low,
                cost_ci_high=f.ci95_high,
                r2=f.r2,
                cmov_p0_ns=cmov0,
                cmov_vs_best_branch=cmov0 / min(branch0, branch1),
                alternating_ns=med("gcc_O2_keepbranch", "alternating", 0.5),
                period4_ns=med("gcc_O2_keepbranch", "period4", 0.75),
                branchless_max_change_pct=max(flat),
                o0_gcc_p0_ns=med("gcc_O0", "bernoulli", 0.0),
                o0_gcc_p50_ns=med("gcc_O0", "bernoulli", 0.5),
            )
        )
    comp = pd.DataFrame(rows)
    comp.to_csv(os.path.join(OUT, "machine_comparison.csv"), index=False, float_format="%.4f")

    fig, axes = plt.subplots(1, 2, figsize=(11, 5.2), gridspec_kw={"width_ratios": [1.6, 1]})
    for i, machine in enumerate(machines):
        g = summary[(summary.machine == machine) & (summary.config == "gcc_O2_keepbranch") & (summary.pattern == "bernoulli")].sort_values("param")
        axes[0].fill_between(g.param * 100, g.q1_ns, g.q3_ns, color=COLORS[i], alpha=0.15, linewidth=0)
        axes[0].plot(g.param * 100, g.median_ns, color=COLORS[i], linewidth=2, marker="o", markersize=5, label=title_of(machine))
    axes[0].set_xlabel("Probability that the condition is true (%)")
    axes[0].set_ylabel("Time per element (ns), median")
    axes[0].set_xticks([0, 10, 25, 50, 75, 90, 100])
    axes[0].set_ylim(bottom=0)
    axes[0].set_title("Branch kept (GCC -O2, if-conversion off)", color=INK, fontsize=11, loc="left")
    axes[0].legend(loc="upper center", bbox_to_anchor=(0.5, -0.17), fontsize=8.5, ncol=2)
    style(axes[0])
    ys = np.arange(len(machines))[::-1]
    for i, (y, r) in enumerate(zip(ys, comp.itertuples())):
        axes[1].barh(y, r.cost_ns, height=0.55, color=COLORS[i])
        axes[1].errorbar(r.cost_ns, y, xerr=[[r.cost_ns - r.cost_ci_low], [r.cost_ci_high - r.cost_ns]], fmt="none", ecolor=INK2, elinewidth=1, capsize=3)
        axes[1].text(r.cost_ci_high + 0.15, y, f"{r.cost_ns:.1f} ns", va="center", fontsize=9, color=INK)
    axes[1].set_yticks(ys)
    axes[1].set_yticklabels([f"Machine {m}" for m in machines])
    axes[1].set_xlim(0, 7.5)
    axes[1].set_xlabel("Extra time per unavoidable wrong guess (ns)")
    axes[1].set_title("Estimated cost of one wrong guess", color=INK, fontsize=11, loc="left")
    style(axes[1])
    axes[1].grid(axis="y", visible=False)
    fig.text(0.01, 0.01, "Left: median of 30 runs, shaded band = interquartile range. Right: slope of time vs. min(p, 1-p); whiskers = 95% bootstrap range.", fontsize=8, color=INK2)
    fig.tight_layout(rect=(0, 0.03, 1, 1))
    fig.savefig(os.path.join(OUT, "fig4_machine_comparison.png"), dpi=200)
    plt.close(fig)
    print()
    print(comp.drop(columns="label").round(3).to_string(index=False))
