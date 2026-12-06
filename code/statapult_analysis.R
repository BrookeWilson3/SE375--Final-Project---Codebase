################################################################################
# SE375 Statistics for Engineers | Statapult Project | Group Black
# Design A: 2^3 full factorial, four randomized complete replicate blocks.
# Run from the project root: source("code/statapult_analysis.R")
# Required packages (install once): install.packages(c("readxl", "ggplot2"))
# Only the Design A worksheet is read. No historical data are used.
################################################################################


# 0. Setup ---------------------------------------------------------------------
required_packages <- c("readxl", "ggplot2")
missing_packages <- required_packages[!vapply(required_packages,
                                              requireNamespace, logical(1),
                                              quietly = TRUE)]
if (length(missing_packages) > 0) {
  stop("Install the required packages first: install.packages(c(",
       paste(sprintf('"%s"', missing_packages), collapse = ", "), "))")
}
library(readxl)
library(ggplot2)

alpha <- 0.05
confidence <- 1 - alpha
target <- 20
workbook <- file.path("data", "SE375_Project_Proposal_Data_Workbook.xlsx")
# Also accept the original uploaded filename if it has not been renamed.
if (!file.exists(workbook)) {
  workbook <- file.path("data", "SE375_Project_Proposal_Data_Workbook(1).xlsx")
}
if (!file.exists(workbook)) {
  stop("Workbook not found. Open the SE375_Statapult RStudio project, or set ",
       "the working directory to the folder containing code/ and data/.")
}
dir.create("output", showWarnings = FALSE)

save_table <- function(x, filename) {
  write.csv(x, file.path("output", filename), row.names = FALSE)
}
save_plot <- function(p, filename, width = 9, height = 5.5) {
  if (interactive()) print(p) # Display in RStudio's Plots pane.
  ggsave(file.path("output", filename), plot = p, width = width,
         height = height, units = "in", dpi = 300, bg = "white")
}
plot_theme <- theme_bw(base_size = 12) +
  theme(panel.grid.minor = element_blank(), plot.title = element_text(face = "bold"))

# 1. Import and clean the data --------------------------------------------------
# Read only A5:K37, including headers. Text import preserves the +/- coding.
raw_df <- as.data.frame(read_excel(workbook, sheet = "Design A (Full Factorial)",
                                  range = "A5:K37", col_types = "text"))
# Verify the actual workbook's header layout before assigning convenient names.
clean_header <- function(x) {
  x <- tolower(trimws(x))
  x <- gsub("[^a-z0-9]+", "_", x)
  gsub("^_+|_+$", "", x)
}
expected_headers <- c("run", "replicate_block", "treatment", "a_stop_angle",
                      "b_tension_pin", "ab", "c", "ac", "bc", "abc", "distance_in")
if (!identical(clean_header(names(raw_df)), expected_headers)) {
  stop("Unexpected column headers in A5:K5. Inspect the original worksheet.")
}
names(raw_df) <- c("run", "block", "treatment", "A", "B", "AB", "C", "AC",
                   "BC", "ABC", "distance")

# Convert ASCII and common Unicode +/- variants; reject unexpected entries.
code_sign <- function(x, column) {
  x <- trimws(as.character(x))
  x <- gsub("[\u2212\u2013\u2014\uFF0D]", "-", x)
  x <- gsub("\uFF0B", "+", x, fixed = TRUE)
  result <- rep(NA_real_, length(x))
  result[x %in% c("+", "+1", "1")] <- 1
  result[x %in% c("-", "-1")] <- -1
  if (anyNA(result)) stop("Invalid or missing factor code in column ", column)
  result
}
statapult_df <- raw_df
coded_columns <- c("A", "B", "C", "AB", "AC", "BC", "ABC")
for (column in coded_columns) {
  statapult_df[[column]] <- code_sign(raw_df[[column]], column)
}
statapult_df$run <- suppressWarnings(as.numeric(raw_df$run))
block_number <- suppressWarnings(as.numeric(raw_df$block))
statapult_df$distance <- suppressWarnings(as.numeric(raw_df$distance))
statapult_df$treatment <- trimws(raw_df$treatment)
if (any(!is.finite(statapult_df$run)) || any(!is.finite(block_number)) ||
    any(!is.finite(statapult_df$distance)) || any(statapult_df$distance < 0) ||
    anyNA(statapult_df$treatment) || any(statapult_df$treatment == "")) {
  stop("Missing or invalid run number, block, treatment, or distance.")
}
# Block is categorical, not a numeric linear time trend.
statapult_df$block <- factor(block_number, levels = 1:4)

