const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const apiBase = 'http://124.223.214.39/api';

async function fetchJson(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`GET ${url} -> HTTP ${response.status}`);
  return response.json();
}

function cleanString(value, maxLength = 0) {
  if (value === null || value === undefined) return 'undefined';
  let text = String(value);
  if (maxLength > 0 && text.length > maxLength) text = text.slice(0, maxLength);
  return JSON.stringify(text);
}

function cleanNumber(value) {
  return value === null || value === undefined ? 'undefined' : String(Number(value));
}

function newsToArk(item) {
  const tags = Array.isArray(item.tags)
    ? '[' + item.tags.map(tag => `{ id: ${Number(tag.id)}, tagName: ${cleanString(tag.tagName)}, tagType: ${cleanString(tag.tagType)}, status: ${Number(tag.status)} }`).join(', ') + ']'
    : '[]';
  return `  {\n` +
    `    id: ${item.id}, title: ${cleanString(item.title)}, summary: ${cleanString(item.summary)},\n` +
    `    keyPoints: ${cleanString(item.keyPoints, 520)}, content: ${cleanString(item.content, 1350)},\n` +
    `    coverImage: ${cleanString(item.coverImage)}, contentImage: ${cleanString(item.contentImage)},\n` +
    `    contentImageCaption: ${cleanString(item.contentImageCaption)}, contentImageCredit: ${cleanString(item.contentImageCredit)},\n` +
    `    imageCaption: ${cleanString(item.imageCaption)}, imageCredit: ${cleanString(item.imageCredit)},\n` +
    `    sourceName: ${cleanString(item.sourceName)}, sourceUrl: ${cleanString(item.sourceUrl)},\n` +
    `    eventId: ${cleanNumber(item.eventId)}, eventName: ${cleanString(item.eventName)},\n` +
    `    categoryId: ${item.categoryId}, categoryName: ${cleanString(item.categoryName)}, region: ${cleanString(item.region)}, status: ${cleanString(item.status)},\n` +
    `    viewCount: ${item.viewCount}, likeCount: ${item.likeCount}, createBy: ${cleanNumber(item.createBy)}, reviewerId: ${cleanNumber(item.reviewerId)},\n` +
    `    submitterName: ${cleanString(item.submitterName)}, priority: ${cleanString(item.priority)}, submitTime: ${cleanString(item.submitTime)},\n` +
    `    publishTime: ${cleanString(item.publishTime)}, updateTime: ${cleanString(item.updateTime)},\n` +
    `    tags: ${tags}\n  }`;
}

function eventToArk(item) {
  return `  {\n` +
    `    id: ${item.id}, eventName: ${cleanString(item.eventName)}, eventType: ${cleanString(item.eventType)}, region: ${cleanString(item.region)},\n` +
    `    description: ${cleanString(item.description, 1400)}, latestProgress: ${cleanString(item.latestProgress, 850)},\n` +
    `    coverImage: ${cleanString(item.coverImage)}, imageCaption: ${cleanString(item.imageCaption)}, imageCredit: ${cleanString(item.imageCredit)},\n` +
    `    startTime: ${cleanString(item.startTime)}, endTime: ${cleanString(item.endTime)}, focusLevel: ${cleanString(item.focusLevel)}, status: ${cleanString(item.status)},\n` +
    `    createTime: ${cleanString(item.createTime)}, updateTime: ${cleanString(item.updateTime)}\n  }`;
}

const categories = [
  { id: 10, categoryCode: 'news', categoryName: '新闻资讯', sortOrder: 0 },
  { id: 1, categoryCode: 'politics', categoryName: '时政', sortOrder: 1 },
  { id: 2, categoryCode: 'diplomacy', categoryName: '外交', sortOrder: 2 },
  { id: 3, categoryCode: 'international', categoryName: '国际', sortOrder: 3 },
  { id: 4, categoryCode: 'economy', categoryName: '经济', sortOrder: 4 },
  { id: 5, categoryCode: 'technology', categoryName: '科技', sortOrder: 5 },
  { id: 6, categoryCode: 'society', categoryName: '社会', sortOrder: 6 },
  { id: 7, categoryCode: 'culture', categoryName: '文化', sortOrder: 7 },
  { id: 8, categoryCode: 'sports', categoryName: '体育', sortOrder: 8 },
  { id: 9, categoryCode: 'ecology', categoryName: '生态', sortOrder: 9 }
];

async function main() {
  const allNews = (await fetchJson(apiBase + '/news?pageNum=1&pageSize=100')).result.records;
  const allEvents = (await fetchJson(apiBase + '/events')).result;

  const imageFixes = {
    42: {
      coverImage: '/images/demo/news-194.webp', imageCaption: '国际学生与青年旅行者交流场景',
      imageCredit: 'Pexels · 摄影：Monstera Production'
    },
    43: {
      coverImage: '/images/demo/news-171.webp', imageCaption: '现代化工业生产设备与自动化车间',
      imageCredit: 'Pexels · 摄影：Freek Wolsink', contentImage: '/images/demo/news-196.webp',
      contentImageCaption: '钢铁冶炼厂区', contentImageCredit: 'Pexels · 摄影：Bence Szemerey'
    },
    50: {
      coverImage: '/images/demo/news-147.webp', imageCaption: '体育赛事转播控制室',
      imageCredit: 'Pexels · 摄影：Tahir Xəlfəquliyev', contentImage: '/images/demo/news-011.webp',
      contentImageCaption: '夕阳下的体育场跑道', contentImageCredit: 'Pexels · 摄影：Heber Vazquez'
    },
    129: {
      coverImage: '/images/demo/news-078.webp', imageCaption: '控制室内的数据可视化大屏与操作台',
      imageCredit: 'Pexels · 摄影：Keysi Estrada', contentImage: '/images/demo/news-140.webp',
      contentImageCaption: '夜色中的炼化工厂与管道', contentImageCredit: 'Pexels · 摄影：Tom Fisk'
    },
    131: {
      coverImage: '/images/demo/news-113.webp', imageCaption: '平板电脑上的在线支付与银行卡操作',
      imageCredit: 'Pexels · 摄影：Tima Miroshnichenko', contentImage: '/images/demo/news-096.webp',
      contentImageCaption: '电脑屏幕上的数据图表与桌面办公场景', contentImageCredit: 'Pexels · 摄影：AlphaTradeZone'
    }
  };
  const selectedNews = allNews.map(item => Object.assign({}, item, imageFixes[item.id] || {}));
  const selectedEvents = allEvents;

  const output = `import { CategoryItem, EventItem, NewsItem } from '../models/Models';

// 数据取自课程项目真实后端响应；离线时用于完整展示，字段与接口保持一致。
export const MOCK_CATEGORIES: CategoryItem[] = [
${categories.map(c => `  { id: ${c.id}, categoryCode: ${JSON.stringify(c.categoryCode)}, categoryName: ${JSON.stringify(c.categoryName)}, sortOrder: ${c.sortOrder} }`).join(',\n')}
];

export const MOCK_NEWS: NewsItem[] = [
${selectedNews.map(newsToArk).join(',\n')}
];

export const MOCK_EVENTS: EventItem[] = [
${selectedEvents.map(eventToArk).join(',\n')}
];
`;

  const target = path.join(root, 'entry', 'src', 'main', 'ets', 'testdata', 'MockData.ets');
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, output, 'utf8');
  console.log(`generated ${selectedNews.length} news, ${selectedEvents.length} events -> ${target}`);
}

main().catch(error => {
  console.error(error.message);
  process.exit(1);
});
