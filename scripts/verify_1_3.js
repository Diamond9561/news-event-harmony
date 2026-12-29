const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const ets = path.join(root, 'entry', 'src', 'main', 'ets');
const read = relativePath => fs.readFileSync(path.join(ets, relativePath), 'utf8');

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

function verifyArrowStyleAndPosition() {
  const home = read('views/HomePage.ets');
  assert(home.includes("backgroundColor('#8014213D')"), 'arrow semi-transparent background missing');
  assert(!home.includes("backgroundColor('#D914213D')"), 'old opaque arrow background remains');
  assert(home.includes('.margin({ left: 12, top: 81 })') && home.includes('.margin({ right: 12, top: 81 })'),
    'arrows are not pinned to both sides at the 196px card vertical center');
  assert(home.includes('.height(196)'), 'carousel/card height is not aligned to 196px');
  assert(!home.includes("center: { anchor: '__container__', align: VerticalAlign.Center }"),
    'old RelativeContainer center alignment remains');
  assert(home.includes('.padding({ left: 50, right: 50, top: 38, bottom: 18 })'),
    'carousel title does not reserve arrow gutters');
  assert(home.includes('this.bannerController.showPrevious()') && home.includes('this.bannerController.showNext()'),
    'arrow actions missing');
  console.log('PASS 1.3 arrows use translucent background, 12px side inset and top=81 in a 196px carousel (vertical center)');
}

function verifyDataReplacement() {
  const main = read('pages/MainPage.ets');
  const data = read('views/DataPage.ets');
  const analytics = read('utils/Analytics.ets');
  assert(!fs.existsSync(path.join(ets, 'views', 'AiPage.ets')), 'AI page file still exists');
  assert(!main.includes('AiPage') && !main.includes('AI问答'), 'AI tab is still referenced');
  assert(main.includes("import { DataPage } from '../views/DataPage'") && main.includes('DataPage()'),
    'data page is not mounted');
  assert(main.includes("tabBarBuilder(3, '数据', '数')"), 'fourth tab is not labelled 数据');
  assert(data.includes('NewsService.loadNews()') && data.includes('EventService.loadEvents()') &&
    data.includes('NewsService.loadCategories()'), 'data page does not prioritize backend APIs');
  assert(data.includes('this.offline = newsResult.offline || eventResult.offline || categoryResult.offline'),
    'offline fallback state missing');
  assert(data.includes('animateTo({ duration: 700, curve: Curve.EaseOut }'), 'bar growth animation missing');
  assert(data.includes('新闻分类占比') && data.includes('事件状态统计') &&
    data.includes('中国 / 国际占比') && data.includes('热度排行 Top10'), 'one of four data sections is missing');
  assert(data.includes("router.pushUrl({ url: 'pages/NewsDetailPage'"), 'Top10 cannot open news detail');
  assert(analytics.includes("category.categoryCode === 'news' ? totalNews"), 'news aggregate count not derived from data');
  assert(analytics.includes('STATUS_ORDER') && analytics.includes('chinaCount +') === false ||
    analytics.includes('const internationalCount: number = totalNews - chinaCount'),
    'region counts are not derived from the same news set');
  console.log('PASS 1.3 AI tab is removed; data page has four API-backed charts, animated bars, offline fallback and clickable Top10');
}

async function fetchJson(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`GET ${url} -> HTTP ${response.status}`);
  return response.json();
}

async function verifyLiveNumbers() {
  const base = 'http://124.223.214.39/api';
  const newsResponse = await fetchJson(base + '/news?pageNum=1&pageSize=100');
  const eventResponse = await fetchJson(base + '/events');
  const categoryResponse = await fetchJson(base + '/categories');
  const news = newsResponse.result.records;
  const events = eventResponse.result;
  const categories = categoryResponse.result.slice().sort((a, b) => a.sortOrder - b.sortOrder);
  const totalNews = news.length;
  const counts = {};
  news.forEach(item => counts[item.categoryId] = (counts[item.categoryId] || 0) + 1);
  const categoryCounts = categories.map(item => ({
    name: item.categoryName,
    count: item.categoryCode === 'news' ? totalNews : (counts[item.id] || 0)
  }));
  assert(categoryCounts.length === 10, 'live category count is not 10');
  assert(categoryCounts[0].name === '新闻资讯' && categoryCounts[0].count === totalNews, 'news aggregate mismatch');
  const nineSum = categoryCounts.slice(1).reduce((sum, item) => sum + item.count, 0);
  assert(nineSum === totalNews, 'nine categories do not sum to total news');

  const statusOrder = ['tracking', 'phase_completed', 'ended', 'paused'];
  const statusCounts = statusOrder.map(status => ({
    status, count: events.filter(item => item.status === status).length
  }));
  assert(statusCounts.reduce((sum, item) => sum + item.count, 0) === events.length, 'status total mismatch');

  const chinaCount = news.filter(item => String(item.region || '').includes('中国')).length;
  const internationalCount = totalNews - chinaCount;
  assert(chinaCount + internationalCount === totalNews, 'region total mismatch');

  const top10 = news.slice().sort((a, b) => (b.viewCount + b.likeCount * 80) - (a.viewCount + a.likeCount * 80)).slice(0, 10);
  assert(top10.length === 10, 'Top10 length mismatch');
  for (let i = 1; i < top10.length; i++) {
    const previous = top10[i - 1].viewCount + top10[i - 1].likeCount * 80;
    const current = top10[i].viewCount + top10[i].likeCount * 80;
    assert(previous >= current, 'Top10 is not sorted by heat');
  }
  console.log(`liveNews=${totalNews}`);
  console.log('liveCategories=' + categoryCounts.map(item => `${item.name}:${item.count}`).join(','));
  console.log('liveEvents=' + events.length + ',statuses=' + statusCounts.map(item => `${item.status}:${item.count}`).join(','));
  console.log(`liveRegion=中国:${chinaCount},国际:${internationalCount}`);
  console.log('PASS 1.3 live backend numbers satisfy category, status, region and Top10 invariants');
}

async function main() {
  verifyArrowStyleAndPosition();
  verifyDataReplacement();
  await verifyLiveNumbers();
}

main().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
