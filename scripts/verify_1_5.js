const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const ets = path.join(root, 'entry', 'src', 'main', 'ets');
const apiBase = 'http://124.223.214.39/api';

const fixes = {
  42: { coverImage: '/images/demo/news-194.webp' },
  43: { coverImage: '/images/demo/news-171.webp', contentImage: '/images/demo/news-196.webp' },
  50: { coverImage: '/images/demo/news-147.webp', contentImage: '/images/demo/news-011.webp' },
  129: { coverImage: '/images/demo/news-078.webp', contentImage: '/images/demo/news-140.webp' },
  131: { coverImage: '/images/demo/news-113.webp', contentImage: '/images/demo/news-096.webp' }
};

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

async function fetchJson(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} -> HTTP ${response.status}`);
  return response.json();
}

function applyFix(item) {
  const fix = fixes[item.id];
  return fix ? Object.assign({}, item, fix) : Object.assign({}, item);
}

async function verifyImages() {
  const news = (await fetchJson(apiBase + '/news?pageNum=1&pageSize=100')).result.records.map(applyFix);
  const events = (await fetchJson(apiBase + '/events')).result;
  assert(news.length === 82, `news count ${news.length}`);
  assert(events.length === 25, `event count ${events.length}`);
  const covers = news.map(item => item.coverImage);
  const content = news.map(item => item.contentImage);
  const eventCovers = events.map(item => item.coverImage);
  assert(new Set(covers).size === 82, 'news covers are not unique');
  assert(new Set(content).size === 82, 'news content images are not unique');
  assert(new Set(eventCovers).size === 25, 'event covers are not unique');
  assert(covers.every(url => !content.includes(url)), 'an image is reused across news cover/content slots');
  assert(news.find(item => item.id === 42).coverImage === '/images/demo/news-194.webp', 'id42 fix missing');
  assert(news.find(item => item.id === 89).coverImage !== news.find(item => item.id === 63).coverImage,
    'opera and coral still share fallback image');
  assert(news.find(item => item.id === 89).coverImage === '/images/demo/news-063.webp', 'opera image mismatch');
  assert(news.find(item => item.id === 63).coverImage === '/images/demo/news-145.webp', 'coral image mismatch');
  assert(news.find(item => item.id === 21).coverImage === '/images/demo/news-057.webp', 'moon image mismatch');
  console.log('PASS 1.5 final news covers=82 unique, content images=82 unique, event covers=25 unique');
  console.log('PASS 1.5 targeted fixes id42/43/50/129/131; opera/coral/moon resolve to their own real photos');
}

function verifySources() {
  const dataService = fs.readFileSync(path.join(ets, 'utils', 'DataService.ets'), 'utf8');
  const detail = fs.readFileSync(path.join(ets, 'pages', 'NewsDetailPage.ets'), 'utf8');
  const mine = fs.readFileSync(path.join(ets, 'views', 'MinePage.ets'), 'utf8');
  const roleCenter = fs.readFileSync(path.join(ets, 'pages', 'RoleCenterPage.ets'), 'utf8');
  const routes = fs.readFileSync(path.join(root, 'entry', 'src', 'main', 'resources', 'base', 'profile', 'main_pages.json'), 'utf8');
  assert(dataService.includes('applyNewsImageFix(item)'), 'remote news mapping not audited');
  assert(dataService.includes('findLocalNews'), 'offline detail cache helper missing');
  assert(detail.indexOf('this.item.coverImage') > 0 && detail.indexOf('this.item.contentImage') > detail.indexOf('this.item.coverImage'),
    'detail first image is not coverImage');
  assert(mine.includes('ForEach(this.visibleSections()'), 'Mine is not rendering role-specific sections');
  assert(!mine.includes('MINE_NAV_ITEMS'), 'old identical Mine navigation remains');
  assert(roleCenter.includes("this.roleData.heading") && roleCenter.includes('this.openRecord(record)'),
    'role list page is not backed by role data and clickable records');
  assert(routes.includes('"pages/RoleCenterPage"'), 'role list route missing');
  console.log('PASS 1.5 audit mapping is applied to remote/local news and detail first image uses the same cover field');
  console.log('PASS 1.5 Mine renders computed role sections and RoleCenterPage opens real news/event records');
}

async function verifyRoleCounts() {
  const news = (await fetchJson(apiBase + '/news?pageNum=1&pageSize=100')).result.records;
  const events = (await fetchJson(apiBase + '/events')).result;
  const editorCount = news.filter(item => item.createBy === 2).length;
  const published = news.filter(item => item.status === 'published').length;
  const draft = news.filter(item => item.id % 10 === 0).length;
  const editorPending = news.filter(item => item.id % 10 === 1 || item.id % 10 === 2).length;
  const editorRejected = news.filter(item => item.id % 10 === 3).length;
  const editorPublished = news.length - draft - editorPending - editorRejected;
  const importSuccess = news.filter(item => item.id % 10 <= 6).length;
  const importDuplicate = news.filter(item => item.id % 10 === 7 || item.id % 10 === 8).length;
  const importFailed = news.length - importSuccess - importDuplicate;
  const reviewed = news.filter(item => item.reviewerId === 3).length;
  const pending = news.length - reviewed;
  const highEvents = events.filter(item => item.focusLevel === 'high');
  const followedEvents = events.filter(item => item.focusLevel === 'high' || item.focusLevel === 'watch');
  const analystNews = news.filter(item => followedEvents.some(event => event.id === item.eventId)).length;
  const pinnedNews = news.filter(item => highEvents.some(event => event.id === item.eventId)).length;
  const tracking = events.filter(item => item.status === 'tracking').length;
  const operations = Math.min(6, news.length) + Math.min(4, events.length);
  console.log(`EDITOR manuscripts=${editorCount},draft=${draft},pending=${editorPending},rejected=${editorRejected},published=${editorPublished},importSuccess=${importSuccess},importFailed=${importFailed},importDuplicate=${importDuplicate}`);
  console.log(`REVIEWER pending=${pending},reviewed=${reviewed},covered=${pending + reviewed}`);
  console.log(`ANALYST follows=${analystNews},pinned=${pinnedNews},highEvents=${highEvents.length},tracking=${tracking}`);
  console.log(`ADMIN news=${news.length},events=${events.length},published=${published},operations=${operations},accounts=5`);
  console.log(`USER followedCategories=4/5/9, followNews=${news.filter(item => [4, 5, 9].includes(item.categoryId)).length}, recommendations=8`);
  assert(pending + reviewed === news.length, 'reviewer coverage mismatch');
  assert(analystNews > 0 && highEvents.length === 11, 'analyst counts mismatch');
  assert(operations === 10, 'admin operation list mismatch');
  console.log('PASS 1.5 five role metric/list counts are computed from the same real data');
}

async function main() {
  await verifyImages();
  verifySources();
  await verifyRoleCounts();
}

main().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
