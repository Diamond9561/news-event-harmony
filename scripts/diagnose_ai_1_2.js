const base = 'http://124.223.214.39/api';

async function main() {
  const loginStart = Date.now();
  const loginResponse = await fetch(base + '/auth/login', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username: 'user', password: '123456' })
  });
  const login = await loginResponse.json();
  if (login.code !== 200) throw new Error('login failed');
  console.log(`loginMs=${Date.now() - loginStart}`);

  const streamStart = Date.now();
  const response = await fetch(base + '/ai/chat/stream', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${login.result.token}` },
    body: JSON.stringify({ question: '算力枢纽有什么最新进展？' })
  });
  if (!response.ok) throw new Error(`stream HTTP ${response.status}`);
  const headersMs = Date.now() - streamStart;
  const reader = response.body.getReader();
  const decoder = new TextDecoder('utf-8');
  let raw = '';
  let firstChunkMs = 0;
  let chunks = 0;
  for (;;) {
    const part = await reader.read();
    if (part.done) break;
    if (firstChunkMs === 0) firstChunkMs = Date.now() - streamStart;
    chunks++;
    raw += decoder.decode(part.value, { stream: true });
  }
  raw += decoder.decode();
  const totalMs = Date.now() - streamStart;

  let event = '';
  let meta = null;
  let answer = '';
  let done = false;
  for (const line of raw.split(/\r?\n/)) {
    if (line.startsWith('event:')) event = line.slice(6).trim();
    if (!line.startsWith('data:')) continue;
    const data = JSON.parse(line.slice(5).trim());
    if (event === 'meta') meta = data;
    if (event === 'delta') answer += data.delta || '';
    if (event === 'done') done = true;
  }
  if (!meta || !answer || !done || !meta.citations || meta.citations.length === 0) {
    throw new Error('SSE response incomplete');
  }
  if (totalMs >= 15000) throw new Error(`backend SSE exceeded 15s: ${totalMs}ms`);
  console.log(`headersMs=${headersMs}`);
  console.log(`firstChunkMs=${firstChunkMs}`);
  console.log(`totalMs=${totalMs}`);
  console.log(`chunks=${chunks}`);
  console.log(`done=${done}`);
  console.log(`answerChars=${answer.length}`);
  console.log(`citations=${meta.citations.length}`);
  console.log(`sampleCitationId=${meta.citations[0].id}`);
  console.log('PASS backend SSE completed within 15s; slowness is not on backend or in SSE content');
}

main().catch(error => {
  console.error('FAIL', error.message);
  process.exit(1);
});
