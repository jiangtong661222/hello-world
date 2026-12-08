# 上海明山印务 · 印刷 ERP 开发方案

> 依据：《上海明山印务-印刷ERP项目.xlsx》（附1 流程操作明细 / 附2 系统分析报表 / 附3 行为KPI / 附4 移动端 / 硬件要求）
> 数据库：**MySQL 8.0**
> 版本：v1.0　日期：2026-12-08

---

## 一、需求边界与缺口

### 1.1 这份清单给了什么

| 维度 | 数量 | 说明 |
|---|---|---|
| 一级模块 | 18 | 销售、工艺、生产运营、生产执行、模具、采购、材料库存、成品库存、外协、物流、质量、财务、成本、设备、人事行政、OA、基础设置、系统设置 |
| 功能点 | 247 | 附1，序号 1–250（缺 168–170） |
| 分析报表 | 76 | 附2，覆盖 11 个业务板块 |
| KPI 流程节点 | 96 | 附3，17 条流程 |
| 移动端功能 | 35 | 附4 |
| 硬件方案 | 5 项 | 本地部署，报价约 7.5 万元 |

### 1.2 清单缺什么（开工前必须向甲方确认）

清单是**功能蓝图**，不是可开发的规格书。以下信息缺失，需补一份《字段字典与业务规则确认书》：

1. **字段级定义**：每张单据有哪些字段、类型、必填项、单据编号规则。
2. **计算公式**：放数率 / 开度 / 模数、AQL 抽样参数、计件工资公式、工序损耗率、库存计价方式（移动加权 / 先进先出）。
3. **状态机**：每张单据的状态流转与逆向操作（作废、反审核）规则。
4. **权限矩阵**：19 个模块 × 角色（销售、跟单、机长、仓管、财务等）的增删改查权限。
5. **审批流定义**：OA 中 14 项功能涉及审批模型，需给出流程节点与条件。
6. **接口清单**：微信 / 邮件 / PDA 扫码 / 设备的对接协议与凭证。
7. **报表口径**：76 张报表的字段清单、筛选维度、公式、样例数据。
8. **断档序号**：168–170、251–269 缺失，索取完整版功能清单。

> 建议：把 1.2 作为合同附件或需求确认会纪要，签字后再进入详细设计，避免返工。

> **2026-12-08 补充**：已拿到实施方为同类客户（上海天臣微纳米科技）编写的 63 份《业务流程设计文档》，覆盖 13 个流程域、约 1,685 个流程节点、120 条编号规则，并包含成本核算、费用分摊、收入毛利等真实公式。这批蓝图大幅补齐了上面 1.2 的第 1、3、5 项，但第 2 项中的印刷专属公式（放数/开度/模数）与 MRP/MPS/计件工资/AQL 的具体参数仍然缺失。详细核对见 `docs/天臣蓝图核对报告.md` 与本文第十二章。

---

## 二、技术架构

### 2.1 技术栈

| 层 | 选型 | 理由 |
|---|---|---|
| 前端 | Vue 3 + Vite + Element Plus | 中后台表单密集，Element Plus 组件齐全 |
| 移动端 | uni-app（编译 H5 / 微信小程序 / PDA WebView） | 一套代码覆盖手机与 PDA |
| 后端 | Java 17 + Spring Boot 3 + MyBatis-Plus | 业务复杂，事务与权限生态成熟 |
| 数据库 | **MySQL 8.0** | 指定；InnoDB，utf8mb4，事务型业务 |
| 缓存 | Redis | 会话、字典缓存、单据编号序列、报表中间结果 |
| 搜索 | Elasticsearch（可选，二期） | 订单 / 工单多条件检索 |
| 消息队列 | RabbitMQ（可选，二期） | KPI 任务、消息通知、异步报表 |
| 报表 | 手写 SQL + EasyExcel 导出 + ECharts 前端图表 | 76 张报表口径各异，灵活优先 |
| 部署 | Docker Compose（单机）→ K8s（多机） | 对应硬件方案的本地部署 |

### 2.2 MySQL 设计规范

- 引擎 InnoDB，字符集 `utf8mb4`，排序规则 `utf8mb4_0900_ai_ci`。
- 表名：`t_模块缩写_实体`，如 `t_so_order`（销售订单）、`t_mo_workorder`（生产工单）。
- 主键：bigint 雪花 ID，禁用自增（多端并发制单）。
- 金额：`DECIMAL(18,4)`，数量 `DECIMAL(18,4)`，禁用 float/double。
- 通用字段：每张业务表含 `create_by / create_time / update_by / update_time / del_flag / version`（乐观锁）。
- 单据主表 + 明细表分离，明细表带 `line_no`。
- 索引：外键字段必建普通索引；单据号唯一索引；时间字段建索引供报表按时间段筛选。
- 报表重查询：建汇总表 `t_rpt_*`，夜间定时预聚合，避免实时扫大表。

