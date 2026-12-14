* Illustration on the supplied Xu data. Different specification from Figure 1.
version 18
clear all
capture confirm file "didint.ado"
if _rc error 601
adopath ++ "."
import delimited using "../247726-V1/data/deforest_pp.dat", delimiters(tab) varnames(1) case(lower) asdouble clear
keep if year>=2007
gen byte exposed=0
forvalues t=2008/2011 {
    replace exposed=g_`t' if year==`t'
}
* Fixed pre-policy covariates; use a parsimonious model for the 34 treated units.
bysort muni_id (year): gen double baseforest=ln(1+forested[1])
by muni_id: gen double bases=s[1]
foreach g in 0 1 {
    didint s, id(muni_id) time(year) cohort(enter) cohorts(2008) ///
        exposure(exposed) g(`g') covariates(baseforest bases) ///
        baseline(2007) times(2008/2011) trim(.01) coords(longitude latitude) cutoff(400)
    matrix R`g'=r(cells)
    matrix A`g'=r(overall)
}
clear
matrix allcells=R0\R1
svmat double allcells, names(col)
gen byte exposure=_n>rowsof(R0)
export delimited using brazil.csv, replace
gen double pos=time+cond(exposure,-.07,.07)
twoway (rcap lo hi pos if exposure, lc(navy)) ///
       (scatter estimate pos if exposure, mc(navy) ms(O)) ///
       (rcap lo hi pos if !exposure, lc(dkorange)) ///
       (scatter estimate pos if !exposure, mc(dkorange) ms(D)), ///
       xlabel(2008(1)2011) xtitle("Year") ytitle("Direct effect on deforestation share") ///
       legend(order(2 "High exposure" 4 "Low exposure") rows(1) pos(6)) ///
       yline(0,lc(gs8) lp(dash)) note("2008 cohort, 2007 baseline. 95% spatial CIs, Bartlett cutoff 400 km.")
graph export brazil.png, width(2000) replace