# 2A. Inspect and verify the experimental design --------------------------------
if (nrow(statapult_df) != 32 || !identical(sort(statapult_df$run), as.numeric(1:32)) ||
    anyNA(statapult_df$block)) stop("Expected runs 1-32 and blocks 1-4.")

# Standard factorial order: baseline, a, b, ab, c, ac, bc, abc.
settings <- expand.grid(A = c(-1, 1), B = c(-1, 1), C = c(-1, 1),
                        KEEP.OUT.ATTRS = FALSE)
settings$treatment <- c("(i1)", "a", "b", "ab", "c", "ac", "bc", "abc")
settings$stop_pin <- ifelse(settings$A == -1, 1, 2)
settings$tension_pin <- ifelse(settings$B == -1, 3, 4)
settings$projectile <- ifelse(settings$C == -1, "Smooth", "Dimpled")
# The workbook uses '(i1)' for the all-low treatment. Allow standard '(1)' too.
statapult_df$treatment[statapult_df$treatment == "(1)"] <- "(i1)"
key <- function(A, B, C) paste(A, B, C, sep = ":")
setting_index <- match(key(statapult_df$A, statapult_df$B, statapult_df$C),
                       key(settings$A, settings$B, settings$C))
if (anyNA(setting_index) ||
    any(statapult_df$treatment != settings$treatment[setting_index])) {
  stop("A treatment label does not match its A/B/C factor settings.")
}
statapult_df$treatment <- factor(statapult_df$treatment, levels = settings$treatment)
block_counts <- with(statapult_df, table(block, treatment))
if (ncol(block_counts) != 8 || any(block_counts != 1) ||
    any(colSums(block_counts) != 4) || any(rowSums(block_counts) != 8)) {
  stop("Expected exactly one observation per treatment per block, four per treatment.")
}
# Verify all spreadsheet interactions against the products of the main factors.
stopifnot(with(statapult_df, all(AB == A * B)),
          with(statapult_df, all(AC == A * C)),
          with(statapult_df, all(BC == B * C)),
          with(statapult_df, all(ABC == A * B * C)))
statapult_df <- statapult_df[order(statapult_df$run), ]
rownames(statapult_df) <- NULL
cat("\nDESIGN VERIFIED: 32 observations; 8 treatments; 4 complete blocks.\n")
str(statapult_df)
print(head(statapult_df))
print(summary(statapult_df))
print(block_counts)
save_table(statapult_df, "01_cleaned_data.csv")
block_table <- data.frame(block = rownames(block_counts), as.data.frame.matrix(block_counts),
                          check.names = FALSE)
save_table(block_table, "02_block_counts.csv")

# 2B. Descriptive statistics and observed distance from the target --------------
# RMSE = sqrt(mean((distance - target)^2)); lower is better.
# It penalizes both systematic misses and variation between the four launches.
# With n = 4, RMSE^2 = (mean - target)^2 + (n - 1)/n * sample_SD^2.
treatment_stats <- do.call(rbind, lapply(settings$treatment, function(trt) {
  y <- statapult_df$distance[statapult_df$treatment == trt]
  data.frame(treatment = trt, n = length(y), mean_distance = mean(y),
             sd_distance = sd(y), min_distance = min(y), max_distance = max(y),
             signed_bias = mean(y) - target,
             absolute_mean_error = abs(mean(y) - target),
             mean_absolute_error = mean(abs(y - target)),
             target_rmse = sqrt(mean((y - target)^2)),
             max_absolute_error = max(abs(y - target)))
}))
# Attach physical settings in the same treatment order.
treatment_stats <- cbind(settings, treatment_stats[setdiff(names(treatment_stats), "treatment")])
stopifnot(isTRUE(all.equal(treatment_stats$target_rmse^2,
                          treatment_stats$signed_bias^2 +
                            (treatment_stats$n - 1) / treatment_stats$n *
                            treatment_stats$sd_distance^2)))
print(treatment_stats, row.names = FALSE)
save_table(treatment_stats, "03_treatment_descriptive_statistics.csv")