---

## 三、19 个模块拆解与优先级

按依赖关系分四层，P0 为必须先做：

| 层 | 模块 | 优先级 | 依赖 |
|---|---|---|---|
| 基础层 | 基础设置、系统设置、人事行政 | P0 | 无 |
| 业务层 | 销售管理、工艺管理、采购管理、模具管理 | P0 | 基础层 |
| 执行层 | 生产运营、生产执行、材料库存、成品库存、外协、物流、质量管理 | P1 | 业务层 |
| 核算层 | 财务管理、成本管理、工资基础数据、设备管理、OA系统 | P2 | 执行层 |

### 3.1 各模块核心实体

| 模块 | 核心实体（对应 MySQL 表） |
|---|---|
| 销售管理 | 客户档案、客户等级、销售订单、生产订单、送货通知、销售对账、销售发票、退货申请 |
| 工艺管理 | 产品工艺卡、工艺模板、研发申请、研发工单、资料袋、工序、生产跟进阶段 |
| 生产运营 | 生产订单、生产工单、补单返工、工单变更、材料变更、物料计划、工作中心、设备、班组 |
| 生产执行 | 印前任务、出版统计、机台任务、产量上报、领料/退料/补料/调拨申请 |
| 模具管理 | 刀版登记、存放位置、领用、归还、领用记录 |
| 采购管理 | 请购单、采购订单、在途采购、采购发票、未入库/未开票预警 |
| 材料库存 | 到货送检、采购入库、其它入库、生产退料、材料出库、物料转换、盘点调拨、客来料、库存预警 |
| 成品库存 | 成品入库、销售退货、送货单、报废出库、盘点调拨、超期未入库预警 |
| 外协管理 | 发外加工、成品外购、发外检验、确认接收、发外对账开票 |
| 物流管理 | 物流车费用、等时费、物流单、物流对账 |
| 质量管理 | AQL规则、首检/巡检/进料/成品/发外检验规则、IQC/PQC/FQC、客户投诉、质量事故报告 |
| 财务管理 | 应收应付、收款单、付款单、财务确认、发票、应收应付调整 |
| 工资基础数据 | 计件价格、员工计件工资明细、月度报表、日分析表 |
| 成本管理 | 费用录入、订单/产品分类/产品/客户/销售人员毛利分析 |
| 设备管理 | 保养项目/计划/登记、报修申请、维修、故障类别、备件 |
| 人事行政 | 组织机构、职位、职员、行为KPI项目设置 |
| OA系统 | 消息、我的申请/待办/已办、CRON定时任务、审批流模型、消息模板 |
| 基础设置 | 供应商、物料、仓库库位、付款方式、结算方式、银行、税率、币种 |
| 系统设置 | 期初设置、用户、权限组、系统参数、财务结账、计算方案、操作日志 |

---

## 四、MySQL 数据库设计（核心表）

### 4.1 基础档案

