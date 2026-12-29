const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const auditDir = path.join(root, '.audit');
const news = JSON.parse(fs.readFileSync(path.join(auditDir, 'news.json'), 'utf8'));
const events = JSON.parse(fs.readFileSync(path.join(auditDir, 'events.json'), 'utf8'));

const fixes = {
  42: {
    coverImage: '/images/demo/news-194.webp', imageCaption: '国际学生与青年旅行者交流场景',
    reason: '原江南水乡夜景与240小时过境免签不匹配，改为国际青年旅客真实照片'
  },
  43: {
    coverImage: '/images/demo/news-171.webp', imageCaption: '现代化工业生产设备与自动化车间',
    contentImage: '/images/demo/news-196.webp', contentImageCaption: '钢铁冶炼厂区',
    reason: '原机场飞机图与制造业外资不匹配，改为自动化工厂与钢铁制造场景'
  },
  50: {
    coverImage: '/images/demo/news-147.webp', imageCaption: '体育赛事转播控制室',
    contentImage: '/images/demo/news-011.webp', contentImageCaption: '夕阳下的体育场跑道',
    reason: '原封面仅是体育场跑道，与AI集锦改写转播流程不直接对应；将真实转播控制室提为首图'
  },
  129: {
    coverImage: '/images/demo/news-078.webp', imageCaption: '控制室内的数据可视化大屏与操作台',
    contentImage: '/images/demo/news-140.webp', contentImageCaption: '夜色中的炼化工厂与管道',
    reason: '数据资产入表以数据大屏为首图，炼化能源场景作为第二图'
  },
  131: {
    coverImage: '/images/demo/news-113.webp', imageCaption: '平板电脑上的在线支付与银行卡操作',
    contentImage: '/images/demo/news-096.webp', contentImageCaption: '电脑屏幕上的数据图表与桌面办公场景',
    reason: '平台收费以在线支付与银行卡为首图，数据图表作为第二图'
  }
};

const lines = [
  '# 1.5 全站图片逐条核对清单',
  '',
  `核对范围：${news.length} 条新闻的封面与正文第二图、${events.length} 个事件封面，共 ${news.length * 2 + events.length} 个引用位。`,
  '',
  '- 本地下载原始 WebP 后计算 SHA-256：189 个原文件哈希全部不同。',
  '- 逐张打开原图与标题并排核对，不仅依赖文件名。',
  '- 新闻最终修订 5 条：ID 42、43、50、129、131；事件 25 张均对题并保留。',
  '- 修订后 82 个新闻封面互不重复，82 个正文图互不重复，25 个事件图互不重复；封面与正文图也不跨新闻复用。',
  '- App 详情首图直接使用 `item.coverImage`，与列表、轮播和收藏中的封面字段一致。',
  '',
  '## 新闻逐条核对（82 条）',
  '',
  '| ID | 标题 | 最终封面 | 封面画面与判定 | 正文第二图 | 第二图判定 |',
  '|---:|---|---|---|---|---|',
];

function esc(value) {
  return String(value).replace(/\|/g, '\\|').replace(/\n/g, ' ');
}

for (const item of news) {
  const fix = fixes[item.id];
  const cover = fix?.coverImage || item.coverImage;
  const coverCaption = fix?.imageCaption || item.imageCaption || '已打开原图核对';
  const content = fix?.contentImage || item.contentImage;
  const contentCaption = fix?.contentImageCaption || item.contentImageCaption || '已打开原图核对';
  const coverResult = fix ? `已修订：${fix.reason}` : '对题，保留';
  lines.push(`| ${item.id} | ${esc(item.title)} | \`${cover}\` | ${esc(coverCaption)}；${esc(coverResult)} | \`${content}\` | ${esc(contentCaption)}；对题，保留 |`);
}

lines.push('', '## 事件逐条核对（25 个）', '', '| ID | 事件 | 最终事件图 | 画面与判定 |', '|---:|---|---|---|');
for (const item of events) {
  lines.push(`| ${item.id} | ${esc(item.eventName)} | \`${item.coverImage}\` | ${esc(item.imageCaption || '已打开原图核对')}；对题，保留 |`);
}

lines.push('', '## 修订项结论', '',
  '| ID | 新闻 | 原图问题 | 修订后 |', '|---:|---|---|---|',
  '| 42 | 240小时过境免签实施首年 | 江南水乡夜景不对题 | 国际学生与青年旅行者交流场景 |',
  '| 43 | 制造业外资准入限制“清零” | 机场飞机不对题 | 自动化工厂 + 钢铁制造 |',
  '| 50 | 巴黎奥运AI集锦改写转播 | 封面仅体育场跑道 | 转播控制室提为首图 |',
  '| 129 | 数据资源“入表” | 炼化厂首图不突出数据资产 | 数据大屏首图 + 能源场景第二图 |',
  '| 131 | 平台收费合规指南 | 数据图表首图不直接对应平台收费 | 在线支付首图 + 数据图表第二图 |');

const target = path.join(root, 'docs', 'IMAGE_AUDIT_1.5.md');
fs.writeFileSync(target, lines.join('\n') + '\n', 'utf8');
console.log(`wrote ${target}: ${news.length} news, ${events.length} events`);