# 2C. Exploratory plots (before fitting a model) --------------------------------
boxplot_treatment <- ggplot(statapult_df, aes(treatment, distance)) +
  geom_boxplot(fill = "#DCE8F0", width = 0.6, outlier.shape = NA) +
  geom_point(position = position_jitter(width = 0.09, height = 0, seed = 375), size = 2) +
  geom_hline(yintercept = target, linetype = "dashed", color = "#B23A48") +
  labs(title = "Observed launch distance by treatment", x = "Treatment",
       y = "Distance (inches)", caption = "Dashed line: 20-inch target; four points per treatment.") + plot_theme
save_plot(boxplot_treatment, "01_boxplot_by_treatment.png")

# Create readable level labels for the main-effects and interaction plots.
level_labels <- list(A = c("Stop #1", "Stop #2"), B = c("Tension #3", "Tension #4"),
                     C = c("Smooth", "Dimpled"))
label_level <- function(x, variable) {
  factor(x, levels = c(-1, 1), labels = level_labels[[variable]])
}
main_effects <- do.call(rbind, lapply(c("A", "B", "C"), function(v) {
  m <- tapply(statapult_df$distance, statapult_df[[v]], mean)
  data.frame(factor_name = v, coded_level = c(-1, 1),
             level = level_labels[[v]], mean_distance = as.numeric(m))
}))
main_effects$level <- factor(main_effects$level, levels = unlist(level_labels, use.names = FALSE))
main_plot <- ggplot(main_effects, aes(level, mean_distance, group = 1)) +
  geom_hline(yintercept = target, color = "#B23A48", linetype = "dashed") +
  geom_line(color = "#275D84", linewidth = 0.8) + geom_point(size = 3, color = "#275D84") +
  facet_wrap(~factor_name, scales = "free_x", labeller = as_labeller(c(
    A = "A: Stop angle", B = "B: Tension pin", C = "C: Projectile type"))) +
  labs(title = "Main effects on mean launch distance", x = NULL, y = "Mean distance (inches)",
       caption = "Each point averages 16 launches over the other factors and all blocks.") + plot_theme
save_plot(main_plot, "02_main_effects.png", width = 10)
save_table(main_effects, "04_main_effect_means.csv")

# Pairwise interactions averaged over the third factor and all blocks.
interaction_data <- do.call(rbind, lapply(list(c("A", "B"), c("A", "C"), c("B", "C")),
                                          function(pair) {
  m <- aggregate(list(mean_distance = statapult_df$distance),
                 by = list(level = statapult_df[[pair[1]]], trace = statapult_df[[pair[2]]]),
                 FUN = mean)
  data.frame(interaction = paste0(pair, collapse = ""), level = m$level,
             trace = factor(m$trace, levels = c(-1, 1), labels = c("Low (-1)", "High (+1)")),
             mean_distance = m$mean_distance)
}))
interaction_plot <- ggplot(interaction_data, aes(level, mean_distance, color = trace, group = trace)) +
  geom_hline(yintercept = target, linetype = "dashed", color = "grey45") +
  geom_line(linewidth = 0.9) + geom_point(size = 3) +
  scale_x_continuous(breaks = c(-1, 1), labels = c("Low (-1)", "High (+1)")) +
  facet_wrap(~interaction, labeller = as_labeller(c(AB = "AB: A by B", AC = "AC: A by C", BC = "BC: B by C"))) +
  labs(title = "Two-factor interaction plots", x = "First factor level", y = "Mean distance (inches)",
       color = "Second factor", caption = "Averages over the third factor and all blocks. Nonparallel lines suggest interaction.") +
  plot_theme + theme(legend.position = "bottom")
save_plot(interaction_plot, "03_two_factor_interactions.png", width = 10)

# Visualize ABC by comparing the A-by-B interaction separately for each ball.
three_way <- treatment_stats
three_way$stop <- label_level(three_way$A, "A")
three_way$tension <- label_level(three_way$B, "B")
three_way$ball <- label_level(three_way$C, "C")
three_way_plot <- ggplot(three_way, aes(stop, mean_distance, color = tension, group = tension)) +
  geom_hline(yintercept = target, linetype = "dashed", color = "grey45") +
  geom_line(linewidth = 0.9) + geom_point(size = 3) + facet_wrap(~ball) +
  labs(title = "Three-factor interaction: AB at each projectile level", x = "Stop angle pin",
       y = "Mean distance (inches)", color = "Tension pin",
       caption = "Each point averages four launches. Different AB patterns across panels suggest ABC interaction.") +
  plot_theme + theme(legend.position = "bottom")
