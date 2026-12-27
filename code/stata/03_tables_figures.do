**==============================================================================
** 03_tables_figures.do
** Building the tables and figures of the paper from the saved estimates
**==============================================================================


**-------------------- Saved estimates --------------------

** loading every saved model under its own name
eststo clear
local est_files : dir "$data" files "est_*.ster"
foreach f of local est_files {
    local name = subinstr(subinstr("`f'", "est_", "", 1), ".ster", "", 1)
    estimates use "$data/`f'"
    eststo `name'
}


**-------------------- Tables --------------------

local table_options b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) label booktabs ///
    nonotes compress replace
local event_rows keep(1.event_cat 3.event_cat 4.event_cat) ///
    varlabels(1.event_cat "Two rounds before" 3.event_cat "Round of first migration" ///
    4.event_cat "One round after")

use "$data/migration_panel.dta", clear

** Table 1. baseline 2011 means by migration group
local sum_vars land_owned land_operated any_rent_in any_rent_out debt any_debt ///
    savings enrolled woman_works hh_size
foreach g in 2 3 4 {
    eststo sum_`g': estpost summarize `sum_vars' if round == 1 & mig_group == `g'
}
esttab sum_2 sum_3 sum_4 using "$tables/tab1_baseline_means.tex", ///
    cells(mean(fmt(2)) sd(fmt(2) par)) label booktabs nonumbers replace ///
    mtitles("Early migrant" "Late migrant" "Never")

** Table 2. households by migration group and attrition
use "$data/groups_attrition.dta", clear
eststo groups: estpost tabulate mig_group in_panel
esttab groups using "$tables/tab2_groups_attrition.tex", cell(b) unstack noobs ///
    booktabs nonumbers replace collabels(none) eqlabels("Dropped" "In panel" "Total")

** returning to the household panel
use "$data/migration_panel.dta", clear

** Table 3. land after the first migrant leaves
esttab es_log_land_operated es_any_rent_in es_any_rent_out es_share_rented_out es_log_land_owned ///
    using "$tables/tab3_land.tex", `table_options' `event_rows' ///
    mtitles("Log operated" "Rents in" "Rents out" "Share rented out" "Log owned") ///
    stats(base_mean N, labels("2011 mean" "Observations") fmt(3 %9.0fc))

** Table 4. debt and savings
esttab es_log_debt es_any_debt es_log_savings using "$tables/tab4_debt_savings.tex", ///
    `table_options' `event_rows' mtitles("Log debt" "Any loan" "Log savings") ///
    stats(base_mean N, labels("2011 mean" "Observations") fmt(3 %9.0fc))

** Table 5. loans taken to go abroad against other loans in round 3
use "$data/loans_r3.dta", clear
eststo abroad: estpost tabstat f07 f08 src_* if abroad_loan == 1, statistics(p50 mean) columns(statistics)
eststo others: estpost tabstat f07 f08 src_* if abroad_loan == 0, statistics(p50 mean) columns(statistics)
esttab abroad others using "$tables/tab5_migration_loans.tex", ///
    cells("p50(fmt(1)) mean(fmt(3))") label booktabs nonumbers replace ///
    mtitles("Loans to go abroad" "Other loans")

** returning to the household panel
use "$data/migration_panel.dta", clear

** Table 6. children's schooling and women's work
esttab es_enrolled es_enrolled_girl es_enrolled_boy es_woman_works ///
    using "$tables/tab6_children_women.tex", `table_options' `event_rows' ///
    mtitles("All children" "Girls" "Boys" "Women's work") ///
    stats(base_mean N, labels("2011 mean" "Observations") fmt(3 %9.0fc))

** Table 7. household and round fixed effects only
esttab rfe_log_land_operated rfe_any_rent_in rfe_any_rent_out rfe_log_debt rfe_enrolled ///
    using "$tables/tab7_round_fe_only.tex", `table_options' `event_rows' ///
    mtitles("Log operated" "Rents in" "Rents out" "Log debt" "Enrolled") ///
    stats(base_mean N, labels("2011 mean" "Observations") fmt(3 %9.0fc))


**-------------------- Figures --------------------

** setting the graph font to match the paper
graph set window fontface "Times New Roman"

local graph_style graphregion(color(white)) plotregion(color(white)) ///
    ylabel(, angle(horizontal) grid glcolor(gs14)) legend(region(lcolor(white)))

** setting the event-study look, the reference round is drawn at zero
local event_look keep(*.event_cat) baselevels vertical yline(0, lcolor(gs8)) ///
    coeflabels(1.event_cat = "-2" 2.event_cat = "-1" 3.event_cat = "0" 4.event_cat = "+1") ///
    xline(2.5, lpattern(dash) lcolor(gs10)) xtitle("Rounds relative to first migration", margin(t=3)) ///
    ciopts(recast(rcap))

** Figure 1. households by migration group
use "$data/migration_groups.dta", clear
graph hbar (count) a01, over(mig_group) bar(1, color(navy)) ytitle("Households", margin(t=3)) `graph_style'
graph export "$figures/fig1_migration_groups.png", replace width(2400)

** Figure 2. where new migrants went in rounds 2 and 3
use "$data/new_migrants.dta", clear
graph hbar (count) a01, over(v1_11, sort(1) descending) bar(1, color(navy)) ///
    ytitle("New international migrants", margin(t=3)) `graph_style'
graph export "$figures/fig2_destinations.png", replace width(2400)

** Figure 3. raw means of operated land by group and round
use "$data/migration_panel.dta", clear
preserve
collapse (mean) log_land_operated, by(mig_group round)
twoway (connected log_land_operated round if mig_group == 2, lcolor(navy) mcolor(navy)) ///
       (connected log_land_operated round if mig_group == 3, lcolor(maroon) mcolor(maroon)) ///
       (connected log_land_operated round if mig_group == 4, lcolor(gs8) mcolor(gs8)), ///
    xlabel(1 "2011-12" 2 "2015" 3 "2018-19") xtitle("") ytitle("Mean log operated land", margin(r=2)) ///
    legend(order(1 "Early" 2 "Late" 3 "Never") rows(1) position(6)) `graph_style'
graph export "$figures/fig3_raw_operated_land.png", replace width(2400)
restore

** Figure 4. operated land
coefplot (es_log_land_operated, mcolor(navy) ciopts(lcolor(navy))), `event_look' ///
    ytitle("Log operated land", margin(r=2)) legend(off) `graph_style'
graph export "$figures/fig4_es_operated_land.png", replace width(2400)

** Figure 5. renting land in and out
coefplot (es_any_rent_in, label("Rents land in") mcolor(navy) ciopts(lcolor(navy))) ///
         (es_any_rent_out, label("Rents land out") mcolor(maroon) ciopts(lcolor(maroon))), ///
    `event_look' ytitle("Change in probability", margin(r=2)) legend(rows(1) position(6)) `graph_style'
graph export "$figures/fig5_es_land_rental.png", replace width(2400)

** Figure 6. outstanding debt
coefplot (es_log_debt, mcolor(navy) ciopts(lcolor(navy))), `event_look' ///
    ytitle("Log outstanding debt", margin(r=2)) legend(off) `graph_style'
graph export "$figures/fig6_es_debt.png", replace width(2400)

** Figure 7. source of loans taken to go abroad
use "$data/loans_r3.dta", clear
preserve
contract abroad_loan loan_source, freq(loans)
bysort abroad_loan: egen total_loans = total(loans)
gen loan_share = 100 * loans / total_loans
graph hbar (asis) loan_share, over(loan_source) over(abroad_loan) asyvars stack ///
    ytitle("Percent of loans", margin(t=3)) legend(rows(2) position(6) size(small)) `graph_style'
graph export "$figures/fig7_loan_sources.png", replace width(2400)
restore

** Figure 8. interest rates on loans taken to go abroad
keep if abroad_loan == 1 & inrange(f08, 0, 150)
histogram f08, width(10) percent color(navy%70) lcolor(white) ///
    xtitle("Annual interest rate, percent", margin(t=3)) ytitle("Percent of loans", margin(r=2)) `graph_style'
graph export "$figures/fig8_abroad_loan_rates.png", replace width(2400)

** Figure 9. children's enrollment
coefplot (es_enrolled, mcolor(navy) ciopts(lcolor(navy))), `event_look' ///
    ytitle("Share of children 6-16 enrolled", margin(r=2)) legend(off) `graph_style'
graph export "$figures/fig9_es_enrollment.png", replace width(2400)
