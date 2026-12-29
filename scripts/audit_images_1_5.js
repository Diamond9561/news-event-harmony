const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const root = path.resolve(__dirname, '..');
const auditDir = path.join(root, '.audit');
const imageDir = path.join(auditDir, 'images');
const sheetDir = path.join(auditDir, 'sheets');
const apiBase = 'http://124.223.214.39/api';
const imageBase = 'http://124.223.214.39';

async function fetchJson(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} -> HTTP ${response.status}`);
  return response.json();
}

function escapeHtml(value) {
  return String(value).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

function imageRelative(url) {
  return url.replace(/^\/+/, '');
}

async function download(url, target) {
  if (fs.existsSync(target)) return fs.readFileSync(target);
  const response = await fetch(imageBase + url);
  if (!response.ok) throw new Error(`image ${url} -> HTTP ${response.status}`);
  const buffer = Buffer.from(await response.arrayBuffer());
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, buffer);
  return buffer;
}

function card(entry) {
  return `<article class="card"><img src="../${entry.local}"><div class="meta"><b>#${entry.id} ${escapeHtml(entry.kind)}</b><h3>${escapeHtml(entry.title)}</h3><p>${escapeHtml(entry.url)}</p><p>${escapeHtml(entry.caption || '')}</p><small>${entry.sha256.slice(0, 12)}</small></div></article>`;
}

function writeSheets(name, entries, pageSize = 12) {
  const pages = [];
  for (let start = 0, page = 1; start < entries.length; start += pageSize, page++) {
    const slice = entries.slice(start, start + pageSize);
    const html = `<!doctype html><html><head><meta charset="utf-8"><style>
      *{box-sizing:border-box}body{margin:0;padding:18px;background:#eef1f6;font-family:"Microsoft YaHei",sans-serif}
      h1{margin:0 0 14px;font-size:24px}.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:14px}
      .card{background:white;border:1px solid #d5dbe6;border-radius:10px;overflow:hidden;box-shadow:0 2px 8px #0001}
      img{display:block;width:100%;height:210px;object-fit:contain;background:#151b28}
      .meta{padding:10px 12px 12px}.meta b{color:#d43b2f;font-size:15px}.meta h3{margin:6px 0;font-size:16px;line-height:1.35;height:44px;overflow:hidden}
      .meta p{margin:3px 0;font-size:12px;color:#5d687b;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
      small{color:#929bab}</style></head><body><h1>${escapeHtml(name)} · 第 ${page} 页</h1><div class="grid">${slice.map(card).join('')}</div></body></html>`;
    const filename = `${name}-${String(page).padStart(2, '0')}.html`;
    fs.writeFileSync(path.join(sheetDir, filename), html, 'utf8');
    pages.push(filename);
  }
  return pages;
}

async function main() {
  fs.mkdirSync(imageDir, { recursive: true });
  fs.mkdirSync(sheetDir, { recursive: true });
  const [newsResponse, eventResponse] = await Promise.all([
    fetchJson(apiBase + '/news?pageNum=1&pageSize=100'),
    fetchJson(apiBase + '/events')
  ]);
  const news = newsResponse.result.records;
  const events = eventResponse.result;
  fs.writeFileSync(path.join(auditDir, 'news.json'), JSON.stringify(news, null, 2));
  fs.writeFileSync(path.join(auditDir, 'events.json'), JSON.stringify(events, null, 2));

  const entries = [];
  for (const item of news) {
    entries.push({ type: 'news', id: item.id, kind: '封面', title: item.title, url: item.coverImage, caption: item.imageCaption });
    entries.push({ type: 'content', id: item.id, kind: '正文图', title: item.title, url: item.contentImage, caption: item.contentImageCaption });
  }
  for (const item of events) {
    entries.push({ type: 'event', id: item.id, kind: '事件图', title: item.eventName, url: item.coverImage, caption: item.imageCaption });
  }
  for (const entry of entries) {
    const target = path.join(auditDir, imageRelative(entry.url));
    const buffer = await download(entry.url, target);
    entry.local = imageRelative(entry.url);
    entry.sha256 = crypto.createHash('sha256').update(buffer).digest('hex');
  }
  fs.writeFileSync(path.join(auditDir, 'manifest.json'), JSON.stringify(entries, null, 2));

  const groups = new Map();
  for (const entry of entries) {
    if (!groups.has(entry.sha256)) groups.set(entry.sha256, []);
    groups.get(entry.sha256).push(entry);
  }
  const duplicates = [...groups.entries()].filter(([, list]) => list.length > 1);
  const lines = [`news=${news.length}`, `events=${events.length}`, `entries=${entries.length}`, `uniqueBytes=${groups.size}`, `duplicateGroups=${duplicates.length}`];
  for (const [hash, list] of duplicates) {
    lines.push(`DUP ${hash.slice(0, 12)} ${list.map(x => `${x.type}#${x.id}:${x.url}`).join(' | ')}`);
  }
  const covers = entries.filter(x => x.type === 'news');
  const content = entries.filter(x => x.type === 'content');
  const eventImages = entries.filter(x => x.type === 'event');
  const pages = {
    newsCovers: writeSheets('news-covers', covers, 12),
    newsContent: writeSheets('news-content', content, 12),
    eventImages: writeSheets('event-images', eventImages, 12)
  };
  lines.push('sheets=' + JSON.stringify(pages));
  fs.writeFileSync(path.join(auditDir, 'duplicate-report.txt'), lines.join('\n'), 'utf8');
  console.log(lines.join('\n'));
}

main().catch(error => {
  console.error(error.stack || error.message);
  process.exit(1);
});
