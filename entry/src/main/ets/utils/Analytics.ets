import { CategoryItem, EventItem, NewsItem } from '../models/Models';
import { eventStatusColor, eventStatusLabel, heatScore } from './AppLogic';

export interface CategoryAnalytics {
  id: number;
  name: string;
  code: string;
  count: number;
  ratio: number;
}

export interface StatusAnalytics {
  status: string;
  label: string;
  count: number;
  ratio: number;
  color: string;
}

export interface RegionAnalytics {
  total: number;
  chinaCount: number;
  internationalCount: number;
  chinaRatio: number;
  internationalRatio: number;
  chinaPercentText: string;
  internationalPercentText: string;
}

export interface DashboardAnalytics {
  totalNews: number;
  totalEvents: number;
  categories: CategoryAnalytics[];
  statuses: StatusAnalytics[];
  topNews: NewsItem[];
  region: RegionAnalytics;
}

export const STATUS_ORDER: string[] = ['tracking', 'phase_completed', 'ended', 'paused'];

export function buildDashboard(news: NewsItem[], events: EventItem[], categories: CategoryItem[]): DashboardAnalytics {
  const totalNews: number = news.length;
  const orderedCategories: CategoryItem[] = categories.slice().sort((left: CategoryItem, right: CategoryItem) =>
    left.sortOrder - right.sortOrder);
  const categoryStats: CategoryAnalytics[] = [];
  for (let index: number = 0; index < orderedCategories.length; index++) {
    const category: CategoryItem = orderedCategories[index];
    const count: number = category.categoryCode === 'news' ? totalNews :
      news.filter((item: NewsItem) => item.categoryId === category.id).length;
    categoryStats.push({
      id: category.id,
      name: category.categoryName,
      code: category.categoryCode,
      count: count,
      ratio: totalNews > 0 ? count / totalNews : 0
    });
  }

  const statusStats: StatusAnalytics[] = [];
  for (let index: number = 0; index < STATUS_ORDER.length; index++) {
    const status: string = STATUS_ORDER[index];
    const count: number = events.filter((item: EventItem) => item.status === status).length;
    statusStats.push({
      status: status,
      label: eventStatusLabel(status),
      count: count,
      ratio: events.length > 0 ? count / events.length : 0,
      color: eventStatusColor(status)
    });
  }

  const topNews: NewsItem[] = news.slice().sort((left: NewsItem, right: NewsItem) =>
    heatScore(right) - heatScore(left)).slice(0, 10);

  let chinaCount: number = 0;
  for (let index: number = 0; index < news.length; index++) {
    if (news[index].region.indexOf('中国') >= 0) {
      chinaCount++;
    }
  }
  const internationalCount: number = totalNews - chinaCount;
  const chinaRatio: number = totalNews > 0 ? chinaCount / totalNews : 0;
  const internationalRatio: number = totalNews > 0 ? internationalCount / totalNews : 0;

  return {
    totalNews: totalNews,
    totalEvents: events.length,
    categories: categoryStats,
    statuses: statusStats,
    topNews: topNews,
    region: {
      total: totalNews,
      chinaCount: chinaCount,
      internationalCount: internationalCount,
      chinaRatio: chinaRatio,
      internationalRatio: internationalRatio,
      chinaPercentText: (chinaRatio * 100).toFixed(1) + '%',
      internationalPercentText: (internationalRatio * 100).toFixed(1) + '%'
    }
  };
}