save_plot(three_way_plot, "04_three_factor_interaction.png", width = 9)

# 3A. Inference: randomized complete block factorial ANOVA ----------------------
# The '*' expands to A + B + C + A:B + A:C + B:C + A:B:C.
# Include block as a fixed categorical nuisance effect (four observed blocks).
# With a complete balanced design, the seven treatment contrasts are orthogonal
# to each other and to block. ANOVA has 3 block df, 7 treatment df, 21 error df.
# One observation per treatment/block cell: treatment-by-block interaction is
# not separately estimable from residual error; assume additive block effects.
statapult_aov <- aov(distance ~ block + A * B * C, data = statapult_df)
anova_summary <- summary(statapult_aov)
print(anova_summary)
anova_raw <- anova_summary[[1]]
anova_results <- data.frame(term = trimws(rownames(anova_raw)),
                            df = anova_raw[["Df"]], sum_sq = anova_raw[["Sum Sq"]],
                            mean_sq = anova_raw[["Mean Sq"]], F_value = anova_raw[["F value"]],
                            p_value = anova_raw[["Pr(>F)"]])
anova_results$significant_0_05 <- ifelse(is.na(anova_results$p_value), NA,
                                         anova_results$p_value < alpha)
save_table(anova_results, "05_blocked_factorial_anova.csv")

# 3B. Coded-factor linear regression -------------------------------------------
# Sum contrasts make the intercept the grand mean across the four blocks.
# This lm() fits the same model as aov(). The interaction columns in Excel
# were verified above; A*B*C computes exactly those products automatically.
statapult_lm <- lm(distance ~ block + A * B * C, data = statapult_df,
                   contrasts = list(block = contr.sum(4)))
model_summary <- summary(statapult_lm)
print(model_summary)
print(confint(statapult_lm, level = confidence))
stopifnot(df.residual(statapult_lm) == 21, statapult_lm$rank == 11,
          isTRUE(all.equal(unname(fitted(statapult_aov)), unname(fitted(statapult_lm)))))
# With -1/+1 coding, each factorial effect (high minus low contrast) equals
# twice the corresponding regression coefficient, including interactions.
coef_raw <- coef(model_summary)
coef_ci <- confint(statapult_lm, level = confidence)
regression_coefficients <- data.frame(term = rownames(coef_raw),
                                      estimate = coef_raw[, 1], std_error = coef_raw[, 2],
                                      t_value = coef_raw[, 3], p_value = coef_raw[, 4],
                                      lower_95 = coef_ci[, 1], upper_95 = coef_ci[, 2],
                                      row.names = NULL)
regression_coefficients$significant_0_05 <- regression_coefficients$p_value < alpha
factorial_terms <- c("A", "B", "C", "A:B", "A:C", "B:C", "A:B:C")
factorial_effects <- regression_coefficients[match(factorial_terms, regression_coefficients$term), ]
factorial_effects$effect <- 2 * factorial_effects$estimate
factorial_effects$effect_lower_95 <- 2 * factorial_effects$lower_95
factorial_effects$effect_upper_95 <- 2 * factorial_effects$upper_95
# Cross-check that t^2 equals the ANOVA F statistic for each 1-df effect.
stopifnot(isTRUE(all.equal(factorial_effects$t_value^2,
                          anova_results$F_value[match(factorial_terms, anova_results$term)])))
model_fit <- data.frame(n = nobs(statapult_lm), residual_df = df.residual(statapult_lm),
                        residual_sd = sigma(statapult_lm), R_squared = model_summary$r.squared,
                        adjusted_R_squared = model_summary$adj.r.squared)
print(factorial_effects, row.names = FALSE)
print(model_fit, row.names = FALSE)
cat("\nStatistically significant factorial terms (unadjusted alpha = 0.05):\n")
print(factorial_effects$term[factorial_effects$significant_0_05])
save_table(regression_coefficients, "06_regression_coefficients.csv")
save_table(factorial_effects, "07_factorial_effects.csv")
save_table(model_fit, "08_model_fit.csv")

