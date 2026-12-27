##==============================================================================
## 03_tables_figures.R
## Building the tables and figures of the paper from the saved estimates
##==============================================================================


##-------------------- Saved estimates --------------------

## loading every saved model under its own name
est <- list()
for (f in list.files(data, pattern = "^est_.*\\.rds$")) {
  name <- sub("\\.rds$", "", sub("^est_", "", f))
  est[[name]] <- readRDS(file.path(data, f))
}


##-------------------- Tables --------------------

event_rows <- c("%event_cat::1", "%event_cat::3", "%event_cat::4")
event_dict <- c("event_cat::1" = "Two rounds before", "event_cat::3" = "Round of first migration",
                "event_cat::4" = "One round after", "a01" = "Household", "vcode_n^round" = "Village X round",
                "round" = "Round", "vcode_n" = "Village")

panel <- readRDS(file.path(data, "migration_panel.rds"))

## Table 1. baseline 2011 means by migration group
sum_vars <- c(land_owned = "Owned land, decimals", land_operated = "Operated land, decimals",
              any_rent_in = "Rents land in", any_rent_out = "Rents land out", debt = "Outstanding debt, Tk",
              any_debt = "Any outstanding loan", savings = "Savings, Tk", enrolled = "Enrolled, ages 6-16",
              woman_works = "Woman works, ages 15-49", hh_size = "Household size")
baseline <- panel %>% filter(round == 1)
tab1 <- data.frame()
for (v in names(sum_vars)) {
  row_mean <- c(sum_vars[[v]])
  row_sd   <- c("")
  for (g in c("Early, first abroad 2011-15", "Late, first abroad 2015-18", "Never")) {
    x <- baseline[[v]][baseline$mig_group == g]
    row_mean <- c(row_mean, sprintf("%.2f", mean(x, na.rm = TRUE)))
    row_sd   <- c(row_sd, sprintf("(%.2f)", sd(x, na.rm = TRUE)))
  }
  tab1 <- rbind(tab1, row_mean, row_sd)
}
names(tab1) <- c("", "Early migrant", "Late migrant", "Never")
writeLines(kable(tab1, format = "latex", booktabs = TRUE, row.names = FALSE),
           file.path(tables, "tab1_baseline_means_r.tex"))

## Table 2. households by migration group and attrition
groups_attrition <- readRDS(file.path(data, "groups_attrition.rds"))
tab2 <- addmargins(table(groups_attrition$mig_group, groups_attrition$in_panel), margin = 2)
colnames(tab2) <- c("Dropped", "In panel", "Total")
writeLines(kable(as.data.frame.matrix(tab2), format = "latex", booktabs = TRUE),
           file.path(tables, "tab2_groups_attrition_r.tex"))

## returning to the household panel
panel <- readRDS(file.path(data, "migration_panel.rds"))

## Table 3. land after the first migrant leaves
models <- list(est$es_log_land_operated, est$es_any_rent_in, est$es_any_rent_out,
               est$es_share_rented_out, est$es_log_land_owned)
etable(models, keep = event_rows, dict = event_dict, digits = "r3", depvar = FALSE, fitstat = ~n,
       headers = c("Log operated", "Rents in", "Rents out", "Share rented out", "Log owned"),
       extralines = list("2011 mean" = sprintf("%.3f", sapply(models, function(m) m$base_mean))),
       tex = TRUE, file = file.path(tables, "tab3_land_r.tex"), replace = TRUE)

## Table 4. debt and savings
models <- list(est$es_log_debt, est$es_any_debt, est$es_log_savings)
etable(models, keep = event_rows, dict = event_dict, digits = "r3", depvar = FALSE, fitstat = ~n,
       headers = c("Log debt", "Any loan", "Log savings"),
       extralines = list("2011 mean" = sprintf("%.3f", sapply(models, function(m) m$base_mean))),
       tex = TRUE, file = file.path(tables, "tab4_debt_savings_r.tex"), replace = TRUE)

## Table 5. loans taken to go abroad against other loans in round 3
loans_r3  <- readRDS(file.path(data, "loans_r3.rds"))
loan_vars <- c(f07 = "Loan amount, Tk", f08 = "Interest rate, percent", src_relative = "From relative or friend",
               src_bank = "From a bank", src_ngo = "From an NGO", src_moneylender = "From a moneylender")
