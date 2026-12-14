version 18
clear all
capture confirm file "didint.ado"
if _rc error 601
adopath ++ "."
import delimited tests/wide.csv, clear asdouble
local options pre(y0) treat(w) exposure(g) covariates(x z) trim(.12)
didint y1, `options' g(1) influence(phi)
matrix A=r(cells)
quietly summarize phi1
assert abs(r(mean))<1e-10 & r(N)==A[1,8]
matrix test=A[1,4..5]
didint y1 y2, `options' g(0) eventtime(0 1)
matrix B=r(cells)
matrix D=r(overall)
matrix test=test\B[1..2,4..5]\D[1,1..2]
didint y1, `options' g(1) coords(lon lat) cutoff(2) euclidean
matrix P=r(cells)
didint y1, `options' g(1) coords(lon lat) cutoff(200)
matrix S=r(cells)
didint y1, `options' g(1) coords(lon lat) cutoff(200) planar
matrix T=r(cells)
didint y1, `options' g(1) coords(lon lat) cutoff(2) planar
matrix U=r(cells)
import delimited tests/long.csv, clear asdouble case(preserve)
didint y, id(id) time(t) cohort(cc) exposure(G) g(1) covariates(x z) trim(.12) influence(psi)
matrix A=r(cells)
matrix B=r(overall)
matrix E=r(event)
matrix F=r(cohort)
forvalues j=1/5 {
    quietly summarize psi`j'
    assert abs(r(mean))<1e-10 & r(N)==A[`j',8]
    assert t==A[`j',2] if !missing(psi`j')
}
matrix test=test\A[1..5,4..5]\B[1,1..2]\E[1..3,2..3]\F[1..2,2..3]\P[1,4..5]\S[1,4..5]\T[1,4..5]\U[1,4..5]
didint y if t<=3, id(id) time(t) cohort(cc) exposure(G) g(1) cohorts(2) times(2 3) baseline(1) noaggregate
matrix A=r(cells)
assert rowsof(A)==2
import delimited tests/expected.csv, clear asdouble
svmat double test
assert _N==19
gen double delta=max(abs(test1-estimate),abs(test2-se))
list se test2 delta in 16/19, noobs
assert !missing(test1,test2,estimate,se) & delta<1e-9
summarize delta
display "All 19 comparisons passed"


