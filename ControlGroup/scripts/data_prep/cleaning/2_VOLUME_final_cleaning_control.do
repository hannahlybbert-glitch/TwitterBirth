* Author: Hannah Lybbert
* Created: 08/12/2026
* Updated: 12/07/2026
* Purpose: Clean the control volume data from the API pull; names/vars match ogqt_volume_analysis_sample.dta


* Parquet from filter_volume.py (needs the pq package: ssc install pq)
pq use "$control_volume/post_volume_filtered.parquet", clear

*=============================================================================
* SECTION 1: Variable Types
*=============================================================================

*--- Integers ---
	foreach var in original_quote_count {
		destring `var', replace
	}
	rename original_quote_count orig_qt_count

*--- Dates (string "YYYY-MM-DD...", %tc datetime, or %td date -> %td) ---
	foreach var in date begin_date end_date {
		local fmt : format `var'
		capture confirm string variable `var'
		if !_rc {
			gen `var'_stata = date(substr(`var',1,10), "YMD") // remove time stamp
		}
		else if strpos(lower("`fmt'"), "%tc") {
			gen `var'_stata = dofc(`var')
		}
		else {
			gen `var'_stata = `var'
		}
		format `var'_stata %td
		count if missing(`var')
		drop `var'
		count if missing(`var'_stata)
		rename `var'_stata `var'
	}




*=============================================================================
* SECTION 2: Generate Variables
*=============================================================================

merge m:1 author_id using "$control_cleaned/user_info_control_preclean.dta", keepusing(user_created_at days_from date_birth_placebo date_seed_tweet avg_weekly_tweets)
drop if _merge ==2
drop _merge

*--- Rename to treatment names ---
	rename date_birth_placebo date_birth
	rename date_seed_tweet date_birth_tweet

*--- Days/Weeks/Months from birth ---
	gen days_from_birth = date - date_birth
	gen week_from_birth = floor(days_from_birth / 7)
	gen months_from_birth = floor(days_from_birth / 30)

*--- Post (if day is pre/post birth) ---
	gen post_birth = (date_birth < date)
	replace post_birth = 1 if date_birth == date


*=============================================================================
* SECTION 3: Full Window available
*=============================================================================

*--- Full 3 years indicator ---
	egen min_days = min(days_from_birth), by(author_id)
	gen full_3years = (abs(min_days) >= 540) // account at least 540 days pre birth (~18 months)
	egen max_days = max(days_from_birth), by(author_id)

*--- Keep only 18 months of data [-18, 17]
	drop if abs(days_from_birth) > 547 // also drops authors not in user_info (missing placebo date)
	drop if months_from_birth == -19 | months_from_birth == 18 // drop if month is larger than the panel size


*=============================================================================
* SECTION 4: Monthly and Sample Total Vars
*=============================================================================

*--- Monthly Orig_QT ---
	egen og_qt_month_tweets = sum(orig_qt_count), by(author_id months_from_birth)
	replace og_qt_month_tweets = . if missing(orig_qt_count)
	egen og_qt_sample_tweets = sum(orig_qt_count), by(author_id)
	replace og_qt_sample_tweets = . if missing(orig_qt_count)

*--- Average weekly Orig_QT (same as build_volume_dataset.do) ---
	gen og_qt_weekly_sample_tweets = og_qt_sample_tweets / 156

*--- No retweet/reply volume pulled for control ---
	gen no_rt_reply = 1


*=============================================================================
* SECTION 5: Labels
*=============================================================================

label variable orig_qt_count "# of original and quote tweets by the user that day"
label variable date "Running date variable, 18 months pre-birth until 18-months post-birth"
label variable begin_date "Date 18 months pre-birth"
label variable end_date "Date 18 months post-birth"
label variable date_birth "Placebo birth date (control)"
label variable date_birth_tweet "Date of the anniversary seed tweet (control)"
label variable days_from_birth "Days since birth: (-) pre-birth, (+) post-birth"
label variable week_from_birth "Weeks since birth: (-) pre-birth, (+) post-birth"
label variable months_from_birth "Months since birth: (-) pre-birth, (+) post-birth (floor(days/30))"
label variable post_birth "Is this date after birth date? (birth date = 1)"
label variable full_3years "If account was created at least 18 months pre birth"
label variable og_qt_month_tweets "Total original/quote tweets from that month and author"
label variable og_qt_sample_tweets "Total sample original/quote tweets from the author"
label variable og_qt_weekly_sample_tweets "Average weekly original/quote tweets for the author across the sample"
label variable no_rt_reply "If we have no retweet/reply volume for this account"


*=============================================================================
* SECTION 6: Organize and Save
*=============================================================================

drop min_days max_days
order author_id user_created_at date_birth date_birth_tweet date orig_qt_count days_from
sort author_id date

save "$control_cleaned/tweet_volume_control_CLEAN.dta", replace
