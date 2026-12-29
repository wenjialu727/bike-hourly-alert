# 共享单车全网租借量预测与高负荷预警
《统计分析与建模》个人项目

**[演示视频（4 分 01 秒，中文字幕）](Video-Abstract.mp4)** · [增强版离线系统](index-plus.html)

从 GitHub 获取项目时点击 Code → Download ZIP，解压后用 Chrome 打开 index-plus.html，无需启动服务器。模型实验室可切换独立测试与追加实验。主模型在末季完整记录上平均错 27.21 单，比例规则错 28.16 单。逐月改进属于历史复核，未替换正式模型。

用 R 4.6.1（含 MASS）与 Python 3.11 在项目根目录运行 python code/06_rebuild.py。精确指纹依赖原 Windows 环境、字体和软件版本。可选浏览器检查需要 Node、Playwright 和 Chrome。原始数据见 data/，许可见 [数据说明](data/README.md)。各阶段报告保留当时的决策与状态。详细答辩材料另行提交。

**[原版系统存档](index.html)** · [六页演示路线与验收](reports/05-离线系统验收.md)

[正式设计书](docs/正式设计书.md) · [术语表](CONTEXT.md) · [数据字典](data/README.md) · [立项验收](reports/00-立项验收.md) · [数据审计](reports/01-数据审计.md) · [探索与统计检验](reports/02-探索与统计检验.md) · [模型比较与诊断](reports/03-模型比较与诊断.md) · [冻结清单](docs/03-冻结清单.md) · [末季独立检验与策略](reports/04-末季独立检验与策略.md) · [工程验收](reports/06-工程验收与风险.md) · [答辩准备](docs/06-答辩准备.md) · [过程记录](docs/过程记录.md)

从项目根目录运行 Rscript code/01_audit.R，仅需基础 R。结果保存在 results/，development.rds 是派生表，cnt 只用于结果核验或训练标签。设计期三页样稿可从 [模型实验室](demo/lab.html) 打开，未替代后续正式系统。

运行 Rscript code/02_eda.R 复现图表。运行 Rscript code/03_models.R 和 Rscript code/03_charts.R 复现建模与图表。从项目根目录运行 ./code/04_run.ps1 可使用现有预测快照复核末季统计。运行 python code/05_build.py 生成正式系统。运行 python code/06_rebuild.py 在新目录完整复跑并对照 46 项指纹。正式提交清单和研究边界见设计书。






### 追加改进实验

[增强版网页](index-plus.html) 在模型实验室增加“逐月改进实验”，展示近期趋势、周期误差与历史天气的对照。正式独立测试仍沿用原冻结模型。[实验报告与复现方法](reports/06-追加建模实验.md)

公开版使用 code/bootstrap.rds 保存随机数初始状态，更新了相关脚本、冻结对象与校验清单。模型系数、抽样结果和评分规则不变。

## 界面与图表

使用 index-plus.html 查看新版。原始 index.html 保留用于冻结结果校验。重绘新版图表可运行 python code/07_style.py，再运行 python code/06_plus_build.py。视频已内嵌中文字幕，另附 [SRT 字幕](Video-Abstract.srt)。
