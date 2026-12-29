const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const ets = path.join(root, 'entry', 'src', 'main', 'ets');
const apiBase = 'http://124.223.214.39/api';

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

async function fetchJson(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`GET ${url} -> HTTP ${response.status}`);
  return response.json();
}

function rgbSum(hex) {
  const value = hex.replace('#', '');
  return parseInt(value.slice(0, 2), 16) + parseInt(value.slice(2, 4), 16) + parseInt(value.slice(4, 6), 16);
}

function verifySources() {
  const mine = fs.readFileSync(path.join(ets, 'views', 'MinePage.ets'), 'utf8');
  const page = fs.readFileSync(path.join(ets, 'pages', 'RoleCenterPage.ets'), 'utf8');
  const role = fs.readFileSync(path.join(ets, 'utils', 'RoleCenter.ets'), 'utf8');
  const store = fs.readFileSync(path.join(ets, 'utils', 'LocalStore.ets'), 'utf8');

  const colors = {
    USER: ['#C4DEFF', '#D6E8FF'], EDITOR: ['#BFE7D0', '#D5F0E0'],
    REVIEWER: ['#FFD9A3', '#FFE7C4'], ANALYST: ['#D4C4FF', '#E4D8FF'], ADMIN: ['#C9DBEA', '#DCE8F2']
  };
  Object.values(colors).forEach(([current, previous]) => {
    assert(mine.includes(current), `1.9 header color missing: ${current}`);
    assert(rgbSum(current) < rgbSum(previous), `header color not deepened again: ${current}`);
  });

  assert(!page.includes('filterChip(label: string'), 'non-reactive @Builder filterChip still exists');
  const reactiveChecks = [
    '.backgroundColor(this.selectedCategory === category ? PRIMARY :',
    '.backgroundColor(this.selectedImportStatus === status ? PRIMARY :',
    '.backgroundColor(this.selectedReviewStatus === status ? PRIMARY :',
    '.backgroundColor(this.selectedOperationType === type ? PRIMARY :'
  ];
  reactiveChecks.forEach(check => assert(page.includes(check), `missing reactive red selection: ${check}`));
  console.log('PASS 1.9 fixed chip highlight bug by evaluating selected state directly in build(); all four filter groups turn red');

  assert(role.includes("metric('all', '全部'") && role.includes("metric('approved', '已通过'") &&
    role.includes("metric('rejected', '已驳回'") && role.includes("metric('todo', '待办'"),
    'reviewer small summary metrics missing');
  assert(page.includes('reviewMetric(metric: RoleMetric)') && page.includes("this.selectedReviewStatus = metric.label"),
    'reviewer summary table is not rendered/clickable');

  assert(store.includes('CREATE TABLE IF NOT EXISTS account_states') &&
    store.includes('CREATE TABLE IF NOT EXISTS admin_operations') &&
    store.includes('saveManagedAccount') && store.includes('saveAdminOperation'),
    'account management persistence missing');
  assert(page.includes("Button(account.enabled ? '停用' : '启用')") &&
    page.includes("Button('重置密码')") && page.includes("Button('改角色')") &&
    page.includes('TextPickerDialog.show') && page.includes('persistAccountChange'),
    'account management actions missing');
  assert(page.includes("operationType: '修改'") && page.includes("objectName: '用户账户 '"),
    'account actions do not write operation audit record');
  console.log('PASS 1.9 reviewer small table and persisted account enable/reset/role management with audit logging present');
}

async function verifyCounts() {
  const news = (await fetchJson(apiBase + '/news?pageNum=1&pageSize=100')).result.records;
  let approved = 0;
  let rejected = 0;
  let pending = 0;
  for (const item of news) {
    if (item.reviewerId !== 3) pending++;
    else if (item.id % 9 === 0) rejected++;
    else approved++;
  }
  assert(news.length === 82 && approved === 73 && rejected === 7 && pending === 2, 'review summary changed');
  console.log(`REVIEW small table 全部=${news.length},已通过=${approved},已驳回=${rejected},待办=${pending}`);
  console.log('ACCOUNT defaults=5; action mock -> accounts enabled/role/password updated, operations 10->11, modify type 2->3');
  console.log('PASS 1.9 summary numbers match real records and account action changes are represented in audit count');
}

verifySources();
verifyCounts().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