tab5 <- data.frame()
for (v in names(loan_vars)) {
  abroad <- loans_r3[[v]][loans_r3$abroad_loan == 1]
  others <- loans_r3[[v]][loans_r3$abroad_loan == 0]
  tab5 <- rbind(tab5, data.frame(Variable = loan_vars[[v]],
                                 abroad_p50  = sprintf("%.1f", median(abroad, na.rm = TRUE)),
                                 abroad_mean = sprintf("%.3f", mean(abroad, na.rm = TRUE)),
                                 others_p50  = sprintf("%.1f", median(others, na.rm = TRUE)),
                                 others_mean = sprintf("%.3f", mean(others, na.rm = TRUE))))
}
names(tab5) <- c("", "Abroad, median", "Abroad, mean", "Other, median", "Other, mean")
writeLines(kable(tab5, format = "latex", booktabs = TRUE, row.names = FALSE),
           file.path(tables, "tab5_migration_loans_r.tex"))

## returning to the household panel
panel <- readRDS(file.path(data, "migration_panel.rds"))

## Table 6. children's schooling and women's work
models <- list(est$es_enrolled, est$es_enrolled_girl, est$es_enrolled_boy, est$es_woman_works)
etable(models, keep = event_rows, dict = event_dict, digits = "r3", depvar = FALSE, fitstat = ~n,
       headers = c("All children", "Girls", "Boys", "Women's work"),
       extralines = list("2011 mean" = sprintf("%.3f", sapply(models, function(m) m$base_mean))),
       tex = TRUE, file = file.path(tables, "tab6_children_women_r.tex"), replace = TRUE)

## Table 7. household and round fixed effects only
models <- list(est$rfe_log_land_operated, est$rfe_any_rent_in, est$rfe_any_rent_out,
               est$rfe_log_debt, est$rfe_enrolled)
etable(models, keep = event_rows, dict = event_dict, digits = "r3", depvar = FALSE, fitstat = ~n,
       headers = c("Log operated", "Rents in", "Rents out", "Log debt", "Enrolled"),
       extralines = list("2011 mean" = sprintf("%.3f", sapply(models, function(m) m$base_mean))),
       tex = TRUE, file = file.path(tables, "tab7_round_fe_only_r.tex"), replace = TRUE)


##-------------------- Figures --------------------

graph_style <- theme_classic(base_size = 13) +
  theme(panel.grid.major.y = element_line(colour = "grey88"),
        legend.position = "bottom", legend.title = element_blank(),
        axis.title.x = element_text(margin = margin(t = 10)),
        axis.title.y = element_text(margin = margin(r = 8)))
theme_set(graph_style)

hbar_style <- theme(panel.grid.major.y = element_blank(),
                    panel.grid.major.x = element_line(colour = "grey88"))

## setting the event-study look, the reference round is drawn at zero
event_points <- function(model) {
  ci <- confint(model)
  data.frame(event_cat = c(1, 2, 3, 4),
             estimate  = c(coef(model)[["event_cat::1"]], 0, coef(model)[["event_cat::3"]], coef(model)[["event_cat::4"]]),
             lo        = c(ci["event_cat::1", 1], 0, ci["event_cat::3", 1], ci["event_cat::4", 1]),
             hi        = c(ci["event_cat::1", 2], 0, ci["event_cat::3", 2], ci["event_cat::4", 2]))
}
event_labels <- c("1" = "-2", "2" = "-1", "3" = "0", "4" = "+1")

## Figure 1. households by migration group
migration_groups <- readRDS(file.path(data, "migration_groups.rds"))
p <- ggplot(migration_groups, aes(y = factor(mig_group, levels = rev(levels(mig_group))))) +
  geom_bar(fill = "navy") +
  labs(x = "Households", y = NULL) + hbar_style
