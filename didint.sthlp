{smcl}
{title:didint — 空间干扰下的双重稳健双重差分}

{p 4 4 2}参照 Xiang Ao 的 {browse "https://xiangao.github.io/didint/":didint 0.0.1} 实现。Stata 18 及以上，无外部运行依赖。

{title:两期或共同处理时点，宽表}

{p 4 8 2}{cmd:didint} {it:postvars} {ifin}{cmd:, pre(}{it:y0}{cmd:) treat(}{it:w}{cmd:) exposure(}{it:G}{cmd:) g(}{it:#}{cmd:)} [{cmd:eventtime(}{it:numlist}{cmd:)} 其他选项]

{p 4 4 2}一行一个单位。w 取 0 或 1。postvars 按时间排列，每期均减去 y0。多个结果变量共用处理与暴露，默认事件时间从 0 开始。汇总为各期等权均值。

{title:分批处理，长表}

{p 4 8 2}{cmd:didint} {it:y} {ifin}{cmd:, id(}{it:id}{cmd:) time(}{it:t}{cmd:) cohort(}{it:c}{cmd:) exposure(}{it:G}{cmd:) g(}{it:#}{cmd:)} [{cmd:baseline(}{it:#}{cmd:) cohorts(}{it:numlist}{cmd:) times(}{it:numlist}{cmd:)} 其他选项]

{p 4 4 2}单位与时间唯一。每个单位的首次处理时间 c 在所有行保持一致，从未处理用数值缺失值 . 表示。若数据用 0 表示从未处理，请先转换。使用整数时间。默认基期为样本最早处理时间减 1。每个 (c,t) 比较该批与截至 t 尚未处理的单位，仅纳入同时有基期和当期记录的单位。取 t 期暴露和协变量，建议将政策前协变量固定到各期。缺乏两组共同支持的单元会提示并跳过。

{title:通用选项}

{p 4 8 2}{cmd:covariates(}{it:varlist}{cmd:)} 数值型协变量，分类变量先转为虚拟变量。默认只含常数项。G 可为多值数值变量，按 G 等于 g 构建目标暴露指示变量。请先处理缺失值。

{p 4 8 2}{cmd:trim(}{it:p}{cmd:)} 默认为 0。先估计处理概率和处理组、对照组各自的目标暴露概率。仅当三个概率均严格处于 (p,1-p) 时保留该单位。随后在两组目标暴露样本上分别拟合结果变化回归。极端概率或秩不足时请检查样本与模型。

{p 4 8 2}{cmd:coords(}{it:lon lat}{cmd:) cutoff(}{it:d}{cmd:)} 分期结果采用 Bartlett 空间核。默认经度在前、纬度在后，度数制，球面距离以公里计。球面半径 6371.01 公里。加 {cmd:planar} 时仍输入经纬度，以筛选后样本外接矩形的球面质心为中心做等距方位投影，阈值为公里，对应 R 的 dist_fn="euclidean"。跨度大或跨日期变更线请用默认球面模式。加 {cmd:euclidean} 时直接按已投影平面坐标单位计算，与 {cmd:planar} 互斥。默认使用独立单位影响函数标准误。按上游实现，动态与分批汇总均按单位对齐影响函数后计算独立单位标准误。

{p 4 8 2}{cmd:level(}{it:#}{cmd:)} 置信水平，默认沿用 Stata 设置。{cmd:noaggregate} 仅返回单元结果。{cmd:influence(}{it:stub}{cmd:)} 生成 stub1、stub2 等变量，按 r(cells) 行序保存中心化影响函数。长表只在相应当期行记录，未纳入的单位为缺失。

{title:示例}

{phang2}{cmd:. didint y1, pre(y0) treat(w) exposure(g) g(1) covariates(x z)}{p_end}
{phang2}{cmd:. didint y1 y2, pre(y0) treat(w) exposure(g) g(0) trim(.01)}{p_end}
{phang2}{cmd:. didint y, id(id) time(t) cohort(cc) exposure(G) g(1) covariates(x z)}{p_end}

{title:返回值}

{p 4 4 2}{cmd:r(cells)} 依次为批次、时间、事件时间、估计、标准误、置信限、保留数、目标暴露数、筛除数、处理数、对照数。宽表前两列为空。
{p 4 4 2}{cmd:r(overall)} 总体汇总。分批模式下另有 {cmd:r(event)} 和 {cmd:r(cohort)}，均按各单元保留样本量加权。{cmd:r(mode)}、{cmd:r(g)}、{cmd:r(level)} 记录设定，{cmd:r(baseline)} 记录分批基期。


{title:作者与引用}

{p 4 4 2}Stata 移植由 Chengsheng DONG 完成，版本 1.0.1。{browse "https://github.com/snake111679/didint-stata":项目主页}。原 R 包由 Xiang Ao 编写，见 {browse "https://xiangao.github.io/didint/":didint 0.0.1}。

{p 4 4 2}使用时请同时注明软件及相应的方法来源。两期模型见 {browse "https://doi.org/10.1016/j.jeconom.2026.106304":Xu, Journal of Econometrics (2026)}。动态及分批模型见 {browse "https://doi.org/10.1257/pandp.20261108":Xu, AEA Papers and Proceedings (2026)}。空间推断见 {browse "https://doi.org/10.1016/S0304-4076(98)00084-0":Conley (1999)}。

{p 4 4 2}可下载 {browse "https://github.com/snake111679/didint-stata/blob/main/references.bib":BibTeX 引用文件}。
