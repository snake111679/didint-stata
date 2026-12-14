# didint for Stata

**Difference-in-differences with spatial interference** · [中文说明](README.zh-CN.md) · [Citation](#citation) · [BibTeX](references.bib)

Chengsheng DONG developed this independent Stata/Mata port of [Xiang Ao’s didint R package](https://xiangao.github.io/didint/) 0.0.1, based on [the original source code](https://github.com/xiangao/didint/tree/7c411f4b21a24cc7b920708eb1b0a958c78a68b5). It implements Ruonan Xu’s doubly robust estimators for [two-period designs](https://doi.org/10.1016/j.jeconom.2026.106304) and [dynamic and staggered adoption](https://doi.org/10.1257/pandp.20261108). The estimand is the direct effect of treatment at a specified level of exposure to neighboring units’ treatment.

## Install

Requires Stata 18 or later. Tested with Stata/MP 19. No R, MATLAB or external ado packages are required.

```stata
net install didint, from("https://raw.githubusercontent.com/snake111679/didint-stata/main/")
which didint
help didint
```

To update, add `replace` after `from(...)`. For a pinned installation after the release is published, substitute `v1.0.1` for `main`.

## Supported designs

| Design | Data | Comparison |
|---|---|---|
| Two periods | One row per unit, binary treatment | Post minus pre |
| Common adoption | Wide, one outcome per post period | Each post period minus the same pre period |
| Staggered adoption | One row per unit and period, fixed first-treatment date | Each cohort versus units still untreated at the evaluation date |

Supply the exposure variable in advance. In long data, code never-treated units with numeric missing values (`.`) and use time-invariant baseline covariates. The default baseline is one period before the earliest cohort. The difference between two exposure-specific direct effects does not by itself identify a spillover effect.

## Estimation and inference

- `trim(p)` keeps units whose treatment propensity and both group-specific exposure probabilities all lie strictly between `p` and `1-p`. Outcome-change models are fitted separately in the two arms at the target exposure.
- `coords(lon lat) cutoff(#)` uses Bartlett weights and spherical distances in kilometres. Add `planar` to project geographic coordinates as in the R package's Euclidean option. With already projected coordinates use `coords(x y) cutoff(#) euclidean` in the input units.
- Spatial standard errors apply to individual cells. As in the upstream implementation, summaries align influence functions by unit and assume independence across units. Common-adoption averages give each period equal weight. Staggered summaries weight cells by retained sample size.
- Save `r(cells)` and `r(overall)` before running another command that overwrites returned results. Staggered designs also return `r(event)` and `r(cohort)`. Use `influence(phi)` to save centered influence functions in cell order.

## Citation

Please cite the software you used and the methodological paper for your design. [Download BibTeX entries](references.bib) or use GitHub's **Cite this repository** for the Stata package.

> DONG, Chengsheng (2026). *didint for Stata: Difference-in-Differences with Spatial Interference* (version 1.0.1) [Computer software]. [GitHub](https://github.com/snake111679/didint-stata).

**Original implementation**  
Ao, Xiang. [*didint: Difference-in-Differences with Spatial Interference*](https://xiangao.github.io/didint/). R package 0.0.1.

**Methods**

- Two periods — Xu, Ruonan (2026). [Difference-in-differences with interference](https://doi.org/10.1016/j.jeconom.2026.106304). *Journal of Econometrics*, article 106304. [Earlier working paper](https://arxiv.org/abs/2306.12003).
- Dynamic and staggered designs — Xu, Ruonan (2026). [Dynamic Difference-in-Differences with Interference](https://doi.org/10.1257/pandp.20261108). *AEA Papers and Proceedings*, 116, 58–63.
- Spatial inference — Conley, Timothy G. (1999). [GMM estimation with cross sectional dependence](https://doi.org/10.1016/S0304-4076(98)00084-0). *Journal of Econometrics*, 92(1), 1–45. Numerical checks use Christian Düben's [conleyreg](https://doi.org/10.32614/CRAN.package.conleyreg) 0.1.9.

## License

[MIT](LICENSE). Original R package by Xiang Ao. Stata implementation by Chengsheng DONG.
