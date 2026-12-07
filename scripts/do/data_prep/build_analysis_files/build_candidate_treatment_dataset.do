* Author: Hannah Lybbert
* Created: Aug 12, 2026
* Updated: Dec 7, 2026
* Purpose: Build the candidate + treatment dataset (pre-matching; renamed from build_control_treatment_dataset.do)
*          Matching: ControlGroup/scripts/matching/; matched file: build_control_treatment_dataset.do


*=============================================================================
* SECTION 1: Load control volume data, align names with treatment
*=============================================================================
use "$control_cleaned/tweet_volume_control_CLEAN.dta", clear
gen treated = 0

di "Control authors going into append"
	distinct author_id

tempfile control
save `control'


*=============================================================================
* SECTION 2: Load treatment volume data and append control
*=============================================================================
use "$final/ogqt_volume_analysis_sample.dta", clear

di "Treatment authors going into append"
	distinct author_id

* treated == 1 for every row here already (see build_volume_dataset.do)
append using `control'

di "Authors after appending treatment + control"
	distinct author_id
tab treated, missing


*=============================================================================
* SECTION 3: Save
*=============================================================================
save "$cleaned/control_treatment_pre_match.dta", replace // input to ControlGroup/scripts/matching/