```sql
-- 客户档案
CREATE TABLE t_bas_customer (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  customer_no VARCHAR(32) NOT NULL COMMENT '客户编号',
  customer_name VARCHAR(200) NOT NULL COMMENT '客户名称',
  customer_level VARCHAR(32) COMMENT '客户等级',
  customer_type VARCHAR(32) COMMENT '客户分类',
  attribute VARCHAR(32) COMMENT '客户属性',
  sales_user_id BIGINT COMMENT '归属业务员',
  follow_user_id BIGINT COMMENT '跟单员',
  contact_name VARCHAR(64),
  contact_phone VARCHAR(64),
  credit_limit DECIMAL(18,4) DEFAULT 0 COMMENT '授信额度',
  payment_days INT DEFAULT 0 COMMENT '账期(天)',
  status TINYINT DEFAULT 1 COMMENT '1启用 0停用',
  create_by BIGINT, create_time DATETIME, update_by BIGINT, update_time DATETIME,
  del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_customer_no (customer_no),
  KEY idx_name (customer_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户档案';

-- 物料档案（纸张与辅料）
CREATE TABLE t_bas_material (
  id BIGINT PRIMARY KEY,
  material_no VARCHAR(32) NOT NULL COMMENT '物料编号',
  material_name VARCHAR(200) NOT NULL,
  material_type VARCHAR(32) COMMENT '纸张/辅料/油墨',
  spec VARCHAR(100) COMMENT '规格 如787x1092',
  gram_weight INT COMMENT '克重(g)',
  unit VARCHAR(16) COMMENT '计量单位 令/卷/套',
  safe_stock DECIMAL(18,4) DEFAULT 0 COMMENT '安全库存',
  max_stock DECIMAL(18,4) DEFAULT 0 COMMENT '最大库存',
  price DECIMAL(18,4) COMMENT '参考单价',
  create_by BIGINT, create_time DATETIME, update_by BIGINT, update_time DATETIME,
  del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_material_no (material_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='物料档案';

-- 工序字典
CREATE TABLE t_bas_operation (
  id BIGINT PRIMARY KEY,
  op_code VARCHAR(32) NOT NULL,
  op_name VARCHAR(64) NOT NULL COMMENT '工序名 如印刷/覆膜/模烫',
  op_category VARCHAR(32) COMMENT '工序分类',
  stage VARCHAR(32) COMMENT '生产跟进阶段',
  work_center_id BIGINT COMMENT '工作中心',
  is_outsourcable TINYINT DEFAULT 0 COMMENT '可否发外',
  sort_no INT,
  del_flag TINYINT DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工序字典';
```

### 4.2 销售订单

```sql
-- 销售订单主表
CREATE TABLE t_so_order (
  id BIGINT PRIMARY KEY,
  order_no VARCHAR(32) NOT NULL COMMENT '销售订单号 SO+日期+序列',
  customer_id BIGINT NOT NULL,
  order_date DATE NOT NULL,
  delivery_date DATE COMMENT '要求交货日期',
  status VARCHAR(32) NOT NULL COMMENT '状态见状态机',
  total_qty DECIMAL(18,4),
  total_amount DECIMAL(18,4) COMMENT '含税金额',
  tax_rate DECIMAL(6,4) DEFAULT 0.13,
  remark VARCHAR(500),
  create_by BIGINT, create_time DATETIME, update_by BIGINT, update_time DATETIME,
  del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_order_no (order_no),
  KEY idx_customer (customer_id), KEY idx_date (order_date), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售订单主表';

-- 销售订单明细
CREATE TABLE t_so_order_line (
  id BIGINT PRIMARY KEY,
  order_id BIGINT NOT NULL,
  line_no INT NOT NULL,
  product_name VARCHAR(200) COMMENT '印品名称',
  spec VARCHAR(200) COMMENT '规格尺寸',
  pages INT COMMENT '页数P',
  qty DECIMAL(18,4) NOT NULL,
  unit_price DECIMAL(18,4),
  amount DECIMAL(18,4),
  color_count INT COMMENT '色数',
  paper_id BIGINT COMMENT '纸张物料',
  finish_process VARCHAR(200) COMMENT '后道工艺',
  KEY idx_order (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售订单明细';
```

### 4.3 生产工单

```sql
-- 生产工单主表
CREATE TABLE t_mo_workorder (
  id BIGINT PRIMARY KEY,
  wo_no VARCHAR(32) NOT NULL COMMENT '工单号',
  so_order_id BIGINT COMMENT '来源销售订单',
  product_id BIGINT,
  plan_qty DECIMAL(18,4) NOT NULL COMMENT '排程数',
  release_qty DECIMAL(18,4) COMMENT '放数(含损耗)',
  actual_qty DECIMAL(18,4) DEFAULT 0 COMMENT '实报数',
  qualified_qty DECIMAL(18,4) DEFAULT 0 COMMENT '合格数',
  waste_rate DECIMAL(6,4) COMMENT '损耗率',
  plate_count INT COMMENT '模数/开数',
  current_stage VARCHAR(32) COMMENT '当前跟进阶段',
  status VARCHAR(32) NOT NULL COMMENT '状态见状态机',
  plan_start DATETIME, plan_end DATETIME, actual_start DATETIME, actual_end DATETIME,
  create_by BIGINT, create_time DATETIME, update_by BIGINT, update_time DATETIME,
  del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_wo_no (wo_no),
  KEY idx_so (so_order_id), KEY idx_stage (current_stage), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生产工单主表';

-- 工单工序明细（每道工序一行，驱动生产执行与产量统计）
CREATE TABLE t_mo_workorder_op (
  id BIGINT PRIMARY KEY,
  wo_id BIGINT NOT NULL,
  op_id BIGINT NOT NULL,
  op_seq INT COMMENT '工序序号',
  plan_qty DECIMAL(18,4),
  input_qty DECIMAL(18,4) COMMENT '投入数',
  report_qty DECIMAL(18,4) COMMENT '实报数',
  unqualified_qty DECIMAL(18,4) COMMENT '不合格数',
  work_hours DECIMAL(10,2),
  setup_hours DECIMAL(10,2) COMMENT '调机时间',
  team_id BIGINT,
  machine_id BIGINT,
  status VARCHAR(32),
  KEY idx_wo (wo_id), KEY idx_op (op_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工单工序明细';
```

