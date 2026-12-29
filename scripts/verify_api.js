const base = 'http://124.223.214.39/api';

async function request(path, options = {}) {
  const response = await fetch(base + path, options);
  const text = await response.text();
  if (!response.ok) throw new Error(`${options.method || 'GET'} ${path} -> HTTP ${response.status}`);
  return text;
}

async function json(path, options) {
  return JSON.parse(await request(path, options));
}

async function main() {
  const accounts = [
    ['admin', 'ADMIN'], ['editor', 'EDITOR'], ['reviewer', 'REVIEWER'],
    ['analyst', 'ANALYST'], ['user', 'USER']
  ];
  let userToken = '';
  for (const [username, role] of accounts) {
    const login = await json('/auth/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password: '123456' })
    });
    if (login.code !== 200 || login.result.roleCode !== role) throw new Error(`login failed: ${username}`);
    if (username === 'user') userToken = login.result.token;
  }
  console.log('PASS 五角色登录 admin/editor/reviewer/analyst/user');

  const categories = await json('/categories');
  if (categories.code !== 200 || categories.result.length !== 10) throw new Error('category count mismatch');
  console.log(`PASS 分类接口 ${categories.result.length} 项（新闻资讯 + 9 分类）`);

  const news = await json('/news?pageNum=1&pageSize=100');
  if (news.code !== 200 || news.result.total < 82 || news.result.records.length < 82) throw new Error('news total mismatch');
  if (!news.result.records.every(item => item.title && item.content && item.coverImage && item.contentImage)) {
    throw new Error('news fields incomplete');
  }
  console.log(`PASS 新闻接口 total=${news.result.total}, records=${news.result.records.length}, 封面与详情图字段完整`);

  const events = await json('/events');
  const statuses = new Set(events.result.map(item => item.status));
  if (events.code !== 200 || events.result.length < 8) throw new Error('events count mismatch');
  for (const status of ['tracking', 'phase_completed', 'ended', 'paused']) {
    if (!statuses.has(status)) throw new Error(`event status missing: ${status}`);
  }
  console.log(`PASS 事件接口 ${events.result.length} 项，四种状态均存在`);

  const raw = await request('/ai/chat/stream', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${userToken}` },
    body: JSON.stringify({ question: '最近有哪些新能源相关新闻？' })
  });
  let meta = null;
  let answer = '';
  let event = '';
  for (const line of raw.split(/\r?\n/)) {
    if (line.startsWith('event:')) event = line.slice(6).trim();
    if (line.startsWith('data:')) {
      const data = JSON.parse(line.slice(5).trim());
      if (event === 'meta') meta = data;
      if (event === 'delta') answer += data.delta || '';
    }
  }
  if (!meta || !meta.sessionId || !meta.messageId || !answer || !meta.citations?.length) {
    throw new Error('AI SSE response incomplete');
  }
  console.log(`PASS AI SSE session=${meta.sessionId}, message=${meta.messageId}, citations=${meta.citations.length}, answerChars=${answer.length}`);
}

main().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
