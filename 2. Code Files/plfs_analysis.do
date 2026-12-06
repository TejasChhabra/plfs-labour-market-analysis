/*-------------------------------------------------------
File: plfs_analysis.do
Purpose: Consumption, employment and gender wage gaps from PLFS microdata
Users: Tejas Chhabra 
-------------------------------------------------------*/

/********************************************************************************
 Running the Master File Codes here just in case only one code file is preferred. 
 *******************************************************************************/

clear all
set more off
macro drop _all


cd "D:\plfs-labour-market-analysis" 

// Set globals for main directories

global raw "3. Raw Data"
global clean "4. Clean Data"
global code "2. Code Files"
global latex "5. Latex"
global figures "$latex/Figures"
global tables "$latex/Tables"

// Log File 

log using "$code/plfs_analysis.log", replace 


*** Opening up the Datasets 

use "$raw/level01_FV", clear 


**# Multiplier Section #** 

*** Working on the Weights/Multiplier Values and because we are consistently taking yearly estimates
gen final_weight = multiplier/400 

*** Correcting for the combination of the sub-samples 
replace final_weight = final_weight/2 if nss != nsc 
la var final_weight "Final Weights"

**** Checking for any missing values 
count if missing(final_weight) // just checking for missing values 



/************************************************
Section 1: Average household monthly consumption expenditure by state
***********************************************/

count if missing(household_cons_expenditure_month) // Just checking for missing values 

preserve 

collapse (mean) household_cons_expenditure_month [pw=final_weight], by(state)

* Saving this temporarily
tempfile statedata
save `statedata'

** Computing India Average for Reference 
restore
preserve

collapse (mean) household_cons_expenditure_month [pw=final_weight]
gen state_name = "INDIA"

tempfile indiadata
save `indiadata'


use `statedata', clear

* Decoding State to create a string variable for the append
capture confirm numeric variable state
if !_rc {
    decode state, gen(state_name)
}

append using `indiadata'
	
** Creating a variable to add India with another color in the graph 
gen mpce_up = household_cons_expenditure_month if state_name == "INDIA"
gen mpce_rest = household_cons_expenditure_month if state_name != "INDIA"
	
gen order = household_cons_expenditure_month
gsort -order

graph bar mpce_rest mpce_up, ///
    over(state_name, sort(order) descending label(angle(45) labsize(tiny))) ///
    stack ///
    title("Average MPCE by State & UT (PLFS 2017)") ///
    ytitle("MPCE") ///
    bar(1, color(navy)) ///
    bar(2, color(cranberry)) ///
    legend(off)

graph export "$figures/State_UT_mpce.png", replace

restore


/// Doing the same graph without the Union Territories

preserve 

collapse (mean) household_cons_expenditure_month [pw=final_weight], by(state)

* Saving this temporarily
tempfile statedata
save `statedata'

** Computing India Average for Reference 
restore
preserve

collapse (mean) household_cons_expenditure_month [pw=final_weight]
gen state_name = "INDIA"

tempfile indiadata
save `indiadata'


use `statedata', clear

* Decoding State to create a string variable for the append
capture confirm numeric variable state
if !_rc {
    decode state, gen(state_name)
}

append using `indiadata'

** Dropping the Union Territories
drop if inlist(state_name, "CHANDIGARH", "DELHI", "DAMAN & DIU", "DADRA & NAGAR HAVELI", "LAKSHADWEEP", "PONDICHERRY", "ANDAMAN & NICOBAR ISLANDS")

	
** Creating a variable to add India with another color in the graph 
gen mpce_up = household_cons_expenditure_month if state_name == "INDIA"
gen mpce_rest = household_cons_expenditure_month if state_name != "INDIA"
	
gen order = household_cons_expenditure_month
gsort -order

graph bar mpce_rest mpce_up, ///
    over(state_name, sort(order) descending label(angle(45) labsize(tiny))) ///
    stack ///
    title("Average MPCE by State (PLFS 2017)") ///
    ytitle("MPCE") ///
    bar(1, color(navy)) ///
    bar(2, color(cranberry)) ///
    legend(off)

graph export "$figures/State_mpce.png", replace

restore



/************************************************
Section 2: Consumption expenditure deciles
***********************************************/

