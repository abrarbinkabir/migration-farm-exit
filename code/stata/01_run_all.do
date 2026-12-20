**==============================================================================
** 01_run_all.do
** International migration and exit from farming in rural Bangladesh, runs the whole project
** Input   BIHS 2011-12, 2015 and 2018-19 module files in input/round1 to round3
** Output  analysis data and saved estimates in output/data, tables in output/tables,
**         figures in output/figures and the log in output/logs
**==============================================================================


**-------------------- Setup --------------------

version 17
clear all
capture log close

** setting project folders
global root    "C:/path/to/folder"
global code    "$root/code/stata"
global input   "$root/input"
global data    "$root/output/data"
global tables  "$root/output/tables"
global figures "$root/output/figures"
global logs    "$root/output/logs"

** naming the BIHS module files used in the project
global a_r1      "$input/round1/001_mod_a_male.dta"
global roster_r1 "$input/round1/003_mod_b1_male.dta"
global roster_r2 "$input/round2/003_r2_male_mod_b1.dta"
global roster_r3 "$input/round3/010_bihs_r3_male_mod_b1.dta"
global saving_r1 "$input/round1/008_mod_e_male.dta"
global saving_r2 "$input/round2/012_r2_mod_e_male.dta"
global saving_r3 "$input/round3/017_bihs_r3_male_mod_e.dta"
global loan_r1   "$input/round1/009_mod_f_male.dta"
global loan_r2   "$input/round2/013_r2_mod_f_male.dta"
global loan_r3   "$input/round3/018_bihs_r3_male_mod_f.dta"
global plot_r1   "$input/round1/010_mod_g_male.dta"
global plot_r2   "$input/round2/014_r2_mod_g_male.dta"
global plot_r3   "$input/round3/020_bihs_r3_male_mod_g.dta"
global mig_r1    "$input/round1/041_mod_v1_male.dta"
global mig_r2    "$input/round2/053_r2_mod_v1_male.dta"
global mig_r3    "$input/round3/072_bihs_r3_male_mod_v1.dta"

** starting the log
log using "$logs/migration_farm_exit.log", replace text

** setting the graph scheme
set scheme s2color


**-------------------- Running the project --------------------

do "$code/02_main.do"
do "$code/03_tables_figures.do"

log close
