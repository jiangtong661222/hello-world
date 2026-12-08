// 印刷工厂 ERP - 前端应用逻辑
// 数据持久化到 localStorage

const STORAGE_KEY = 'print_erp_data';

const PAGE_META = {
  dashboard:   { title: '数据看板', desc: '工厂运营概览' },
  customers:   { title: '客户管理', desc: '维护客户档案与联系方式' },
  quote:       { title: '报价试算', desc: '根据印刷参数快速估算报价' },
  orders:      { title: '订单管理', desc: '跟踪订单状态与交付进度' },
  production:  { title: '生产排程', desc: '按工序查看工单进度' },
  inventory:   { title: '库存管理', desc: '纸张与物料库存台账' }
};

const STEPS = ['设计', '制版', '印刷', '后道', '质检', '入库'];

function seedData() {
  return {
    customers: [
      { id: 1, name: '星辰广告有限公司', contact: '张伟', phone: '138-0013-8000', type: '广告公司' },
      { id: 2, name: '蓝海出版社', contact: '李娜', phone: '139-0013-9000', type: '出版社' },
      { id: 3, name: '优品包装制品厂', contact: '王强', phone: '137-0013-7000', type: '包装厂' },
      { id: 4, name: '创意设计工作室', contact: '陈静', phone: '136-0013-6000', type: '设计公司' }
    ],
    orders: [
      { id: 'SO-2026001', customer: '星辰广告有限公司', product: '宣传册 16P', qty: 5000, amount: 18500, status: '生产中', date: '2026-12-05', step: 2 },
      { id: 'SO-2026002', customer: '蓝海出版社', product: '图书内页', qty: 12000, amount: 42000, status: '待确认', date: '2026-12-06', step: 0 },
      { id: 'SO-2026003', customer: '优品包装制品厂', product: '彩盒包装', qty: 8000, amount: 29600, status: '待发货', date: '2026-12-01', step: 5 },
      { id: 'SO-2026004', customer: '创意设计工作室', product: '海报 4开', qty: 2000, amount: 6400, status: '已完成', date: '2026-11-28', step: 5 },
      { id: 'SO-2026005', customer: '星辰广告有限公司', product: '名片印刷', qty: 10000, amount: 3200, status: '生产中', date: '2026-12-07', step: 3 }
    ],
    inventory: [
      { id: 1, name: '铜版纸 157g', spec: '787×1092', qty: 120, unit: '令', min: 50 },
      { id: 2, name: '胶版纸 80g', spec: '787×1092', qty: 35, unit: '令', min: 50 },
      { id: 3, name: '白卡纸 350g', spec: '889×1194', qty: 68, unit: '令', min: 30 },
      { id: 4, name: '哑光膜', spec: '1.2m×200m', qty: 12, unit: '卷', min: 20 },
      { id: 5, name: ' UV 油墨', spec: '四色套装', qty: 8, unit: '套', min: 5 }
    ]
  };
}

function loadData() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) return JSON.parse(raw);
  } catch (e) {}
  const data = seedData();
  localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
  return data;
}

let data = loadData();
let currentPage = 'dashboard';

function save() {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
}

function money(n) {
  return '¥' + Number(n).toLocaleString('zh-CN');
}

function statusBadge(status) {
  const map = {
    '待确认': 'badge-yellow', '生产中': 'badge-blue',
    '待发货': 'badge-green', '已完成': 'badge-gray'
  };
  return `<span class="badge ${map[status] || 'badge-gray'}">${status}</span>`;
}

function showToast(msg) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.classList.add('show');
  setTimeout(() => el.classList.remove('show'), 2000);
}