* Creating a decile variable 
xtile decile = household_cons_expenditure_month [pw=final_weight], nq(10)

* Generating the decile values 
_pctile household_cons_expenditure_month [pw=final_weight], p(10(10)90)
return list

** Generating and storing cut-offs into a matrix 
matrix C = (r(r1), r(r2), r(r3), r(r4), r(r5), r(r6), r(r7), r(r8), r(r9))'
matrix colnames C = Cutoff

** Creating a dataframe to make a table 
preserve
clear
svmat C, names(col)

gen decile = _n
label variable decile "Decile"
label variable Cutoff "MPCE Cut-off"

listtex decile Cutoff using "$tables/Decile_cutoffs.tex", replace ///
    rstyle(tabular) ///
    head("\begin{table}[htbp]\centering" ///
         "\caption{Decile Cut-offs of MPCE (PLFS 2017)}" ///
         "\begin{tabular}{cc}" ///
         "\toprule" ///
         "Decile & MPCE Cut-off \\" ///
         "\midrule") ///
    foot("\bottomrule" ///
         "\end{tabular}" ///
         "\end{table}")

restore

save "$clean/PLFS_Household_Data", replace 



/************************************************
Section 3: Individual-level data and employment by gender
***********************************************/

*** Opening the Individual level dataset 
use "$raw/level02_FV", clear 

**# Multiplier Section #** 

*** Working on the Weights/Multiplier Values and because we are consistently taking yearly estimates
gen final_weight = multiplier/400 

*** Correcting for the combination of the sub-samples 
replace final_weight = final_weight/2 if nss != nsc 
la var final_weight "Final Weights"

**** Checking for any missing values 
count if missing(final_weight) // just checking for missing values 

** Keeping observations of respondents who age lies between 15-59 
drop if age < 15 | age > 59 

** Creating a currently_employed dummy 
ge currently_employed = (pr_status_code < 52)
la var currently_employed "Currently Employed"

** Creating the proportion table 
preserve 

drop if sex == 3 

collapse (mean) currently_employed [pw = final_weight], by(sex)

gen pct = round(currently_employed * 100, 0.01)

mkmat pct if sex==1, matrix(Male)
mkmat pct if sex==2, matrix(Female)

matrix M = Male, Female

matrix rownames M = "$\%$ Employed"
matrix colnames M = Male Female

esttab matrix(M) using "$tables/employment_by_gender.tex", ///
    replace ///
    title("Percentage Currently Employed by Gender") ///
    b(%9.2f) ///
    nomtitles

restore



** Creating a stacked bar graph for visual representation

preserve
drop if sex == 3 

gen not_currently_employed = (currently_employed == 0)

collapse (mean) currently_employed not_currently_employed [pw = final_weight], by(sex)

* Converting to percentages
gen emp_pct = currently_employed * 100
gen not_emp_pct = not_currently_employed * 100
	
graph bar emp_pct not_emp_pct, ///
    over(sex, label(angle(0))) ///
    stack ///
    bar(1, color(navy)) ///
    bar(2, color(maroon)) ///
    legend(label(1 "Employed") label(2 "Not Employed")) ///
    title("Employment Composition by Gender") ///
    ytitle("Percentage (%)") ///
    blabel(bar, position(center) format(%9.1f) color(white))
	

graph export "$figures/Employment_by_Gender_Stacked.png", replace

restore


** Showing that a significant difference does exist in the mean values through a regression framework 

** Creating a male dummy 
ge Male = (sex == 1)
la var Male "Male"

** removing transgenders from this analysis 
replace Male =. if sex == 3 



** Running the regression
eststo clear

eststo m1: reg currently_employed Male [pweight = final_weight], robust 

estadd ysumm, mean

esttab m1 using "$tables/Regression_Employment_Gender.tex", ///
    replace se label b(%9.3f) se(%9.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2 depmean, fmt(%9.0f %9.3f %9.3f) labels("Observations" "R-squared" "Mean dep. var.")) ///
    title("Employment Rate based on Gender") ///
    mtitles("Currently Employed") ///
    alignment(c) compress nonotes ///
    addnotes("Standard errors in parentheses. \sym{*} \(p<0.1\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\).")


	
