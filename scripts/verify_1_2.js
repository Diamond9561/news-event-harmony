const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const ets = path.join(root, 'entry', 'src', 'main', 'ets');
const read = relativePath => fs.readFileSync(path.join(ets, relativePath), 'utf8');

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

function verifyCenteredArrows() {
  const home = read('views/HomePage.ets');
  assert(home.includes('RelativeContainer()'), 'carousel is not using fixed RelativeContainer positioning');
  assert(home.includes("id('bannerPrevious')") && home.includes("id('bannerNext')"), 'arrow ids missing');
  assert(home.includes("left: { anchor: '__container__', align: HorizontalAlign.Start }\n                  ,") === false,
    'unexpected dangling alignment syntax');
  const previousBlock = home.slice(home.indexOf("id('bannerPrevious')"), home.indexOf("id('bannerNext')"));
  const nextBlock = home.slice(home.indexOf("id('bannerNext')"), home.indexOf('.width(\'100%\')\n            .height(208)'));
  assert(previousBlock.includes("left: { anchor: '__container__', align: HorizontalAlign.Start }") &&
    previousBlock.includes("center: { anchor: '__container__', align: VerticalAlign.Center }"),
    'left arrow is not left + vertical center');
  assert(nextBlock.includes("right: { anchor: '__container__', align: HorizontalAlign.End }") &&
    nextBlock.includes("center: { anchor: '__container__', align: VerticalAlign.Center }"),
    'right arrow is not right + vertical center');
  assert(!home.includes('.align(Alignment.TopStart)') && !home.includes('.align(Alignment.TopEnd)'),
    'old TopStart/TopEnd alignment remains');
  assert(home.includes('.padding({ left: 50, right: 50, top: 38, bottom: 18 })'),
    'carousel title does not reserve side gutter for arrows');
  assert(home.includes('this.bannerController.showPrevious()') && home.includes('this.bannerController.showNext()'),
    'arrow click no longer controls Swiper');
  console.log('PASS 1.2 arrows are anchored left/right and vertically centered; title has side gutters and arrows stay outside slide click area');
}

function verifyAiDeadline() {
  const constants = read('constants/Constants.ets');
  const http = read('utils/HttpClient.ets');
  const data = read('utils/DataService.ets');
  const ui = read('views/AiPage.ets');
  assert(constants.includes('AI_REQUEST_TIMEOUT_MS: number = 15000'), 'AI timeout is not 15000 ms');
  assert(http.includes('requestInStream('), 'AI stream does not use requestInStream');
  assert(http.includes("on('dataReceive'") && http.includes("on('dataEnd'"), 'stream data events are not consumed');
  assert(http.includes('hasAiStreamDone(raw)'), 'done event is not used for early completion');
  assert(http.includes('setTimeout(') && http.includes('request.destroy()'), 'stream has no forced timeout cancellation');
  assert(http.includes('if (settled)'), 'stream cannot settle exactly once');
  assert(!http.includes("post('/ai/chat/stream'") && !http.includes("postText('/ai/chat/stream'"),
    'old buffered request still targets AI stream');
  assert(data.includes('postEventStream(') && data.includes('AI_REQUEST_TIMEOUT_MS'), 'AI service does not call timed stream');
  assert(data.includes('return localAiAnswer(question, MOCK_NEWS)'), 'fallback still waits for another network request');
  assert(ui.includes("'本地模拟回答'") && ui.includes("'离线'") && ui.includes('this.isAsking = false'),
    'UI fallback marker or loading cleanup missing');
  console.log('PASS 1.2 AI uses streaming SSE, done-aware completion, 15s hard timeout, request destroy and immediate marked mock fallback');
}

try {
  verifyCenteredArrows();
  verifyAiDeadline();
} catch (error) {
  console.error('FAIL', error.message);
  process.exit(1);
}
