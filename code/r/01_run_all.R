##==============================================================================
## 01_run_all.R
## International migration and exit from farming in rural Bangladesh, runs the whole project
## Input   BIHS 2011-12, 2015 and 2018-19 module files in input/round1 to round3
## Output  analysis data and saved estimates in output/data, tables in output/tables,
##         figures in output/figures and the log in output/logs
##==============================================================================


##-------------------- Setup --------------------

library(haven)      # reading Stata files
library(dplyr)      # cleaning and collapsing data
library(tidyr)      # reshaping data
library(stringr)    # cleaning text
library(fixest)     # fixed-effects regressions and tables
library(ggplot2)    # graphs
library(knitr)      # LaTeX tables
library(ragg)       # saving PNG graphs

rm(list = ls())
setFixest_estimation(fixef.rm = "singleton")

## setting project folders
root    <- "C:/Users/abrar/Documents/projects/github-repos/migration-farm-exit"
code    <- file.path(root, "code", "r")
input   <- file.path(root, "input")
data    <- file.path(root, "output", "data")
tables  <- file.path(root, "output", "tables")
figures <- file.path(root, "output", "figures")
logs    <- file.path(root, "output", "logs")

## naming the BIHS module files used in the project
a_r1        <- file.path(input, "round1", "001_mod_a_male.dta")
roster_file <- c(file.path(input, "round1", "003_mod_b1_male.dta"),
                 file.path(input, "round2", "003_r2_male_mod_b1.dta"),
                 file.path(input, "round3", "010_bihs_r3_male_mod_b1.dta"))
saving_file <- c(file.path(input, "round1", "008_mod_e_male.dta"),
                 file.path(input, "round2", "012_r2_mod_e_male.dta"),
                 file.path(input, "round3", "017_bihs_r3_male_mod_e.dta"))
loan_file   <- c(file.path(input, "round1", "009_mod_f_male.dta"),
                 file.path(input, "round2", "013_r2_mod_f_male.dta"),
                 file.path(input, "round3", "018_bihs_r3_male_mod_f.dta"))
plot_file   <- c(file.path(input, "round1", "010_mod_g_male.dta"),
                 file.path(input, "round2", "014_r2_mod_g_male.dta"),
                 file.path(input, "round3", "020_bihs_r3_male_mod_g.dta"))
mig_file    <- c(file.path(input, "round1", "041_mod_v1_male.dta"),
                 file.path(input, "round2", "053_r2_mod_v1_male.dta"),
                 file.path(input, "round3", "072_bihs_r3_male_mod_v1.dta"))

## starting the log
sink(file.path(logs, "migration_farm_exit_r.log"), split = TRUE)

## setting the graph scheme
theme_set(theme_classic())


##-------------------- Running the project --------------------

source(file.path(code, "02_main.R"), echo = TRUE, max.deparse.length = Inf)
source(file.path(code, "03_tables_figures.R"), echo = TRUE, max.deparse.length = Inf)

sink()
