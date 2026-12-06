# SE375 – Statapult Final Project | Group Black

**Statistics for Engineers | Design A: Full Factorial Experiment**

## 1. Objective and decision summary

Our objective was to identify the Statapult settings that would consistently launch a projectile as close as possible to a target of 20 inches. We evaluated the effects of the stop angle pin, tension pin, and projectile type on horizontal launch distance and investigated interactions among these factors.

We recommend **Treatment c: Stop Angle Pin #1, Tension Pin #3, and the dimpled projectile**. This combination produced an average distance of 19.00 inches, a standard deviation of 1.15 inches, and a target root mean squared error (RMSE) of 1.41 inches. It ranked first among all eight tested treatments using both the observed and model-based target error criteria. The recommendation is limited to the tested settings and should be confirmed with additional launches when possible.

## 2. Experimental design

We conducted Design A, a randomized complete block 2³ full factorial experiment. Three factors were tested at two levels each, resulting in eight treatment combinations. Each combination was tested once in each of four replicate blocks for a total of 32 launches. The response variable was the horizontal distance to first impact, measured in inches.

| Factor | Description | Low (−1) | High (+1) |
|---|---|---|---|
| A | Stop angle pin | Position #1 | Position #2 |
| B | Tension pin | Position #3 | Position #4 |
| C | Projectile type | Smooth | Dimpled |

Hook position #5 and the starting arm position (pulled back until it touches the base) were held constant. The analysis uses only the 32 observations from Design A; neither Design B nor Lesson 22 historical data was used.

The R script verified that the data contained 32 observations, eight treatments, four observations per treatment, and one observation per treatment within each block. The coded interaction columns were also checked. Including block as a categorical effect allows us to account for systematic differences among the four sets of launches.

[Cleaned experimental data](output/01_cleaned_data.csv) | [Block verification](output/02_block_counts.csv)

## 3. Descriptive statistics

The observed distances ranged from 3 to 48 inches across all treatments, with an overall mean of 22.41 inches. Because our objective is to hit a target rather than maximize distance, we compared each treatment's mean, variability, and error relative to 20 inches.

| Treatment | Stop pin | Tension pin | Projectile | Mean (in) | SD (in) | Min (in) | Max (in) |
|---|---:|---:|---|---:|---:|---:|---:|
| (i1) | 1 | 3 | Smooth | 14.75 | 5.32 | 9 | 21 |
| a | 2 | 3 | Smooth | 38.75 | 4.99 | 32 | 43 |
| b | 1 | 4 | Smooth | 4.75 | 1.71 | 3 | 7 |
| ab | 2 | 4 | Smooth | 22.00 | 2.94 | 19 | 26 |
| c | 1 | 3 | Dimpled | 19.00 | 1.15 | 18 | 20 |
| ac | 2 | 3 | Dimpled | 44.00 | 4.55 | 38 | 48 |
| bc | 1 | 4 | Dimpled | 7.25 | 2.22 | 5 | 10 |
| abc | 2 | 4 | Dimpled | 28.75 | 1.26 | 27 | 30 |

![Observed launch distances by treatment](output/01_boxplot_by_treatment.png)

*Figure 1. Observed distances for each treatment relative to the 20-inch target.*

Treatment c had the mean closest to the target and the smallest observed standard deviation. Treatment ab was also near the target on average, but its distances ranged from 19 to 26 inches. Treatment abc was relatively consistent but consistently overshot the target. These results show why accuracy and consistency must both be considered.

[Full descriptive statistics](output/03_treatment_descriptive_statistics.csv)

## 4. Factorial analysis of variance (ANOVA)

We used a blocked full factorial ANOVA to evaluate the three main effects and all two-factor and three-factor interactions. The model was fit in R using `aov(distance ~ block + A * B * C)`. Block was included as a fixed categorical effect, leaving 21 residual degrees of freedom.

For each factorial term, the null hypothesis was that its effect on mean distance is zero. We evaluated the individual tests at α = 0.05 without a multiple-testing adjustment because this was a screening experiment.

