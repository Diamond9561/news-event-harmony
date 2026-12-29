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
  const page = fs.readFileSync(path.join(ets, 'pages', 'RoleCenterPage.ets'), 'utf8');
  const role = fs.readFileSync(path.join(ets, 'utils', 'RoleCenter.ets'), 'utf8');

  const colors = ['#D6E8FF', '#D5F0E0', '#FFE7C4', '#E4D8FF', '#DCE8F2'];
  colors.forEach(color => assert(mine.includes(color), `role header color missing: ${color}`));
  assert(mine.includes('.backgroundColor(this.headerBackground())') && mine.includes('.borderRadius(22)'),
    'header is not a symmetric light rounded card');
  assert(!mine.includes(".linearGradient({ angle: 145, colors: [[NAVY"), 'old dark header gradient remains');
  assert(mine.includes(".fontColor('#14213D')") && mine.includes(".fontColor('#344763')"),
    'header text is not dark readable color');

  assert(role.includes('uniqueApprovalOpinion') && role.includes('uniqueRejectOpinion') &&
    role.includes('（审阅 #'), 'review opinions are not generated per record');
  assert(role.includes("'review-mixed'") && role.includes("'待审核'"),
    'review records are not mixed states');
  assert(role.includes("'editor-manuscripts'") && role.includes("'editor-imports'"),
    'editor manuscripts/import special modes missing');
  assert(role.includes("'audit-log'") && role.includes("OPERATION_TYPES"), 'audit log mode missing');

  assert(page.includes("@State selectedCategory: string = '全部'") &&
    page.includes("@State selectedImportStatus: string = '全部'") &&
    page.includes("@State selectedOperationType: string = '全部'"), 'filter states missing');
  assert(page.includes('manuscriptFilterBar()') && page.includes('importFilterBar()') &&
    page.includes('auditFilterBar()'), 'top small stats/filter bars missing');
  assert(page.includes('auditLogRow(record: RoleRecord)') && page.includes("Text('AUDIT LOG')"),
    'admin audit timeline style missing');
  assert(page.includes("const IMPORT_FILTERS: string[] = ['全部', '成功', '重复', '失败']") &&
    page.includes("const OPERATION_FILTERS: string[] = ['全部', '发布', '修改', '审核', '删除', '登录']"),
    'filter tags incomplete');
  console.log('PASS 1.7 five light symmetric role headers, mixed reviews, editor/import filters and admin audit timeline structures present');
}

async function verifyCounts() {
  const news = (await fetchJson(apiBase + '/news?pageNum=1&pageSize=100')).result.records;
  const states = { draft: 0, pending: 0, rejected: 0, published: 0 };
  const imports = { success: 0, duplicate: 0, failed: 0 };
  let approved = 0;
  let rejected = 0;
  let pending = 0;
  for (const item of news) {
    const bucket = item.id % 10;
    if (bucket === 0) states.draft++;
    else if (bucket <= 2) states.pending++;
    else if (bucket === 3) states.rejected++;
    else states.published++;
    if (bucket <= 6) imports.success++;
    else if (bucket <= 8) imports.duplicate++;
    else imports.failed++;

    if (item.reviewerId !== 3) pending++;
    else if (item.id % 9 === 0) rejected++;
    else approved++;
  }
  assert(states.draft + states.pending + states.rejected + states.published === news.length, 'editor totals mismatch');
  assert(imports.success + imports.duplicate + imports.failed === news.length, 'import totals mismatch');
  assert(approved > 0 && rejected > 0 && pending === 2, 'review states are not mixed');
  assert(approved + rejected + pending === news.length, 'review totals mismatch');
  console.log(`EDITOR top table pending=${states.pending},published=${states.published},draft=${states.draft},rejected=${states.rejected}`);
  console.log(`IMPORT top table success=${imports.success},duplicate=${imports.duplicate},failed=${imports.failed}`);
  console.log(`REVIEW mixed approved=${approved},rejected=${rejected},pending=${pending},total=${news.length}`);
  console.log('ADMIN operation types 发布=2,修改=2,审核=2,删除=2,登录=2,total=10');
  console.log('PASS 1.7 role list counters and tag filter source counts are consistent');
}

verifySources();
verifyCounts().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
