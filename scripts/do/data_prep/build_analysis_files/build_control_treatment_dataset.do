* Author: Hannah Lybbert
* Created: Dec 7, 2026
* Purpose: Build the matched control + treatment volume dataset: daily volume for matched treatment authors
*          and their matched controls (spec below, from ControlGroup/scripts/matching/4b_match_authors.py)


local spec "ORIGINAL"
local matching "$dir/ControlGroup/data/4_matching"


*=============================================================================
* SECTION 1: Matched authors from 4b
*=============================================================================
pq use "`matching'/`spec'_matched_pairs.parquet", clear
keep treatment_author control_author

di "Matched pairs (`spec')"
	count

*--- Controls: match_weight = # of treatment authors matched to them ---
preserve
	rename control_author author_id
	gen match_weight = 1
	collapse (sum) match_weight, by(author_id)
	gen treated = 0
	tempfile controls
	save `controls'
restore

*--- Treatment: one pair each ---
keep treatment_author
rename treatment_author author_id
gen match_weight = 1
gen treated = 1
append using `controls'
isid author_id

di "Matched authors by group"
	tab treated
tempfile matched
save `matched'


*=============================================================================
* SECTION 2: Keep matched authors' volume
*=============================================================================
use "$cleaned/control_treatment_pre_match.dta", clear

merge m:1 author_id treated using `matched'
assert _merge != 2 // every matched author has volume
keep if _merge == 3
drop _merge

gen matched_spec = "`spec'"

label variable match_weight "# of matched pairs the author is in (controls can be reused; treatment = 1)"
label variable matched_spec "Matching spec from 4b_match_authors.py"

di "Authors in matched dataset"
	bysort treated: distinct author_id


*=============================================================================
* SECTION 3: Save
*=============================================================================
sort treated author_id date
save "$final/volume_control_treatment_matched.dta", replace