/************************************************
Section 4: Household-individual merge and female employment by decile
***********************************************/

*** Merging the Datasets 

/* This isn't going to be a perfect match as we have dropped individuals aged below 15 and above 59. 
This amounts to dropping 4447 household observations and 144,001 individual observations. 
Have cross-checked, the merge isn't dropping any other observations besides individuals not within the working age. */

merge m:1 common_id using "$clean/PLFS_Household_Data", force nogen keep(3) 


**Continuing with the rest of the analysis now. 


preserve 
keep if sex == 2

collapse (mean) emp_rate_female = currently_employed [pweight = final_weight], by(decile)
gen emp_pct_female = round(emp_rate_female * 100, 0.01)

twoway (line emp_pct_female decile, lwidth(medium)) ///
       (scatter emp_pct_female decile, msize(small)), ///
       xlabel(1(1)10) ///
       ylabel(0(10)100, angle(0)) ///
       xtitle("MPCE Decile") ///
       ytitle("Employment Rate (Females)") ///
       title("Female Employment Rate by Consumption Decile") ///
       legend(off)

graph export "$figures/female_employment_decile.png", replace 
restore 

save "$clean/Combined_Dataset.dta", replace 



/************************************************
Section 5: Daily wage rates by type of employment
***********************************************/

** Checking for missing values that would throw the results of
local days 1stday 2ndday 3rdday 4thday 5thday 6thday 7thday

foreach d of local days {
    quietly count if missing(wage_earning_act_1_`d')
    if r(N) > 0 {
        di "Act 1 - `d': " r(N)
    }

    quietly count if missing(wage_earning_act_2_`d')
    if r(N) > 0 {
        di "Act 2 - `d': " r(N)
    }
}

** No displays suggesting no missing values 



preserve
 
**# Salaried Individuals - Daily Wage Rate 

*************Salaried Individuals ***********************


** Now creating the wage variables for salaried employees 
** Salaried Employees Wage Variable is not created from the day to day wage status as that is not recorded. This will drop some weird observations who have day by day wage from salaried work but no overall regular income. Not considering them.
ge salaried_emp_daily_wage = earning_regular_wage_1/30 
replace salaried_emp_daily_wage =. if  curr_weekly_status != 31




**# Casually Employed Individuals - Daily Wage Rate 

************* Casually Employed Individuals ***********************

** Wage variable for individuals with casual employment - the data is available on a daily basis so using an average of the 7 day data 
*** For the Casual Employment Wage Indicator - Need to record for activity 1 and 2 as there may be people who take on the activity in only 1 act. 
local days 1stday 2ndday 3rdday 4thday 5thday 6thday 7thday

