-- ============================================================
-- 上海明山印务 印刷 ERP - MySQL 8.0 初始化脚本
-- 第一轮设计草案，字段字典确认后需细化调整
-- 字符集 utf8mb4 / 引擎 InnoDB / 雪花ID主键
-- ============================================================

CREATE DATABASE IF NOT EXISTS `print_erp`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;
USE `print_erp`;

-- ---------- 通用说明 ----------
-- 所有业务表通用字段：create_by, create_time, update_by, update_time, del_flag, version
-- 金额/数量：DECIMAL(18,4)；主键：BIGINT 雪花ID

-- ============================================================
-- 一、基础档案
-- ============================================================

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

CREATE TABLE t_bas_supplier (
  id BIGINT PRIMARY KEY,
  supplier_no VARCHAR(32) NOT NULL,
  supplier_name VARCHAR(200) NOT NULL,
  supplier_type VARCHAR(32) COMMENT '供应商/外协加工商',
  category VARCHAR(32),
  contact_name VARCHAR(64), contact_phone VARCHAR(64),
  payment_days INT DEFAULT 0,
  status TINYINT DEFAULT 1,
  create_time DATETIME, del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_supplier_no (supplier_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='供应商档案';

CREATE TABLE t_bas_warehouse (
  id BIGINT PRIMARY KEY,
  warehouse_no VARCHAR(32) NOT NULL,
  warehouse_name VARCHAR(100) NOT NULL,
  location_json JSON COMMENT '库区库位配置',
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_warehouse_no (warehouse_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='仓库设置';

-- ============================================================
-- 二、销售管理
-- ============================================================

CREATE TABLE t_so_order (
  id BIGINT PRIMARY KEY,
  order_no VARCHAR(32) NOT NULL COMMENT '销售订单号 SO+日期+序列',
  customer_id BIGINT NOT NULL,
  order_date DATE NOT NULL,
  delivery_date DATE COMMENT '要求交货日期',
  status VARCHAR(32) NOT NULL COMMENT '待确认/已确认/生产中/待发货/待对账/待开票/已完成/已作废',
  total_qty DECIMAL(18,4),
  total_amount DECIMAL(18,4) COMMENT '含税金额',
  tax_rate DECIMAL(6,4) DEFAULT 0.13,
  remark VARCHAR(500),
  create_by BIGINT, create_time DATETIME, update_by BIGINT, update_time DATETIME,
  del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_order_no (order_no),
  KEY idx_customer (customer_id), KEY idx_date (order_date), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售订单主表';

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

CREATE TABLE t_so_delivery (
  id BIGINT PRIMARY KEY,
  delivery_no VARCHAR(32) NOT NULL COMMENT '送货通知单号',
  so_order_id BIGINT,
  customer_id BIGINT,
  plan_date DATE,
  status VARCHAR(32),
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_delivery_no (delivery_no), KEY idx_so (so_order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='送货通知单';

CREATE TABLE t_so_reconcile (
  id BIGINT PRIMARY KEY,
  reconcile_no VARCHAR(32) NOT NULL,
  customer_id BIGINT,
  amount DECIMAL(18,4),
  tax_amount DECIMAL(18,4),
  status VARCHAR(32),
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_reconcile_no (reconcile_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='销售对账单';

-- ============================================================
-- 三、生产运营与执行
-- ============================================================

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
  status VARCHAR(32) NOT NULL COMMENT '待排程/已排程/领料中/生产中/待质检/入库/已完工',
  plan_start DATETIME, plan_end DATETIME, actual_start DATETIME, actual_end DATETIME,
  create_by BIGINT, create_time DATETIME, update_by BIGINT, update_time DATETIME,
  del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_wo_no (wo_no),
  KEY idx_so (so_order_id), KEY idx_stage (current_stage), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生产工单主表';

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
  team_id BIGINT, machine_id BIGINT,
  status VARCHAR(32),
  KEY idx_wo (wo_id), KEY idx_op (op_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工单工序明细';

-- 产量上报明细
CREATE TABLE t_mo_output_report (
  id BIGINT PRIMARY KEY,
  report_no VARCHAR(32) NOT NULL,
  wo_id BIGINT, wo_op_id BIGINT,
  op_id BIGINT, machine_id BIGINT, team_id BIGINT, worker_id BIGINT,
  report_qty DECIMAL(18,4), unqualified_qty DECIMAL(18,4),
  work_hours DECIMAL(10,2), setup_hours DECIMAL(10,2),
  report_date DATE,
  create_time DATETIME,
  UNIQUE KEY uk_report_no (report_no),
  KEY idx_wo_date (wo_id, report_date), KEY idx_date (report_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='产量上报明细';

-- ============================================================
-- 四、采购管理
-- ============================================================

CREATE TABLE t_po_order (
  id BIGINT PRIMARY KEY,
  po_no VARCHAR(32) NOT NULL COMMENT '采购订单号',
  supplier_id BIGINT NOT NULL,
  order_date DATE NOT NULL,
  delivery_date DATE,
  total_amount DECIMAL(18,4),
  status VARCHAR(32),
  create_by BIGINT, create_time DATETIME, del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_po_no (po_no), KEY idx_supplier (supplier_id), KEY idx_date (order_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购订单主表';

CREATE TABLE t_po_order_line (
  id BIGINT PRIMARY KEY,
  po_id BIGINT NOT NULL,
  line_no INT,
  material_id BIGINT NOT NULL,
  qty DECIMAL(18,4),
  price DECIMAL(18,4),
  amount DECIMAL(18,4),
  received_qty DECIMAL(18,4) DEFAULT 0,
  KEY idx_po (po_id), KEY idx_material (material_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购订单明细';

-- ============================================================
-- 五、库存
-- ============================================================

CREATE TABLE t_inv_stock (
  id BIGINT PRIMARY KEY,
  material_type VARCHAR(16) NOT NULL COMMENT 'MATERIAL材料 / PRODUCT成品',
  material_id BIGINT NOT NULL,
  warehouse_id BIGINT NOT NULL,
  location_id BIGINT COMMENT '库位',
  batch_no VARCHAR(64) COMMENT '批次',
  qty DECIMAL(18,4) NOT NULL COMMENT '实物库存',
  occupied_qty DECIMAL(18,4) DEFAULT 0 COMMENT '占用量',
  in_transit_qty DECIMAL(18,4) DEFAULT 0 COMMENT '在途采购量',
  amount DECIMAL(18,4) COMMENT '金额(移动加权)',
  create_time DATETIME, update_time DATETIME, version INT DEFAULT 0,
  UNIQUE KEY uk_stock (material_type, material_id, warehouse_id, batch_no),
  KEY idx_material (material_type, material_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='库存台账';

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
  price DECIMAL(18,4), amount DECIMAL(18,4),
  ref_no VARCHAR(64) COMMENT '关联单据号',
  tx_time DATETIME NOT NULL,
  KEY idx_material_time (material_type, material_id, tx_time),
  KEY idx_ref (ref_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='出入库流水';

-- ============================================================
-- 六、质量管理
-- ============================================================

CREATE TABLE t_qc_inspection (
  id BIGINT PRIMARY KEY,
  inspection_no VARCHAR(32) NOT NULL,
  inspection_type VARCHAR(16) NOT NULL COMMENT 'IQC进料/PQC过程/FQC成品/OUT发外',
  source_type VARCHAR(32), source_no VARCHAR(64),
  aql_standard VARCHAR(64) COMMENT 'AQL抽样方案',
  sample_qty INT, qualified_qty INT, unqualified_qty INT,
  pass_rate DECIMAL(6,4),
  result VARCHAR(16) COMMENT '合格/让步接收/退货',
  inspector_id BIGINT, inspect_time DATETIME,
  create_time DATETIME,
  UNIQUE KEY uk_inspection_no (inspection_no),
  KEY idx_source (source_no), KEY idx_type_time (inspection_type, inspect_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='检验单';

CREATE TABLE t_qc_incident (
  id BIGINT PRIMARY KEY,
  incident_no VARCHAR(32) NOT NULL,
  source_type VARCHAR(32), source_no VARCHAR(64),
  severity VARCHAR(32), description TEXT,
  handling VARCHAR(32) COMMENT '处理方式:补单/退货/报废/返工',
  related_wo_id BIGINT, status VARCHAR(32),
  create_time DATETIME,
  UNIQUE KEY uk_incident_no (incident_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='质量事故报告';

-- ============================================================
-- 七、财务与成本
-- ============================================================

CREATE TABLE t_fin_ledger (
  id BIGINT PRIMARY KEY,
  ledger_no VARCHAR(32) NOT NULL,
  ledger_type VARCHAR(16) NOT NULL COMMENT 'AR应收 / AP应付',
  party_id BIGINT, party_type VARCHAR(16),
  ref_no VARCHAR(64),
  amount DECIMAL(18,4) NOT NULL,
  settled_amount DECIMAL(18,4) DEFAULT 0,
  due_date DATE,
  status VARCHAR(16) COMMENT '未结/部分结/已结',
  create_time DATETIME,
  KEY idx_party (party_type, party_id), KEY idx_due (due_date), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='应收应付流水';

CREATE TABLE t_cost_order (
  id BIGINT PRIMARY KEY,
  so_order_id BIGINT NOT NULL,
  revenue_amount DECIMAL(18,4),
  material_cost DECIMAL(18,4),
  outsource_cost DECIMAL(18,4),
  labor_cost DECIMAL(18,4),
  aux_allocated DECIMAL(18,4) COMMENT '辅料分摊',
  overhead_allocated DECIMAL(18,4) COMMENT '制造费用分摊',
  total_cost DECIMAL(18,4),
  gross_profit DECIMAL(18,4),
  gross_margin DECIMAL(6,4),
  calc_time DATETIME,
  KEY idx_so (so_order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单成本归集';

-- ============================================================
-- 八、权限、OA 与 KPI
-- ============================================================

CREATE TABLE t_sys_user (
  id BIGINT PRIMARY KEY,
  username VARCHAR(64) NOT NULL,
  password_hash VARCHAR(128) NOT NULL,
  real_name VARCHAR(64), dept_id BIGINT,
  status TINYINT DEFAULT 1,
  last_login DATETIME,
  UNIQUE KEY uk_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户';

CREATE TABLE t_sys_role (
  id BIGINT PRIMARY KEY,
  role_code VARCHAR(64) NOT NULL,
  role_name VARCHAR(64),
  data_scope VARCHAR(16) COMMENT '全部/本部门/本人',
  UNIQUE KEY uk_role_code (role_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色';

CREATE TABLE t_sys_menu (
  id BIGINT PRIMARY KEY,
  parent_id BIGINT, menu_name VARCHAR(64), path VARCHAR(200),
  permission VARCHAR(100) COMMENT '权限标识 如 so:order:add',
  menu_type TINYINT COMMENT '1目录 2菜单 3按钮', sort_no INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜单与权限点';

CREATE TABLE t_oa_flow (
  id BIGINT PRIMARY KEY,
  flow_code VARCHAR(64) NOT NULL, flow_name VARCHAR(64),
  version INT, nodes_json JSON COMMENT '节点与条件配置', status TINYINT,
  UNIQUE KEY uk_flow_version (flow_code, version)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='审批流模型';

CREATE TABLE t_kpi_task (
  id BIGINT PRIMARY KEY,
  task_no VARCHAR(64) NOT NULL,
  flow_code VARCHAR(64) COMMENT '流程编码',
  node_code VARCHAR(64) COMMENT '节点编码',
  ref_no VARCHAR(64) COMMENT '关联单据号',
  owner_id BIGINT COMMENT '责任人',
  due_time DATETIME COMMENT '时效',
  status VARCHAR(16) COMMENT '待办/已完成/超时',
  finish_time DATETIME,
  KEY idx_flow_node (flow_code, node_code), KEY idx_owner (owner_id), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='KPI流程任务';

-- ============================================================
-- 报表预聚合表（示例：订单毛利）
-- ============================================================

CREATE TABLE t_rpt_order_profit (
  id BIGINT PRIMARY KEY,
  stat_date DATE NOT NULL,
  customer_id BIGINT,
  product_id BIGINT,
  sales_user_id BIGINT,
  order_count INT,
  revenue DECIMAL(18,4),
  cost DECIMAL(18,4),
  profit DECIMAL(18,4),
  KEY idx_stat_date (stat_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单毛利报表预聚合';

-- ============================================================
-- END
-- ============================================================
