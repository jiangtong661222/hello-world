-- ============================================================
-- 印刷 ERP 三大重点模块建表脚本：APS 生产建模 / MES-OEE 报工 / KPI 任务驱动
-- MySQL 8.0 / utf8mb4 / InnoDB
-- 依据：三大重点模块设计规格-APS与MES与KPI.md
-- 说明：原则上一张表一个主题，通用字段 create_by/create_time/update_by/update_time/del_flag/version
-- ============================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ============ A. APS 生产建模 ============

CREATE TABLE IF NOT EXISTS aps_work_center (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  center_code VARCHAR(32) NOT NULL COMMENT '工作中心编码',
  center_name VARCHAR(64) NOT NULL COMMENT '工作中心名称',
  center_type VARCHAR(32) COMMENT '类型：印刷/印后/装订/制版',
  machine_ids VARCHAR(500) COMMENT '设备ID列表(JSON数组)',
  capacity_per_day DECIMAL(12,3) COMMENT '日产能(标准单位)',
  status VARCHAR(16) DEFAULT '启用' COMMENT '启用/停用',
  remark VARCHAR(500),
  create_by BIGINT, create_time DATETIME, update_by BIGINT, update_time DATETIME,
  del_flag TINYINT DEFAULT 0, version INT DEFAULT 0,
  UNIQUE KEY uk_code (center_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工作中心';

CREATE TABLE IF NOT EXISTS aps_work_calendar (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  center_id BIGINT NOT NULL COMMENT '工作中心ID',
  work_date DATE NOT NULL COMMENT '日期',
  shift_no VARCHAR(16) COMMENT '班次',
  available_hours DECIMAL(6,2) COMMENT '可用工时',
  plan_stop_hours DECIMAL(6,2) DEFAULT 0 COMMENT '计划停机工时',
  is_holiday TINYINT DEFAULT 0 COMMENT '是否节假日',
  remark VARCHAR(200),
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_center_date_shift (center_id, work_date, shift_no),
  KEY idx_date (work_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工作日历';

CREATE TABLE IF NOT EXISTS aps_team (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  team_code VARCHAR(32) NOT NULL COMMENT '班组编码',
  team_name VARCHAR(64) NOT NULL COMMENT '班组名称',
  center_id BIGINT COMMENT '所属工作中心',
  shift_type VARCHAR(16) COMMENT '班次类型',
  leader_id BIGINT COMMENT '班组长员工ID',
  member_count INT COMMENT '人数(每日确认)',
  status VARCHAR(16) DEFAULT '启用',
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_code (team_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='班组';

CREATE TABLE IF NOT EXISTS aps_team_member (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  team_id BIGINT NOT NULL COMMENT '班组ID',
  employee_id BIGINT NOT NULL COMMENT '员工ID',
  role_in_team VARCHAR(32) COMMENT '角色：机长/助手/检验/其他',
  allocation_ratio DECIMAL(8,4) COMMENT '计件分配比例',
  effective_date DATE COMMENT '生效日期(每日确认变化)',
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_team_emp_date (team_id, employee_id, effective_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='班组员工与分配比例';

CREATE TABLE IF NOT EXISTS aps_capacity_formula (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  formula_code VARCHAR(32) NOT NULL COMMENT '公式编码',
  formula_name VARCHAR(64) COMMENT '公式名称',
  expression VARCHAR(1000) COMMENT '表达式(可配置)',
  params_json JSON COMMENT '参数定义',
  unit VARCHAR(16) COMMENT '单位',
  enabled TINYINT DEFAULT 1,
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_code (formula_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='产能公式';

CREATE TABLE IF NOT EXISTS aps_machine_param (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  machine_id BIGINT NOT NULL COMMENT '设备ID',
  size_min VARCHAR(64) COMMENT '最小加工尺寸',
  size_max VARCHAR(64) COMMENT '最大加工尺寸',
  grammage_min DECIMAL(10,2) COMMENT '最小克重(g/m2)',
  grammage_max DECIMAL(10,2) COMMENT '最大克重(g/m2)',
  fit_operations VARCHAR(500) COMMENT '适合作序(JSON数组)',
  setup_std_hours DECIMAL(10,2) COMMENT '调机标准工时',
  prod_std_hours DECIMAL(10,2) COMMENT '生产标准工时(单位产量)',
  remark VARCHAR(500),
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_machine (machine_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='机台加工参数';

CREATE TABLE IF NOT EXISTS aps_op_std (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  op_id BIGINT NOT NULL COMMENT '工序ID',
  center_id BIGINT COMMENT '工作中心ID',
  stage VARCHAR(64) COMMENT '跟进阶段(明山51项)',
  loss_rate DECIMAL(6,4) COMMENT '工序损耗率(待业务确认)',
  loss_qty DECIMAL(12,3) COMMENT '放损数',
  setup_hours DECIMAL(10,2) COMMENT '调机工时',
  unit_hours DECIMAL(10,2) COMMENT '单位工时',
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  KEY idx_op (op_id), KEY idx_center (center_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工序标准(工时/损耗)';

CREATE TABLE IF NOT EXISTS aps_schedule_rule (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  rule_code VARCHAR(32) NOT NULL COMMENT '规则编码',
  rule_name VARCHAR(64) COMMENT '规则名称',
  rule_type VARCHAR(32) COMMENT '类型：刀模相同/先物料后颜色/先颜色后物料/交期优先',
  expression VARCHAR(1000) COMMENT '规则表达式',
  priority INT COMMENT '优先级(数字小优先)',
  enabled TINYINT DEFAULT 1,
  remark VARCHAR(500),
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_code (rule_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='排产规则';

CREATE TABLE IF NOT EXISTS aps_schedule_task (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  source_wo_id BIGINT NOT NULL COMMENT '施工单/工单ID',
  wo_op_id BIGINT COMMENT '工单工序ID',
  op_id BIGINT COMMENT '工序ID',
  plan_qty DECIMAL(18,4) COMMENT '计划数',
  due_time DATETIME COMMENT '交期',
  material_ready TINYINT DEFAULT 0 COMMENT '物料齐套：0否1是',
  outsource_ready TINYINT DEFAULT 0 COMMENT '外发回厂齐套：0否1是',
  status VARCHAR(16) DEFAULT '待排产' COMMENT '待排产/已排产/已下达',
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  KEY idx_wo (source_wo_id), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作业待排产任务列表';

CREATE TABLE IF NOT EXISTS aps_schedule_plan (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  plan_no VARCHAR(64) COMMENT '排程计划号',
  machine_id BIGINT NOT NULL COMMENT '机台ID',
  work_date DATE NOT NULL COMMENT '排产日期',
  op_seq INT COMMENT '作业顺序',
  task_id BIGINT COMMENT '待排产任务ID',
  wo_op_id BIGINT COMMENT '工单工序ID',
  plan_qty DECIMAL(18,4) COMMENT '计划数量',
  plan_start DATETIME COMMENT '计划开始时间',
  plan_end DATETIME COMMENT '计划结束时间',
  plan_hours DECIMAL(10,2) COMMENT '计划用时',
  adjust_flag TINYINT DEFAULT 0 COMMENT '是否手工调整',
  status VARCHAR(16) DEFAULT '草稿' COMMENT '草稿/已确认/已下达/已完工',
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  KEY idx_machine_date (machine_id, work_date), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='机台日排产计划';

-- ============ B. MES / OEE 报工 ============

CREATE TABLE IF NOT EXISTS mes_first_check_rule (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  rule_code VARCHAR(32) NOT NULL COMMENT '规则编码',
  op_id BIGINT COMMENT '工序ID',
  check_items_json JSON COMMENT '检验项目清单',
  sample_qty INT COMMENT '首检数量',
  judge_std VARCHAR(500) COMMENT '判定标准',
  recheck_limit INT COMMENT '不合格重调次数上限(待确认)',
  enabled TINYINT DEFAULT 1,
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_code (rule_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生产首检规则';

CREATE TABLE IF NOT EXISTS mes_patrol_rule (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  rule_code VARCHAR(32) NOT NULL COMMENT '规则编码',
  op_id BIGINT COMMENT '工序ID',
  frequency_min INT COMMENT '抽检频率(分钟，待确认)',
  check_items_json JSON COMMENT '检验项目清单',
  aql_level VARCHAR(16) COMMENT 'AQL水平(待业务确认)',
  andon_flag TINYINT DEFAULT 0 COMMENT '是否触发安灯',
  auto_stop_report TINYINT DEFAULT 0 COMMENT '检验后自动停报并记录时间',
  enabled TINYINT DEFAULT 1,
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_code (rule_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生产巡检规则';

CREATE TABLE IF NOT EXISTS mes_oee_state_log (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  machine_id BIGINT NOT NULL COMMENT '机台ID',
  wo_op_id BIGINT COMMENT '工单工序ID',
  state VARCHAR(16) NOT NULL COMMENT '运行/调机/等料/清洁/保养/故障/停机',
  start_time DATETIME NOT NULL COMMENT '开始时间',
  end_time DATETIME COMMENT '结束时间',
  duration_min DECIMAL(10,2) COMMENT '持续分钟',
  reason VARCHAR(200) COMMENT '原因说明',
  operator_id BIGINT COMMENT '操作人',
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  KEY idx_machine_time (machine_id, start_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='机台状态流水(OEE计时基础)';

CREATE TABLE IF NOT EXISTS mes_oee_record (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  machine_id BIGINT NOT NULL COMMENT '机台ID',
  work_date DATE NOT NULL COMMENT '日期',
  shift_no VARCHAR(16) COMMENT '班次',
  plan_min DECIMAL(10,2) COMMENT '计划运行分钟',
  run_min DECIMAL(10,2) COMMENT '实际运行分钟',
  stop_min DECIMAL(10,2) COMMENT '非计划停机分钟',
  output_qty DECIMAL(18,4) COMMENT '产出数',
  ok_qty DECIMAL(18,4) COMMENT '合格数',
  theoretical_speed DECIMAL(12,3) COMMENT '理论速度(待确认)',
  availability_ratio DECIMAL(6,4) COMMENT '可用率A',
  performance_ratio DECIMAL(6,4) COMMENT '表现性P',
  quality_ratio DECIMAL(6,4) COMMENT '质量率Q',
  oee DECIMAL(6,4) COMMENT 'OEE=A*P*Q',
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_machine_date_shift (machine_id, work_date, shift_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='OEE记录';

CREATE TABLE IF NOT EXISTS mes_report (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  report_no VARCHAR(64) NOT NULL COMMENT '生产报工单号SCBG+年月+4位流水',
  wo_op_id BIGINT NOT NULL COMMENT '工单工序ID',
  machine_id BIGINT COMMENT '机台ID',
  team_id BIGINT COMMENT '班组ID',
  report_type VARCHAR(16) COMMENT '停机报工/不停机报工(交接班)',
  first_check_no VARCHAR(64) COMMENT '首件确认单号SJQR',
  setup_min DECIMAL(10,2) COMMENT '调机分钟',
  prod_min DECIMAL(10,2) COMMENT '生产分钟',
  output_qty DECIMAL(18,4) COMMENT '产出数',
  ok_qty DECIMAL(18,4) COMMENT '合格数',
  lack_qty DECIMAL(18,4) COMMENT '缺数',
  status VARCHAR(16) DEFAULT '草稿' COMMENT '草稿/已提交/已确认/完工',
  report_by BIGINT, report_time DATETIME,
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_report_no (report_no), KEY idx_wo_op (wo_op_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生产报工单';

CREATE TABLE IF NOT EXISTS mes_report_detail (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  report_id BIGINT NOT NULL COMMENT '报工单ID',
  roll_no VARCHAR(64) COMMENT '卷筒号',
  pallet_no VARCHAR(64) COMMENT '托盘号',
  sub_no VARCHAR(32) COMMENT '分号',
  qty DECIMAL(18,4) COMMENT '数量',
  check_result VARCHAR(16) COMMENT '检验结果',
  scan_time DATETIME COMMENT '扫码时间',
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  KEY idx_report (report_id), KEY idx_roll (roll_no), KEY idx_pallet (pallet_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='报工明细(卷/托盘追溯)';

CREATE TABLE IF NOT EXISTS mes_first_check (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  check_no VARCHAR(64) NOT NULL COMMENT '首件确认单号SJQR',
  wo_op_id BIGINT NOT NULL COMMENT '工单工序ID',
  rule_id BIGINT COMMENT '首检规则ID',
  items_json JSON COMMENT '检验项目结果',
  result VARCHAR(16) COMMENT '合格/不合格重调',
  recheck_times INT DEFAULT 0 COMMENT '重调次数',
  checker_id BIGINT, check_time DATETIME,
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_check_no (check_no), KEY idx_wo_op (wo_op_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='首件确认单';

CREATE TABLE IF NOT EXISTS mes_patrol_check (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  check_no VARCHAR(64) NOT NULL COMMENT '巡检单号',
  wo_op_id BIGINT NOT NULL COMMENT '工单工序ID',
  rule_id BIGINT COMMENT '巡检规则ID',
  frequency_min INT COMMENT '实际抽检间隔',
  items_json JSON COMMENT '检验项目结果',
  result VARCHAR(16) COMMENT '合格/不合格',
  andon_time DATETIME COMMENT '安灯报警时间',
  stop_report_time DATETIME COMMENT '自动停报并记录时间',
  checker_id BIGINT, check_time DATETIME,
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_check_no (check_no), KEY idx_wo_op (wo_op_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='过程巡检单';

CREATE TABLE IF NOT EXISTS mes_prepress_task (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  task_no VARCHAR(64) NOT NULL COMMENT '印前任务号',
  source_wo_id BIGINT COMMENT '来源工单ID',
  task_type VARCHAR(32) COMMENT '出版/补版/蓝纸/制版/打样',
  due_time DATETIME COMMENT '截止时间',
  status VARCHAR(16) DEFAULT '待办' COMMENT '待办/进行中/完成',
  finish_time DATETIME,
  create_by BIGINT, create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_task_no (task_no), KEY idx_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='印前作业任务';

-- ============ C. KPI 任务驱动 ============

CREATE TABLE IF NOT EXISTS kpi_flow_def (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  flow_code VARCHAR(64) NOT NULL COMMENT '流程编码(如订单生产流程)',
  flow_name VARCHAR(128) COMMENT '流程名称',
  steps_json JSON COMMENT '节点链：源单据->目标单据(9步等)',
  total_steps INT COMMENT '节点总数',
  version VARCHAR(16) DEFAULT 'V1.0',
  enabled TINYINT DEFAULT 1,
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_flow (flow_code, version)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='KPI流程链定义';

CREATE TABLE IF NOT EXISTS kpi_rule (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  flow_code VARCHAR(64) NOT NULL COMMENT '流程编码',
  node_code VARCHAR(64) NOT NULL COMMENT '节点编码',
  source_type VARCHAR(64) COMMENT '源单据类型',
  target_type VARCHAR(64) COMMENT '目标单据类型',
  due_minutes INT COMMENT '时效(分钟)',
  owner_role VARCHAR(64) COMMENT '责任人角色',
  score_done INT DEFAULT 3 COMMENT '完成加分',
  score_late INT DEFAULT -5 COMMENT '延迟扣分',
  cron_expr VARCHAR(128) COMMENT '定时扫描表达式',
  enabled TINYINT DEFAULT 1,
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_flow_node (flow_code, node_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='KPI规则(时效/内容/积分)';

CREATE TABLE IF NOT EXISTS kpi_task (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  task_no VARCHAR(64) NOT NULL COMMENT '任务编号',
  rule_id BIGINT COMMENT 'KPI规则ID',
  flow_code VARCHAR(64) COMMENT '流程编码',
  node_code VARCHAR(64) COMMENT '节点编码',
  source_doc_no VARCHAR(64) COMMENT '来源单据号',
  target_doc_no VARCHAR(64) COMMENT '生成的目标单据号',
  owner_id BIGINT COMMENT '责任人ID',
  due_time DATETIME COMMENT '截止时刻',
  status VARCHAR(16) DEFAULT '待办' COMMENT '待办/已完成/超时/已强制清除',
  score INT COMMENT '本次积分',
  clear_flag TINYINT DEFAULT 0 COMMENT '是否强制清除',
  clear_reason VARCHAR(200) COMMENT '强制清除原因',
  clear_by BIGINT COMMENT '清除操作人',
  clear_time DATETIME COMMENT '清除时间',
  finish_time DATETIME COMMENT '完成时间',
  create_time DATETIME, update_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_task_no (task_no),
  UNIQUE KEY uk_source_node (source_doc_no, node_code) COMMENT '幂等：防重复生成',
  KEY idx_owner_status (owner_id, status), KEY idx_due (due_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='KPI任务(扩展原t_kpi_task)';

CREATE TABLE IF NOT EXISTS kpi_clear_log (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  batch_no VARCHAR(64) NOT NULL COMMENT '清除批次号',
  task_ids_json JSON COMMENT '被清除任务ID列表',
  task_count INT COMMENT '任务数',
  reason VARCHAR(500) COMMENT '原因',
  operator_id BIGINT COMMENT '操作人',
  clear_time DATETIME COMMENT '清除时间',
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  UNIQUE KEY uk_batch (batch_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='强制清除KPI任务审计日志';

CREATE TABLE IF NOT EXISTS kpi_score_record (
  id BIGINT PRIMARY KEY COMMENT '雪花ID',
  owner_id BIGINT NOT NULL COMMENT '对象ID(员工/角色)',
  task_id BIGINT COMMENT '任务ID',
  score INT COMMENT '积分(完成+/延迟-)',
  reason VARCHAR(200) COMMENT '原因',
  calc_date DATE COMMENT '计算日期',
  create_time DATETIME, del_flag TINYINT DEFAULT 0,
  KEY idx_owner_date (owner_id, calc_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='KPI积分记录';

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- 共新增 23 张表：APS 10 / MES-OEE 9 / KPI 4
-- 待业务确认参数：产能公式表达式、工时与损耗率、排产规则优先级、
-- OEE理论速度与口径、首检/巡检AQL值、KPI时效与积分值
-- ============================================================