### 4.4 库存台账（材料与成品共用结构）

```sql
-- 库存台账（按物料+仓库+批次）
CREATE TABLE t_inv_stock (
  id BIGINT PRIMARY KEY,
  material_type VARCHAR(16) NOT NULL COMMENT 'MATERIAL材料 / PRODUCT成品',
  material_id BIGINT NOT NULL,
  warehouse_id BIGINT NOT NULL,
  location_id BIGINT COMMENT '库位',
  batch_no VARCHAR(64) COMMENT '批次',
  qty DECIMAL(18,4) NOT NULL COMMENT '实物库存',
  occupied_qty DECIMAL(18,4) DEFAULT 0 COMMENT '占用量(工单/订单)',
  in_transit_qty DECIMAL(18,4) DEFAULT 0 COMMENT '在途采购量',
  amount DECIMAL(18,4) COMMENT '金额(移动加权)',
  create_time DATETIME, update_time DATETIME, version INT DEFAULT 0,
  UNIQUE KEY uk_stock (material_type, material_id, warehouse_id, batch_no),
  KEY idx_material (material_type, material_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='库存台账';

-- 出入库流水
CREATE TABLE t_inv_transaction (
  id BIGINT PRIMARY KEY,
  tx_no VARCHAR(32) NOT NULL,
  material_type VARCHAR(16) NOT NULL,
  material_id BIGINT NOT NULL,
  warehouse_id BIGINT,
  batch_no VARCHAR(64),
  tx_type VARCHAR(32) NOT NULL COMMENT '采购入库/领料/退料/调拨/盘点调整/销售出库',
  direction TINYINT NOT NULL COMMENT '1入 -1出',
  qty DECIMAL(18,4) NOT NULL,
  price DECIMAL(18,4),
  amount DECIMAL(18,4),
  ref_no VARCHAR(64) COMMENT '关联单据号',
  tx_time DATETIME NOT NULL,
  KEY idx_material_time (material_type, material_id, tx_time),
  KEY idx_ref (ref_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='出入库流水';
```

### 4.5 质量检验

```sql
-- 检验单（IQC/PQC/FQC/发外检验共用）
CREATE TABLE t_qc_inspection (
  id BIGINT PRIMARY KEY,
  inspection_no VARCHAR(32) NOT NULL,
  inspection_type VARCHAR(16) NOT NULL COMMENT 'IQC进料/PQC过程/FQC成品/OUT发外',
  source_type VARCHAR(32) COMMENT '来源单据类型',
  source_no VARCHAR(64) COMMENT '来源单据号',
  aql_standard VARCHAR(64) COMMENT 'AQL抽样方案',
  sample_qty INT COMMENT '抽样数',
  qualified_qty INT,
  unqualified_qty INT,
  pass_rate DECIMAL(6,4) COMMENT '合格率',
  result VARCHAR(16) COMMENT '合格/让步接收/退货',
  inspector_id BIGINT,
  inspect_time DATETIME,
  create_time DATETIME,
  UNIQUE KEY uk_inspection_no (inspection_no),
  KEY idx_source (source_no), KEY idx_type_time (inspection_type, inspect_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='检验单';

-- 质量事故报告（KPI流程枢纽：可触发补单/退货/报废）
CREATE TABLE t_qc_incident (
  id BIGINT PRIMARY KEY,
  incident_no VARCHAR(32) NOT NULL,
  source_type VARCHAR(32) COMMENT '投诉/检验异常',
  source_no VARCHAR(64),
  severity VARCHAR(16),
  description TEXT,
  handling VARCHAR(32) COMMENT '处理方式:补单/退货/报废/返工',
  related_wo_id BIGINT,
  status VARCHAR(32),
  create_time DATETIME,
  UNIQUE KEY uk_incident_no (incident_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='质量事故报告';
```

### 4.6 财务与成本

