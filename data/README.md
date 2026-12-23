# 数据来源与字段字典

Hadi Fanaee-T，Bike Sharing，UCI Machine Learning Repository，[数据与许可](https://archive.ics.uci.edu/dataset/275/bike+sharing+dataset)，[DOI](https://doi.org/10.24432/C5W894)。CC BY 4.0。保留原始压缩包及说明，派生结果记录在 results/。原包推荐引用 H. Fanaee-T 与 J. Gama，[Event labeling combining ensemble detectors and background knowledge](https://doi.org/10.1007/s13748-013-0040-3)。

原包 bike.zip 共 279,992 字节。SHA-256 为 B70182D0D0508E9ABBB79306CE5C0CEC34869000F8220175AC83D11DBE845401。hour.csv 是小时表，day.csv 仅供总量核验。未拆包重复存储。

| 字段 | 含义与使用范围 |
| --- | --- |
| instant | 记录序号，不作为特征或小时键 |
| dteday、hr | 日期和小时，联合定位；小时 0–23 |
| season、yr、mnth、weekday、holiday、workingday | 季节、年份编码、月份、星期、假日和工作日标志。当前模型用工作日标志以及日期和小时构造的历史特征 |
| weathersit、temp、atemp、hum、windspeed | 实测天气类别、标准化气温、体感温度、湿度、风速。目标小时不可用 |
| casual、registered | 当小时临时及注册用户租借量，只用于总量核对 |
| cnt | 全网实际租借量，目标小时只能用作标签 |
| last、week | 按时钟匹配的上小时与上周同期租借量 |
| profile、history | 前第 2–29 天同小时同类日期中位数及有效记录数 |
| delta、change | 上小时实际减其常态，以及两者各加 10 后比值的自然对数 |
| period、ready | 时间分段与完整特征标志，禁止作为预测特征 |

分析单位为数据集标记的当地日历小时。文件没有提供时区偏移、停运标记或缺行原因。时间轴检查按每天 24 个标签定义，不把全部缺口解释为设备故障。