# 4. Check model assumptions ---------------------------------------------------
# Review normality, constant variance, outliers/influence, and run-order patterns.
# A Shapiro p >= 0.05 means insufficient evidence against normality; it does
# NOT prove normality. Independence also depends on the randomized procedure.
# The test is applied to residuals as a diagnostic; interpret alongside plots.
residual_df <- data.frame(run = statapult_df$run, block = statapult_df$block,
                          treatment = statapult_df$treatment, fitted = fitted(statapult_lm),
                          residual = residuals(statapult_lm), standardized = rstandard(statapult_lm),
                          cooks_distance = cooks.distance(statapult_lm))
shapiro <- shapiro.test(residual_df$residual)
print(shapiro)
normality <- data.frame(W = unname(shapiro$statistic), p_value = shapiro$p.value,
                         reject_normality_at_0_05 = shapiro$p.value < alpha)
save_table(normality, "09_shapiro_wilk.csv")
save_table(residual_df, "10_model_residuals.csv")

# Base R standard diagnostic plots, saved as a reproducible four-panel image.
# Cook's distance is used instead of residuals vs leverage because this balanced
# factorial design has equal leverage for every observation.
write_diagnostics <- function() {
  png(file.path("output", "05_model_diagnostics.png"), width = 2400, height = 2000, res = 220)
  on.exit(dev.off())
  par(mfrow = c(2, 2), mar = c(4.5, 4.5, 3, 1))
  plot(statapult_lm, which = c(1, 2, 3, 4), ask = FALSE)
}
write_diagnostics()
# Also show these diagnostics in the RStudio plot pane when interactive.
if (interactive()) {
  old_par <- par(mfrow = c(2, 2), mar = c(4.5, 4.5, 3, 1))
  plot(statapult_lm, which = c(1, 2, 3, 4), ask = FALSE)
  par(old_par)
}
run_plot <- ggplot(residual_df, aes(run, residual, color = block)) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_line(aes(group = 1), color = "grey65", linewidth = 0.5) + geom_point(size = 2.5) +
  labs(title = "Residuals in randomized launch order", x = "Run number", y = "Residual (inches)",
       color = "Block", caption = "Look for trends, cycles, or runs above/below zero.") + plot_theme
save_plot(run_plot, "06_residuals_by_run.png")

# 5. Predictions and uncertainty ----------------------------------------------
# Predict every treatment within each of the four observed blocks. A confidence
# interval estimates the mean response; a prediction interval estimates an
# individual future launch under the SAME modeled block conditions.
# Fixed blocks do not identify a distribution for a new, unobserved block.
newdata <- merge(settings, data.frame(block = factor(1:4, levels = levels(statapult_df$block))), by = NULL)
newdata <- newdata[order(match(newdata$treatment, settings$treatment), newdata$block), ]
rownames(newdata) <- NULL
ci_by_block <- predict(statapult_lm, newdata = newdata, interval = "confidence", level = confidence)
pi_by_block <- predict(statapult_lm, newdata = newdata, interval = "prediction", level = confidence)
block_predictions <- cbind(newdata,
                           predicted_distance = ci_by_block[, "fit"],
                           mean_ci_lower = ci_by_block[, "lwr"], mean_ci_upper = ci_by_block[, "upr"],
                           launch_pi_lower = pi_by_block[, "lwr"], launch_pi_upper = pi_by_block[, "upr"])
stopifnot(isTRUE(all.equal(unname(ci_by_block[, "fit"]), unname(pi_by_block[, "fit"]))))
save_table(block_predictions, "11_predictions_by_treatment_and_block.csv")

# Estimate the mean across the four equally weighted observed blocks. For each
# treatment, average the four model-design rows and use the full coefficient
# covariance matrix for the standard error of this linear contrast.
X_new <- model.matrix(delete.response(terms(statapult_lm)), data = newdata,
                      contrasts.arg = statapult_lm$contrasts, xlev = statapult_lm$xlevels)
X_new <- X_new[, names(coef(statapult_lm)), drop = FALSE]
critical_t <- qt(1 - alpha / 2, df.residual(statapult_lm))
treatment_predictions <- do.call(rbind, lapply(settings$treatment, function(trt) {
  idx <- which(newdata$treatment == trt)
  L <- colMeans(X_new[idx, , drop = FALSE])
  mu <- sum(L * coef(statapult_lm))
  se <- sqrt(drop(t(L) %*% vcov(statapult_lm) %*% L))
  # Model-implied RMS error for a launch under an equally weighted mixture of
  # the four observed block conditions. This is a plug-in estimate, not a CI.
  # It uses common residual variance, unlike the empirical treatment RMSE.
  model_rmse <- sqrt(mean((block_predictions$predicted_distance[idx] - target)^2) +
                       sigma(statapult_lm)^2)
  data.frame(treatment = trt, predicted_mean = mu, mean_se = se,
             mean_ci_lower = mu - critical_t * se, mean_ci_upper = mu + critical_t * se,
             predicted_absolute_mean_error = abs(mu - target), model_target_rmse = model_rmse)
}))
# In this balanced full factorial, averaged fitted means equal observed means.
stopifnot(isTRUE(all.equal(treatment_predictions$predicted_mean,
                          treatment_stats$mean_distance, tolerance = 1e-8)))