```sql
-- 应收应付流水
CREATE TABLE t_fin_ledger (
  id BIGINT PRIMARY KEY,
  ledger_no VARCHAR(32) NOT NULL,
  ledger_type VARCHAR(16) NOT NULL COMMENT 'AR应收 / AP应付',
  party_id BIGINT COMMENT '客户ID或供应商ID',
  party_type VARCHAR(16),
  ref_no VARCHAR(64) COMMENT '来源单据号',
  amount DECIMAL(18,4) NOT NULL,
  settled_amount DECIMAL(18,4) DEFAULT 0 COMMENT '已结算金额',
  due_date DATE COMMENT '到期日',
  status VARCHAR(16) COMMENT '未结/部分结/已结',
  create_time DATETIME,
  KEY idx_party (party_type, party_id), KEY idx_due (due_date), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='应收应付流水';

-- 订单成本归集（毛利口径：材料费+发外加工费+人工费+辅料分摊+制造费用分摊）
CREATE TABLE t_cost_order (
  id BIGINT PRIMARY KEY,
  so_order_id BIGINT NOT NULL,
  revenue_amount DECIMAL(18,4) COMMENT '订单收入',
  material_cost DECIMAL(18,4) COMMENT '材料费',
  outsource_cost DECIMAL(18,4) COMMENT '发外加工费',
  labor_cost DECIMAL(18,4) COMMENT '人工费',
  aux_allocated DECIMAL(18,4) COMMENT '辅料分摊',
  overhead_allocated DECIMAL(18,4) COMMENT '制造费用分摊',
  total_cost DECIMAL(18,4),
  gross_profit DECIMAL(18,4),
  gross_margin DECIMAL(6,4),
  calc_time DATETIME,
  KEY idx_so (so_order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单成本归集';
```

### 4.7 权限与系统

```sql
-- 用户 / 角色 / 权限（RBAC）
CREATE TABLE t_sys_user (
  id BIGINT PRIMARY KEY,
  username VARCHAR(64) NOT NULL,
  password_hash VARCHAR(128) NOT NULL,
  real_name VARCHAR(64),
  dept_id BIGINT,
  status TINYINT DEFAULT 1,
  last_login DATETIME,
  UNIQUE KEY uk_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户';

CREATE TABLE t_sys_role (
  id BIGINT PRIMARY KEY,
  role_code VARCHAR(64) NOT NULL,
  role_name VARCHAR(64),
  data_scope VARCHAR(16) COMMENT '数据范围:全部/本部门/本人',
  UNIQUE KEY uk_role_code (role_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色';

CREATE TABLE t_sys_menu (
  id BIGINT PRIMARY KEY,
  parent_id BIGINT,
  menu_name VARCHAR(64),
  path VARCHAR(200),
  permission VARCHAR(100) COMMENT '权限标识 如 so:order:add',
  menu_type TINYINT COMMENT '1目录 2菜单 3按钮',
  sort_no INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜单与权限点';

-- 审批流模型
CREATE TABLE t_oa_flow (
  id BIGINT PRIMARY KEY,
  flow_code VARCHAR(64) NOT NULL,
  flow_name VARCHAR(64),
  version INT,
  nodes_json JSON COMMENT '节点与条件配置',
  status TINYINT,
  UNIQUE KEY uk_flow_version (flow_code, version)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='审批流模型';
```

---

## 五、核心业务状态机

### 5.1 销售订单状态

```
待确认 ──审核──> 已确认 ──转生产订单──> 生产中 ──全部入库──> 待发货
                                                              │
                                                         送货/回执
                                                              ↓
                                                         待对账 ──对账──> 待开票 ──开票──> 已完成
  任意状态 ──作废(需权限)──> 已作废
  任意状态 ──变更──> 生成变更明细，原单保留版本
```

### 5.2 生产工单状态

```
待排程 ─> 已排程 ─> 领料中 ─> 生产中 ─> 待质检 ─> 质检合格 ─> 入库 ─> 已完工
                                  │
                              质检不合格
                                  ↓
                              品质评定 ──> 补单 / 返工 / 报废
```

生产跟进阶段（附1 序号37）：设计 → 制版 → 蓝纸 → 印刷 → 打码 → 覆膜 → 表面处理 → UV → 模具准备 → 模烫 → 品检 → 糊盒包装 → 装订（工序顺序按实际工艺卡配置，非固定）。

### 5.3 KPI 流程串联（附3 核心）

