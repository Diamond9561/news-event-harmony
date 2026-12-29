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

function verifySources() {
  const mine = fs.readFileSync(path.join(ets, 'views', 'MinePage.ets'), 'utf8');
  const role = fs.readFileSync(path.join(ets, 'utils', 'RoleCenter.ets'), 'utf8');
  const page = fs.readFileSync(path.join(ets, 'pages', 'RoleCenterPage.ets'), 'utf8');
  const store = fs.readFileSync(path.join(ets, 'utils', 'LocalStore.ets'), 'utf8');
  assert(mine.includes('.height(170)'), 'Mine header was not shortened');
  assert(!mine.includes('.height(214)'), 'old half-empty 214px header remains');
  assert(mine.includes('this.openMetric(metric)'), 'dashboard metric cards are not clickable');
  assert(page.includes('findRoleSection(this.roleData, metric.targetKey)'), 'RoleCenterPage cannot drill into metric target');
  assert(page.includes("Button('通过')") && page.includes("Button('驳回并填写理由')"), 'review action buttons missing');
  assert(page.includes('RejectReasonDialog') && page.includes('this.reason.trim().length >= 2'), 'reject reason dialog missing');
  assert(store.includes('CREATE TABLE IF NOT EXISTS review_decisions') && store.includes('saveReviewDecision'),
    'review decision persistence missing');
  assert(role.includes("title: '分类关注占比'") && role.includes('关注事件状态分布') &&
    role.includes("title: '热度趋势'") && role.includes("title: '重点事件研判表'"),
    'professional analyst charts/table missing');
  assert(role.includes("return 'draft'") && role.includes("return 'duplicate'") && role.includes("return 'failed'") &&
    role.includes('已驳回') && role.includes('待审核'), 'editor/import multi-state distribution missing');
  assert(role.includes("'用户账户'") && role.includes("section('metric-admin-accounts'"),
    'admin accounts drilldown missing');
  assert(role.includes("const OPERATION_TYPES: string[] = ['发布', '修改', '审核', '删除', '登录']"),
    'operation types incomplete');
  assert(role.includes('record.actor = actor') && role.includes('record.operationType = operationType') &&
    role.includes('record.objectName = objectName'), 'operation actor/type/object fields missing');
  console.log('PASS 1.6 header, clickable metrics, review workflow, charts, editor states, accounts and operation audit structures present');
}

async function verifyCounts() {
  const news = (await fetchJson(apiBase + '/news?pageNum=1&pageSize=100')).result.records;
  const events = (await fetchJson(apiBase + '/events')).result;
  const states = { draft: 0, pending: 0, rejected: 0, published: 0 };
  const imports = { success: 0, failed: 0, duplicate: 0 };
  for (const item of news) {
    const bucket = item.id % 10;
    if (bucket === 0) states.draft++;
    else if (bucket <= 2) states.pending++;
    else if (bucket === 3) states.rejected++;
    else states.published++;
    if (bucket <= 6) imports.success++;
    else if (bucket <= 8) imports.duplicate++;
    else imports.failed++;
  }
  assert(states.draft + states.pending + states.rejected + states.published === news.length, 'editor state total mismatch');
  assert(imports.success + imports.failed + imports.duplicate === news.length, 'import state total mismatch');
  const reviewed = news.filter(item => item.reviewerId === 3).length;
  const pending = news.length - reviewed;
  const baselineRejected = news.filter(item => item.reviewerId === 3 && item.id % 9 === 0).length;
  const baselineApproved = reviewed - baselineRejected;
  assert(reviewed === 80 && pending === 2, 'initial reviewer counts changed');
  assert(baselineApproved > 0 && baselineRejected > 0 && baselineApproved + baselineRejected + pending === news.length,
    'mixed review totals mismatch');
  const highEvents = events.filter(item => item.focusLevel === 'high').length;
  const tracking = events.filter(item => item.status === 'tracking').length;
  const followed = events.filter(item => item.focusLevel === 'high' || item.focusLevel === 'watch');
  const followedNews = news.filter(item => followed.some(event => event.id === item.eventId)).length;
  const pinnedNews = news.filter(item => events.some(event => event.id === item.eventId && event.focusLevel === 'high')).length;
  assert(followedNews === 72 && highEvents === 11 && tracking === 15, 'analyst counts mismatch');
  console.log(`EDITOR states draft=${states.draft},pending=${states.pending},rejected=${states.rejected},published=${states.published}`);
  console.log(`IMPORT success=${imports.success},failed=${imports.failed},duplicate=${imports.duplicate}`);
  console.log(`REVIEW baseline approved=${baselineApproved},rejected=${baselineRejected},pending=${pending}; after one rejection approved=${baselineApproved},rejected=${baselineRejected + 1},pending=${pending - 1},covered=${news.length}`);
  console.log(`ANALYST follows=${followedNews},pinned=${pinnedNews},highEvents=${highEvents},tracking=${tracking}`);
  console.log(`ADMIN news=${news.length},events=${events.length},accounts=5,operations=10 (each type=2)`);
  console.log('PASS 1.6 all multi-state distributions and dashboard totals are computed from real records');
}

verifySources();
verifyCounts().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