| Source | df | F-statistic | P-value | Decision at α = 0.05 |
|---|---:|---:|---:|---|
| Block | 3 | 3.021 | 0.052502 | Fail to reject |
| A | 1 | 413.757 | 2.67e-15 | Reject |
| B | 1 | 155.241 | 3.63e-11 | Reject |
| C | 1 | 18.891 | 0.000284 | Reject |
| AB | 1 | 5.645 | 0.027095 | Reject |
| AC | 1 | 1.481 | 0.237111 | Fail to reject |
| BC | 1 | 0.003 | 0.954335 | Fail to reject |
| ABC | 1 | 0.568 | 0.459591 | Fail to reject |
| Residual error | 21 | — | — | — |
| Total | 31 | — | — | — |

The results indicate that all three main effects (A, B, and C) and the stop angle–tension pin interaction (AB) are statistically significant at the individual 5% level. The data do not provide sufficient evidence that AC, BC, or ABC differ from zero. Block is not statistically significant at 0.05, but we retained it because it was part of the experimental design and its p-value was close to the significance threshold.

[Complete ANOVA output](output/05_blocked_factorial_anova.csv) | [R analysis report](output/15_analysis_report.txt)

## 5. Main effects and interactions

![Main effects of stop angle, tension pin, and projectile type](output/02_main_effects.png)

*Figure 2. Marginal mean launch distances at each factor level.*

The stop angle pin (A) had the largest estimated main effect: moving from position #1 to position #2 increased mean distance by 21.94 inches, averaged across the other factors. Moving the tension pin (B) from position #3 to position #4 decreased mean distance by 13.44 inches. Switching from a smooth to a dimpled projectile (C) increased mean distance by 4.69 inches on average. These findings identify the stop angle and tension pin as the most influential controls for adjusting launch distance.

![Two-factor interaction plots](output/03_two_factor_interactions.png)

*Figure 3. Two-factor interactions AB, AC, and BC.*

The AB interaction was statistically significant (p = 0.0271). Averaging across projectile types, changing the stop pin from #1 to #2 increased distance by 24.50 inches at tension pin #3 but by 19.38 inches at tension pin #4. The difference demonstrates that the effects of stop angle and tension cannot be treated as completely independent. The AC and BC interactions were not statistically significant.

![Three-factor interaction](output/04_three_factor_interaction.png)

*Figure 4. Stop angle–tension relationship by projectile type.*

The ABC interaction was not statistically significant (p = 0.4596). We did not find sufficient evidence that the AB interaction changes depending on projectile type. However, we retained all interactions in the full factorial model rather than removing terms based solely on their p-values.

[Main effect means](output/04_main_effect_means.csv) | [Factorial effect estimates and confidence intervals](output/07_factorial_effects.csv)

## 6. Regression model

We fit a full linear regression model using the coded factor levels and sum-to-zero contrasts for the four blocks. The estimated model, with coefficients rounded to four decimal places, is:

```text
Predicted distance = 22.4063 + 10.9688A − 6.7188B + 2.3438C
                     − 1.2813AB + 0.6563AC − 0.0313BC
                     + 0.4063ABC + block effect
```

A, B, and C take values of −1 or +1, and the interaction terms are their products. The estimated block effects for blocks 1 through 4 are +2.3438, +0.5938, −1.0313, and −1.9063 inches, respectively (before rounding, they sum to zero). For a mean averaged equally over the four observed blocks, the block effect is zero.

| Term | Regression coefficient | Factorial effect (in) | P-value |
|---|---:|---:|---:|
| A | 10.9688 | 21.9375 | 2.67e-15 |
| B | −6.7188 | −13.4375 | 3.63e-11 |
| C | 2.3438 | 4.6875 | 0.000284 |
| AB | −1.2813 | −2.5625 | 0.027095 |
| AC | 0.6563 | 1.3125 | 0.237111 |
| BC | −0.0313 | −0.0625 | 0.954335 |
| ABC | 0.4063 | 0.8125 | 0.459591 |

With −1/+1 coding, each factorial effect is twice its regression coefficient.

| Model statistic | Result |
|---|---:|
| R² | 0.9664 |
| Adjusted R² | 0.9505 |
| Residual standard error | 3.05 inches |
| Residual degrees of freedom | 21 |
| Overall model F-statistic | 60.47 |
| Overall model p-value | 3.442e-13 |

The fitted model explains approximately 96.64% of the observed variation in launch distance, including variation explained by replicate blocks. The adjusted R² of 95.05% indicates that the model maintains a high in-sample fit after accounting for the number of estimated parameters. The residual standard error of 3.05 inches describes the remaining variation after accounting for treatment and block effects. A high R² does not guarantee that future launches will be equally accurate; the model was fit and assessed using the same experiment.