save_table(treatment_predictions, "12_block_averaged_predictions.csv")

# 6. Rank treatments and recommend physical settings ----------------------------
# Primary criterion: observed target RMSE, so that each treatment's own observed
# variability matters. Tie-breakers: absolute mean error, SD, treatment label.
# Secondary check: model-based predicted mean and model-implied RMS error.
# The pooled model assumes common residual variance; only four launches per
# treatment are available, so these rankings are estimates, not a guarantee.
ranking <- merge(treatment_stats, treatment_predictions, by = "treatment", sort = FALSE)
ranking <- ranking[order(ranking$target_rmse, ranking$absolute_mean_error,
                         ranking$sd_distance, ranking$treatment), ]
rownames(ranking) <- NULL
ranking$rank <- seq_len(nrow(ranking))
ranking <- ranking[c("rank", setdiff(names(ranking), "rank"))]
ranking$model_rank <- rank(ranking$model_target_rmse, ties.method = "min")
ranking$target_in_mean_ci <- ranking$mean_ci_lower <= target & ranking$mean_ci_upper >= target
save_table(ranking, "13_target_treatment_ranking.csv")
print(ranking, row.names = FALSE)
best <- ranking[1, ]
model_best <- ranking[which.min(ranking$model_target_rmse), ]

# Target comparison plot: estimated mean and 95% pointwise confidence interval.
# These are not prediction intervals or simultaneous confidence intervals.
ranking$treatment_label <- factor(paste0(ranking$treatment, " | Stop #", ranking$stop_pin,
                                         ", Tension #", ranking$tension_pin, ", ", ranking$projectile),
                                    levels = rev(paste0(ranking$treatment, " | Stop #", ranking$stop_pin,
                                                        ", Tension #", ranking$tension_pin, ", ", ranking$projectile)))
comparison_plot <- ggplot(ranking, aes(treatment_label, predicted_mean)) +
  geom_hline(yintercept = target, linetype = "dashed", color = "#B23A48") +
  geom_errorbar(aes(ymin = mean_ci_lower, ymax = mean_ci_upper), width = 0.18, color = "grey35") +
  geom_point(aes(color = rank == 1), size = 3) +
  scale_color_manual(values = c("FALSE" = "#275D84", "TRUE" = "#B23A48"), guide = "none") +
  coord_flip() + labs(title = "Predicted means versus the 20-inch target",
                      x = NULL, y = "Predicted mean distance (inches)",
                      caption = "Ordered by observed target RMSE (best at top). Bars are 95% pointwise mean CIs.") + plot_theme
save_plot(comparison_plot, "07_target_comparison.png", width = 10, height = 6)
rmse_plot <- ggplot(ranking, aes(treatment_label, target_rmse, fill = rank == 1)) +
  geom_col(width = 0.65) +
  scale_fill_manual(values = c("FALSE" = "#275D84", "TRUE" = "#B23A48"), guide = "none") +
  coord_flip() + labs(title = "Treatment accuracy and consistency ranking", x = NULL,
                      y = "Observed RMSE from 20 inches (lower is better)") + plot_theme
save_plot(rmse_plot, "08_target_rmse_ranking.png", width = 10, height = 6)

################################################################################
# Lesson 28 Targeting Experiment Results
################################################################################

targeting_shots <- c(21, 21, 21)
target <- 20

n <- length(targeting_shots)
shot_mean <- mean(targeting_shots)
shot_sd <- sd(targeting_shots)

t_critical <- qt(0.975, df = n - 1)
margin_error <- t_critical * shot_sd / sqrt(n)

