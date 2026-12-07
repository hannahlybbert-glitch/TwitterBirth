# Author: Hannah Lybbert
# Created: 2026-12-07
# Purpose: Named matching specs for 4b (outputs are named <SPEC>_*). Add a new spec rather than editing one already run.
#          Adapted from Reddit/ControlGroup/scripts/matching_specs.py
#
# month_bins: months matched on; a multi-month bin is the sum of its months. The tweets weight is split evenly across bins.
# weights: share per feature group (tweets, account_age, days_from), must sum to 1. Leave a group out to not match on it.
# bin_weights (optional): relative weight of each month bin (default: even).

def monthly(first, last):
    return [[m] for m in range(first, last + 1)]


DEFAULTS = {
    "max_control_reuse": 5,
    "max_match_distance": None,
    "seed": 20260930,
}

COARSE_BINS = [[-1], [-4, -3, -2], [-7, -6, -5], [-10, -9, -8]]

SPECS = {
    # Months -18..-1
    "ORIGINAL": {
        "month_bins": monthly(-18, -1),
        "weights": {"tweets": 0.90, "account_age": 0.05, "days_from": 0.05},
    },
    # Months -10..-1
    "PRE10": {
        "month_bins": monthly(-10, -1),
        "weights": {"tweets": 0.90, "account_age": 0.10},
    },
    # Bins -1, -2..-4, -5..-7, -8..-10
    "COARSE": {
        "month_bins": COARSE_BINS,
        "weights": {"tweets": 0.90, "account_age": 0.10},
    },
    # 75% of the tweets weight on -3..-1, 25% on -10..-4
    "LATE-HEAVY": {
        "month_bins": monthly(-10, -1),
        "bin_weights": [0.25 / 7] * 7 + [0.75 / 3] * 3,
        "weights": {"tweets": 0.95, "account_age": 0.05},
    },
    # Pre-pregnancy months only (-18..-10); -9..-1 go to the balance table
    "PRE-PREG": {
        "month_bins": monthly(-18, -10),
        "weights": {"tweets": 0.90, "account_age": 0.10},
    },
    # Diagnostic: tweets only
    "ONLY_TWEETS": {
        "month_bins": monthly(-18, -1),
        "weights": {"tweets": 1.00},
    },
}


def get_spec(name):
    if name not in SPECS:
        raise SystemExit(f"Unknown spec '{name}'. Defined: {', '.join(SPECS)}")
    return {**DEFAULTS, **SPECS[name], "name": name}


# Column name for a month bin: [-3] -> pre_3, [-4, -3, -2] -> pre_4to2
def bin_label(months):
    lo, hi = -min(months), -max(months)
    return f"pre_{lo}" if lo == hi else f"pre_{lo}to{hi}"
