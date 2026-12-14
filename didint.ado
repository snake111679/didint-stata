*! didint 1.0.1   Stata implementation of Xiang Ao's didint 0.0.1
program define didint, rclass sortpreserve
    version 18
    syntax varlist(numeric) [if] [in], Exposure(varname numeric) G(real) ///
        [Covariates(varlist numeric) PRE(varname numeric) Treat(varname numeric) ///
         ID(varname) Time(varname numeric) Cohort(varname numeric) ///
         BASEline(numlist integer min=1 max=1) COHORTS(numlist integer) TIMES(numlist integer) ///
         EVENTtime(numlist integer) TRIM(real 0) Level(cilevel) ///
         COORDS(varlist numeric min=2 max=2) CUTOff(real 0) EUCLidean PLANar NOAGGregate INFluence(name)]
    if "`planar'"!="" & ("`euclidean'"!="" | "`coords'"=="") {
        di as err "planar requires coords(lon lat) and cannot be combined with euclidean."
        exit 198
    }
    marksample use, novarlist
    quietly count if `use'
    if !r(N) error 2000
    if missing(`g') | !inrange(`trim',0,.5) | `trim'==.5 | `cutoff'<0 | missing(`cutoff') | ///
        (("`coords'"!="") != (`cutoff'>0)) | ("`euclidean'"!="" & "`coords'"=="") {
        di as err "Check g(), 0 <= trim < .5, and paired coords() and positive cutoff()."
        exit 198
    }
    local k : word count `varlist'
    tempvar unit
    if "`cohort'"!="" {
        if `k'!=1 | "`id'"=="" | "`time'"=="" | "`pre'`treat'`eventtime'"!="" {
            di as err "Panel syntax requires one outcome, id(), time() and cohort()."
            exit 198
        }
        local mode staggered
        quietly egen long `unit'=group(`id') if `use'
        capture bysort `unit' `time': assert _N==1 & !missing(`unit',`time') if `use'
        if _rc {
            di as err "Require nonmissing unique id-time keys."
            exit 459
        }
        sort `unit' `time'
        by `unit': assert `cohort'==`cohort'[1] if `use'
        assert `time'==floor(`time') & (missing(`cohort') | `cohort'==floor(`cohort')) if `use'
        quietly summarize `cohort' if `use', meanonly
        if r(N)==0 error 2000
        if "`baseline'"=="" local baseline=r(min)-1
        if `baseline'>=r(min) {
            di as err "baseline() must precede the earliest cohort."
            exit 198
        }
        quietly count if `use' & `time'==`baseline'
        if !r(N) {
            di as err "No observations at baseline `baseline'."
            exit 2000
        }
    }
    else {
        if "`pre'"=="" | "`treat'"=="" | "`id'`time'`baseline'`times'`cohorts'"!="" {
            di as err "Wide syntax requires pre() and treat()."
            exit 198
        }
        assert inlist(`treat',0,1) if `use'
        local mode=cond(`k'==1,"2x2","dynamic")
        if "`eventtime'"!="" & `k'!=`: word count `eventtime'' error 198
        quietly gen long `unit'=sum(`use')
    }
    tempname cells overall events groups
    mata: _di_run()
    matrix colnames `cells'=cohort time event estimate se lo hi N N_g dropped treated control
    di as txt "didint (`mode')   g = `g'   `level'% CI"
    if "`coords'"!="" di as txt "Bartlett spatial SEs per cell. Multi-cell summaries use IID joint influence functions."
    matrix list `cells', format(%10.5g) noheader
    return matrix cells=`cells'
    if "`noaggregate'"=="" {
        matrix colnames `overall'=estimate se lo hi cells
        di as txt "Overall average"
        matrix list `overall', noheader
        return matrix overall=`overall'
        if "`mode'"=="staggered" {
            matrix colnames `events'=event estimate se lo hi cells
            matrix colnames `groups'=cohort estimate se lo hi cells
            di as txt "By event time"
            matrix list `events', noheader
            return matrix event=`events'
            return matrix cohort=`groups'
        }
    }
    if "`mode'"=="staggered" return scalar baseline=`baseline'
    return local mode "`mode'"
    return scalar g=`g'
    return scalar level=`level'
end

version 18
mata:
// Binomial IRLS using glm.fit's initial means and deviance criterion.
real colvector _di_prob(real matrix X, real colvector y, real matrix allX)
{
    p=(y:+.5)/2
    eta=ln(p:/(1:-p))
    old=-2*sum(ln(y:*p+(1:-y):*(1:-p)))
    for (j=1;j<=25;j++) {
        w=sqrt(p:*(1:-p))
        b=qrsolve(X:*w,eta:*w+(y-p):/w)
        eta=X*b
        p=rowmax((J(rows(y),1,epsilon(1)),rowmin((invlogit(eta),J(rows(y),1,1-epsilon(1))))))
        dev=-2*sum(ln(y:*p+(1:-y):*(1:-p)))
        if (abs(old-dev)/(.1+abs(dev))<1e-8) break
        old=dev
    }
    if (j>25 | max(abs(eta))>33) printf("{txt}Warning: extreme or nonconverged logit; check overlap.\n")
    n=rows(allX)
    return(rowmax((J(n,1,epsilon(1)),rowmin((invlogit(allX*b),J(n,1,1-epsilon(1)))))))
}

// Spherical centroid of the bounding polygon (sf with s2 enabled).
// Rotate longitudes around their midpoint before summing edge normals.
real rowvector _di_center(real matrix xy)
{
    lo=colmin(xy)
    hi=colmax(xy)
    mid=(lo+hi)/2
    d=(hi[1]-lo[1])/2
    if (d>=pi()/2) _error(3498,"Use spherical distances for wide or dateline-crossing samples")
    if (!d | lo[2]==hi[2]) return(mid)
    lon=(-d\d\d\-d\-d)
    lat=(lo[2]\lo[2]\hi[2]\hi[2]\lo[2])
    P=(cos(lat):*cos(lon),cos(lat):*sin(lon),sin(lat))
    v=J(1,3,0)
    for (j=1;j<=4;j++) {
        a=P[j,]
        b=P[j+1,]
        u=(a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1])
        s=sqrt(u*u')
        if (s>0) v=v+u*(2*atan(s/(1+a*b'))/s)
    }
    if (v[1]<=0) return(mid)
    return((mid[1],atan(v[3]/v[1])))
}

// Azimuthal equidistant projection in km via Vincenty's inverse on WGS84.
real matrix _di_project(real matrix xy)
{
    origin=_di_center(xy)
    f=1/298.257223563
    b=6378.137*(1-f)
    U=atan((1-f)*tan(origin[2]))
    s1=sin(U)
    c1=cos(U)
    out=J(rows(xy),2,0)
    for (i=1;i<=rows(xy);i++) {
        U=atan((1-f)*tan(xy[i,2]))
        s2=sin(U)
        c2=cos(U)
        L=xy[i,1]-origin[1]
        lam=L
        for (j=1;j<=100;j++) {
            x=c2*sin(lam)
            y=c1*s2-s1*c2*cos(lam)
            s=sqrt(x*x+y*y)
            if (s==0) break
            c=s1*s2+c1*c2*cos(lam)
            sigma=2*atan(s/(1+c))
            sa=c1*x/s
            ca2=max((0,1-sa^2))
            m=(ca2<1e-16 ? 0 : c-2*s1*s2/ca2)
            k=f*ca2*(4+f*(4-3*ca2))/16
            next=L+(1-k)*f*sa*(sigma+k*s*(m+k*c*(2*m^2-1)))
            if (abs(next-lam)<1e-14) break
            lam=next
        }
        if (j>100) _error(3498,"Projection failed to converge")
        if (!s) continue
        u=ca2*((1-f)^(-2)-1)
        A=1+u/16384*(4096+u*(-768+u*(320-175*u)))
        B=u/1024*(256+u*(-128+u*(74-47*u)))
        ds=B*s*(m+B/4*(c*(2*m^2-1)-B/6*m*(4*s^2-3)*(4*m^2-3)))
        out[i,]=(x,y)*(b*A*(sigma-ds)/s)
    }
    return(out)
}

// Rowwise distances keep working memory linear in the number of units.
real scalar _di_hac(real vector h,real matrix xy,real scalar cutoff,real scalar planar)
{
    if (!cutoff) return(sqrt(cross(h,h)))
    if (!planar) {
        if (max(abs(xy[,1]))>180 | max(abs(xy[,2]))>90) _error(3498,"Check longitude and latitude")
        xy=xy*pi()/180
        if (st_local("planar")!="") {
            xy=_di_project(xy)
            planar=1
        }
    }
    v=0
    for (i=1;i<=rows(h);i++) {
        dx=xy[,1]:-xy[i,1]
        dy=xy[,2]:-xy[i,2]
        if (planar) d=sqrt(dx:^2+dy:^2)
        else {
            a=sin(dy/2):^2+cos(xy[,2]):*cos(xy[i,2]):*sin(dx/2):^2
            d=12742.02*asin(sqrt(rowmin((a,J(rows(h),1,1)))))
        }
        v=v+h[i]*cross(h,(d:<cutoff):*(1:-d/cutoff))
    }
    if (v<0) _error(3498,"Negative spatial variance")
    return(sqrt(v))
}

real rowvector _di_cell(real matrix Z,real vector W,real vector I,real vector Y,
    real matrix xy,real vector ids,real vector H,real scalar z)
{
    n=rows(W)
    if (hasmissing((Z,W,I,Y,xy))) _error(3498,"Missing input in estimation cell")
    if (!sum(W:*I) | !sum((1:-W):*I)) return(J(1,0,.))
    X=(J(n,1,1),Z)
    p=_di_prob(X,W,X)
    a=_di_prob(select(X,W),select(I,W),X)
    b=_di_prob(select(X,(1:-W)),select(I,(1:-W)),X)
    tr=strtoreal(st_local("trim"))
    keep=(rowmin((p,a,b)):>tr):&(rowmax((p,a,b)):<1-tr)
    u=keep:*W:*I
    v=keep:*(1:-W):*I
    if (!sum(u) | !sum(v)) return(J(1,0,.))
    if (rank(select(X,u))<cols(X) | rank(select(X,v))<cols(X)) {
        printf("{txt}Warning: rank-deficient outcome fit; inspect support.\n")
    }
    m1=X*qrsolve(select(X,u),select(Y,u))
    m0=X*qrsolve(select(X,v),select(Y,v))
    psi=select(m1-m0+u:*(Y-m1):/(p:*a)-v:*(Y-m0):/((1:-p):*b),keep)
    N=rows(psi)
    est=mean(psi)
    h=(psi:-est)/N
    H[select(ids,keep)]=h
    se=_di_hac(h,select(xy,keep),strtoreal(st_local("cutoff")),st_local("euclidean")!="")
    if (hasmissing((est,se))) _error(3498,"Unstable fit")
    return((est,se,est-z*se,est+z*se,N,sum(keep:*I),n-N,sum(keep:*W),N-sum(keep:*W)))
}

real rowvector _di_avg(real matrix A,real matrix H,real colvector idx,real scalar z)
{
    weights=A[idx,8]/sum(A[idx,8])
    val=weights'*A[idx,4]
    h=H[,idx]*weights
    se=sqrt(cross(h,h))
    return((val,se,val-z*se,val+z*se,rows(idx)))
}

void _di_run()
{
    use=st_local("use")
    ids=st_data(.,st_local("unit"),use)
    N=max(ids)
    n=rows(ids)
    y=st_data(.,tokens(st_local("varlist")),use)
    E=st_data(.,st_local("exposure"),use)
    I=E:==strtoreal(st_local("g"))
    I=0:*E + I
    X=J(n,0,.)
    if (st_local("covariates")!="") X=st_data(.,tokens(st_local("covariates")),use)
    xy=J(n,1,0)
    if (st_local("coords")!="") xy=st_data(.,tokens(st_local("coords")),use)
    z=invnormal(.5+strtoreal(st_local("level"))/200)
    A=J(0,12,.)
    H=J(N,0,.)
    panel=st_local("mode")=="staggered"
    if (panel) {
        T=st_data(.,st_local("time"),use)
        C=st_data(.,st_local("cohort"),use)
        pre=strtoreal(st_local("baseline"))
        B=J(N,1,.)
        q=selectindex(T:==pre)
        if (hasmissing(y[q])) _error(3498,"Missing outcome at baseline")
        B[ids[q]]=y[q]
        cs=uniqrows(select(C,C:<.))
        ts=uniqrows(T)
        if (st_local("cohorts")!="") cs=strtoreal(tokens(st_local("cohorts")))'
        if (st_local("times")!="") ts=strtoreal(tokens(st_local("times")))'
        for (i=1;i<=rows(cs);i++) {
            c=cs[i]
            for (j=1;j<=rows(ts);j++) {
                t=ts[j]
                if (t<c) continue
                q=selectindex((T:==t):&((C:==c):|(C:>t)) :& (B[ids]:<.))
                if (!rows(q)) continue
                h=J(N,1,.)
                r=_di_cell(X[q,],C[q]:==c,I[q],y[q]-B[ids[q]],xy[q,],ids[q],h,z)
                if (!cols(r)) {
                    printf("{txt}Skipped cohort %g time %g: insufficient overlap at g before/after trim.\n",c,t)
                    continue
                }
                A=A\(c,t,t-c,r)
                H=(H,h)
            }
        }
    }
    else {
        W=st_data(.,st_local("treat"),use)
        B=st_data(.,st_local("pre"),use)
        et=0..(cols(y)-1)
        if (st_local("eventtime")!="") et=strtoreal(tokens(st_local("eventtime")))
        for (j=1;j<=cols(y);j++) {
            h=J(N,1,.)
            r=_di_cell(X,W,I,y[,j]-B,xy,ids,h,z)
            if (!cols(r)) _error(3498,"No support for g in both arms before/after trim")
            A=A\(.,.,et[j],r)
            H=(H,h)
        }
    }
    if (!rows(A)) _error(3498,"No estimable cohort-time cell")
    st_matrix(st_local("cells"),A)
    // Export raw centered signals in cell order. In panels only use the cell's post row.
    if (st_local("influence")!="") {
        names=J(1,cols(H),"")
        for (j=1;j<=cols(H);j++) names[j]=st_local("influence")+strofreal(j)
        vars=st_addvar("double",names)
        obs=selectindex(st_data(.,use))
        for (j=1;j<=cols(H);j++) {
            if (panel) q=selectindex(T:==A[j,2])
            else q=1::n
            st_store(obs[q],vars[j],H[ids[q],j]*A[j,8])
        }
    }
    H=editmissing(H,0)
    if (st_local("noaggregate")!="") return
    avg=_di_avg(A,H,1::rows(A),z)
    if (st_local("mode")=="2x2") avg[1..4]=A[1,4..7]
    st_matrix(st_local("overall"),avg)
    if (panel) {
        for (j=1;j<=3;j=j+2) {
            lev=uniqrows(A[,j])
            tab=J(0,6,.)
            for (i=1;i<=rows(lev);i++) {
                idx=selectindex(A[,j]:==lev[i])
                tab=tab\(lev[i],_di_avg(A,H,idx,z))
            }
            st_matrix(st_local(j==1 ? "groups" : "events"),tab)
        }
    }
}
end