targeting_results <- data.frame(
  sample_size = n,
  mean_distance = shot_mean,
  distance_from_target = abs(shot_mean - target),
  standard_deviation = shot_sd,
  target_rmse = sqrt(mean((targeting_shots - target)^2)),
  t_critical = t_critical,
  margin_of_error = margin_error,
  CI_lower = shot_mean - margin_error,
  CI_upper = shot_mean + margin_error,
  CI_width = 2 * margin_error
)

print(targeting_results)

write.csv(
  targeting_results,
  "output/16_lesson28_targeting_results.csv",
  row.names = FALSE
)
# 7. Print and save final decision and statistical output ------------------------
recommendation <- c(
  "FINAL STATAPULT RECOMMENDATION | DESIGN A",
  sprintf("Target: %.1f inches", target),
  sprintf("Treatment: %s (A=%+d, B=%+d, C=%+d)", best$treatment,
          as.integer(best$A), as.integer(best$B), as.integer(best$C)),
  sprintf("Stop angle pin: #%d", best$stop_pin),
  sprintf("Tension pin: #%d", best$tension_pin),
  sprintf("Projectile type: %s", best$projectile),
  "Controlled settings: hook pin #5; pull the arm back until it touches the base.",
  sprintf("Observed launches: %s inches", paste(statapult_df$distance[statapult_df$treatment == best$treatment], collapse = ", ")),
  sprintf("Observed mean: %.2f inches; SD: %.2f inches; range: %.2f to %.2f inches",
          best$mean_distance, best$sd_distance, best$min_distance, best$max_distance),
  sprintf("Mean bias from target: %+.2f inches; observed target RMSE: %.2f inches",
          best$signed_bias, best$target_rmse),
  sprintf("Predicted block-averaged mean: %.2f inches (95%% CI %.2f to %.2f)",
          best$predicted_mean, best$mean_ci_lower, best$mean_ci_upper),
  sprintf("Model-based best treatment: %s (model target RMSE %.2f inches)",
          model_best$treatment, model_best$model_target_rmse),
  if (best$treatment == model_best$treatment) {
    "Observed and model-based rankings agree on the best treatment."
  } else {
    "Observed and model-based rankings differ; use the observed RMSE rule for the final choice."
  },
  "For single-launch 95% prediction intervals by observed block, see output/11_predictions_by_treatment_and_block.csv.",
  "Only four launches per setting; use confirmation launches if possible. No prediction for an entirely new block is claimed.",
  "All intervals are pointwise, not adjusted for selecting the best of eight treatments."
)
cat(paste(recommendation, collapse = "\n"), "\n")
writeLines(recommendation, file.path("output", "14_final_recommendation.txt"))

# All key statistical output in one file, useful for the project README.
report <- capture.output({
  cat("SE375 STATAPULT | DESIGN A | 20-INCH TARGET\n\n")
  cat("DESIGN CHECK\n"); print(block_counts)
  cat("\nDESCRIPTIVE STATISTICS\n"); print(treatment_stats, row.names = FALSE)
  cat("\nBLOCKED ANOVA\n"); print(anova_summary)
  cat("\nFULL CODED REGRESSION\n"); print(model_summary)
  cat("\nREGRESSION COEFFICIENT 95% CIs\n"); print(coef_ci)
  cat("\nFACTORIAL EFFECTS (HIGH MINUS LOW)\n"); print(factorial_effects, row.names = FALSE)
  cat("\nSIGNIFICANT FACTORIAL TERMS (UNADJUSTED 0.05)\n")
  print(factorial_effects$term[factorial_effects$significant_0_05])
  cat("\nMODEL FIT\n"); print(model_fit, row.names = FALSE)
  cat("\nSHAPIRO-WILK NORMALITY DIAGNOSTIC\n"); print(shapiro)
  cat("Inspect residual plots for constant variance, outliers and run-order trends.\n")
  cat("\nBLOCK-AVERAGED MEAN PREDICTIONS\n"); print(treatment_predictions, row.names = FALSE)
  cat("\nTREATMENT RANKING\n"); print(ranking[setdiff(names(ranking), "treatment_label")], row.names = FALSE)
  cat("\n", paste(recommendation, collapse = "\n"), "\n", sep = "")
  cat("\nREPRODUCIBILITY / SESSION INFO\n"); print(sessionInfo())
})
writeLines(report, file.path("output", "15_analysis_report.txt"))
cat("\nAnalysis complete. Tables, figures and report saved to: ", normalizePath("output"), "\n", sep = "")
