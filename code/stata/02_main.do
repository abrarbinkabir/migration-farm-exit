**==============================================================================
** 02_main.do
** Cleaning BIHS modules, building the household panel and estimating the event study
**==============================================================================


**-------------------- Sample frame and migration timing --------------------

** keeping the round 1 national sample and its village
use a01 vcode_n hh_type div_name District_Name using "$a_r1", clear
keep if hh_type == 2
replace div_name      = proper(strtrim(itrim(div_name)))
replace District_Name = proper(strtrim(itrim(District_Name)))
save "$data/frame_round1.dta", replace

** flagging households with an international migrant in each round
forvalues r = 1/3 {
    use a01 v1_11 using "${mig_r`r'}", clear
    keep if a01 == floor(a01)
    gen byte intl_r`r' = v1_11 > 0 & !missing(v1_11)
    collapse (max) intl_r`r', by(a01)
    save "$data/migrant_flag_r`r'.dta", replace
}

** assigning each household to a migration group
use "$data/frame_round1.dta", clear
forvalues r = 1/3 {
    merge 1:1 a01 using "$data/migrant_flag_r`r'.dta", keep(master match) nogenerate
    replace intl_r`r' = 0 if missing(intl_r`r')
}
gen byte mig_group = 4
replace mig_group = 3 if intl_r3 == 1
replace mig_group = 2 if intl_r2 == 1
replace mig_group = 1 if intl_r1 == 1
label define mig_group 1 "Migrant before 2011" 2 "Early, first abroad 2011-15" ///
    3 "Late, first abroad 2015-18" 4 "Never"
label values mig_group mig_group
tab mig_group
save "$data/migration_groups.dta", replace


**-------------------- Land operated, owned and rented --------------------

forvalues r = 1/3 {
    use a01 plotid g02 g06 using "${plot_r`r'}", clear
    keep if a01 == floor(a01)

    ** dropping duplicate plots and looking at very large plot sizes
    duplicates report a01 plotid
    duplicates drop a01 plotid, force
    tabstat g02, statistics(n mean p50 p99 max)
    replace g02 = . if g02 < 0

    ** splitting plot area by tenure
    gen land_owned    = g02 if inlist(g06, 1, 2, 6, 7, 8, 10, 12, 14, 16)
    gen land_operated = g02 if inlist(g06, 2, 3, 4, 5, 9, 11, 12, 13, 15)
    gen land_rent_in  = g02 if inlist(g06, 3, 4, 5, 9, 13)
    gen land_rent_out = g02 if inlist(g06, 6, 7, 8, 10, 14)

    collapse (sum) land_owned land_operated land_rent_in land_rent_out, by(a01)
    gen round = `r'
    save "$data/land_r`r'.dta", replace
}


**-------------------- Loans and savings --------------------

forvalues r = 1/3 {
    ** adding up loans still outstanding
    use a01 f07 f09 using "${loan_r`r'}", clear
    keep if a01 == floor(a01)
    replace f09 = . if f09 < 0
    collapse (sum) debt = f09 (count) n_loans = f07, by(a01)
    gen round = `r'
    save "$data/debt_r`r'.dta", replace

    ** adding up savings held by any member
    use a01 e06 using "${saving_r`r'}", clear
    keep if a01 == floor(a01)
    collapse (sum) savings = e06, by(a01)
    gen round = `r'
    save "$data/savings_r`r'.dta", replace
}


**-------------------- Children's schooling and women's work --------------------

forvalues r = 1/3 {
    use "${roster_r`r'}", clear
    keep if a01 == floor(a01)

    ** keeping members living in the household, round 1 has no member status
    if `r' == 1 gen mem_stat = 0
    keep if inlist(mem_stat, 0, 1, 2, 3, 4, 5, 66) | missing(mem_stat)
    duplicates report a01 mid

    ** recoding survey missing codes
    mvdecode b1_09 b1_10, mv(99)

    ** building child and woman indicators
    gen byte child_6_16 = inrange(b1_02, 6, 16)
    gen enrolled        = b1_09 == 1 if child_6_16
    gen enrolled_girl   = enrolled if b1_01 == 2
    gen enrolled_boy    = enrolled if b1_01 == 1
    gen woman_works     = inrange(b1_10, 1, 72) if b1_01 == 2 & inrange(b1_02, 15, 49)

    collapse (mean) enrolled enrolled_girl enrolled_boy woman_works ///
             (count) hh_size = b1_02, by(a01)
    gen round = `r'
    save "$data/people_r`r'.dta", replace
}


**-------------------- Household panel and event time --------------------

** stacking the three rounds of each household file
foreach f in land debt savings people {
    use "$data/`f'_r1.dta", clear
    append using "$data/`f'_r2.dta" "$data/`f'_r3.dta"
    save "$data/`f'.dta", replace
}

** building a balanced household-by-round frame
use "$data/migration_groups.dta", clear
expand 3
bysort a01: gen round = _n
foreach f in land debt savings {
    merge 1:1 a01 round using "$data/`f'.dta", keep(master match) nogenerate
}
merge 1:1 a01 round using "$data/people.dta", keep(match) nogenerate

** keeping households interviewed in all three rounds
bysort a01: gen n_rounds = _N
keep if n_rounds == 3
drop n_rounds

