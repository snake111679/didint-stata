## didint for Stata v1.0.1

Chengsheng DONG's independent Stata/Mata port of [Xiang Ao's didint for R](https://xiangao.github.io/didint/) implements Ruonan Xu's doubly robust estimators for [two-period designs](https://doi.org/10.1016/j.jeconom.2026.106304) and [dynamic and staggered adoption](https://doi.org/10.1257/pandp.20261108).

- Estimate direct effects at a specified exposure level and export influence functions.
- Compute cell-level Bartlett spatial standard errors with spherical or projected distances. Aggregates use unit-aligned influence functions with independence across units.
- Version 1.0.1 aligns the spherical radius with conleyreg 0.1.9 and adds the `planar` option for longitude and latitude.
- Requires Stata 18 or later. Verified with Stata/MP 19.

### Install this release

```stata
net install didint, from("https://raw.githubusercontent.com/snake111679/didint-stata/v1.0.1/") replace
help didint
```

See the [README](https://github.com/snake111679/didint-stata#citation) for method and software citations. Licensed under MIT.
