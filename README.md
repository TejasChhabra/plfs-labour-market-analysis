# Consumption, Employment and the Gender Wage Gap in India: PLFS 2017–18

An empirical labour-economics project using microdata from India's **Periodic Labour Force Survey (PLFS) 2017–18**, the first annual round of the survey (July 2017 – June 2018). It documents regional differences in household consumption, how employment differs by gender across the consumption distribution, and wage gaps by caste and gender. It then estimates the gender wage gap with a fixed-effects wage regression and a difference-in-differences design.

## What the code does

`2. Code Files/plfs_analysis.do` runs the full analysis in eight sections:

| Section | Analysis | Output |
|---|---|---|
| Survey weights | Builds annual weights from the PLFS multiplier (÷400) and adjusts for combining the two sub-samples | — |
| 1 | Weighted average monthly household consumption expenditure (MPCE) by state/UT, against the all-India average | `State_mpce.png`, `State_UT_mpce.png` |
| 2 | Weighted MPCE deciles and their cut-offs | `Decile_cutoffs.tex` |
| 3 | Individual-level data, working-age sample (15–59): employment status by gender | `employment_by_gender.tex`, `Employment_by_Gender_Stacked.png`, `Regression_Employment_Gender.tex` |
| 4 | Merges households and individuals; female employment across consumption deciles | `female_employment_decile.png` |
| 5 | Daily wage rates for salaried, casual and self-employed workers, built from the 7-day activity schedule (both activities, days worked per activity) | — |
| 6 | Combined daily wage rate for people working in more than one employment type; wages by social group (caste) | `Daily_Wage_Rate_by_Caste.png` |
| 7 | Cleans the interview dates and regroups education. Mincer-style regression of log daily wage on gender, age, age² and education dummies, with district, occupation (NCO) and month fixed effects and SEs clustered by district | `Regression_Daily_Wage_Rate_Gender.tex` |
| 8 | Difference-in-differences for regular salaried workers: Female × Post (2018 vs 2017 survey months), same controls and fixed effects | `DID_Regression_Daily_Wage_Rate_Gender.tex` |

All estimates use survey weights. `plfs_analysis.log` is the full Stata log of a run.

## How to run

1. Download the PLFS 2017–18 unit-level data from MoSPI and save the household (first-visit level 01) and person (first-visit level 02) files as `3. Raw Data/level01_FV.dta` and `3. Raw Data/level02_FV.dta`.
2. Change the `cd` line at the top of `plfs_analysis.do` to the project folder.
3. Run the do-file. Cleaned data go to `4. Clean Data/`, figures to `5. Latex/Figures/` and tables to `5. Latex/Tables/`.

**Requirements:** Stata 16 or later; SSC packages `reghdfe`, `ftools`, `estout`.

## Folder structure

```
1. Docs/           PLFS data layout, Schedule 10.4 questionnaire, estimation procedure
2. Code Files/     plfs_analysis.do and its log
3. Raw Data/       (not included) PLFS unit-level files
4. Clean Data/     (not included) datasets written by the code
5. Latex/          figures (.png) and tables (.tex)
```

> **Data are not included** because of file size. The PLFS unit-level data are freely available from the Ministry of Statistics and Programme Implementation (MoSPI).