** filling households with no plots or loans as zeros
foreach v in land_owned land_operated land_rent_in land_rent_out debt n_loans savings {
    replace `v' = 0 if missing(`v')
}

** capping very large debt and savings at the 99th percentile
foreach v in debt savings {
    summarize `v' if `v' > 0, detail
    replace `v' = r(p99) if `v' > r(p99) & !missing(`v')
}

** building outcomes in logs and shares
foreach v in land_operated land_owned debt savings {
    gen log_`v' = ln(1 + `v')
}
gen byte any_rent_in  = land_rent_in  > 0
gen byte any_rent_out = land_rent_out > 0
gen byte any_debt     = debt > 0
gen share_rented_out  = cond(land_owned > 0, land_rent_out / land_owned, 0)
replace share_rented_out = min(share_rented_out, 1)

label variable log_land_operated "Log operated land"
label variable log_land_owned    "Log owned land"
label variable any_rent_in       "Rents land in"
label variable any_rent_out      "Rents land out"
label variable share_rented_out  "Share of own land rented out"
label variable log_debt          "Log outstanding debt"
label variable any_debt          "Any outstanding loan"
label variable log_savings       "Log savings"
label variable enrolled          "Enrolled, ages 6-16"
label variable enrolled_girl     "Enrolled, girls 6-16"
label variable enrolled_boy      "Enrolled, boys 6-16"
label variable woman_works       "Woman works, ages 15-49"

** setting event time relative to the round of first migration
gen event_time = .
replace event_time = round - 2 if mig_group == 2
replace event_time = round - 3 if mig_group == 3

** coding event time as a factor, 2 is the reference round and holds never-migrants
gen byte event_cat = event_time + 3
replace event_cat = 2 if mig_group == 4
label define event_cat 1 "Two rounds before" 2 "Round before, reference" ///
    3 "Round of first migration" 4 "One round after"
label values event_cat event_cat
tab event_cat mig_group, missing

** dropping households that already had a migrant in 2011
keep if inlist(mig_group, 2, 3, 4)

misstable summarize log_land_operated log_debt enrolled woman_works
compress
save "$data/migration_panel.dta", replace


**-------------------- Event-study estimates --------------------

** setting the event-study fixed effects for every specification
local es_fe absorb(a01 vcode_n#round) vce(cluster vcode_n)

** Tables 3, 4 and 6 and Figures 4 to 6 and 9. land, debt, savings, schooling and women's work
foreach y in log_land_operated any_rent_in any_rent_out share_rented_out log_land_owned ///
             log_debt any_debt log_savings enrolled enrolled_girl enrolled_boy woman_works {
    reghdfe `y' ib2.event_cat, `es_fe'
    summarize `y' if e(sample) & round == 1, meanonly
    estadd scalar base_mean = r(mean)
    estimates save "$data/est_es_`y'", replace
}


**-------------------- Robustness and descriptive data --------------------

** Table 7. household and round fixed effects only
foreach y in log_land_operated any_rent_in any_rent_out log_debt enrolled {
    reghdfe `y' ib2.event_cat, absorb(a01 round) vce(cluster vcode_n)
    summarize `y' if e(sample) & round == 1, meanonly
    estadd scalar base_mean = r(mean)
    estimates save "$data/est_rfe_`y'", replace
}

** Table 2 data. households by migration group and whether they stay in the panel
use a01 using "$data/migration_panel.dta", clear
duplicates drop
save "$data/panel_households.dta", replace

use "$data/migration_groups.dta", clear
merge 1:1 a01 using "$data/panel_households.dta", keep(master match)
gen byte in_panel = _merge == 3
drop _merge
save "$data/groups_attrition.dta", replace

** Table 5 and Figures 7 and 8 data. loans taken in round 3
use a01 f04 f06_a f06_b f06_c f07 f08 using "$loan_r3", clear
gen byte abroad_loan = inlist(24, f06_a, f06_b, f06_c)
replace f08 = . if !inrange(f08, 0, 300)
gen loan_source = 5
replace loan_source = 1 if f04 == 1
replace loan_source = 2 if inlist(f04, 2, 3, 4)
replace loan_source = 3 if f04 == 6
replace loan_source = 4 if f04 == 9
label define loan_source 1 "Relative or friend" 2 "Bank" 3 "NGO" 4 "Moneylender" 5 "Other"
label values loan_source loan_source
label define abroad_loan 0 "Other loans" 1 "Loans to go abroad"
label values abroad_loan abroad_loan
gen byte src_relative    = loan_source == 1
gen byte src_bank        = loan_source == 2
gen byte src_ngo         = loan_source == 3
gen byte src_moneylender = loan_source == 4
label variable f07             "Loan amount, Tk"
label variable f08             "Interest rate, percent"
label variable src_relative    "From relative or friend"
label variable src_bank        "From a bank"
label variable src_ngo         "From an NGO"
label variable src_moneylender "From a moneylender"
save "$data/loans_r3.dta", replace

** Figure 2 data. destinations of new migrants in rounds 2 and 3
use a01 v1_11 using "$mig_r2", clear
append using "$mig_r3", keep(a01 v1_11)
keep if v1_11 > 0 & !missing(v1_11)
save "$data/new_migrants.dta", replace