function renderDashboard() {
  const totalOrders = data.orders.length;
  const totalValue = data.orders.reduce((s, o) => s + o.amount, 0);
  const inProduction = data.orders.filter(o => o.status === '生产中').length;
  const lowStock = data.inventory.filter(i => i.qty < i.min).length;

  const recent = data.orders.slice(0, 5).map(o => `
    <tr>
      <td><strong>${o.id}</strong></td>
      <td>${o.customer}</td>
      <td>${o.product}</td>
      <td>${money(o.amount)}</td>
      <td>${statusBadge(o.status)}</td>
    </tr>
  `).join('');

  document.getElementById('content').innerHTML = `
    <div class="stats-grid">
      <div class="stat-card">
        <div class="stat-label">订单总数</div>
        <div class="stat-value">${totalOrders}</div>
        <div class="stat-trend up">↑ 本月新增 3 单</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">订单总产值</div>
        <div class="stat-value">${money(totalValue)}</div>
        <div class="stat-trend up">↑ 较上月增长 12%</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">在制工单</div>
        <div class="stat-value">${inProduction}</div>
        <div class="stat-trend">当前生产任务</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">库存预警</div>
        <div class="stat-value" style="color:${lowStock ? 'var(--danger)' : 'var(--text)'}">${lowStock}</div>
        <div class="stat-trend">低于安全库存</div>
      </div>
    </div>
    <div class="card">
      <div class="card-title"><span>最近订单</span></div>
      <table>
        <thead><tr><th>订单号</th><th>客户</th><th>产品</th><th>金额</th><th>状态</th></tr></thead>
        <tbody>${recent}</tbody>
      </table>
    </div>
  `;
}

function renderCustomers() {
  const rows = data.customers.map(c => `
    <tr>
      <td><strong>${c.name}</strong></td>
      <td>${c.contact}</td>
      <td>${c.phone}</td>
      <td><span class="badge badge-blue">${c.type}</span></td>
    </tr>
  `).join('');

  document.getElementById('content').innerHTML = `
    <div class="card">
      <div class="card-title"><span>客户列表（${data.customers.length}）</span><button class="btn" onclick="addCustomer()">+ 新增客户</button></div>
      <table>
        <thead><tr><th>客户名称</th><th>联系人</th><th>电话</th><th>类型</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>
  `;
}

function addCustomer() {
  const name = prompt('客户名称：');
  if (!name) return;
  const contact = prompt('联系人：') || '-';
  const phone = prompt('电话：') || '-';
  const type = prompt('客户类型（如 广告公司）：') || '其他';
  data.customers.push({ id: Date.now(), name, contact, phone, type });
  save();
  renderCustomers();
  showToast('客户已添加');
}

function renderQuote() {
  document.getElementById('content').innerHTML = `
    <div class="card">
      <div class="card-title"><span>印刷报价参数</span></div>
      <div class="form-grid">
        <div class="form-group">
          <label>产品名称</label>
          <input id="q-name" value="宣传册">
        </div>
        <div class="form-group">
          <label>印刷数量（份）</label>
          <input id="q-qty" type="number" value="5000">
        </div>
        <div class="form-group">
          <label>页数（P）</label>
          <input id="q-pages" type="number" value="16">
        </div>
        <div class="form-group">
          <label>色数</label>
          <select id="q-color">
            <option value="1">单色</option>
            <option value="2">双色</option>
            <option value="4" selected>四色</option>
          </select>
        </div>
        <div class="form-group">
          <label>纸张规格</label>
          <select id="q-paper">
            <option value="157">铜版纸 157g</option>
            <option value="128">铜版纸 128g</option>
            <option value="80">胶版纸 80g</option>
            <option value="350">白卡纸 350g</option>
          </select>
        </div>
        <div class="form-group">
          <label>后道工艺</label>
          <select id="q-finish">
            <option value="0">无</option>
            <option value="0.3">覆膜</option>
            <option value="0.5">覆膜 + 烫金</option>
            <option value="0.4">UV</option>
          </select>
        </div>
      </div>
      <div style="margin-top:20px;">
        <button class="btn" onclick="calcQuote()">计算报价</button>
      </div>
    </div>
    <div id="quote-output"></div>
  `;
}

