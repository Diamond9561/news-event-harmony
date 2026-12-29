const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const home = fs.readFileSync(path.join(root, 'entry', 'src', 'main', 'ets', 'views', 'HomePage.ets'), 'utf8');

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

const imageInset = 16;
const buttonSize = 34;
const arrowInset = 32;
const carouselHeight = 196;
const arrowTop = 81;

assert(home.includes(".padding({ left: 16, right: 16 })"), 'Swiper horizontal padding changed');
assert(home.includes('.height(196)'), 'carousel height changed');
assert(home.includes('.width(34)') && home.includes('.height(34)'), 'arrow circle size changed');
assert(home.includes('.margin({ left: 32, top: 81 })') && home.includes('.margin({ right: 32, top: 81 })'),
  'arrow side/top geometry changed');

const leftCircleStart = arrowInset;
const leftCircleEnd = arrowInset + buttonSize;
assert(leftCircleStart >= imageInset, 'left circle crosses the image left boundary');
assert(leftCircleEnd <= imageInset + 100, 'left circle is not fully inside the image side');
assert(arrowInset > imageInset, 'circle is not inset beyond the Swiper image padding');
const circleCenterY = arrowTop + buttonSize / 2;
assert(circleCenterY === carouselHeight / 2, 'circle is not vertically centered in the image card');
console.log(`PASS 1.4 left circle bounds=[${leftCircleStart},${leftCircleEnd}] inside image starting at ${imageInset}`);
console.log(`PASS 1.4 circle centerY=${circleCenterY}, card centerY=${carouselHeight / 2}`);

assert(home.includes("backgroundColor('#4D14213D')"), '30% translucent circle background missing');
const alpha = 0x4D;
const opacity = alpha / 255;
assert(opacity < 0.5, 'circle background is not more transparent than 1.3');
assert(home.includes("border({ width: 1, color: '#40FFFFFF' })"), 'subtle border missing');
console.log(`PASS 1.4 circle alpha=${opacity.toFixed(3)} (${(opacity * 100).toFixed(1)}%), more transparent than 1.3`);

const previousIndex = home.indexOf("id('bannerPrevious')");
const nextIndex = home.indexOf("id('bannerNext')");
const previousBlock = home.slice(home.lastIndexOf('Button()', previousIndex), previousIndex);
const nextBlock = home.slice(home.lastIndexOf('Button()', nextIndex), nextIndex);
assert(previousBlock.includes('Stack({ alignContent: Alignment.Center })') &&
  nextBlock.includes('Stack({ alignContent: Alignment.Center })'), 'symbol containers are not centered stacks');
assert(previousBlock.includes("Text('‹')") && nextBlock.includes("Text('›')"), 'arrow symbols missing');
assert(previousBlock.includes('.lineHeight(30)') && previousBlock.includes('.translate({ x: 0, y: -1 })') &&
  nextBlock.includes('.lineHeight(30)') && nextBlock.includes('.translate({ x: 0, y: -1 })'),
  'glyph optical centering correction missing');
assert(home.includes('this.bannerController.showPrevious()') && home.includes('this.bannerController.showNext()'),
  'arrow click actions changed');
console.log('PASS 1.4 arrow glyphs use full-size centered stacks with baseline optical correction and keep click actions');
