* Author: Hannah Lybbert
* Created: 12/07/2026
* Purpose: One row per author (treatment + control) with pre-birth monthly og/qt tweets (pre_18..pre_1),
*          account age, and days_from; saves 4a_matching_dataset.parquet (+ 100/100 test sample) for 4b


local matching "$dir/ControlGroup/data/4_matching"
capture mkdir "`matching'"
capture mkdir "`matching'/test"

use author_id treated date_birth date_birth_tweet user_created_at days_from months_from_birth orig_qt_count ///
	using "$cleaned/control_treatment_pre_match.dta", clear


*=============================================================================
* SECTION 1: Author-level variables
*=============================================================================

*--- Check author-level vars are constant within author ---
	foreach var in treated date_birth date_birth_tweet user_created_at {
		bysort author_id (`var'): assert `var'[1] == `var'[_N]
	}

*--- days_from = date_birth_tweet - date_birth (as in filter_profiles.py) ---
	gen days_from_calc = date_birth_tweet - date_birth
	di "Control rows where computed days_from differs from the pull (should be 0):"
	count if treated == 0 & days_from != days_from_calc
	replace days_from = days_from_calc
	drop days_from_calc

*--- Account age at birth, birth year ---
	gen account_age_days = date_birth - user_created_at
	gen birth_year = year(date_birth)

preserve
	bysort author_id: keep if _n == 1
	keep author_id treated date_birth date_birth_tweet user_created_at days_from account_age_days birth_year
	tempfile authors
	save `authors'
restore


*=============================================================================
* SECTION 2: Pre-birth monthly volume, wide
*=============================================================================

keep if inrange(months_from_birth, -18, -1)
collapse (sum) pre_ = orig_qt_count, by(author_id months_from_birth)
gen month = -months_from_birth
drop months_from_birth
reshape wide pre_, i(author_id) j(month)

*--- Merge author vars; authors with no pre-birth rows get zeros ---
merge 1:1 author_id using `authors'
assert _merge != 1
drop _merge

forvalues m = 1/18 {
	capture confirm variable pre_`m'
	if _rc gen pre_`m' = 0
	replace pre_`m' = 0 if missing(pre_`m')
}


*=============================================================================
* SECTION 3: Checks and Save
*=============================================================================

isid author_id
assert !missing(treated, date_birth, account_age_days, days_from)
tab treated

order author_id treated date_birth date_birth_tweet user_created_at days_from account_age_days birth_year ///
	pre_18 pre_17 pre_16 pre_15 pre_14 pre_13 pre_12 pre_11 pre_10 pre_9 pre_8 pre_7 pre_6 pre_5 pre_4 pre_3 pre_2 pre_1
sort treated author_id

pq save "`matching'/4a_matching_dataset.parquet", replace

*--- Test sample: 100 treatment + 100 control ---
set seed 20260930
gen double u = runiform()
sort treated u
by treated: keep if _n <= 100
drop u
tab treated
pq save "`matching'/test/4a_matching_dataset_test.parquet", replace