```
质量事故报告 ─┬─> 生产补单
              ├─> 采购退货
              └─> 成品报废
客户投诉登记 ──> 品质评定 ──> 责任判定 ──> 上述分支
采购到货 ──> 材料检验 ──不合格──> 品质评定 ──> 采购退货
发外检验异常 ──> 品质评定 ──> 强制清除 / 退加工商
```

> 实现要点：KPI 任务表 `t_kpi_task` 记录每个流程节点的单据、责任人、时效；定时任务扫描超时节点，生成预警消息推送 OA / 微信。

---

## 六、报表体系（76 张）

按板块归口，统一走「筛选条件 → SQL 口径 → 导出」三层：

| 板块 | 张数 | 重点报表 |
|---|---|---|
| 销售 | 19 | 销售分析（6 维度）、订单全生命周期跟踪、订单生产进度、已发货未对账、超期未收款预警、订单/客户/销售人员毛利分析 |
| 工艺 | 1 | 研发产品转化率分析 |
| 生产运营 | 11 | 工序损耗率、工单工序明细、余数/放数统计、生产计划看板、机台任务列表、订单生产周期跟踪 |
| 生产执行 | 8 | 机台/工序/工人/班组产量报表、机台班组对比、工单完工数据、成品入库异常稽查 |
| 模具 | 1 | 刀版耐用率查询 |
| 采购 | 6 | 采购执行情况、按供应商/物料/分类采购分析、供应商月度汇总、采购频次 |
| 材料库存 | 11 | 可用库存、实际库存、库存汇总明细、呆滞料分析、出入库流水、超量/不足预警、库龄分析（7 段） |
| 成品库存 | 11 | 实际/可用库存、进销存、出入库流水、库龄分析、盘点汇总、不足/超量预警、呆滞预警 |
| 外协 | 1 | 外加工执行情况 |
| 质量 | 2 | 材料合格率分析、产品质量追溯 |
| 财务 | 5 | 应收账款、客户流水账、帐龄分析（5 段）、应付账款、供应商流水账 |

**报表实现约定：**
- 统一基类：筛选条件（日期区间、客户、产品、部门、单据号）+ 分页 + 导出 Excel。
- 口径集中管理：每张报表一个 SQL 文件，放入 `sql/reports/`，带注释说明口径，避免散落。
- 大数据量报表走 `t_rpt_*` 预聚合表，凌晨定时刷新。
- 下钻：材料/成品可用库存可点击下钻至库存台账汇总。

---

## 七、权限与审批

### 7.1 RBAC 模型

- 用户 → 角色 → 菜单权限（按钮级）+ 数据范围（全部 / 本部门 / 本人）。
- 19 个模块 × 4 类操作（查看/新增/编辑/删除/审核）生成权限点，如 `so:order:audit`。
- 敏感操作（作废、反审核、价格修改）单独授权，并写操作日志。

### 7.2 审批流（OA 模块）

- 基于 `t_oa_flow` 的 JSON 节点模型，支持串行 / 会签 / 条件分支。
- 覆盖：采购申请、价格审批、订单变更、退货、报废、发票申请。
- 消息中心统一发出：站内信 + 微信 + 邮件（对应附4 消息功能）。

---

## 八、移动端方案（35 项）

| 分组 | 功能 | 技术要点 |
|---|---|---|
| 消息 | 流程通知查看 | 推送对接微信模板消息 |
| 现场操作 | 首检 / 巡检 / 来料 / 发外 / 成品检验、内部报工、资料袋领还、扫码入库/送货/领料 | PDA 扫码（二维码/条码），离线缓存补传 |
| 操作记录 | 报工、各类检验明细查询 | 只读 |
| 主控台 | 采购审核、库存、订单/工单进度、质量事故、收款、订单审核 | 定制图表按 1000 元/报表另计 |
| 设备 | 设备列表 | 只读 |
| 通讯录 | 员工联系方式 | 只读 |

> uni-app 一套代码编译 H5 / 微信小程序，PDA 以 WebView 加载 H5 并注入扫码 SDK。

---

## 九、迭代排期

> 假定 4 人团队（后端 2 / 前端 1 / 测试兼实施 1），按 2 周一个迭代。

