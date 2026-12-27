##==============================================================================
## 02_main.R
## Cleaning BIHS modules, building the household panel and estimating the event study
##==============================================================================


##-------------------- Sample frame and migration timing --------------------

## keeping the round 1 national sample and its village
frame_round1 <- read_dta(a_r1, col_select = c(a01, vcode_n, hh_type, div_name, District_Name)) %>%
  zap_labels() %>%
  filter(hh_type == 2) %>%
  mutate(div_name      = str_to_title(str_squish(div_name)),
         District_Name = str_to_title(str_squish(District_Name)))
saveRDS(frame_round1, file.path(data, "frame_round1.rds"))

## flagging households with an international migrant in each round
for (r in 1:3) {
  migrant_flag <- read_dta(mig_file[r], col_select = c(a01, v1_11)) %>%
    zap_labels() %>%
    filter(a01 == floor(a01)) %>%
    mutate(intl = as.integer(v1_11 > 0 & !is.na(v1_11))) %>%
    group_by(a01) %>%
    summarise(intl = max(intl)) %>%
    rename_with(~ paste0("intl_r", r), intl)
  saveRDS(migrant_flag, file.path(data, paste0("migrant_flag_r", r, ".rds")))
}

## assigning each household to a migration group
migration_groups <- readRDS(file.path(data, "frame_round1.rds"))
for (r in 1:3) {
  migration_groups <- migration_groups %>%
    left_join(readRDS(file.path(data, paste0("migrant_flag_r", r, ".rds"))), by = "a01")
}
migration_groups <- migration_groups %>%
  mutate(across(c(intl_r1, intl_r2, intl_r3), ~ replace_na(.x, 0L)),
         mig_group = case_when(intl_r1 == 1 ~ 1,
                               intl_r2 == 1 ~ 2,
                               intl_r3 == 1 ~ 3,
                               TRUE         ~ 4),
         mig_group = factor(mig_group, levels = 1:4,
                            labels = c("Migrant before 2011", "Early, first abroad 2011-15",
                                       "Late, first abroad 2015-18", "Never")))
print(table(migration_groups$mig_group))
saveRDS(migration_groups, file.path(data, "migration_groups.rds"))


##-------------------- Land operated, owned and rented --------------------

for (r in 1:3) {
  land <- read_dta(plot_file[r], col_select = c(a01, plotid, g02, g06)) %>%
    zap_labels() %>%
    filter(a01 == floor(a01))

  ## dropping duplicate plots and looking at very large plot sizes
  print(sum(duplicated(land[, c("a01", "plotid")])))
  land <- land %>% distinct(a01, plotid, .keep_all = TRUE)
  print(summary(land$g02))
  print(quantile(land$g02, 0.99, na.rm = TRUE, type = 2))
  land <- land %>% mutate(g02 = if_else(g02 < 0, NA_real_, g02))

  ## splitting plot area by tenure
  land <- land %>%
    mutate(land_owned    = if_else(g06 %in% c(1, 2, 6, 7, 8, 10, 12, 14, 16), g02, NA_real_),
           land_operated = if_else(g06 %in% c(2, 3, 4, 5, 9, 11, 12, 13, 15), g02, NA_real_),
           land_rent_in  = if_else(g06 %in% c(3, 4, 5, 9, 13), g02, NA_real_),
           land_rent_out = if_else(g06 %in% c(6, 7, 8, 10, 14), g02, NA_real_))

  land <- land %>%
    group_by(a01) %>%
    summarise(across(c(land_owned, land_operated, land_rent_in, land_rent_out), ~ sum(.x, na.rm = TRUE))) %>%
    mutate(round = r)
  saveRDS(land, file.path(data, paste0("land_r", r, ".rds")))
}


##-------------------- Loans and savings --------------------

for (r in 1:3) {
  ## adding up loans still outstanding
  debt <- read_dta(loan_file[r], col_select = c(a01, f07, f09)) %>%
    zap_labels() %>%
    filter(a01 == floor(a01)) %>%
    mutate(f09 = if_else(f09 < 0, NA_real_, f09)) %>%
    group_by(a01) %>%
    summarise(debt = sum(f09, na.rm = TRUE), n_loans = sum(!is.na(f07))) %>%
    mutate(round = r)
  saveRDS(debt, file.path(data, paste0("debt_r", r, ".rds")))

  ## adding up savings held by any member
  savings <- read_dta(saving_file[r], col_select = c(a01, e06)) %>%
    zap_labels() %>%
    filter(a01 == floor(a01)) %>%
    group_by(a01) %>%
    summarise(savings = sum(e06, na.rm = TRUE)) %>%
    mutate(round = r)
  saveRDS(savings, file.path(data, paste0("savings_r", r, ".rds")))
}