[Regression coefficients and confidence intervals](output/06_regression_coefficients.csv) | [Model fit statistics](output/08_model_fit.csv)

## 7. Model assumptions and diagnostics

![Regression residual diagnostics](output/05_model_diagnostics.png)

*Figure 5. Residuals versus fitted values, normal Q-Q plot, scale-location plot, and Cook's distance.*

The Shapiro-Wilk test of model residuals returned W = 0.96947 and p = 0.4848. Because this p-value exceeds 0.05, we fail to reject the null hypothesis of normally distributed residuals. The test provides no strong evidence against normality, but it does not prove the assumption is satisfied.

The residuals-versus-fitted and scale-location plots are used to check for changes in residual spread, the Q-Q plot is used to assess departures from normality, and Cook's distance is used to identify potentially influential observations. The observed treatment standard deviations range from 1.15 to 5.32 inches, so the common-variance assumption deserves particular attention. Only four observations are available for each treatment, which makes treatment-specific estimates of variability uncertain.

![Residuals in randomized launch order](output/06_residuals_by_run.png)

*Figure 6. Residuals plotted against run number.*

The randomized complete block design helps reduce systematic order effects. The residuals-by-run plot provides an additional check for trends or sequences of errors, although randomization and diagnostic plots cannot establish independence with certainty.

<!-- Before submission: inspect Figures 5 and 6 in RStudio and add a sentence about the actual residual spread, Q-Q pattern, influence, and any run-order trends. The supplied console log did not include these images. -->

[Shapiro-Wilk test](output/09_shapiro_wilk.csv) | [Model residuals](output/10_model_residuals.csv)

## 8. Predictions and uncertainty

The regression model was used to estimate the mean response for every tested treatment, averaged equally across the four observed blocks. Since the experiment is balanced and the model contains all factorial effects, these fitted treatment means equal the observed treatment means.

![Predicted treatment means and confidence intervals](output/07_target_comparison.png)

*Figure 7. Estimated treatment means with pointwise 95% confidence intervals relative to the 20-inch target.*

| Treatment | Predicted mean (in) | 95% mean confidence interval (in) | Includes 20 inches? |
|---|---:|---|---|
| c | 19.00 | [15.83, 22.17] | Yes |
| ab | 22.00 | [18.83, 25.17] | Yes |
| (i1) | 14.75 | [11.58, 17.92] | No |
| abc | 28.75 | [25.58, 31.92] | No |
| bc | 7.25 | [4.08, 10.42] | No |
| b | 4.75 | [1.58, 7.92] | No |
| a | 38.75 | [35.58, 41.92] | No |
| ac | 44.00 | [40.83, 47.17] | No |

Treatments c and ab are the only treatments whose pointwise 95% confidence intervals for mean distance include the 20-inch target. Treatment c is preferred because its estimated mean is closer to 20 inches and its observed launch variability is smaller. The intervals do not prove either treatment's true mean is exactly 20 inches, nor do they establish that c is statistically superior to ab.

The R code also calculates 95% prediction intervals for individual future launches under each of the four observed block conditions. A prediction interval is wider than the corresponding mean confidence interval because it accounts for variation in individual launches in addition to uncertainty in the fitted mean. These intervals are conditional on the modeled block and do not predict an entirely new block. All reported intervals are pointwise and are not adjusted for the selection of the best treatment from eight alternatives.

[Block-averaged predictions](output/12_block_averaged_predictions.csv) | [Individual launch prediction intervals by block](output/11_predictions_by_treatment_and_block.csv)

## 9. Treatment accuracy and consistency

We used observed root mean squared error from the 20-inch target as the primary decision criterion. This measure accounts for both systematic error and variation between launches.

```text
Target RMSE = sqrt(sum((observed distance − 20)^2) / n)
```

A treatment with a smaller RMSE produces launches that are closer to the target overall. Unlike ranking treatments only by their mean distance, this measure penalizes inconsistent launches even if their average happens to be close to 20 inches.

![Treatment accuracy and consistency ranking](output/08_target_rmse_ranking.png)

*Figure 8. Treatments ranked by observed RMSE from the 20-inch target; lower is better.*

