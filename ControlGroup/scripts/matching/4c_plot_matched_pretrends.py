# Author: Hannah Lybbert
# Created: 2026-12-07
# Purpose: Plot mean monthly pre-birth og/qt tweets (-18..-1) for treatment vs matched controls vs all candidates
#          -> ControlGroup/output/matching/<SPEC>_pretrends.png. Adapted from Reddit 4c_plot_matched_pretrends.py
# Controls are averaged over pairs (a control used 3 times counts 3 times); matched months are shaded.
# Panels: raw tweets, and log(1 + tweets) (the scale 4b matches on).

import argparse
import os
from pathlib import Path

import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")   # no display on the cluster
import matplotlib.pyplot as plt

from matching_specs import SPECS, get_spec

ROOT = Path(__file__).resolve().parents[3]
MATCHING_DIR = Path(os.environ.get("MATCHING_DATA_DIR", ROOT / "ControlGroup/data/4_matching"))
OUTPUT_DIR   = Path(os.environ.get("MATCHING_OUTPUT_DIR", ROOT / "ControlGroup/output/matching"))

TEST = False   # True -> plot the test-mode files (same as --test)

MONTHS = list(range(-18, 0))

PANELS = [
    (False, "Original + Quote Tweets",           "Avg per Month"),
    (True,  "Log(1 + Original + Quote Tweets)",  "Avg log(1 + tweets) per Month"),
]

LINES = [
    ("Treatment",        "darkorange", "-"),
    ("Matched controls", "steelblue",  "-"),
    ("All candidates",   "gray",       "--"),
]


def month_stats(df, use_log):
    values = df[[f"pre_{-m}" for m in MONTHS]].to_numpy(dtype=float)
    if use_log:
        values = np.log1p(values)
    mean = values.mean(axis=0)
    se = values.std(axis=0, ddof=1) / np.sqrt(len(values)) if len(values) > 1 else np.zeros(len(MONTHS))
    return mean, 1.96 * se


def main():
    parser = argparse.ArgumentParser(description="Step 4c: plot matched pre-birth trends.")
    parser.add_argument("--spec", required=True, choices=list(SPECS), help="Matching spec (matching_specs.py).")
    parser.add_argument("--test", action="store_true", help="Plot the test-mode files.")
    args = parser.parse_args()
    test = TEST or args.test
    tag = "_test" if test else ""
    spec = get_spec(args.spec)
    matched_months = [m for months in spec["month_bins"] for m in months]

    # Test-mode files go in a test/ subfolder
    sub = "test" if test else ""
    dataset_path = MATCHING_DIR / sub / f"4a_matching_dataset{tag}.parquet"
    pairs_path   = MATCHING_DIR / sub / f"{spec['name']}_matched_pairs{tag}.parquet"
    out_dir      = OUTPUT_DIR / sub
    for path in (dataset_path, pairs_path):
        if not path.exists():
            raise SystemExit(f"Input not found: {path}")

    df = pd.read_parquet(dataset_path)
    df["author_id"] = df["author_id"].astype(str)
    df = df.set_index("author_id")
    pairs = pd.read_parquet(pairs_path)

    groups = {
        "Treatment":        df.loc[pairs["treatment_author"].astype(str)],
        "Matched controls": df.loc[pairs["control_author"].astype(str)],
        "All candidates":   df[df["treated"] == 0],
    }
    n_label = (f"N: {len(pairs):,} matched pairs ({pairs['control_author'].nunique():,} unique controls); "
               f"{len(groups['All candidates']):,} candidates")
    print(n_label)

    fig, axes = plt.subplots(1, 2, figsize=(14, 5))
    for ax, (use_log, title, ylabel) in zip(axes.flat, PANELS):
        ax.axvspan(min(matched_months) - 0.5, max(matched_months) + 0.5, color="gray", alpha=0.12,
                   label="Matched window")
        for label, color, style in LINES:
            mean, ci = month_stats(groups[label], use_log)
            ax.errorbar(MONTHS, mean, yerr=ci, label=label, color=color, linestyle=style,
                        linewidth=1.5, capsize=3, elinewidth=0.8, capthick=0.8)
        ax.set_title(title)
        ax.set_xlabel("Months Before Birth")
        ax.set_ylabel(ylabel)
        ax.set_xlim(-18.5, -0.5)
        ax.set_xticks(MONTHS)
        ax.tick_params(axis="x", labelsize=8)
    axes.flat[0].legend(fontsize=9)
    fig.suptitle(f"Pre-Birth Volume: Treatment vs Matched Controls -- spec: {spec['name']}"
                 f"{' (TEST)' if test else ''}\n{n_label}", fontsize=12)

    out_dir.mkdir(parents=True, exist_ok=True)
    out_path = out_dir / f"{spec['name']}_pretrends{tag}.png"
    plt.tight_layout()
    plt.savefig(out_path, dpi=150)
    plt.close()
    print(f"Saved to {out_path}")


if __name__ == "__main__":
    main()
