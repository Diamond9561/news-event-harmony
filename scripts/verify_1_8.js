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

  const colors = {
    USER: ['#C4DEFF', '#D6E8FF'], EDITOR: ['#BFE7D0', '#D5F0E0'],
    REVIEWER: ['#FFD9A3', '#FFE7C4'], ANALYST: ['#D4C4FF', '#E4D8FF'], ADMIN: ['#C9DBEA', '#DCE8F2']
  };
  Object.values(colors).forEach(([current, previous]) => {
    assert(mine.includes(current), `deepened header color missing: ${current}`);
    assert(rgbSum(current) < rgbSum(previous), `header color was not deepened: ${current}`);
  });
  assert(mine.includes('.borderRadius(22)') && !mine.includes(".linearGradient({ angle: 145, colors: [[NAVY"),
    'header is not a light symmetric rounded card');

  assert(role.includes("const REVIEW_STATUS_LABELS") && role.includes("kind: 'review-mixed'") === false,
    'unexpected obsolete review check');
  assert(role.includes('filterReviewRecords') && role.includes("status === '待办' ? '待审核' : status"),
    'review filter pure function missing');
  assert(page.includes("const REVIEW_FILTERS: string[] = ['全部', '已通过', '已驳回', '待办']"),
    'review filter labels missing');
  assert(page.includes('reviewFilterBar()') && page.includes("placeholder: '搜索审核记录标题'"),
    'review filter/search UI missing');
  assert(page.includes('filterReviewRecords(records, this.selectedReviewStatus, this.reviewKeyword)'),
    'review filter is not connected to visible records');

  assert(!page.includes('filterChip(label: string'), 'old snapshot filterChip builder still exists');
  assert(page.includes('.backgroundColor(this.selectedReviewStatus === status ? PRIMARY :') &&
    page.includes('.backgroundColor(this.selectedCategory === category ? PRIMARY :') &&
    page.includes('.backgroundColor(this.selectedImportStatus === status ? PRIMARY :') &&
    page.includes('.backgroundColor(this.selectedOperationType === type ? PRIMARY :'),
    'selected filter chips are not reactive red highlights');

  assert(page.includes('@State sectionHistory: string[]') && page.includes('pushSectionKey(this.sectionHistory, this.section.key)') &&
    page.includes('this.sectionHistory = popSectionKey(this.sectionHistory)'), 'section history stack missing');
  assert(page.includes('onBack: (): void => {\n          this.handleBack();') && page.includes('onBackPress(): boolean'),
    'header/system back do not use section history');
  const metricStart = page.indexOf('private openMetric(metric: RoleMetric)');
  const metricEnd = page.indexOf('private confirmApprove', metricStart);
  const openMetric = page.slice(metricStart, metricEnd);
  assert(!openMetric.includes('selectedCategory =') && !openMetric.includes('selectedImportStatus =') &&
    !openMetric.includes('selectedOperationType =') && !openMetric.includes('selectedReviewStatus ='),
    'openMetric resets filter state');
  console.log('PASS 1.8 deepened five role headers, reviewer red tags/search, red selected chips and preserved filter state);');
  console.log('PASS 1.8 internal section history handles header back and system back to originating stats/list page');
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
  assert(approved === 73 && rejected === 7 && pending === 2, 'review filter source counts changed');
  console.log(`REVIEW tags source 全部=${news.length},已通过=${approved},已驳回=${rejected},待办=${pending}`);
  console.log('PASS 1.8 review tag counts match the mixed record dataset');
}

verifySources();
verifyCounts().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
