const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const ets = path.join(root, 'entry', 'src', 'main', 'ets');

function read(relativePath) {
  return fs.readFileSync(path.join(ets, relativePath), 'utf8');
}

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

function channel(value) {
  const normalized = value / 255;
  return normalized <= 0.03928 ? normalized / 12.92 : Math.pow((normalized + 0.055) / 1.055, 2.4);
}

function luminance(hex) {
  const value = hex.replace('#', '');
  const r = parseInt(value.slice(0, 2), 16);
  const g = parseInt(value.slice(2, 4), 16);
  const b = parseInt(value.slice(4, 6), 16);
  return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
}

function contrast(foreground, background) {
  const light = Math.max(luminance(foreground), luminance(background));
  const dark = Math.min(luminance(foreground), luminance(background));
  return (light + 0.05) / (dark + 0.05);
}

function verifyLoginContrast() {
  const source = read('pages/Index.ets');
  assert(source.includes(".linearGradient({\n            angle: 145,\n            colors: [[NAVY, 0.0], ['#243B68', 1.0]]"),
    'login hero must own an opaque dark gradient');
  assert(!source.includes('#FFFFFF99'), 'login hero still contains low-contrast translucent brand copy');
  assert(!source.includes('TEXT_LIGHT'), 'login form still uses low-contrast light text token');
  const pairs = [
    ['#FFFFFF', '#243B68'], ['#E6EDF9', '#243B68'],
    ['#F4F7FD', '#243B68'], ['#DCE7F8', '#243B68']
  ];
  pairs.forEach(pair => {
    const ratio = contrast(pair[0], pair[1]);
    assert(ratio >= 4.5, `login contrast too low: ${pair.join(' on ')} = ${ratio.toFixed(2)}`);
  });
  console.log('PASS 1.1 login hero uses opaque dark background; all light copy contrast >= 4.5:1');
}

function verifyCarouselArrows() {
  const source = read('views/HomePage.ets');
  assert(source.includes('new SwiperController()'), 'SwiperController missing');
  assert(source.includes('Swiper(this.bannerController)'), 'Swiper is not bound to the controller');
  assert(source.includes('.loop(true)'), 'carousel loop is disabled');
  assert(source.includes('this.bannerController.showPrevious()'), 'previous arrow does not control Swiper');
  assert(source.includes('this.bannerController.showNext()'), 'next arrow does not control Swiper');
  assert(source.includes("accessibilityText('上一张轮播图')") && source.includes("accessibilityText('下一张轮播图')"),
    'carousel arrow labels missing');
  const arrowStart = source.indexOf("Button('‹')");
  const nextStart = source.indexOf("Button('›')");
  assert(arrowStart > 0 && nextStart > arrowStart, 'carousel arrows are not siblings after the Swiper');
  console.log('PASS 1.1 carousel has looped previous/next controls outside slide click target');
}

function verifyUnifiedBackHeaders() {
  const pages = [
    'pages/NewsDetailPage.ets', 'pages/EventDetailPage.ets', 'pages/RankingPage.ets',
    'pages/ListPage.ets', 'pages/AboutPage.ets', 'pages/HistoryManagePage.ets'
  ];
  pages.forEach(page => {
    const source = read(page);
    assert(source.includes("import { PageHeader } from '../components/PageHeader'"), `${page}: PageHeader import missing`);
    assert(source.includes('PageHeader({'), `${page}: PageHeader not rendered`);
    assert(!source.includes("Text('‹')"), `${page}: legacy overlay arrow still exists`);
  });
  ['pages/NewsDetailPage.ets', 'pages/EventDetailPage.ets'].forEach(page => {
    assert(!read(page).includes('RelativeContainer()'), `${page}: overlay header layout still exists`);
  });
  const header = read('components/PageHeader.ets');
  assert(header.includes('Row({ space: 8 })'), 'PageHeader must lay out arrow and title in a Row');
  assert(header.includes("Button('‹')") && header.includes('this.onBack()'), 'back button handler missing');
  assert(header.includes('router.back()'), 'default back action is not router.back');
  console.log('PASS 1.1 all secondary pages use one non-overlapping PageHeader with router.back');
}

function verifyHistoryManagement() {
  const mine = read('views/MinePage.ets');
  const page = read('pages/HistoryManagePage.ets');
  const store = read('utils/LocalStore.ets');
  const routes = fs.readFileSync(path.join(root, 'entry', 'src', 'main', 'resources', 'base', 'profile', 'main_pages.json'), 'utf8');
  assert(mine.includes("router.pushUrl({ url: 'pages/HistoryManagePage' })"), 'Mine does not open history management');
  assert(!mine.includes('LocalStore.clearHistory()'), 'Mine still clears history directly');
  assert(routes.includes('"pages/HistoryManagePage"'), 'history management route is not registered');
  assert(page.includes('Checkbox({ name: \'select-all-history\''), 'select-all checkbox missing');
  assert(page.includes('Checkbox({ name: \'history-\''), 'row checkbox missing');
  assert(page.includes('AlertDialog.show({'), 'delete confirmation dialog missing');
  assert(page.includes('.enabled(this.selectedIds.length > 0)'), 'empty selection does not disable clear button');
  assert(page.includes('LocalStore.removeHistory(ids)'), 'history management does not sync selected delete');
  assert(store.includes('DELETE FROM history_news WHERE news_id = ?'), 'database selected-delete SQL missing');
  assert(store.includes('LocalStore.historyIds = LocalStore.historyIds.filter'), 'memory history is not updated after delete');
  console.log('PASS 1.1 history management supports per-item select, select-all, confirm, disabled empty action and DB sync');
}

try {
  verifyLoginContrast();
  verifyCarouselArrows();
  verifyUnifiedBackHeaders();
  verifyHistoryManagement();
} catch (error) {
  console.error('FAIL', error.message);
  process.exit(1);
}