function calcQuote() {
  const qty = +document.getElementById('q-qty').value || 0;
  const pages = +document.getElementById('q-pages').value || 1;
  const color = +document.getElementById('q-color').value;
  const paper = +document.getElementById('q-paper').value;
  const finish = +document.getElementById('q-finish').value;
  const name = document.getElementById('q-name').value || '印刷品';

  // 简化的报价模型：制版费 + 印刷费（按色数和数量）+ 纸张费 + 后道费
  const plateFee = color * 200;
  const printFee = qty * pages / 16 * color * 0.35;
  const paperFee = qty * pages / 16 * paper * 0.004;
  const finishFee = qty * finish;
  const total = Math.round((plateFee + printFee + paperFee + finishFee) * 1.13); // 含13%税

  document.getElementById('quote-output').innerHTML = `
    <div class="quote-result">
      <div style="font-size:13px;color:var(--muted);">${name} · ${qty} 份 · ${pages}P · ${color}色 · ${money(total)} 含税</div>
      <div class="price">${money(total)}</div>
      <div style="font-size:12px;color:var(--muted);">报价有效期 30 天 · 最终价格以正式合同为准</div>
      <div class="quote-breakdown">
        <div class="breakdown-item"><div class="label">制版费</div><div class="val">${money(Math.round(plateFee))}</div></div>
        <div class="breakdown-item"><div class="label">印刷费</div><div class="val">${money(Math.round(printFee))}</div></div>
        <div class="breakdown-item"><div class="label">纸张费</div><div class="val">${money(Math.round(paperFee))}</div></div>
        <div class="breakdown-item"><div class="label">后道费</div><div class="val">${money(Math.round(finishFee))}</div></div>
        <div class="breakdown-item"><div class="label">税金 (13%)</div><div class="val">${money(Math.round((plateFee+printFee+paperFee+finishFee)*0.13))}</div></div>
      </div>
      <div style="margin-top:18px;">
        <button class="btn" onclick="quoteToOrder('${name}', ${qty}, ${total})">转为订单</button>
      </div>
    </div>
  `;
  showToast('报价已计算');
}

function quoteToOrder(product, qty, amount) {
  const customer = data.customers[0]?.name || '未指定客户';
  const id = 'SO-2026' + String(data.orders.length + 1).padStart(3, '0');
  data.orders.unshift({
    id, customer, product, qty, amount, status: '待确认',
    date: new Date().toISOString().slice(0, 10), step: 0
  });
  save();
  showToast('已生成订单 ' + id);
}

function renderOrders() {
  const rows = data.orders.map(o => `
    <tr>
      <td><strong>${o.id}</strong></td>
      <td>${o.customer}</td>
      <td>${o.product}</td>
      <td>${o.qty.toLocaleString()}</td>
      <td>${money(o.amount)}</td>
      <td>${statusBadge(o.status)}</td>
      <td>${o.date}</td>
      <td><button class="btn btn-secondary btn-sm" onclick="advanceOrder('${o.id}')">推进</button></td>
    </tr>
  `).join('');

  document.getElementById('content').innerHTML = `
    <div class="card">
      <div class="card-title"><span>订单列表（${data.orders.length}）</span></div>
      <table>
        <thead><tr><th>订单号</th><th>客户</th><th>产品</th><th>数量</th><th>金额</th><th>状态</th><th>下单日期</th><th>操作</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>
  `;
}

function advanceOrder(id) {
  const o = data.orders.find(x => x.id === id);
  if (!o) return;
  const flow = ['待确认', '生产中', '待发货', '已完成'];
  const idx = flow.indexOf(o.status);
  if (idx < flow.length - 1) {
    o.status = flow[idx + 1];
    save();
    renderOrders();
    showToast(`${id} 已推进至「${o.status}」`);
  } else {
    showToast('订单已完成');
  }
}

