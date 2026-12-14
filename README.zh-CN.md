# didint for Stata 中文说明

Chengsheng DONG 根据 [Xiang Ao 的 R 包 didint 0.0.1](https://xiangao.github.io/didint/) 及其[原始源码](https://github.com/xiangao/didint/tree/7c411f4b21a24cc7b920708eb1b0a958c78a68b5) 独立移植了这个 Stata/Mata 版本。程序实现 Ruonan Xu 的[两期双重稳健估计方法](https://doi.org/10.1016/j.jeconom.2026.106304)和[动态、分批处理估计方法](https://doi.org/10.1257/pandp.20261108)，用于估计邻居处理暴露水平给定时的直接处理效应。

适用于 Stata 18 及以上版本，已用 Stata/MP 19 验证。详见[完整引用](README.md#citation)、[BibTeX](references.bib) 和 [MIT 许可](LICENSE)。

## 从 GitHub 安装

在 Stata 中运行以下命令安装主分支版本。

    net install didint, from("https://raw.githubusercontent.com/snake111679/didint-stata/main/")
    help didint

## 数据结构和估计方法

| 设计 | 数据格式 | 比较方式 |
|---|---|---|
| 两期 | 宽表，每个单位一行 | 处理后与处理前的结果之差 |
| 共同处理时点的动态估计 | 宽表，每个处理后时期一列 | 各期与共同基期比较 |
| 分批处理 | 长表，每个单位每期一行 | 各批次与当期尚未处理的单位比较 |

需预先定义暴露变量。长表中首次处理时间在单位内保持固定，从未处理的单位用数值缺失值表示。默认基期为最早处理时间的前一期。不同暴露水平下直接效应的差值不能自动解释为溢出效应。

## 空间标准误（1.0.1）

按 conleyreg 0.1.9 的 Bartlett 核计算。原 R 包仅对单期或各批次各期使用空间标准误，动态和分批汇总仍按单位对齐影响函数并计算独立单位标准误。

| Stata 选项 | 输入与单位 | 对应计算 |
|---|---|---|
| coords(lon lat) cutoff(#) | 经度、纬度，阈值单位为公里 | R spherical，地球半径 6371.01 公里 |
| coords(lon lat) cutoff(#) planar | 经度、纬度，阈值单位为公里 | R didint 的 euclidean 经 conleyreg 自动投影，sf 默认开启 s2 |
| coords(x y) cutoff(#) euclidean | 已投影坐标，阈值与坐标同单位 | 直接计算平面欧氏距离 |

planar 以各单元筛选后样本外接矩形的球面质心为中心做等距方位投影。离中心较远时点对距离可能失真，跨日期变更线、经度跨度达到 180 度或跨大区域的样本建议用球面模式。参考 https://cran.r-project.org/package=conleyreg 。

## 返回结果

- 返回结果使用 r() 矩阵，请在下一条覆盖 r() 的命令前保存。influence(phi) 可保留各单元影响函数。没有导出 R 的 glm 和 lm 模型对象。空间标准误按行计算距离，计算时间随单元样本量的平方增长。
