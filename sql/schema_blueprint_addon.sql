-- ============================================================
-- 上海明山印务 印刷 ERP - 天臣蓝图增补表 (MySQL 8.0)
-- 配套：docs/印刷ERP开发方案.md 第十二章
-- 依据：上海天臣微纳米科技 63 份业务流程设计文档
-- 执行前请先执行 schema.sql；本脚本可重复执行
-- ============================================================

USE `print_erp`;

-- ---------- 1. 统一编号引擎 ----------
CREATE TABLE IF NOT EXISTS t_sys_number_sequence (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  prefix VARCHAR(16) NOT NULL COMMENT '单据前缀，如 XSDD/SO/BJ',
  seq_month CHAR(4) NOT NULL COMMENT '年月 YYYYMM',
  current_seq INT NOT NULL DEFAULT 0 COMMENT '当前流水号，4位',
  rule_desc VARCHAR(200) COMMENT '规则说明',
  manual_input TINYINT NOT NULL DEFAULT 0 COMMENT '是否允许手工编号：版本号/版具编号为1',
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  update_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_prefix_month (prefix, seq_month)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='单据编号流水表（按前缀+年月独立计数）';

-- ---------- 2. 统一任务列表（蓝图核心设计范式） ----------
CREATE TABLE IF NOT EXISTS t_sys_task_list (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  task_type VARCHAR(32) NOT NULL COMMENT '估价/报价/送检/排产/保养/领用等',
  task_title VARCHAR(200) NOT NULL,
  source_doc_type VARCHAR(32) COMMENT '来源单据类型',
  source_doc_no VARCHAR(64) COMMENT '来源单据编号',
  assignee_role VARCHAR(64) COMMENT '责任岗位',
  assignee_id BIGINT COMMENT '责任人',
  due_date DATETIME COMMENT '任务时限',
  priority VARCHAR(16) DEFAULT '普通' COMMENT '优先级：高/普通/低',
  status VARCHAR(16) NOT NULL DEFAULT '待处理' COMMENT '待处理/处理中/已闭环/已作废',
  close_time DATETIME,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  update_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_task_type_status (task_type, status),
  KEY idx_source_doc (source_doc_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='统一任务列表（防遗漏机制）';

-- ---------- 3. BOM 三态 ----------
CREATE TABLE IF NOT EXISTS t_plm_bom (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  bom_no VARCHAR(32) NOT NULL COMMENT 'EBOM/SBOM/PBOM 编号',
  bom_type VARCHAR(16) NOT NULL COMMENT 'EBOM/SBOM/PBOM',
  product_id BIGINT NOT NULL COMMENT '产品ID',
  version_no VARCHAR(16) COMMENT '版本号 V+3位（手工编号）',
  lock_status TINYINT NOT NULL DEFAULT 0 COMMENT '0未锁定 1已锁定（变更期间）',
  enabled TINYINT NOT NULL DEFAULT 1 COMMENT '版本启用标志',
  source_ebom_id BIGINT COMMENT 'PBOM来源EBOM',
  source_sbom_id BIGINT COMMENT 'PBOM来源SBOM',
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_bom_no (bom_no),
  KEY idx_product_type (product_id, bom_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='BOM三态主表';

CREATE TABLE IF NOT EXISTS t_plm_bom_line (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  bom_id BIGINT NOT NULL,
  line_no INT NOT NULL,
  material_id BIGINT COMMENT '物料ID',
  qty DECIMAL(18,4) NOT NULL COMMENT '用量',
  op_no VARCHAR(16) COMMENT '工序号',
  work_center VARCHAR(64) COMMENT '工作中心',
  craft_param TEXT COMMENT '工艺参数',
  labor_hour_quota DECIMAL(10,2) COMMENT '工时定额',
  difficulty VARCHAR(32) COMMENT '作业难度',
  supply_type VARCHAR(16) COMMENT '内制/外购/客供',
  attachment_url VARCHAR(500) COMMENT '图纸/装配图附件',
  KEY idx_bom_id (bom_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='BOM明细（含PBOM工艺路线字段）';

-- ---------- 4. 产品变更 ----------
CREATE TABLE IF NOT EXISTS t_plm_change_notice (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  change_no VARCHAR(32) NOT NULL COMMENT 'BGTZ+年月+4位流水',
  product_id BIGINT NOT NULL,
  change_type VARCHAR(32) COMMENT '产品/工艺/材料/质量标准变更',
  version_no VARCHAR(16) COMMENT '新版本号',
  customer_notice_url VARCHAR(500) COMMENT '客户原始通知图片',
  status VARCHAR(16) DEFAULT '草稿' COMMENT '草稿/审批中/待处理/已解锁/关闭',
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_change_no (change_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='产品变更通知单';

CREATE TABLE IF NOT EXISTS t_plm_change_task (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  change_id BIGINT NOT NULL,
  task_role VARCHAR(64) COMMENT '工艺工程师/生产计划/仓库/质量等',
  confirmed TINYINT NOT NULL DEFAULT 0,
  confirmer_id BIGINT,
  confirm_time DATETIME,
  KEY idx_change_id (change_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='产品变更待处理任务（全部确认才解锁PBOM）';

-- ---------- 5. 条码追溯 ----------
CREATE TABLE IF NOT EXISTS t_trace_barcode (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  barcode_no VARCHAR(64) NOT NULL COMMENT '主码：小类编号+年月日+4位流水',
  barcode_type VARCHAR(16) NOT NULL COMMENT '物料/半成品/成品/合成',
  material_id BIGINT,
  sub_code VARCHAR(8) COMMENT '分号：-2位流水',
  roll_no VARCHAR(32) COMMENT '卷号',
  pallet_no VARCHAR(32) COMMENT '托盘号',
  scan_device VARCHAR(64),
  scan_station VARCHAR(64),
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_barcode (barcode_no, sub_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='条码主数据表';

CREATE TABLE IF NOT EXISTS t_trace_barcode_relation (
  id BIGINT PRIMARY KEY,
  parent_code VARCHAR(64) NOT NULL COMMENT '父码（合成码）',
  child_code VARCHAR(64) NOT NULL COMMENT '子码',
  relation_type VARCHAR(16) DEFAULT '合成',
  KEY idx_parent (parent_code), KEY idx_child (child_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='合成码父子关系';

-- ---------- 6. 质量检验标准（参数待业务补齐） ----------
CREATE TABLE IF NOT EXISTS t_qc_standard (
  id BIGINT PRIMARY KEY,
  standard_type VARCHAR(16) NOT NULL COMMENT '进料/过程/制程/最终/出货/库存检验',
  material_id BIGINT,
  product_id BIGINT,
  aql_level VARCHAR(16) COMMENT 'AQL水平（数值待确认）',
  sampling_plan VARCHAR(32) COMMENT '抽样方案/检验水平',
  sample_frequency VARCHAR(32) COMMENT '抽检频率',
  check_item VARCHAR(100) COMMENT '检验项目',
  upper_limit DECIMAL(18,4),
  lower_limit DECIMAL(18,4),
  exempt TINYINT NOT NULL DEFAULT 0 COMMENT '是否免检',
  enabled TINYINT NOT NULL DEFAULT 1,
  KEY idx_standard_type (standard_type, material_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='质量检验标准（AQL等参数需补齐）';

CREATE TABLE IF NOT EXISTS t_qc_nonconformity (
  id BIGINT PRIMARY KEY,
  inspection_id BIGINT NOT NULL COMMENT '检验单ID',
  result VARCHAR(32) NOT NULL COMMENT '让步放行/全部拒收/部分拒收/返工/报废/退料补料',
  reviewer_id BIGINT,
  review_time DATETIME,
  approve_status VARCHAR(16) DEFAULT '待审批',
  close_status VARCHAR(16) DEFAULT '未结案',
  KEY idx_inspection (inspection_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='不合格评审与结案';

-- ---------- 7. 报价与CRM映射 ----------
CREATE TABLE IF NOT EXISTS t_sd_quote_rule (
  id BIGINT PRIMARY KEY,
  customer_id BIGINT NOT NULL,
  profit_margin DECIMAL(6,3) COMMENT '客户利润率',
  payment_term VARCHAR(32) COMMENT '账期',
  bargain_ability VARCHAR(16) COMMENT '议价能力',
  competition VARCHAR(32) COMMENT '竞争情况',
  new_customer TINYINT DEFAULT 1 COMMENT '新老客户',
  last_year_margin DECIMAL(10,4) COMMENT '上年度综合毛利',
  effective_date DATE,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_customer (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='客户报价规则（财务维护）';

CREATE TABLE IF NOT EXISTS t_sd_crm_order_mapping (
  id BIGINT PRIMARY KEY,
  crm_order_no VARCHAR(64) NOT NULL,
  erp_order_no VARCHAR(64) NOT NULL,
  sync_status VARCHAR(16) COMMENT '同步状态',
  sync_time DATETIME,
  UNIQUE KEY uk_crm_order (crm_order_no),
  KEY idx_erp_order (erp_order_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='CRM与ERP订单号映射';

-- ---------- 8. 成本中心与分摊 ----------
CREATE TABLE IF NOT EXISTS t_cost_center_attr (
  id BIGINT PRIMARY KEY,
  center_type VARCHAR(16) NOT NULL COMMENT '部门/工作中心',
  center_id BIGINT NOT NULL,
  is_direct_production TINYINT DEFAULT 0,
  headcount INT,
  area DECIMAL(12,2),
  depreciation DECIMAL(14,2),
  avg_hourly_wage DECIMAL(10,2),
  total_power DECIMAL(12,2),
  monthly_hours DECIMAL(10,2),
  allocation_factor VARCHAR(32) COMMENT '折旧/面积/能耗/工资/固定系数',
  allocation_ratio DECIMAL(8,4),
  KEY idx_center (center_type, center_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='部门/工作中心成本属性';

CREATE TABLE IF NOT EXISTS t_cost_expense_input (
  id BIGINT PRIMARY KEY,
  period CHAR(6) NOT NULL COMMENT '会计期间 YYYYMM',
  cost_item_id BIGINT NOT NULL,
  expense_total DECIMAL(14,2) NOT NULL COMMENT '全部费用(1)',
  expense_dept DECIMAL(14,2) COMMENT '部门费用(2)',
  expense_center DECIMAL(14,2) COMMENT '工作中心费用(3)',
  transfer_from BIGINT COMMENT '费用转出中心',
  transfer_to BIGINT COMMENT '费用转入中心',
  transfer_ratio DECIMAL(8,4),
  tail_adjust TINYINT DEFAULT 0 COMMENT '尾差调整标识',
  KEY idx_period_item (period, cost_item_id),
  CONSTRAINT chk_expense_dept CHECK (expense_dept <= expense_total),
  CONSTRAINT chk_expense_center CHECK (expense_center <= expense_dept)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待摊费用录入与转移';

-- ---------- 9. 设备保养与配件生命周期 ----------
CREATE TABLE IF NOT EXISTS t_tpm_maintenance_plan (
  id BIGINT PRIMARY KEY,
  equipment_id BIGINT NOT NULL,
  level VARCHAR(16) NOT NULL COMMENT '日/周/月/季/年保养',
  item_name VARCHAR(100) COMMENT '保养项目',
  cycle_desc VARCHAR(64) COMMENT '周期',
  next_due_date DATE,
  status VARCHAR(16) DEFAULT '待执行',
  KEY idx_equipment (equipment_id, level)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='设备保养计划';

CREATE TABLE IF NOT EXISTS t_tpm_maintenance_record (
  id BIGINT PRIMARY KEY,
  plan_id BIGINT NOT NULL,
  record_no VARCHAR(32) NOT NULL COMMENT 'RBY/ZBY/YBY/JBY/NBY+设备编号+年月+流水',
  executor VARCHAR(64),
  confirm_user VARCHAR(64),
  finish_time DATETIME,
  review_status VARCHAR(16),
  UNIQUE KEY uk_record_no (record_no),
  KEY idx_plan (plan_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='设备保养记录';

CREATE TABLE IF NOT EXISTS t_tpm_part_lifecycle (
  id BIGINT PRIMARY KEY,
  part_material_id BIGINT NOT NULL,
  equipment_id BIGINT NOT NULL,
  life_benchmark VARCHAR(32) COMMENT '寿命基准：运行时间/次数',
  life_value DECIMAL(14,2),
  accumulated_runtime DECIMAL(14,2) DEFAULT 0,
  accumulated_cycles BIGINT DEFAULT 0,
  min_stock DECIMAL(14,3),
  replace_status VARCHAR(16) DEFAULT '正常',
  KEY idx_part_equip (part_material_id, equipment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='设备配件生命周期';

-- ============================================================
-- 说明：
-- 1. 以上表均按 blueprint 核对报告 12.3 设计，字段值域需在《业务规则确认书》中补齐。
-- 2. 编号引擎与任务列表为全局基础能力，建议 S1 阶段优先落地。
-- 3. t_qc_standard 的 AQL 参数、t_cost_expense_input 的分摊比例、
--    t_tpm_part_lifecycle 的寿命阈值，蓝图未给数值，须参数化配置。
-- ============================================================
