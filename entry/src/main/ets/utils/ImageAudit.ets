import { EventItem, NewsItem } from '../models/Models';

export interface NewsImageFix {
  id: number;
  coverImage?: string;
  contentImage?: string;
  imageCaption?: string;
  imageCredit?: string;
  contentImageCaption?: string;
  contentImageCredit?: string;
}

// 依据 1.5 逐张原图核对结果修正。替换图均为后端已部署、未被其他新闻使用的真实照片。
export const NEWS_IMAGE_FIXES: NewsImageFix[] = [
  {
    id: 42,
    coverImage: '/images/demo/news-194.webp',
    imageCaption: '国际学生与青年旅行者交流场景',
    imageCredit: 'Pexels · 摄影：Monstera Production'
  },
  {
    id: 43,
    coverImage: '/images/demo/news-171.webp',
    imageCaption: '现代化工业生产设备与自动化车间',
    imageCredit: 'Pexels · 摄影：Freek Wolsink',
    contentImage: '/images/demo/news-196.webp',
    contentImageCaption: '钢铁冶炼厂区',
    contentImageCredit: 'Pexels · 摄影：Bence Szemerey'
  },
  {
    id: 50,
    coverImage: '/images/demo/news-147.webp',
    imageCaption: '体育赛事转播控制室',
    imageCredit: 'Pexels · 摄影：Tahir Xəlfəquliyev',
    contentImage: '/images/demo/news-011.webp',
    contentImageCaption: '夕阳下的体育场跑道',
    contentImageCredit: 'Pexels · 摄影：Heber Vazquez'
  },
  {
    id: 129,
    coverImage: '/images/demo/news-078.webp',
    imageCaption: '控制室内的数据可视化大屏与操作台',
    imageCredit: 'Pexels · 摄影：Keysi Estrada',
    contentImage: '/images/demo/news-140.webp',
    contentImageCaption: '夜色中的炼化工厂与管道',
    contentImageCredit: 'Pexels · 摄影：Tom Fisk'
  },
  {
    id: 131,
    coverImage: '/images/demo/news-113.webp',
    imageCaption: '平板电脑上的在线支付与银行卡操作',
    imageCredit: 'Pexels · 摄影：Tima Miroshnichenko',
    contentImage: '/images/demo/news-096.webp',
    contentImageCaption: '电脑屏幕上的数据图表与桌面办公场景',
    contentImageCredit: 'Pexels · 摄影：AlphaTradeZone'
  }
];

export function applyNewsImageFix(item: NewsItem): NewsItem {
  const fix: NewsImageFix | undefined = NEWS_IMAGE_FIXES.find((candidate: NewsImageFix) => candidate.id === item.id);
  if (fix === undefined) {
    return item;
  }
  return {
    id: item.id,
    title: item.title,
    summary: item.summary,
    keyPoints: item.keyPoints,
    content: item.content,
    coverImage: fix.coverImage !== undefined ? fix.coverImage : item.coverImage,
    contentImage: fix.contentImage !== undefined ? fix.contentImage : item.contentImage,
    contentImageCaption: fix.contentImageCaption !== undefined ? fix.contentImageCaption : item.contentImageCaption,
    contentImageCredit: fix.contentImageCredit !== undefined ? fix.contentImageCredit : item.contentImageCredit,
    imageCaption: fix.imageCaption !== undefined ? fix.imageCaption : item.imageCaption,
    imageCredit: fix.imageCredit !== undefined ? fix.imageCredit : item.imageCredit,
    sourceName: item.sourceName,
    sourceUrl: item.sourceUrl,
    eventId: item.eventId,
    eventName: item.eventName,
    categoryId: item.categoryId,
    categoryName: item.categoryName,
    region: item.region,
    status: item.status,
    viewCount: item.viewCount,
    likeCount: item.likeCount,
    createBy: item.createBy,
    reviewerId: item.reviewerId,
    submitterName: item.submitterName,
    priority: item.priority,
    submitTime: item.submitTime,
    publishTime: item.publishTime,
    updateTime: item.updateTime,
    tags: item.tags
  };
}

export function applyEventImageFix(item: EventItem): EventItem {
  // 25 个事件封面已逐张打开原图核对，无错配、无复用，保留后端原图。
  return item;
}