##-------------------- Children's schooling and women's work --------------------

for (r in 1:3) {
  people <- read_dta(roster_file[r]) %>%
    zap_labels() %>%
    filter(a01 == floor(a01))

  ## keeping members living in the household, round 1 has no member status
  if (r == 1) people$mem_stat <- 0
  people <- people %>% filter(mem_stat %in% c(0, 1, 2, 3, 4, 5, 66) | is.na(mem_stat))
  print(sum(duplicated(people[, c("a01", "mid")])))

  ## recoding survey missing codes
  people <- people %>%
    mutate(b1_09 = if_else(b1_09 == 99, NA_real_, b1_09),
           b1_10 = if_else(b1_10 == 99, NA_real_, b1_10))

  ## building child and woman indicators
  people <- people %>%
    mutate(child_6_16    = between(b1_02, 6, 16),
           enrolled      = if_else(child_6_16 %in% TRUE, as.integer(b1_09 %in% 1), NA_integer_),
           enrolled_girl = if_else(b1_01 %in% 2, enrolled, NA_integer_),
           enrolled_boy  = if_else(b1_01 %in% 1, enrolled, NA_integer_),
           woman_works   = if_else(b1_01 %in% 2 & between(b1_02, 15, 49) %in% TRUE,
                                   as.integer(b1_10 %in% 1:72), NA_integer_))

  people <- people %>%
    group_by(a01) %>%
    summarise(across(c(enrolled, enrolled_girl, enrolled_boy, woman_works), ~ mean(.x, na.rm = TRUE)),
              hh_size = sum(!is.na(b1_02))) %>%
    mutate(across(c(enrolled, enrolled_girl, enrolled_boy, woman_works), ~ if_else(is.nan(.x), NA_real_, .x)),
           round = r)
  saveRDS(people, file.path(data, paste0("people_r", r, ".rds")))
}


##-------------------- Household panel and event time --------------------

## stacking the three rounds of each household file
for (f in c("land", "debt", "savings", "people")) {
  stacked <- bind_rows(readRDS(file.path(data, paste0(f, "_r1.rds"))),
                       readRDS(file.path(data, paste0(f, "_r2.rds"))),
                       readRDS(file.path(data, paste0(f, "_r3.rds"))))
  saveRDS(stacked, file.path(data, paste0(f, ".rds")))
}

## building a balanced household-by-round frame
panel <- readRDS(file.path(data, "migration_groups.rds")) %>%
  crossing(round = 1:3)
for (f in c("land", "debt", "savings")) {
  panel <- panel %>% left_join(readRDS(file.path(data, paste0(f, ".rds"))), by = c("a01", "round"))
}
panel <- panel %>% inner_join(readRDS(file.path(data, "people.rds")), by = c("a01", "round"))

## keeping households interviewed in all three rounds
panel <- panel %>%
  group_by(a01) %>%
  filter(n() == 3) %>%
  ungroup()

## filling households with no plots or loans as zeros
panel <- panel %>%
  mutate(across(c(land_owned, land_operated, land_rent_in, land_rent_out, debt, n_loans, savings),
                ~ replace_na(.x, 0)))

## capping very large debt and savings at the 99th percentile
for (v in c("debt", "savings")) {
  p99 <- quantile(panel[[v]][panel[[v]] > 0], 0.99, na.rm = TRUE, type = 2)
  print(p99)
  panel[[v]] <- if_else(panel[[v]] > p99, p99, panel[[v]])
}

## building outcomes in logs and shares
panel <- panel %>%
  mutate(log_land_operated = log(1 + land_operated),
         log_land_owned    = log(1 + land_owned),
         log_debt          = log(1 + debt),
         log_savings       = log(1 + savings),
         any_rent_in       = as.integer(land_rent_in > 0),
         any_rent_out      = as.integer(land_rent_out > 0),
         any_debt          = as.integer(debt > 0),
         share_rented_out  = if_else(land_owned > 0, land_rent_out / land_owned, 0),
         share_rented_out  = pmin(share_rented_out, 1))

## setting event time relative to the round of first migration
panel <- panel %>%
  mutate(event_time = case_when(mig_group == "Early, first abroad 2011-15" ~ round - 2,
                                mig_group == "Late, first abroad 2015-18"  ~ round - 3))