foreach d of local days {
    gen total_wage_casual_`d' = 0
    replace total_wage_casual_`d' = total_wage_casual_`d' + wage_earning_act_1_`d' ///
        if inlist(status_code_act_1_`d',41,42,51)

    replace total_wage_casual_`d' = total_wage_casual_`d' + wage_earning_act_2_`d' ///
        if inlist(status_code_act_2_`d',41,42,51)
}


egen total_wage_casual_emp = rowtotal(total_wage_casual_1stday-total_wage_casual_7thday)



*** Need to conduct a number of days worked in that sector variable 
** Checking if we need a day to day measure. If either act is causal then this dummy takes on a value 1 
gen casual_emp_status_day_1 = inlist(status_code_act_1_1stday,41,42,51) | inlist(status_code_act_2_1stday,41,42,51) 
gen casual_emp_status_day_2 = inlist(status_code_act_1_2ndday,41,42,51) | inlist(status_code_act_2_2ndday,41,42,51)
gen casual_emp_status_day_3 = inlist(status_code_act_1_3rdday,41,42,51) | inlist(status_code_act_2_3rdday,41,42,51)
gen casual_emp_status_day_4 = inlist(status_code_act_1_4thday,41,42,51) | inlist(status_code_act_2_4thday,41,42,51)
gen casual_emp_status_day_5 = inlist(status_code_act_1_5thday,41,42,51) | inlist(status_code_act_2_5thday,41,42,51)
gen casual_emp_status_day_6 = inlist(status_code_act_1_6thday,41,42,51) | inlist(status_code_act_2_6thday,41,42,51)
gen casual_emp_status_day_7 = inlist(status_code_act_1_7thday,41,42,51) | inlist(status_code_act_2_7thday,41,42,51)
egen days_casual_emp = rowtotal(casual_emp_status_day_1-casual_emp_status_day_7)

** Final Casual Employment Wages 
gen casual_emp_daily_wage = total_wage_casual_emp / days_casual_emp
replace casual_emp_daily_wage = . if days_casual_emp == 0





**# Self Employed Individuals - Daily Wage Rate 

************* Self Employed Individuals ***********************


** Now creating the wage variables for self-employed individuals 
** Self Employees Wage Variable is not created from the day to day wage as that is not recorded regularly. This will drop some weird observations who have day by day wage from self-employed work but no overall regular income. Not considering them.
** There are 4 individuals with negative values. This is possible in this sector so not dropping these observations.

gen self_emp_daily_wage = earning_regular_wage_2 / 30
replace self_emp_daily_wage = . if !inlist(curr_weekly_status, 11, 12, 21) 
 
 
keep common_id person_srl_no salaried_emp_daily_wage total_wage_casual_emp casual_emp_status_day*  days_casual_emp casual_emp_daily_wage self_emp_daily_wage 

tempfile wagedata
save `wagedata'
restore 

merge 1:1 common_id person_srl_no using `wagedata', force nogen // we have a perfect merge 




/************************************************
Section 6: Overall daily wage rate and caste differences
***********************************************/

preserve
 
*** Generating the overall daily wage rate needs some kind of addition as there are some individuals who work in both casual and either self employed or salaried. Going to go through similar steps to create this measure as we converted some of the observations to missing values which inhibits addition. 

**# Salaried Individuals - Daily Wage Rate 

ge salaried_emp_daily_wage_overall = salaried_emp_daily_wage
replace salaried_emp_daily_wage_overall = 0 if missing(salaried_emp_daily_wage)


**# Casually Employed Individuals - Daily Wage Rate 

ge casual_emp_daily_wage_overall = casual_emp_daily_wage 
replace casual_emp_daily_wage_overall = 0 if missing(casual_emp_daily_wage)


**# Self Employed Individuals - Daily Wage Rate 
gen self_emp_daily_wage_overall = self_emp_daily_wage 
replace self_emp_daily_wage_overall = 0 if missing(self_emp_daily_wage)
 
*** Overall Daily Wage Rate is a summation of these values  
gen overall_daily_wage_rate = salaried_emp_daily_wage_overall + casual_emp_daily_wage_overall + self_emp_daily_wage_overall
replace overall_daily_wage_rate =. if curr_weekly_status > 51
 
keep common_id person_srl_no overall_daily_wage_rate

tempfile wagedata
save `wagedata'
restore 

merge 1:1 common_id person_srl_no using `wagedata', force nogen // we have a perfect merge 


*** Making the graph 
graph bar (mean) overall_daily_wage_rate [pweight=final_weight], ///
    over(social_group, label(angle(0))) ///
    bar(1, color(navy)) ///
    blabel(bar, format(%9.2f)) ///
    ytitle("Average Overall Daily Wage") ///
    title("Average Overall Daily Wage by Caste")

graph export "$figures/Daily_Wage_Rate_by_Caste.png", replace




/************************************************
Section 7: Gender wage gap regressions
***********************************************/

* Log Conversion of Wages 
gen log_wage = log(overall_daily_wage_rate)
la var log_wage "Log(Wages)"

* Constructing an age square term so as to allow for non-linear age effects 
gen age_square = age^2
la var age_square "Age Square" 
la var age "Age"


*** Extracting the date variable 

* Converting the Stata date
gen date = daily(string(survey_date, "%8.0f"), "YMD")
format date %td

* Extracting individual time components
gen year  = year(date)
gen month = month(date)
gen day   = day(date)

** Checking the month and year variables
tab month year

** The survey clearly shows some incosistencies with observations being recorded from the year 2006, 2012, 2015, 2016 and 2019. The PLFS survey was held from July 2017 to June 2018. So dropping these other observations 
drop if year < 2017 | year > 2018 
tab year 

** Now dropping observations from months of the year which were not sampled 
drop if (month < 7 & year == 2017) | (month > 6 & year == 2018)
tab month year 


** Now checking the consistency of the month_survey variable 
tab month month_survey

*** Clearly there are incosistencies in the month_survey variable. It is spread over more than 2 months which is problematic hence I will be using month from the date for my fixed effects. 



** Restructuring the education variable because some education groups are very small and becuase in the regression different educational levels have differential returns in wages which is captured when individual dummies are considered. 
gen education = .

replace education = 0 if education_level == 1   // Not literate
replace education = 1 if inlist(education_level,2,3,4,5)   // Literate without formal schooling + Below Primary. These groups individually are very small otherwise. 
replace education = 2 if education_level == 6   // Primary Schooling 
replace education = 3 if education_level == 7   // Middle Schooling
replace education = 4 if education_level == 8   // Secondary Schooling
replace education = 5 if education_level == 9   // Higher Secondary Schooling
replace education = 6 if education_level == 10  // Diploma 
replace education = 7 if education_level == 11  // Graduate
replace education = 8 if education_level == 12  // Postgraduate and Above 


* Fixed effects regression
eststo clear

eststo m1: reghdfe log_wage Male age age_square i.education ///
    [pweight = final_weight], ///
    absorb(district pr_nco_code month) ///
    vce(cluster district)

sum log_wage if e(sample)
estadd scalar depmean = r(mean)
estadd local districtfe "Y"
estadd local occupationfe "Y"
estadd local monthfe "Y"
estadd local education_controls "Y"

esttab m1 using "$tables/Regression_Daily_Wage_Rate_Gender.tex", ///
    replace se label b(%9.3f) se(%9.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2 depmean districtfe occupationfe monthfe education_controls, ///
        fmt(%9.0f %9.3f %9.3f) ///
        labels("Observations" "R-squared" "Mean dep. var." ///
               "District FE" "Occupation FE" "Month FE" "Education Dummies")) ///
    title("Daily Wage Rate based on Gender") ///
    mtitles("Log(Daily Wages)") ///
    alignment(c) compress nonotes keep(Male age age_square) ///
    addnotes("Standard errors in parentheses. \sym{*} \(p<0.1\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." ///
             "Clustered at the district level.")
			 
	
/************************************************
Section 8: Difference-in-differences for the gender wage gap
***********************************************/
 
 
** Making a Post Variable 
ge post = (year > 2017)
la var post "Post"


preserve 
** Keeping only individuals with a primary status code == 31 
keep if pr_status_code == 31 

** To create a treatment variable making a female dummy 
** Creating a female dummy 
ge Female = (sex == 2)
la var Female "Female"

** removing transgenders from this analysis 
replace Female =. if sex == 3 


** Creating our Interaction Ternm 
gen Female_post = Female*post 
la var Female_post "Female $\times$ Post"



* DID Regression 

eststo clear

eststo m1: reghdfe log_wage Female post Female_post age age_square i.education ///
    [pweight = final_weight], ///
    absorb(district pr_nco_code month) ///
    vce(cluster district)

sum log_wage if e(sample)
estadd scalar depmean = r(mean)
estadd local districtfe "Y"
estadd local occupationfe "Y"
estadd local monthfe "Y"
estadd local education_controls "Y"

esttab m1 using "$tables/DID_Regression_Daily_Wage_Rate_Gender.tex", ///
    replace se label b(%9.3f) se(%9.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2 depmean districtfe occupationfe monthfe education_controls, ///
        fmt(%9.0f %9.3f %9.3f) ///
        labels("Observations" "R-squared" "Mean dep. var." ///
               "District FE" "Occupation FE" "Month FE" "Education Dummies")) ///
    title("Impact of the Treatment on the Gender Gap in Daily Wages") ///
    mtitles("Log(Daily Wages)") ///
    alignment(c) compress nonotes keep(Female post Female_post age age_square) ///
    addnotes("Standard errors in parentheses. \sym{*} \(p<0.1\), \sym{**} \(p<0.05\), \sym{***} \(p<0.01\)." ///
             "Clustered at the district level.")

restore 

log close 
































