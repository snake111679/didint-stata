## didint for Stata v1.0.1

Chengsheng DONG's Stata/Mata port of [Xiang Ao's R package](https://xiangao.github.io/didint/) implements Ruonan Xu's doubly robust estimators for two-period, common-adoption dynamic and staggered-adoption designs.

- Estimate direct effects at a specified exposure level and export influence functions.
- Compute cell-level Bartlett spatial standard errors with spherical or projected distances. Aggregates use unit-aligned influence functions with independence across units.
- Version 1.0.1 aligns the spherical radius with conleyreg 0.1.9 and adds the `planar` option for longitude and latitude.
- Includes simulated data and 19 numerical checks run with Stata/MP 19. Requires Stata 18 or later.

### Install this release

```stata
net install didint, from("https://raw.githubusercontent.com/snake111679/didint-stata/v1.0.1/") replace
help didint
```

See the [README](https://github.com/snake111679/didint-stata#citation) for method and software citations. Licensed under MIT.