| Rank | Treatment | Mean (in) | SD (in) | Observed target RMSE (in) | Model-based target RMSE (in) |
|---:|---|---:|---:|---:|---:|
| 1 | c | 19.00 | 1.15 | 1.41 | 3.60 |
| 2 | ab | 22.00 | 2.94 | 3.24 | 3.99 |
| 3 | (i1) | 14.75 | 5.32 | 6.98 | 6.29 |
| 4 | abc | 28.75 | 1.26 | 8.82 | 9.41 |
| 5 | bc | 7.25 | 2.22 | 12.89 | 13.21 |
| 6 | b | 4.75 | 1.71 | 15.32 | 15.64 |
| 7 | a | 38.75 | 4.99 | 19.24 | 19.07 |
| 8 | ac | 44.00 | 4.55 | 24.32 | 24.25 |

Treatment c had the lowest observed RMSE of 1.41 inches. Its four launches were 20, 18, 18, and 20 inches, so every observed launch was within two inches of the target and two launches hit exactly 20 inches. Treatment ab was the second-best option but had a larger observed RMSE of 3.24 inches and a higher standard deviation.

The model-based ranking also selected Treatment c, with an estimated target RMSE of 3.60 inches compared with 3.99 inches for ab. This model-based measure uses the fitted block-specific means and pooled residual variance, whereas observed RMSE uses each treatment's actual launches. Both criteria agree on the best treatment, but they use the same experimental data, so their agreement is not independent validation.

[Complete treatment ranking](output/13_target_treatment_ranking.csv)

## 10. Final recommendation and limitations

Based on the observed and model-based results, we recommend the following settings for the 20-inch targeting exercise:

| Setting | Recommendation |
|---|---|
| Treatment | c (A = −1, B = −1, C = +1) |
| Stop angle pin | #1 |
| Tension pin | #3 |
| Projectile | Dimpled |
| Hook position | #5 (held constant) |
| Starting arm position | Pull back until the arm touches the base |

The recommended treatment had a mean of 19.00 inches, a signed bias of −1.00 inch, a standard deviation of 1.15 inches, and an observed RMSE of 1.41 inches. The estimated mean's 95% confidence interval was 15.83 to 22.17 inches. This combination offers the best observed balance of accuracy and repeatability among the tested alternatives.

The experiment was limited to two levels per factor, four launches per treatment, and four observed replicate blocks. The model assumes additive block effects and a common residual variance; it does not establish curvature, predict untested settings or new block effects, or guarantee a future launch will land at the target. Additional confirmation launches using Treatment c would help evaluate its repeatability and accuracy before making stronger conclusions.

[Final recommendation generated by R](output/14_final_recommendation.txt)

## 11. Codebase and reproducibility

All analysis and figures were generated in R from the experimental workbook. The tables in this README summarize the corresponding R-generated CSV and text results. The eight figures are linked directly from the `output` folder, not manually recreated images.

```text
Repository/
├── code/
│   └── statapult_analysis.R
├── data/
│   └── SE375_Project_Proposal_Data_Workbook.xlsx
├── output/
│   ├── R-generated figures (.png)
│   ├── Statistical tables (.csv)
│   └── Recommendation and analysis report (.txt)
└── README.md
```

## 13. Acknowledgement of assistance

ChatGPT. Assistance given to the author, AI. I used the following prompt in ChatGPT: “I need you to create a complete, functional R script for my SE375 Statistics for Engineers Statapult project.” I provided ChatGPT with our experimental data workbook, project proposal, instructor’s example R code, and analysis requirements. ChatGPT generated an R script to import and clean the experimental data, calculate descriptive statistics, conduct a blocked factorial ANOVA and linear regression, evaluate model assumptions, generate reproducible figures, and determine the optimal treatment combination for consistently hitting the 20-inch target. ChatGPT also assisted me in establishing the appropriate folder structure, connecting and synchronizing RStudio with GitHub, troubleshooting Git errors, and identifying and correcting syntax errors in my R script. After I successfully executed the code in RStudio, I provided ChatGPT with the statistical output. ChatGPT assisted in interpreting the results, identifying statistically significant factors and interactions, evaluating treatment performance, and developing the final recommendation. Additionally, ChatGPT generated a draft analytical README, provided guidance on Markdown formatting, explained how to incorporate reproducible figures and statistical tables into the README, and outlined the remaining submission requirements. ChatGPT also generated this acknowledgement of assistance. OpenAI, (https://chat.openai.com/chat). West Point, NY, 06DEC2026.
