clear all
cd "/home/cam/Documents/grad_school/2026_fall/950_COMP_SOC/congressional_immigration_metaphors"
use "cleaned_final.dta"

set scheme s1color
graph set window fontface "Liberation Serif"

recode party (2=0) (5=1) (1=2) (3=2) (4=2)
label define part 0 "Democrat" 1 "Republican" 2 "Independent"
label values party part

gen enemy_dum = .
gen water_dum = .
gen obj_dum = .
gen weight_dum = .
gen guest_dum = .
gen animal_dum = .
gen none_dum = .

replace enemy_dum = 0 if !missing(llm_label)
replace water_dum = 0 if !missing(llm_label)
replace obj_dum = 0 if !missing(llm_label)
replace weight_dum = 0 if !missing(llm_label)
replace guest_dum = 0 if !missing(llm_label)
replace animal_dum = 0 if !missing(llm_label)
replace none_dum = 0 if !missing(llm_label)

replace enemy_dum = 1 if llm_label == 2
replace water_dum = 1 if llm_label == 6
replace obj_dum = 1 if llm_label == 5
replace weight_dum = 1 if llm_label == 7
replace guest_dum = 1 if llm_label == 3
replace animal_dum = 1 if llm_label == 1
replace none_dum = 1 if llm_label == 4

label variable animal_dum "Animals"
label variable enemy_dum "Enemies"
label variable guest_dum "Guests"
label variable obj_dum "Obj/Comm"
label variable water_dum "Water"
label variable weight_dum "Weights"
label variable none_dum "None"

gen metaphor_used = none_dum
recode metaphor_used (1=0) (0=1)

gen year_67 = Year - 1967


label variable year_67 "Years since 1967"
label variable party "Republican"

label define llm 1 "Animal" 2 "Enemy" 3 "Guest" 4 "None" 5 "Object/Commodity" 6 "Water" 7 "Weight"
label values llm_label llm

eststo m_enemy: logit enemy_dum c.year_67##party if party<2, vce(cluster speech_id)
margins, at(year_67 = (0(5)45) party = (0 1))
marginsplot, scheme(tab1) title("") ///
	ytitle("Predicted Probability") ///
	xtitle("Year") ///
	yscale(range(0 .05)) ylabel(0(.01).05) ///
	xlabel(0 "1967" 10 "1977" 20 "1987" 30 "1997" 40 "2007") ///
	plot1opts(lcolor(blue) mcolor(blue)) ///
	plot2opts(lcolor(red)  mcolor(red)) ///
	recast(line) recastci(rarea) ///
	ci1opts(fcolor(blue%30) lwidth(none)) ///
	ci2opts(fcolor(red%30)  lwidth(none)) ///
	ysize(7) xsize(7) ///
	subtitle("Migrants are enemies", size(small)) ///
	name(g1, replace)
graph export "graphics/enemies.png", name(g1) replace
eststo m_water: logit water_dum c.year_67##party if party<2, vce(cluster speech_id)
margins, at(year_67 = (0(5)45) party = (0 1))
marginsplot, scheme(tab1) title("") ///
	ytitle("Predicted Probability") ///
	xtitle("Year") ///
	yscale(range(0 .05)) ylabel(0(.01).05) ///
	xlabel(0 "1967" 10 "1977" 20 "1987" 30 "1997" 40 "2007") ///
	plot1opts(lcolor(blue) mcolor(blue)) ///
	plot2opts(lcolor(red)  mcolor(red)) ///
	recast(line) recastci(rarea) ///
	ci1opts(fcolor(blue%30) lwidth(none)) ///
	ci2opts(fcolor(red%30)  lwidth(none)) ///
	ysize(7) xsize(7) ///
	subtitle("Migrants are water", size(small)) ///
	name(g2, replace)
graph export "graphics/water.png", name(g2) replace
eststo m_obj: logit obj_dum c.year_67##party if party<2, vce(cluster speech_id)
margins, at(year_67 = (0(5)45) party = (0 1))
marginsplot, scheme(tab1) title("") ///
	ytitle("Predicted Probability") ///
	xtitle("Year") ///
	yscale(range(0 .05)) ylabel(0(.01).05) ///
	xlabel(0 "1967" 10 "1977" 20 "1987" 30 "1997" 40 "2007") ///
	plot1opts(lcolor(blue) mcolor(blue)) ///
	plot2opts(lcolor(red)  mcolor(red)) ///
	recast(line) recastci(rarea) ///
	ci1opts(fcolor(blue%30) lwidth(none)) ///
	ci2opts(fcolor(red%30)  lwidth(none)) ///
	ysize(7) xsize(7) ///
	subtitle("Migrants are objects/commodities", size(small)) ///
	name(g3, replace)
