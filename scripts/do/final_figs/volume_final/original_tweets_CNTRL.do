* Author:  Hannah Lybbert
* Created: 08/192/2026
* Updated: 12/08/2026
* Purpose: Log original tweet volume around birth -- treatment vs. matched control (Fig 1), treatment by gender vs. control (Fig 2)
*          (controls weighted by match_weight = # treatment authors they were matched to)

// do "$dofile/set_globals.do"

* Y-axis title
global ytitle_orig "Log Tweets: Treatment vs. Control"

* Control line color: light-medium gray, slightly darker than the CI band's gs10
global col_control "gs8"
* Control CI color: lighter than the treatment CI (gs10) so the two sets of caps are distinguishable
global col_ci_control "gs13"

* Load data (matched file from build_control_treatment_dataset.do)
use "$final/volume_control_treatment_matched.dta", clear

gen log_og_tweets = log(og_qt_month_tweets + 1)

* Sample sizes for the legend (unique authors; controls can be matched to several treatment authors)
egen author_tag = tag(author_id)
foreach g in 1 0 {
	count if author_tag & treated == `g'
	local n_`g' : di %12.0fc r(N)
	local n_`g' = trim("`n_`g''")
}
foreach f in 1 0 {
	count if author_tag & treated == 1 & female == `f'
	local n_f`f' : di %12.0fc r(N)
	local n_f`f' = trim("`n_f`f''")
}
di "Treatment authors with missing gender (left out of Figure 2):"
	count if author_tag & treated == 1 & missing(female)
drop author_tag

* ----------------------------------------------------------------
* FIGURE 1: Original Tweets, Treatment vs. Control
* ----------------------------------------------------------------
preserve
	* Collapse to one observation per author-month so we are not overstating the precision of the CI.
	collapse (first) log_og_tweets match_weight, by(author_id treated months_from_birth)
	drop if missing(log_og_tweets)

	* Weighted mean (match_weight = # pairs; treatment = 1) and its SE: sqrt(sum w^2 (x - mean)^2) / sum w * sqrt(n/(n-1))
	gen wx = match_weight * log_og_tweets
	bysort treated months_from_birth: egen sum_w  = total(match_weight)
	by treated months_from_birth:     egen sum_wx = total(wx)
	gen mean_w = sum_wx / sum_w
	gen w2r2   = match_weight^2 * (log_og_tweets - mean_w)^2

	collapse (first) mean_w sum_w ///
	         (sum)   w2r2         ///
	         (count) n = wx,      ///
	         by(months_from_birth treated)
	rename mean_w log_og_tweets

	gen se       = sqrt(w2r2) / sum_w * sqrt(n / (n - 1))
	gen ci_lower = log_og_tweets - 1.96 * se
	gen ci_upper = log_og_tweets + 1.96 * se

	twoway ///
		(rcap ci_upper ci_lower months_from_birth if treated==1, lcolor($col_ci_main)    lwidth($lw_ci)) ///
		(rcap ci_upper ci_lower months_from_birth if treated==0, lcolor($col_ci_control) lwidth($lw_ci)) ///
		(line log_og_tweets months_from_birth     if treated==1, lcolor($col_main)       lwidth($lw_main)) ///
		(line log_og_tweets months_from_birth     if treated==0, lcolor($col_control)    lwidth($lw_main)) ///
		, $xline_birth ///
		  ytitle("$ytitle_orig", size($ytitle_size)) ///
		  $ylab ///
		  $xtitle_months ///
		  $xlab_months ///
		  legend(order(3 "Treatment (N=`n_1')" 4 "Control (N=`n_0')") $leg_pos_ur) ///
		  $region
	graph export "$vol_out/log_treat_control.$fig_format", replace
restore


* ----------------------------------------------------------------
* FIGURE 2: Original Tweets, Treatment by Gender vs. Control
* ----------------------------------------------------------------
* Controls were matched to all treatment authors (not by gender), so the control line is the same as in Figure 1
preserve
	* group: 0 = control, 1 = female treatment, 2 = male treatment
	keep if treated == 0 | !missing(female)
	gen group = cond(treated == 0, 0, cond(female == 1, 1, 2))

	* One observation per author-month (as in Figure 1)
	collapse (first) log_og_tweets match_weight, by(author_id group months_from_birth)
	drop if missing(log_og_tweets)

	* Weighted mean and SE (as in Figure 1)
	gen wx = match_weight * log_og_tweets
	bysort group months_from_birth: egen sum_w  = total(match_weight)
	by group months_from_birth:     egen sum_wx = total(wx)
	gen mean_w = sum_wx / sum_w
	gen w2r2   = match_weight^2 * (log_og_tweets - mean_w)^2

	collapse (first) mean_w sum_w ///
	         (sum)   w2r2         ///
	         (count) n = wx,      ///
	         by(months_from_birth group)
	rename mean_w log_og_tweets

	gen se       = sqrt(w2r2) / sum_w * sqrt(n / (n - 1))
	gen ci_lower = log_og_tweets - 1.96 * se
	gen ci_upper = log_og_tweets + 1.96 * se

	twoway ///
		(rcap ci_upper ci_lower months_from_birth if group==1, lcolor($col_ci_female)  lwidth($lw_ci)) ///
		(rcap ci_upper ci_lower months_from_birth if group==2, lcolor($col_ci_male)    lwidth($lw_ci)) ///
		(rcap ci_upper ci_lower months_from_birth if group==0, lcolor($col_ci_control) lwidth($lw_ci)) ///
		(line log_og_tweets months_from_birth     if group==1, lcolor($col_female)     lwidth($lw_main)) ///
		(line log_og_tweets months_from_birth     if group==2, lcolor($col_male)       lwidth($lw_main)) ///
		(line log_og_tweets months_from_birth     if group==0, lcolor($col_control)    lwidth($lw_main)) ///
		, $xline_birth ///
		  ytitle("$ytitle_orig", size($ytitle_size)) ///
		  $ylab ///
		  $xtitle_months ///
		  $xlab_months ///
		  legend(order(4 "Female (N=`n_f1')" 5 "Male (N=`n_f0')" 6 "Control (N=`n_0')") $leg_pos_ur) ///
		  $region
	graph export "$vol_out/log_treat_control_gender.$fig_format", replace
restore