ggsave(plot = p, filename = file.path(figures, "fig1_migration_groups_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 2. where new migrants went in rounds 2 and 3
new_migrants <- readRDS(file.path(data, "new_migrants.rds"))
destinations <- new_migrants %>% count(country)
p <- ggplot(destinations, aes(x = n, y = reorder(country, n))) +
  geom_col(fill = "navy") +
  labs(x = "New international migrants", y = NULL) + hbar_style
ggsave(plot = p, filename = file.path(figures, "fig2_destinations_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 3. raw means of operated land by group and round
raw_land <- panel %>%
  group_by(mig_group, round) %>%
  summarise(log_land_operated = mean(log_land_operated), .groups = "drop") %>%
  mutate(group = factor(mig_group, labels = c("Early", "Late", "Never")))
p <- ggplot(raw_land, aes(x = round, y = log_land_operated, colour = group)) +
  geom_line() + geom_point(size = 2.5) +
  scale_colour_manual(values = c("Early" = "navy", "Late" = "maroon", "Never" = "grey50")) +
  scale_x_continuous(breaks = 1:3, labels = c("2011-12", "2015", "2018-19")) +
  labs(x = NULL, y = "Mean log operated land")
ggsave(plot = p, filename = file.path(figures, "fig3_raw_operated_land_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 4. operated land
p <- ggplot(event_points(est$es_log_land_operated), aes(x = event_cat, y = estimate)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_vline(xintercept = 2.5, linetype = "dashed", colour = "grey60") +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.1, colour = "navy") +
  geom_point(colour = "navy", size = 2.5) +
  scale_x_continuous(breaks = 1:4, labels = event_labels) +
  labs(x = "Rounds relative to first migration", y = "Log operated land")
ggsave(plot = p, filename = file.path(figures, "fig4_es_operated_land_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 5. renting land in and out
rental <- bind_rows(event_points(est$es_any_rent_in)  %>% mutate(series = "Rents land in",  x = event_cat - 0.08),
                    event_points(est$es_any_rent_out) %>% mutate(series = "Rents land out", x = event_cat + 0.08))
p <- ggplot(rental, aes(x = x, y = estimate, colour = series)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_vline(xintercept = 2.5, linetype = "dashed", colour = "grey60") +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.1) +
  geom_point(size = 2.5) +
  scale_colour_manual(values = c("Rents land in" = "navy", "Rents land out" = "maroon")) +
  scale_x_continuous(breaks = 1:4, labels = event_labels) +
  labs(x = "Rounds relative to first migration", y = "Change in probability")
ggsave(plot = p, filename = file.path(figures, "fig5_es_land_rental_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 6. outstanding debt
p <- ggplot(event_points(est$es_log_debt), aes(x = event_cat, y = estimate)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_vline(xintercept = 2.5, linetype = "dashed", colour = "grey60") +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.1, colour = "navy") +
  geom_point(colour = "navy", size = 2.5) +
  scale_x_continuous(breaks = 1:4, labels = event_labels) +
  labs(x = "Rounds relative to first migration", y = "Log outstanding debt")
ggsave(plot = p, filename = file.path(figures, "fig6_es_debt_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 7. source of loans taken to go abroad
loan_shares <- loans_r3 %>%
  count(abroad_loan_label, loan_source, name = "loans") %>%
  group_by(abroad_loan_label) %>%
  mutate(loan_share = 100 * loans / sum(loans))
p <- ggplot(loan_shares, aes(x = loan_share, y = abroad_loan_label, fill = loan_source)) +
  geom_col(position = position_stack(reverse = TRUE)) +
  scale_fill_manual(values = c("navy", "maroon", "forestgreen", "darkorange3", "grey60")) +
  scale_y_discrete(limits = rev) +
  labs(x = "Percent of loans", y = NULL) + hbar_style
ggsave(plot = p, filename = file.path(figures, "fig7_loan_sources_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 8. interest rates on loans taken to go abroad
abroad_rates <- loans_r3 %>% filter(abroad_loan == 1, between(f08, 0, 150))
p <- ggplot(abroad_rates, aes(x = f08)) +
  geom_histogram(aes(y = after_stat(100 * count / sum(count))), binwidth = 10, boundary = 0,
                 fill = "navy", alpha = 0.7, colour = "white") +
  labs(x = "Annual interest rate, percent", y = "Percent of loans")
ggsave(plot = p, filename = file.path(figures, "fig8_abroad_loan_rates_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)

## Figure 9. children's enrollment
p <- ggplot(event_points(est$es_enrolled), aes(x = event_cat, y = estimate)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_vline(xintercept = 2.5, linetype = "dashed", colour = "grey60") +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.1, colour = "navy") +
  geom_point(colour = "navy", size = 2.5) +
  scale_x_continuous(breaks = 1:4, labels = event_labels) +
  labs(x = "Rounds relative to first migration", y = "Share of children 6-16 enrolled")
ggsave(plot = p, filename = file.path(figures, "fig9_es_enrollment_r.png"), width = 8, height = 5.5, dpi = 300, device = agg_png)