graph export "graphics/obj_com.png", name(g3) replace
	
graph combine g3 g1 g2, name(time_use, replace) cols(2) xsize(14) ysize(14)
graph export "graphics/time_use.png", name(time_use) replace

esttab m_enemy m_water m_obj using "graphics/reg_table.tex", replace ///
	eform se star(* 0.05 ** 0.01 *** 0.001)  label nobaselevels ///
	keep(year_67 1.party 1.party#c.year_67 _cons)  eqlabels(none) ///
	order(1.party year_67 1.party#c.year_67 _cons) ///
	coeflabels(1.party "Republican" year_67 "Years since 1967" ///
		1.party#c.year_67 "Republican X Years since 1967" _cons "Constant") ///
	mtitles("Enemies" "Water" "Obj/Comm") ///
	title("Logit regression predicting metaphor use (Migrants are ...)") ///
	addnotes("Odds ratios from logistic regressions") nonumbers booktabs


graph bar (sum) animal_dum enemy_dum guest_dum obj_dum water_dum weight_dum, ///
	ascategory ///
	yvaroptions(relabel(1 "Animals" 2 "Enemies" 3 "Guests" ///
	                    4 "Obj/Comm" 5 "Water" 6 "Weights")) ///
	ytitle("Metaphor Count") ///
	bar(1, color("navy"))
graph save "graphics/sum_graph.png", replace

gen rep = .
gen dem = .
gen ind = .
replace rep = 0 if !missing(party)
replace dem = 0 if !missing(party)
replace ind = 0 if !missing(party)
replace rep = 1 if party == 1
replace dem = 1 if party == 0
replace ind = 1 if party == 2

local j_rows=10
local k_columns=2

mat m = J(`j_rows',`k_columns',.)
local y=1

// Generate matrix of summary statistics fromt he pre-specified list of variables

foreach var of varlist rep dem ind ///
		animal_dum enemy_dum guest_dum obj_dum water_dum weight_dum none_dum{
    sum `var', d
    mat m[`y',1] = round(r(mean) * 100,.01)
    sum `var', d
    mat m[`y',2] = round(r(sum),.01)
    local y=`y'+1
}

mat colnames m = "Proportion" "Count" 
mat rownames m = "Republican" "Democrat" "Independent" "- Animals" "- Enemies" "- Guests" "- Obj/Comm" ///
		"- Water" "- Weights" "- None"
esttab matrix(m) using "graphics/summarystats.tex", ///
	    title("Summary Statistics") ///
	    refcat("- Animals" "Migrants are ...", nolabel) ///
	    addnote("N = 56,828" ///
	    "Source: Congressional Record") nomtitles booktabs replace
	
eststo clear	
levelsof party, local(parties)

foreach p of local parties {
    quietly estpost summarize animal_dum enemy_dum guest_dum obj_dum ///
        water_dum weight_dum none_dum if party == `p'
    matrix pct = e(mean) * 100
    estadd matrix pct = pct
    eststo party`p'
}

esttab using "graphics/byparty.tex", replace cells("sum(fmt(0)) pct(fmt(2))") ///
    collabels("Count" "Percent") ///
    label nodepvar nonumbers ///
    mtitles("Democrat" "Republican" "Independent") booktabs ///
    addnote("Source: Congressional Record") ///
    title("Metaphor use by party")

eststo clear
	    
	    

gen y_frame = round(Year, 2)
preserve
collapse (count) count = metaphor_used, by(y_frame)
label var count "Count"

twoway line count y_frame, ///
    xlabel(, format(%9.0f)) ///
    ytitle("Number of Observations") ///
    xtitle("Year") lcolor("navy") title("Sentence Counts") name(sent, replace)
restore

preserve
collapse (mean) prop = metaphor_used, by(y_frame)
label var prop "Proportion"

twoway line prop y_frame, ///
    xlabel(, format(%9.0f)) ///
    ytitle("Proportion") ///
    xtitle("Year") lcolor("navy") title("Proportion of sentences containing metaphor") ///
    name(propo, replace)
restore

graph combine sent propo, name(time_sum, replace) xsize(11) ysize(6)
graph export "graphics/time_sum.png", name(time_sum) replace


//////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////
///////////////////////////////////Margins Commands///////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////
//////////////////////////////////////////////////////////////////////////////////////////

logit water_dum c.year_67##party if party<2, vce(cluster speech_id)
margins, dydx(year_67) over(party)

logit enemy_dum c.year_67##party if party<2, vce(cluster speech_id)
margins, dydx(year_67) over(party)
logit enemy_dum c.year_67##party if party<2, vce(cluster speech_id)
margins, at(year_67 = (0 40) party = (1))

logit obj_dum c.year_67##party if party<2, vce(cluster speech_id)
margins, dydx(year_67) over(party)