## coding event time as a factor, 2 is the reference round and holds never-migrants
panel <- panel %>%
  mutate(event_cat = event_time + 3,
         event_cat = if_else(mig_group == "Never", 2, event_cat))
print(table(panel$event_cat, panel$mig_group, useNA = "ifany"))

## dropping households that already had a migrant in 2011
panel <- panel %>% filter(mig_group != "Migrant before 2011")

print(colSums(is.na(panel[, c("log_land_operated", "log_debt", "enrolled", "woman_works")])))
saveRDS(panel, file.path(data, "migration_panel.rds"))


##-------------------- Event-study estimates --------------------

## setting the event-study fixed effects for every specification
es_fe <- "| a01 + vcode_n^round"

## Tables 3, 4 and 6 and Figures 4 to 6 and 9. land, debt, savings, schooling and women's work
for (y in c("log_land_operated", "any_rent_in", "any_rent_out", "share_rented_out", "log_land_owned",
            "log_debt", "any_debt", "log_savings", "enrolled", "enrolled_girl", "enrolled_boy",
            "woman_works")) {
  es <- feols(as.formula(paste(y, "~ i(event_cat, ref = 2)", es_fe)),
              data = panel, cluster = ~vcode_n)
  print(summary(es))
  used <- panel[obs(es), ]
  es$base_mean <- mean(used[[y]][used$round == 1])
  saveRDS(es, file.path(data, paste0("est_es_", y, ".rds")))
}


##-------------------- Robustness and descriptive data --------------------

## Table 7. household and round fixed effects only
for (y in c("log_land_operated", "any_rent_in", "any_rent_out", "log_debt", "enrolled")) {
  rfe <- feols(as.formula(paste(y, "~ i(event_cat, ref = 2) | a01 + round")),
               data = panel, cluster = ~vcode_n)
  print(summary(rfe))
  used <- panel[obs(rfe), ]
  rfe$base_mean <- mean(used[[y]][used$round == 1])
  saveRDS(rfe, file.path(data, paste0("est_rfe_", y, ".rds")))
}

## Table 2 data. households by migration group and whether they stay in the panel
panel_households <- panel %>% distinct(a01)
saveRDS(panel_households, file.path(data, "panel_households.rds"))

groups_attrition <- readRDS(file.path(data, "migration_groups.rds")) %>%
  mutate(in_panel = as.integer(a01 %in% panel_households$a01))
saveRDS(groups_attrition, file.path(data, "groups_attrition.rds"))

## Table 5 and Figures 7 and 8 data. loans taken in round 3
loans_r3 <- read_dta(loan_file[3], col_select = c(a01, f04, f06_a, f06_b, f06_c, f07, f08)) %>%
  zap_labels() %>%
  mutate(abroad_loan  = as.integer(f06_a %in% 24 | f06_b %in% 24 | f06_c %in% 24),
         f08          = if_else(between(f08, 0, 300), f08, NA_real_),
         loan_source  = case_when(f04 %in% 1         ~ 1,
                                  f04 %in% c(2, 3, 4) ~ 2,
                                  f04 %in% 6         ~ 3,
                                  f04 %in% 9         ~ 4,
                                  TRUE               ~ 5),
         loan_source  = factor(loan_source, levels = 1:5,
                               labels = c("Relative or friend", "Bank", "NGO", "Moneylender", "Other")),
         abroad_loan_label = factor(abroad_loan, levels = 0:1,
                                    labels = c("Other loans", "Loans to go abroad")),
         src_relative    = as.integer(loan_source == "Relative or friend"),
         src_bank        = as.integer(loan_source == "Bank"),
         src_ngo         = as.integer(loan_source == "NGO"),
         src_moneylender = as.integer(loan_source == "Moneylender"))
saveRDS(loans_r3, file.path(data, "loans_r3.rds"))

## Figure 2 data. destinations of new migrants in rounds 2 and 3
new_migrants <- bind_rows(
  read_dta(mig_file[2], col_select = c(a01, v1_11)) %>%
    filter(v1_11 > 0 & !is.na(v1_11)) %>%
    mutate(country = as.character(as_factor(v1_11))),
  read_dta(mig_file[3], col_select = c(a01, v1_11)) %>%
    filter(v1_11 > 0 & !is.na(v1_11)) %>%
    mutate(country = as.character(as_factor(v1_11)))) %>%
  select(a01, country)
saveRDS(new_migrants, file.path(data, "new_migrants.rds"))