function renderProduction() {
  const orders = data.orders.filter(o => o.status === '生产中' || o.status === '待发货');
  const rows = orders.map(o => {
    const stepCells = STEPS.map((s, i) => {
      const cls = i < o.step ? 'done' : (i === o.step ? 'current' : '');
      return `<span class="step ${cls}">${s}</span>`;
    }).join('');
    const pct = Math.round(o.step / (STEPS.length - 1) * 100);
    return `
      <tr>
        <td><strong>${o.id}</strong><br><span style="font-size:12px;color:var(--muted)">${o.product}</span></td>
        <td>${o.customer}</td>
        <td class="progress-cell">
          <div class="progress-bar"><div class="progress-fill" style="width:${pct}%"></div></div>
          <div style="font-size:12px;color:var(--muted);margin-top:4px;">${pct}% 完成</div>
        </td>
        <td><div class="steps">${stepCells}</div></td>
        <td><button class="btn btn-secondary btn-sm" onclick="advanceStep('${o.id}')">下一工序</button></td>
      </tr>
    `;
  }).join('');

  document.getElementById('content').innerHTML = `
    <div class="card">
      <div class="card-title"><span>在制工单（${orders.length}）</span></div>
      <table>
        <thead><tr><th>工单</th><th>客户</th><th>进度</th><th>工序</th><th>操作</th></tr></thead>
        <tbody>${rows || '<tr><td colspan="5" style="text-align:center;color:var(--muted)">暂无在制工单</td></tr>'}</tbody>
      </table>
    </div>
  `;
}

function advanceStep(id) {
  const o = data.orders.find(x => x.id === id);
  if (!o) return;
  if (o.step < STEPS.length - 1) {
    o.step++;
    save();
    renderProduction();
    showToast(`${id} 进入「${STEPS[o.step]}」工序`);
  } else {
    showToast('所有工序已完成');
  }
}

function renderInventory() {
  const rows = data.inventory.map(i => {
    const low = i.qty < i.min;
    return `
      <tr>
        <td><strong>${i.name}</strong></td>
        <td>${i.spec}</td>
        <td class="${low ? 'low-stock' : ''}">${i.qty} ${i.unit}</td>
        <td>${i.min} ${i.unit}</td>
        <td>${low ? '<span class="badge badge-red">需补货</span>' : '<span class="badge badge-green">正常</span>'}</td>
        <td>
          <button class="btn btn-secondary btn-sm" onclick="adjustStock(${i.id}, 10)">+入库</button>
          <button class="btn btn-secondary btn-sm" onclick="adjustStock(${i.id}, -10)">-领用</button>
        </td>
      </tr>
    `;
  }).join('');

  document.getElementById('content').innerHTML = `
    <div class="card">
      <div class="card-title"><span>物料库存（${data.inventory.length}）</span></div>
      <table>
        <thead><tr><th>物料名称</th><th>规格</th><th>当前库存</th><th>安全库存</th><th>状态</th><th>操作</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>
  `;
}

function adjustStock(id, delta) {
  const item = data.inventory.find(x => x.id === id);
  if (!item) return;
  item.qty = Math.max(0, item.qty + delta);
  save();
  renderInventory();
  showToast(`${item.name} 库存已更新为 ${item.qty} ${item.unit}`);
}

function navigate(page) {
  currentPage = page;
  document.querySelectorAll('.nav-item').forEach(btn => {
    btn.classList.toggle('active', btn.dataset.page === page);
  });
  document.getElementById('pageTitle').textContent = PAGE_META[page].title;
  document.getElementById('pageDesc').textContent = PAGE_META[page].desc;
  const renderers = {
    dashboard: renderDashboard, customers: renderCustomers, quote: renderQuote,
    orders: renderOrders, production: renderProduction, inventory: renderInventory
  };
  renderers[page]();
}

document.addEventListener('DOMContentLoaded', () => {
  document.getElementById('today').textContent = new Date().toLocaleDateString('zh-CN', {
    year: 'numeric', month: 'long', day: 'numeric', weekday: 'long'
  });
  document.getElementById('nav').addEventListener('click', e => {
    const btn = e.target.closest('.nav-item');
    if (btn) navigate(btn.dataset.page);
  });
  navigate('dashboard');
});
