# Does International Migration Pull Rural Households out of Farming? Land Rental in Bangladesh

This paper examines how the first international migration of a household member changes the land the household farms, its borrowing and its children's schooling. It uses an event-study design on three rounds of the Bangladesh Integrated Household Survey from 2011-12 to 2018-19.

## Structure

```
migration-farm-exit/
├── README.md
├── .gitignore
├── code/
│   ├── stata/
│   │   ├── 01_run_all.do          # sets folders, runs everything
│   │   ├── 02_main.do             # cleans data, runs regressions
│   │   └── 03_tables_figures.do   # builds tables and figures
│   └── r/
│       ├── 01_run_all.R           # sets folders, runs everything
│       ├── 02_main.R              # cleans data, runs regressions
│       └── 03_tables_figures.R    # builds tables and figures
├── input/
│   ├── round1/                    # BIHS 2011-12 files
│   ├── round2/                    # BIHS 2015 files
│   └── round3/                    # BIHS 2018-19 files
└── output/
    ├── data/                      # cleaned data and estimates
    ├── tables/                    # LaTeX tables
    ├── figures/                   # PNG figures
    └── logs/                      # Stata and R logs
```

## Requirements

Stata 17 or later with these packages from SSC:

```stata
ssc install reghdfe
ssc install ftools
ssc install estout
ssc install coefplot
```

The Stata graphs use the Times New Roman font. Install the font, or change the `graph set window fontface` line in `03_tables_figures.do`.

The R version needs R 4.3 or later with these packages:

```r
install.packages(c("haven", "dplyr", "tidyr", "stringr", "fixest", "ggplot2", "knitr", "ragg"))
```

## Data

The paper uses the Bangladesh Integrated Household Survey (BIHS), available from the IFPRI Dataverse (https://dataverse.harvard.edu/dataverse/IFPRI). The survey files are not shared here. Place these files in the `input` folders and keep the original file names.

`input/round1/`
- `001_mod_a_male.dta`  household identification
- `003_mod_b1_male.dta`  household roster
- `008_mod_e_male.dta`  savings
- `009_mod_f_male.dta`  loans
- `010_mod_g_male.dta`  land
- `041_mod_v1_male.dta`  migration

`input/round2/`
- `003_r2_male_mod_b1.dta`  household roster
- `012_r2_mod_e_male.dta`  savings
- `013_r2_mod_f_male.dta`  loans
- `014_r2_mod_g_male.dta`  land
- `053_r2_mod_v1_male.dta`  migration

`input/round3/`
- `010_bihs_r3_male_mod_b1.dta`  household roster
- `017_bihs_r3_male_mod_e.dta`  savings
- `018_bihs_r3_male_mod_f.dta`  loans
- `020_bihs_r3_male_mod_g.dta`  land
- `072_bihs_r3_male_mod_v1.dta`  migration

Set the `root` folder at the top of `01_run_all` before running the paper's code.