| 阶段 | 迭代 | 内容 | 周期 |
|---|---|---|---|
| 一 · 基础 | S1–S2 | 基础设置、系统设置、用户权限、人事行政、字段字典定稿 | 4 周 |
| 二 · 业务前台 | S3–S5 | 销售管理、工艺管理、采购管理、模具管理 | 6 周 |
| 三 · 生产执行 | S6–S9 | 生产运营、生产执行、材料库存、成品库存、外协、物流 | 8 周 |
| 四 · 质量与核算 | S10–S12 | 质量管理、财务管理、成本管理、工资、设备管理 | 6 周 |
| 五 · 报表与KPI | S13–S14 | 76 张报表、KPI 任务与预警、数据看板 | 4 周 |
| 六 · OA与移动端 | S15–S17 | OA 审批流、消息中心、uni-app 移动端 35 项 | 6 周 |
| 七 · 联调上线 | S18–S19 | 全流程联调、数据迁移、压力测试、培训、试运行 | 4 周 |
| **合计** | **19 个迭代** | | **约 38 周（8.5 个月）** |

里程碑：M1 基础档案可用（第4周）→ M2 订单到生产贯通（第10周）→ M3 库存质量闭环（第18周）→ M4 财务成本闭环（第24周）→ M5 全模块上线（第38周）。

---

## 十、风险与依赖

| 风险 | 影响 | 应对 |
|---|---|---|
| 字段字典与计算公式未确认 | 返工、口径争议 | 开工前签《业务规则确认书》 |
| 序号断档（168–170、251–269） | 功能遗漏 | 索取完整清单 |
| 76 张报表口径复杂 | 工期超支 | 分两批：核心 20 张先行，其余二期 |
| 甲方现场流程与清单不一致 | 系统不适用 | 每周现场走查，原型确认后再开发 |
| PDA / 设备 / 微信接口未定 | 移动端延期 | 一期先做 H5 手动录入，扫码二期 |
| MySQL 大表报表性能 | 卡顿 | 预聚合表 + 索引 + 分页，报表与业务库分离 |

---

## 十一、下一步

1. 与甲方开需求确认会，逐项落实 1.2 的 8 项缺口。
2. 输出《字段字典.xlsx》《业务规则确认书》《原型图》三份前置文档。
3. 确认后进入 S1：先落 4.1 基础档案表 + 权限体系。

> 本方案中 MySQL 表结构为第一轮设计草案，需在字段字典确认后细化调整。

---

## 十二、天臣蓝图对照与方案修订（v1.1 增补）

> 依据：上海天臣微纳米科技《业务流程设计文档》63 份（2023 年，实施方小羚羊软件）
> 详细核对：`docs/天臣蓝图核对报告.md`；逐份分析：`docs/蓝图分析/`
> 配套脚本：`sql/schema_blueprint_addon.sql`；`docs/字段字典-天臣蓝图补充.xlsx`

### 12.1 这批蓝图改变了什么

前面 1–11 章是**从明山功能清单反推**的设计；本章是用**同厂商已实施客户的真实流程**来校正它。三个关键变化：

1. **流程有依据了**：63 份文档、13 个流程域、约 1,685 个节点步骤、95 种角色、30 个主责部门，明确了"谁做、做什么、输入输出是什么"。
2. **单据有名字了**：120 条编号规则，统一 `前缀 + 年 + 月 + 4 位流水号`，可替换草案里推测的 15 类编号。
3. **算法部分落地、部分仍空**：成本域给出了色令、加权平均、费用分摊链、毛利公式；但 MRP、MPS、排产、计件工资、AQL、损耗率仍只有流程没有数值。

### 12.2 流程域 → 明山模块映射

| 天臣流程域 | 份数 | 对应明山模块 | 可复用程度 |
|---|---|---|---|
| SD 销售 | 7 | 销售管理 | 高：报价/订单/变更/投诉完整闭环 |
| PLM 产品 | 9 | 工艺管理、模具管理（部分） | 中高：BOM 三态、版本变更、资料袋、版具 |
| PP 计划 + ME 执行 + WIP 在制 | 12 | 生产运营、生产执行 | 高：施工单/MPS/排产/报工/流转 |
| QC 质量 | 6 | 质量管理 | 高：七检验点共用质量模型 |
| MM 物料 + OM 外协 | 14 | 采购管理、材料库存、外协管理 | 高：请购→采购→到货→送检→入库→对账 |
| FM 成品 + LM 物流 | 4 | 成品库存、物流管理 | 高：入库/出库/派车/退回 |
| FI 财务 + CO 成本 | 8 | 财务管理、成本管理 | 高：含成本分摊与毛利公式 |
| TPM 设备 | 3 | 设备管理 | 高：保养/维修/配件生命周期 |
| — | 0 | 人事行政、OA、主页 KPI、移动端 | 无覆盖，仍按明山清单自建 |

### 12.3 需要新增/调整的 MySQL 表（在第四章基础上）

