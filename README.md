
# SE375 Statapult Final Project — Group Black

## Table of Contents

1. [Problem Definition and Project Objective](#1-problem-definition-and-project-objective)
2. [Experimental Design](#2-experimental-design)
3. [Data Inspection and Descriptive Statistics](#3-data-inspection-and-descriptive-statistics)
4. [Factorial ANOVA](#4-factorial-anova)
5. [ANOVA Results and Interpretation](#5-anova-results-and-interpretation)
6. [Regression Analysis](#6-regression-analysis)
7. [Main Effects and Interaction Analysis](#7-main-effects-and-interaction-analysis)
8. [Model Assumptions and Diagnostics](#8-model-assumptions-and-diagnostics)
9. [Targeting Analysis and Uncertainty](#9-targeting-analysis-and-uncertainty)
10. [Conclusion and Recommendation](#10-conclusion-and-recommendation)
11. [Codebase and Reproducibility](#11-codebase-and-reproducibility)
12. [AI Acknowledgement](#13-ai-acknowledgement)

---

## 1. Problem Definition and Project Objective

The objective of this project was to determine which Statapult settings consistently launch a projectile as close as possible to a target of **20 inches**. We investigated the effects of stop angle, tension pin position, and projectile type on horizontal launch distance, including interactions between these factors.

Success requires both accuracy (a mean distance close to 20 inches) and precision (low launch-to-launch variability). We used a factorial experiment, analysis of variance (ANOVA), and linear regression to identify influential factors and select the best tested combination for the Lesson 28 targeting exercise.

## 2. Experimental Design

We selected Design A, a randomized complete block 2³ full factorial experiment. This design allows all three main effects, three two-factor interactions, and the three-factor interaction to be estimated separately while using the available 32 launches.

**Table 1. Experimental factors and levels.**

| Factor | Description | Low (−1) | High (+1) |
|:---:|---|---|---|
| A | Stop angle pin | Position #1 | Position #2 |
| B | Tension pin | Position #3 | Position #4 |
| C | Projectile type | Smooth | Dimpled |

The experimental design consisted of:

- Eight treatment combinations (2³).
- Four replicate blocks, with each treatment appearing once in each block.
- Randomized launch order within each block, for 32 total observations.
- A response variable of horizontal distance to first impact, measured in inches.

Hook position #5 and the starting arm position (pulled back until it touches the base) were held constant. Only Design A observations were analyzed; Design B and Lesson 22 historical data were excluded. Blocking accounts for systematic differences among the four sets of launches.

## 3. Data Inspection and Descriptive Statistics

The R script imported the Design A worksheet, converted factor signs to −1/+1, verified the interaction coding, and confirmed 32 observations, eight treatments, and four complete blocks. Observed distances ranged from 3 to 48 inches, with an overall mean of 22.41 inches.

**Table 2. Observed treatment statistics (four launches per treatment).**

| Treatment | Stop pin | Tension pin | Projectile | Mean (in) | SD (in) | Min (in) | Max (in) |
|---|---:|---:|---|---:|---:|---:|---:|
| (i1) | 1 | 3 | Smooth | 14.75 | 5.32 | 9 | 21 |
| a | 2 | 3 | Smooth | 38.75 | 4.99 | 32 | 43 |
| b | 1 | 4 | Smooth | 4.75 | 1.71 | 3 | 7 |
| ab | 2 | 4 | Smooth | 22.00 | 2.94 | 19 | 26 |
| **c** | 1 | 3 | Dimpled | **19.00** | **1.15** | 18 | 20 |
| ac | 2 | 3 | Dimpled | 44.00 | 4.55 | 38 | 48 |
| bc | 1 | 4 | Dimpled | 7.25 | 2.22 | 5 | 10 |
| abc | 2 | 4 | Dimpled | 28.75 | 1.26 | 27 | 30 |

Treatment c had the mean closest to 20 inches and the smallest observed standard deviation. Treatment ab was also near the target but showed greater variability. Treatment abc was consistent but overshot the target on every observed launch. These differences demonstrate why mean distance alone is insufficient for selecting a treatment.

![Observed launch distances by treatment](output/01_boxplot_by_treatment.png)

*Figure 1. Observed launch distances by treatment. The center line of each box represents the median, individual points represent launches, and the dashed line represents the 20-inch target.*

R output: [Cleaned data](output/01_cleaned_data.csv) | [Block counts](output/02_block_counts.csv) | [Descriptive statistics](output/03_treatment_descriptive_statistics.csv).

## 4. Factorial ANOVA

We used a blocked full factorial ANOVA to test whether the factors and their interactions affect mean launch distance. The model includes block as a fixed categorical effect and retains all factorial terms.

```r
aov(distance ~ block + A * B * C, data = statapult_df)
```

For each factorial term, the null hypothesis states that its effect equals zero; the alternative states that its effect differs from zero. Individual tests use an unadjusted significance level of α = 0.05. The block test evaluates whether block means differ after accounting for treatments. Including three block degrees of freedom and seven factorial degrees of freedom leaves 21 residual degrees of freedom.

**Table 3. Blocked factorial ANOVA results.**

| Source | df | Sum of squares (in²) | Mean square (in²) | F-statistic | P-value |
|---|---:|---:|---:|---:|---:|
| Block | 3 | 84 | 28 | 3.021 | 0.052502 |
| A | 1 | 3850 | 3850 | 413.757 | 2.67e-15 |
| B | 1 | 1445 | 1445 | 155.241 | 3.63e-11 |
| C | 1 | 176 | 176 | 18.891 | 0.000284 |
| AB | 1 | 53 | 53 | 5.645 | 0.027095 |
| AC | 1 | 14 | 14 | 1.481 | 0.237111 |
| BC | 1 | 0 | 0 | 0.003 | 0.954335 |
| ABC | 1 | 5 | 5 | 0.568 | 0.459591 |
| Residual error | 21 | 195 | 9 | — | — |

*Sum and mean squares are rounded as displayed in the R console; the BC sum of squares is not exactly zero. Full-precision results are available in the linked CSV.*

R output: [Complete ANOVA table](output/05_blocked_factorial_anova.csv).

## 5. ANOVA Results and Interpretation

At the individual 5% significance level, A (stop angle), B (tension pin), C (projectile type), and AB (stop angle × tension pin) were statistically significant. The stop angle had the largest F-statistic, indicating the strongest evidence of an effect on distance.

AC, BC, and ABC were not statistically significant; this does not establish that their effects are exactly zero. The overall block test was also not significant at 0.05 (p = 0.052502), but block was retained because it was part of the planned experimental design. The significant AB interaction indicates that stop angle and tension should be considered jointly when choosing a launch setting.

## 6. Regression Analysis

We fit the full coded linear regression model to quantify the effects, estimate treatment means, and evaluate uncertainty. Sum-to-zero block contrasts were used so the intercept represents the grand mean.

```r
lm(distance ~ block + A * B * C, data = statapult_df,
   contrasts = list(block = contr.sum(4)))
```

The fitted equation, rounded to five decimal places, is:

```text
Predicted distance = 22.40625 + 10.96875A − 6.71875B + 2.34375C
                     − 1.28125AB + 0.65625AC − 0.03125BC
                     + 0.40625ABC + block effect
```

A, B, and C are coded as −1 or +1; interaction terms are their products. The block effects for blocks 1–4 are +2.34375, +0.59375, −1.03125, and −1.90625 inches, respectively. The fourth is implied by the sum-to-zero constraint. For predictions averaged equally across the four observed blocks, the block effect is zero.

**Table 4. Regression coefficients and factorial effects.**

| Term | Coefficient (in) | SE (in) | Factorial effect (in) | P-value | Significant? |
|---|---:|---:|---:|---:|:---:|
| Intercept | 22.40625 | 0.53924 | — | < 2e-16 | Yes |
| Block 1 contrast | 2.34375 | 0.93400 | — | 0.020361 | Yes |
| Block 2 contrast | 0.59375 | 0.93400 | — | 0.531833 | No |
| Block 3 contrast | −1.03125 | 0.93400 | — | 0.282030 | No |
| A | 10.96875 | 0.53924 | 21.9375 | 2.67e-15 | Yes |
| B | −6.71875 | 0.53924 | −13.4375 | 3.63e-11 | Yes |
| C | 2.34375 | 0.53924 | 4.6875 | 0.000284 | Yes |
| AB | −1.28125 | 0.53924 | −2.5625 | 0.027095 | Yes |
| AC | 0.65625 | 0.53924 | 1.3125 | 0.237111 | No |
| BC | −0.03125 | 0.53924 | −0.0625 | 0.954335 | No |
| ABC | 0.40625 | 0.53924 | 0.8125 | 0.459591 | No |

The factorial effect equals twice its coefficient under −1/+1 coding. The individual block contrast tests are not the same as the overall three-degree-of-freedom block test in Table 3.

**Table 5. Regression model fit.**

| Statistic | Result |
|---|---:|
| R² | 0.9664 |
| Adjusted R² | 0.9505 |
| Residual standard error (in) | 3.05 |
| Residual degrees of freedom | 21 |
| Overall F-statistic (10, 21 df) | 60.47 |
| Overall model p-value | 3.442e-13 |

The model explains 96.64% of the observed variation in distance, including the variation explained by blocks. Adjusted R² is 95.05% after accounting for model complexity. The residual standard error of 3.05 inches represents unexplained variation after accounting for treatment and block effects. These are in-sample fit statistics, not evidence that future launches are guaranteed to be accurate.

R output: [Regression coefficients and confidence intervals](output/06_regression_coefficients.csv) | [Factorial effects](output/07_factorial_effects.csv) | [Model fit](output/08_model_fit.csv).

## 7. Main Effects and Interaction Analysis

### Main Effects

Averaged across the other factors and blocks, changing stop pin #1 to #2 increased distance by 21.94 inches; changing tension pin #3 to #4 decreased distance by 13.44 inches; and switching from smooth to dimpled increased distance by 4.69 inches. Stop angle and tension are therefore the strongest controls for adjusting distance, while projectile type offers a smaller adjustment.

![Main effects of the three experimental factors](output/02_main_effects.png)

*Figure 2. Marginal mean distance at each factor level; each point averages 16 launches. The steepest change is associated with stop angle.*

### Two-Factor Interactions

The significant AB interaction (p = 0.027095) indicates that the stop-angle effect depends on tension position. Averaged across projectile types, changing stop pin #1 to #2 increased distance by 24.50 inches at tension #3 but only 19.38 inches at tension #4. This supports selecting a complete treatment rather than optimizing the factors independently. AC and BC were not significant at the individual 5% level.

![Two-factor interaction plots](output/03_two_factor_interactions.png)

*Figure 3. Pairwise interactions averaged over the remaining factor and all blocks. Nonparallel lines indicate differing effects; the ANOVA provides the significance tests.*

### Three-Factor Interaction

The ABC interaction was not statistically significant (p = 0.459591). There was insufficient evidence that the AB interaction changes with projectile type. All interaction terms were retained in the full model.

![Three-factor interaction by projectile type](output/04_three_factor_interaction.png)

*Figure 4. Stop angle and tension interaction displayed separately for smooth and dimpled projectiles.*

R output: [Main effect means](output/04_main_effect_means.csv).

## 8. Model Assumptions and Diagnostics

The blocked model assumes independent errors, approximately normal errors, common residual variance, and additive block effects. We used residual diagnostic plots and a Shapiro-Wilk test to assess these assumptions.

**Table 6. Shapiro-Wilk normality diagnostic.**

| Statistic | Result |
|---|---:|
| W | 0.96947 |
| P-value | 0.4848 |
| Decision at α = 0.05 | Fail to reject normality |

The test provides no strong evidence against normality, but does not prove that errors are normally distributed. The observed treatment standard deviations range from 1.15 to 5.32 inches; common variance warrants particular attention, especially with only four observations per treatment.

![Standard regression diagnostic plots](output/05_model_diagnostics.png)

*Figure 5. Residuals versus fitted values, normal Q-Q, scale-location, and Cook's distance plots for assessing residual patterns, normality, variance, and influential observations.*

Randomization within blocks helps reduce systematic order effects. The residuals-by-run plot allows us to check for trends, cycles, or sustained runs above or below zero. Neither randomization nor residual plots can establish independence with certainty.

![Residuals in randomized launch order](output/06_residuals_by_run.png)

*Figure 6. Residuals by launch order and block, relative to the zero-residual reference line.*

**Diagnostic review pending:** Before submission, inspect Figures 5 and 6 and record the actual residual spread, Q-Q pattern, influential points, and any run-order trends. The available numerical output does not establish those visual findings.

R output: [Shapiro-Wilk test](output/09_shapiro_wilk.csv) | [Model residuals](output/10_model_residuals.csv).

## 9. Targeting Analysis and Uncertainty

### Predicted Means and Confidence Intervals

The full factorial model estimates mean distance for each tested treatment, averaged equally over the four observed blocks. Because the design is balanced and all factorial effects are included, fitted treatment means equal the observed means.

**Table 7. Block-averaged predictions and pointwise 95% confidence intervals.**

| Treatment | Predicted mean (in) | Lower 95% CI (in) | Upper 95% CI (in) | Includes 20 in? |
|---|---:|---:|---:|:---:|
| **c** | **19.00** | 15.83 | 22.17 | Yes |
| ab | 22.00 | 18.83 | 25.17 | Yes |
| (i1) | 14.75 | 11.58 | 17.92 | No |
| abc | 28.75 | 25.58 | 31.92 | No |
| bc | 7.25 | 4.08 | 10.42 | No |
| b | 4.75 | 1.58 | 7.92 | No |
| a | 38.75 | 35.58 | 41.92 | No |
| ac | 44.00 | 40.83 | 47.17 | No |

Only c and ab have pointwise mean confidence intervals containing 20 inches. Treatment c has the closer fitted mean, but these intervals neither establish that either true mean equals 20 nor demonstrate that c is statistically superior to ab.

![Predicted treatment means versus the target](output/07_target_comparison.png)

*Figure 7. Predicted block-averaged means and 95% confidence intervals compared with the 20-inch target.*

The script also calculates 95% prediction intervals for individual launches under each observed block condition. Unlike mean confidence intervals, prediction intervals include individual launch variability. These intervals are conditional on the modeled blocks, not a new block, and are not adjusted for selection among eight treatments.

R output: [Block-averaged predictions](output/12_block_averaged_predictions.csv) | [Individual launch prediction intervals by block](output/11_predictions_by_treatment_and_block.csv).

### Accuracy and Consistency Ranking

Observed target root mean squared error (RMSE) was the primary decision criterion. RMSE penalizes both systematic deviation from the target and launch-to-launch variation:

```text
Target RMSE = sqrt(sum((observed distance − 20)^2) / n)
```

**Table 8. Treatment rankings by observed target RMSE.**

| Rank | Treatment | Mean (in) | SD (in) | Observed RMSE (in) | Model-based RMSE (in) |
|---:|---|---:|---:|---:|---:|
| 1 | **c** | **19.00** | **1.15** | **1.41** | **3.60** |
| 2 | ab | 22.00 | 2.94 | 3.24 | 3.99 |
| 3 | (i1) | 14.75 | 5.32 | 6.98 | 6.29 |
| 4 | abc | 28.75 | 1.26 | 8.82 | 9.41 |
| 5 | bc | 7.25 | 2.22 | 12.89 | 13.21 |
| 6 | b | 4.75 | 1.71 | 15.32 | 15.64 |
| 7 | a | 38.75 | 4.99 | 19.24 | 19.07 |
| 8 | ac | 44.00 | 4.55 | 24.32 | 24.25 |

Treatment c recorded launches of 20, 18, 18, and 20 inches. Every launch was within two inches of the target, and two hit exactly 20 inches. Its observed RMSE of 1.41 inches was lower than the runner-up, ab (3.24 inches), and its standard deviation was also smaller.

The model-based RMSE uses the fitted means for the four equally weighted observed blocks and pooled residual variance. It likewise ranks c first (3.60 inches versus 3.99 inches for ab). Both rankings support the same decision, but their agreement is not independent validation because both use the same experimental data.

![Treatment accuracy and consistency ranking](output/08_target_rmse_ranking.png)

*Figure 8. Treatments ranked by observed RMSE from the 20-inch target. Lower values indicate better observed accuracy and consistency.*

R output: [Complete treatment ranking](output/13_target_treatment_ranking.csv).

## 10. Conclusion and Recommendation

We recommend **Treatment c** for the 20-inch targeting exercise. The combination of stop pin #1, tension pin #3, and a dimpled projectile provides the best observed balance of accuracy and precision among the eight tested alternatives. The recommendation accounts for the significant main effects and AB interaction by selecting a complete tested combination.

**Table 9. Recommended Statapult settings.**

| Setting | Recommendation |
|---|---|
| Treatment | c (A = −1, B = −1, C = +1) |
| Stop angle pin | #1 |
| Tension pin | #3 |
| Projectile | Dimpled |
| Hook position | #5 (held constant) |
| Starting arm position | Pull back until the arm touches the base |

The recommended treatment averaged 19.00 inches, with a signed bias of −1.00 inch, standard deviation of 1.15 inches, and observed target RMSE of 1.41 inches. Its block-averaged mean confidence interval is 15.83–22.17 inches.

### Lesson 28 Targeting Results

Group Black conducted three confirmation launches using the recommended Treatment c settings: hook pin #5, stop pin #1, tension pin #3, arm angle 90°, and a dimpled projectile. These launches were evaluated separately from the 32 Design A observations; the original factorial ANOVA and regression were not refitted.

**Table 10. Lesson 28 targeting results (20-inch target).**

| Metric | Result |
|---|---:|
| Shot 1 (in) | 21.00 |
| Shot 2 (in) | 21.00 |
| Shot 3 (in) | 21.00 |
| Sample size | 3 |
| Mean distance (in) | 21.00 |
| Signed bias from target (in) | +1.00 |
| Absolute distance of mean from target (in) | 1.00 |
| Sample standard deviation (in) | 0.00 |
| Observed target RMSE (in) | 1.00 |
| 95% t critical value (2 df) | 4.303 |
| Calculated margin of error (in) | 0.00 |
| Calculated 95% t-interval (in) | [21.00, 21.00] |
| Calculated interval width (in) | 0.00 |

All three launches landed at 21 inches, one inch beyond the target. The observed standard deviation of zero indicates that the three recorded distances were identical. Compared with the original four Treatment c launches (mean 19.00 inches, SD 1.15 inches, and target RMSE 1.41 inches), the confirmation launches had the same absolute mean error of one inch, lower observed variability, and a lower observed target RMSE of 1.00 inch. Although none of the three confirmation launches hit exactly 20 inches, all were within one inch of the target. These results support the practical selection of Treatment c for accurate and repeatable targeting under the tested conditions.

The reported margin of error and confidence interval were calculated using the usual one-sample t-interval formula. Because the three recorded measurements are identical, the sample standard deviation is zero, yielding a degenerate interval of [21.00, 21.00] inches. This is a mathematical result of the observed data, not reliable evidence of zero population variability or uncertainty. With only three launches and the finite resolution of the recorded measurements, additional trials are needed to assess long-term repeatability.

The reported confirmation summary can be reproduced separately in R using the recorded distances:

```r
shots <- c(21, 21, 21)
target <- 20
n <- length(shots)
t_critical <- qt(0.975, df = n - 1)
moe <- t_critical * sd(shots) / sqrt(n)
ci <- mean(shots) + c(-1, 1) * moe

c(n = n, mean = mean(shots), sd = sd(shots),
  bias = mean(shots) - target,
  absolute_mean_error = abs(mean(shots) - target),
  target_rmse = sqrt(mean((shots - target)^2)),
  t_critical = t_critical, margin_of_error = moe,
  ci_lower = ci[1], ci_upper = ci[2], ci_width = diff(ci))
```

Source: Group Black Lesson 28 targeting exercise, recorded confirmation-launch results.

### Limitations

Only two levels per factor and four launches per treatment were studied. The experiment cannot establish curvature or generalize to untested settings or new block effects. The model assumes common residual variance and additive block effects. The recommendation reflects the best observed tested setting, not a guarantee of future accuracy; the three Lesson 28 confirmation launches support the choice under the observed conditions but are insufficient to establish long-term repeatability or performance in new blocks.

R output: [Final recommendation](output/14_final_recommendation.txt).

## 11. Codebase and Reproducibility

The root README is the analytical writeup. The R script generates the eight PNG figures, statistical CSV files, and text reports in the `output` folder. The factorial-analysis tables summarize those R-generated results. The separate Lesson 28 confirmation summary uses the recorded targeting results and can be reproduced using the R commands in Section 10. No separate output README is required.

```text
SE375--Final-Project---Codebase/
├── code/
│   └── statapult_analysis.R
├── data/
│   └── SE375_Project_Proposal_Data_Workbook.xlsx
├── output/
│   ├── Eight R-generated PNG figures
│   ├── Statistical CSV files
│   └── Recommendation and analysis report (.txt)
├── .gitignore
├── README.md
└── SE375--Final-Project---Codebase.Rproj
```

To reproduce the analysis:

1. Clone or download the repository and open its RStudio project file.
2. Install the required packages if needed:

   ```r
   install.packages(c("readxl", "ggplot2"))
   ```

3. From the repository root, run the following command in the R console:

   ```r
   source("code/statapult_analysis.R")
   ```

4. Review the regenerated tables, reports, and PNG figures in `output/`.

The reported analysis ran successfully using R 4.6.1, readxl 1.6.0, and ggplot2 4.0.3 on Windows. The complete report includes session information.

[Analysis script](code/statapult_analysis.R) | [Experimental workbook](data/SE375_Project_Proposal_Data_Workbook.xlsx) | [Complete R analysis report](output/15_analysis_report.txt).


## 12. AI Acknowledgement

ChatGPT. Assistance given to the author, AI. I used the following prompt in ChatGPT: “I need you to create a complete, functional R script for my SE375 Statistics for Engineers Statapult project.” I provided ChatGPT with our experimental data workbook, project proposal, instructor’s example R code, and analysis requirements. ChatGPT generated an R script to import and clean the experimental data, calculate descriptive statistics, conduct a blocked factorial ANOVA and linear regression, evaluate model assumptions, generate reproducible figures, and determine the best treatment combination for consistently hitting the 20-inch target. ChatGPT also assisted me in establishing the appropriate repository folder structure, connecting and synchronizing RStudio with GitHub, troubleshooting Git errors, resolving unrelated Git histories and README merge conflicts, correcting terminal command formatting issues, and identifying and correcting syntax errors in my R script. After I successfully executed the code in RStudio, I provided ChatGPT with the statistical output. ChatGPT assisted in interpreting the results, identifying statistically significant factors and interactions, evaluating treatment accuracy and consistency, interpreting confidence intervals, and developing the final recommendation. Additionally, ChatGPT generated an analytical README and subsequently revised its organization, technical writing, clickable Table of Contents, Markdown formatting, statistical tables, figure captions, and embedded figures based on my instructor’s additional guidance and example README. ChatGPT verified the referenced figure filenames against the R code and generated output. I also provided ChatGPT with our three Lesson 28 targeting launch results. ChatGPT incorporated these results into the README, compared them with the original experimental results, interpreted the observed accuracy and consistency, and explained the statistical limitations associated with a zero standard deviation and zero-width confidence interval. ChatGPT provided additional R code to reproduce the Lesson 28 summary statistics separately from the original factorial analysis. ChatGPT also provided guidance on editing, committing, and publishing the README to GitHub, organizing the final submission, and generating and updating this acknowledgement of assistance. OpenAI, (https://chatgpt.com/share/6b15b681-ff94-83ea-842c-e8a941a0e4b7). West Point, NY, 06DEC2026.
