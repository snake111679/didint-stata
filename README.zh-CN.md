# didint for Stata 中文说明

Stata 移植与维护由 Chengsheng DONG 负责。详见[英文说明及完整引用](README.md#citation)和 [BibTeX](references.bib)。

依据 [Xiang Ao 的 didint](https://xiangao.github.io/didint/) 0.0.1 编写的非官方 Stata / Mata 移植。对照[源码快照](https://github.com/xiangao/didint/tree/7c411f4b21a24cc7b920708eb1b0a958c78a68b5)，MIT 许可。适用于 Stata 18 或更新版本，实测 Stata/MP 19。运行命令不需要 R、MATLAB 或外部 ado。

## 从 GitHub 安装

在 Stata 中运行以下命令安装主分支版本。

    net install didint, from("https://raw.githubusercontent.com/snake111679/didint-stata/main/")
    help didint

## 快速使用

下载并解压后，将示例目录改为项目实际路径。请先 cd 到该目录再运行示例和测试。

    adopath ++ "D:/projects/didint-stata"
    help didint

也可以一次性安装到 Stata 的用户扩展目录。

    net install didint, from("D:/projects/didint-stata")

下面的演示会清空内存，请先保存工作数据。模拟数据已随包提供。

    cd "D:/projects/didint-stata"
    import delimited tests/wide.csv, clear asdouble
    didint y1, pre(y0) treat(w) exposure(g) g(1) covariates(x z) trim(.12)
    didint y1 y2, pre(y0) treat(w) exposure(g) g(0) covariates(x z) trim(.12)
    import delimited tests/long.csv, clear asdouble case(preserve)
    didint y, id(id) time(t) cohort(cc) exposure(G) g(1) covariates(x z) trim(.12)
    matrix events = r(event)
    matrix list events

一个或多个政策后结果变量分别对应 did_int_2x2 和 did_int_dynamic。指定 cohort() 时使用 did_int_staggered。长表中从未处理用缺失值表示。暴露变量需事先定义。g(1) 估计固定暴露为 1 时的直接效应。两个暴露水平的直接效应差不能自动解释为溢出效应。

## 巴西示例

在项目目录运行 do brazil.do，读取上一级 247726-V1/data/deforest_pp.dat，数据来自 [Xu 的复现包](https://doi.org/10.3886/E247726V1)，生成 brazil.csv 和 brazil.png。压缩包未重复包含原始论文数据。示例固定 2007 年为基期，选取 2008 年处理批次，使用基期森林面积的 log(1+x) 和毁林比例作为协变量。至少两个受处理邻居定义为高暴露。分期标准误使用 400 公里 Bartlett 核。两组均使用 trim(.01)。

此示例与 Xu 原文图 1的暴露模型、筛选规则、结果回归、空间核及汇总权重均有差异。请勿将本示例当成原文图 1。

## 空间标准误（1.0.1）

按 conleyreg 0.1.9 的 Bartlett 核计算。原 R 包仅对单期或各批次各期使用空间标准误，动态和分批汇总仍按单位对齐影响函数并计算独立单位标准误。

| Stata 选项 | 输入与单位 | 对应计算 |
|---|---|---|
| coords(lon lat) cutoff(200) | 经度、纬度，阈值 200 公里 | R spherical，地球半径 6371.01 公里 |
| coords(lon lat) cutoff(200) planar | 经度、纬度，阈值 200 公里 | R didint 的 euclidean 经 conleyreg 自动投影，sf 默认开启 s2 |
| coords(x y) cutoff(2) euclidean | 已投影坐标，阈值与坐标同单位 | 直接计算平面欧氏距离 |

planar 以各单元筛选后样本外接矩形的球面质心为中心做等距方位投影。离中心较远时点对距离可能失真，跨日期变更线、经度跨度达到 180 度或跨大区域的样本建议用球面模式。参考 https://cran.r-project.org/package=conleyreg 。

## 如何核对

- do check.do 使用已有 R 参考值。19 组测试中，前 15 组核对两期、动态、分批及汇总。第 16 组用显式权重矩阵验证原坐标欧氏距离。第 17 至 19 组通过原 R 包直接调用 conleyreg 0.1.9 核对球面 200 公里、投影 200 公里和投影 2 公里。最大绝对差 4.63e-14，测试容差 1e-9。
- tests/reference.R 重建模拟数据与参考值。运行 do brazil.do 后，tests/brazil.R 核对 8 个年度点估计、样本量、空间标准误和置信区间，标准误最大绝对差 2.29e-15。可选 R 脚本从项目目录运行，需安装 conleyreg 和依赖，预期原 R 源码位于 ../didint-src/didint-HEAD/R。
- 返回结果使用 r() 矩阵，请在下一条覆盖 r() 的命令前保存。influence(phi) 可保留各单元影响函数。没有导出 R 的 glm 和 lm 模型对象。空间标准误按行计算距离，计算时间随单元样本量的平方增长。