| 新增表 | 用途 | 来源 |
|---|---|---|
| `sys_number_sequence` | 前缀独立流水号，按 `前缀+YYYYMM` 计数，并发加锁 | 120 条编号规则 |
| `plm_bom_ebom / sbom / pbom`（主表+明细） | BOM 三态，PBOM 含工艺路线、工作中心、工时定额、锁定状态 | PLM-003/004 |
| `prod_change_notice` + `prod_change_task` | 产品变更通知、五类待处理任务，全确认才解锁 | PLM-004 |
| `qms_inspection_standard` | 五类检验标准、抽检频率、上下限、AQL（参数待补） | QC-002~006 |
| `qms_nonconformity` | 不合格评审：让步/全拒/部分拒/返工/报废/退料补料 | QC-007 |
| `trace_barcode` + `trace_barcode_relation` | 物料/半成品/成品条码、合成码、父子码关系 | ME-003 |
| `cost_center_attr` + `cost_driver` | 部门/工作中心属性、分摊因子与比例 | CO-001 |
| `cost_expense_input` + `cost_expense_transfer` | 待摊费用录入、费用转移 | CO-001 |
| `sales_quote_rule` | 客户报价规则：利润率、账期、议价能力、上年度毛利 | SD-001 |
| `crm_order_mapping` | CRM 订单号 ↔ ERP 订单号映射 | SD-002 |
| `tpm_maintenance_plan` + `tpm_maintenance_record` | 日/周/月/季/年保养计划与记录 | TPM-001 |
| `tpm_part_lifecycle` | 配件寿命基准、累计运行、待更换列表 | TPM-003 |
| `task_list` | **统一任务列表**（估价/报价/送检/排产/保养等），带来源单据与闭环状态 | 全局设计范式 |

**调整项**：客户表加客户料号/客户品名/客户版本的一对多映射；物料表加克重/品牌/品名/型号及自动命名、检验标准、安全库存、提前期、质保期；库存表拆实物/可用/不合格/呆滞/工单占用/在途六个数量维度；销售订单加变更类型与 CRM 映射；所有单据加来源单号、审批状态、操作日志。

### 12.4 必须实现的规则（摘要）

- 编号：`前缀 + YYYYMM + 4位流水`，按前缀独立序列、系统生成禁手改；例外：版本号 `V+3位`、版具编号 `产品编号-版本号-部件编号-2位` 为手工编号但需唯一校验。
- 成本：`1色令=1000张×1色`；月末一次加权平均；费用分摊链全局→部门→工作中心→作业，尾差记最大分摊行；`期初在制品+本期投入−本期产出=期末在制品`；`毛利率=开票毛利额÷不含税金额`。
- 库存：`实物可用库存 = 实物 − 不合格 − 呆滞 − 工单占用 − 在途`（在途口径待确认）；库龄 = 当前日期 − 入库日期。
- 质量：统一状态机 `待检→检验中→合格/不合格→评审→让步/拒收/返工/报废→结算→结案`。
- 生产：施工单按 PBOM + 损耗标准 + 工时标准展开，审批后派生 MRP、待排产、配送任务。
- 审批：采购订单按金额/数量阈值路由财务审查与董事长审批；销售订单变更按产品/商务/交期/数量四类路由；所有阈值配置化。

### 12.5 新增的"开工前确认清单"（在 1.2 基础上追加）

1. 6 组升级版文件哪版生效（PLM-001/002、SD-001/002/003）。
2. 单据前缀冲突裁决：`DHTZ`、`BLSQ`、`WLRK/SGRK`。
3. 10 份"规则为无"文档的算法与参数：MRP/MPS/排产/计件工资/安全库存/库存计价/异常结案/配件寿命/在制品流转。
4. 定量参数：AQL 方案、抽检频率、损耗率、计件单价与分配比例、保底工资、五险一金、库龄门槛、保养周期、审批阈值。
5. ERP 与 MES 边界及数据回传时点（安灯、报工、扫码）。
6. 印刷专属规则（蓝图完全未覆盖）：拼版/放数/开度/模数、纸张与后道工艺、色彩标准。

### 12.6 排期影响

原 7 阶段 38 周排期维持，**但 S2 之前必须插入 2 周「业务规则确认」**：逐项确认 12.5 清单并冻结参数表。若甲方无法在 2 周内给出数值，MRP/MPS/计件工资/质量抽检四个模块先按"参数可配置 + 空表上线"实现，待参数补齐后启用，避免阻塞整体进度。

> 本章为 v1.1 增补，第一至十一章中的表结构仍需按 12.3 调整后定稿。
