import { BLUE, PRIMARY, SUCCESS, WARNING } from '../constants/Constants';
import { EventItem, NewsItem } from '../models/Models';
import { eventStatusLabel, heatScore } from './AppLogic';

export interface RoleMetric {
  key: string;
  label: string;
  value: number;
  color: string;
}

export interface RoleRecord {
  key: string;
  newsId: number;
  eventId: number;
  title: string;
  subtitle: string;
  time: string;
  badge: string;
  badgeColor: string;
  pinned: boolean;
}

export interface RoleSection {
  key: string;
  title: string;
  subtitle: string;
  kind: string;
  records: RoleRecord[];
  metrics: RoleMetric[];
  emptyText: string;
}

export interface RoleCenterData {
  roleCode: string;
  heading: string;
  description: string;
  sections: RoleSection[];
}

const FOLLOWED_CATEGORY_IDS: number[] = [4, 5, 9];

function newsRecord(item: NewsItem, keyPrefix: string, subtitle: string, badge: string,
  badgeColor: string = PRIMARY, pinned: boolean = false): RoleRecord {
  return {
    key: keyPrefix + '-' + item.id.toString(),
    newsId: item.id,
    eventId: 0,
    title: item.title,
    subtitle: subtitle,
    time: item.submitTime !== undefined ? item.submitTime : item.publishTime,
    badge: badge,
    badgeColor: badgeColor,
    pinned: pinned
  };
}

function eventRecord(item: EventItem, keyPrefix: string): RoleRecord {
  return {
    key: keyPrefix + '-' + item.id.toString(),
    newsId: 0,
    eventId: item.id,
    title: '更新事件追踪：' + item.eventName,
    subtitle: '状态：' + eventStatusLabel(item.status) + ' · ' + item.eventType,
    time: item.updateTime,
    badge: '事件更新',
    badgeColor: BLUE,
    pinned: item.focusLevel === 'high'
  };
}

function findNews(news: NewsItem[], id: number): NewsItem | undefined {
  return news.find((item: NewsItem) => item.id === id);
}

function newsByIds(news: NewsItem[], ids: number[]): NewsItem[] {
  const result: NewsItem[] = [];
  for (let index: number = 0; index < ids.length; index++) {
    const item: NewsItem | undefined = findNews(news, ids[index]);
    if (item !== undefined) {
      result.push(item);
    }
  }
  return result;
}

function buildUser(news: NewsItem[], historyIds: number[], favoriteIds: number[]): RoleCenterData {
  const historyItems: NewsItem[] = newsByIds(news, historyIds);
  const favoriteItems: NewsItem[] = newsByIds(news, favoriteIds);
  const followedItems: NewsItem[] = news.filter((item: NewsItem) =>
    FOLLOWED_CATEGORY_IDS.indexOf(item.categoryId) >= 0);
  const followedAndFavorites: number[] = favoriteIds.concat(historyIds);
  const recommendations: NewsItem[] = news.filter((item: NewsItem) =>
    FOLLOWED_CATEGORY_IDS.indexOf(item.categoryId) >= 0 && followedAndFavorites.indexOf(item.id) < 0)
    .sort((left: NewsItem, right: NewsItem) => heatScore(right) - heatScore(left)).slice(0, 8);

  const historyRecords: RoleRecord[] = historyItems.map((item: NewsItem) =>
    newsRecord(item, 'user-history', item.categoryName + ' · ' + item.sourceName, '已观看', BLUE));
  const followedRecords: RoleRecord[] = followedItems.map((item: NewsItem) =>
    newsRecord(item, 'user-follow', '关注分类：' + item.categoryName + ' · ' + item.sourceName, item.categoryName, PRIMARY));
  const favoriteRecords: RoleRecord[] = favoriteItems.map((item: NewsItem) =>
    newsRecord(item, 'user-favorite', '收藏于本地 · ' + item.sourceName, '已收藏', PRIMARY));
  const recommendRecords: RoleRecord[] = recommendations.map((item: NewsItem) =>
    newsRecord(item, 'user-recommend', '匹配关注分类：' + item.categoryName, '为你推荐', SUCCESS));

  return {
    roleCode: 'USER',
    heading: '读者个人中心',
    description: '基于本机观看、收藏与关注分类整理',
    sections: [
      {
        key: 'history', title: '观看历史', subtitle: '本机阅读记录，可进入管理页逐条清理',
        kind: 'news', records: historyRecords,
        metrics: [{ key: 'history', label: '观看历史', value: historyRecords.length, color: BLUE }],
        emptyText: '还没有观看记录，阅读新闻后会自动出现在这里。'
      },
      {
        key: 'follows', title: '我的关注新闻', subtitle: '关注分类：经济、科技、生态',
        kind: 'news', records: followedRecords,
        metrics: [{ key: 'follows', label: '关注新闻', value: followedRecords.length, color: PRIMARY }],
        emptyText: '关注分类下暂时没有新闻。'
      },
      {
        key: 'favorites', title: '我的收藏', subtitle: '收藏内容保存在 relationalStore',
        kind: 'news', records: favoriteRecords,
        metrics: [{ key: 'favorites', label: '我的收藏', value: favoriteRecords.length, color: PRIMARY }],
        emptyText: '还没有收藏，打开新闻详情点击收藏即可加入。'
      },
      {
        key: 'recommendations', title: '按关注分类推荐', subtitle: '经济、科技、生态中排除已读与收藏后按热度排序',
        kind: 'news', records: recommendRecords,
        metrics: [{ key: 'recommendations', label: '推荐篇数', value: recommendRecords.length, color: SUCCESS }],
        emptyText: '关注分类中的内容都已读完，可尝试收藏新分类。'
      }
    ]
  };
}

function buildEditor(news: NewsItem[]): RoleCenterData {
  const manuscripts: NewsItem[] = news.filter((item: NewsItem) => item.createBy === 2);
  const importItems: NewsItem[] = manuscripts.slice(0, 12);
  const publishedCount: number = manuscripts.filter((item: NewsItem) => item.status === 'published').length;
  const highPriorityCount: number = manuscripts.filter((item: NewsItem) => item.priority === '高').length;
  const manuscriptRecords: RoleRecord[] = manuscripts.map((item: NewsItem) =>
    newsRecord(item, 'editor-manuscript', item.categoryName + ' · ' + item.sourceName, '已发布', SUCCESS));
  const importRecords: RoleRecord[] = importItems.map((item: NewsItem) =>
    newsRecord(item, 'editor-import', '导入来源：' + item.sourceName + ' · 原始稿件入库', '已导入', BLUE));
  const metrics: RoleMetric[] = [
    { key: 'manuscripts', label: '我的稿件', value: manuscriptRecords.length, color: BLUE },
    { key: 'published', label: '已发布', value: publishedCount, color: SUCCESS },
    { key: 'highPriority', label: '高优先级', value: highPriorityCount, color: WARNING }
  ];
  return {
    roleCode: 'EDITOR',
    heading: '编辑工作台',
    description: '稿件、导入记录与个人采编统计使用同一批稿件计算',
    sections: [
      {
        key: 'manuscripts', title: '我的稿件', subtitle: '当前编辑账号创建的全部稿件',
        kind: 'news', records: manuscriptRecords,
        metrics: [{ key: 'manuscripts', label: '稿件总数', value: manuscriptRecords.length, color: BLUE }],
        emptyText: '当前账号暂未创建稿件。'
      },
      {
        key: 'imports', title: '我的导入记录', subtitle: '最近导入的原始稿件及其真实来源',
        kind: 'news', records: importRecords,
        metrics: [{ key: 'imports', label: '导入记录', value: importRecords.length, color: PRIMARY }],
        emptyText: '暂无导入记录。'
      },
      {
        key: 'stats', title: '个人采编统计', subtitle: '由我的稿件列表实时计算',
        kind: 'stats', records: manuscriptRecords, metrics: metrics, emptyText: '暂无可统计稿件。'
      }
    ]
  };
}

function buildReviewer(news: NewsItem[]): RoleCenterData {
  const pendingItems: NewsItem[] = news.filter((item: NewsItem) => item.reviewerId !== 3);
  const reviewedItems: NewsItem[] = news.filter((item: NewsItem) => item.reviewerId === 3);
  const pendingRecords: RoleRecord[] = pendingItems.map((item: NewsItem) =>
    newsRecord(item, 'reviewer-pending', '待审核 · ' + item.categoryName + ' · ' + item.sourceName, '待审核', WARNING));
  const reviewedRecords: RoleRecord[] = reviewedItems.map((item: NewsItem) =>
    newsRecord(item, 'reviewer-record', '审核结论：通过 · ' + item.categoryName, '已通过', SUCCESS));
  const metrics: RoleMetric[] = [
    { key: 'reviewed', label: '已审核', value: reviewedRecords.length, color: SUCCESS },
    { key: 'pending', label: '待审核', value: pendingRecords.length, color: WARNING },
    { key: 'total', label: '覆盖稿件', value: reviewedRecords.length + pendingRecords.length, color: BLUE }
  ];
  return {
    roleCode: 'REVIEWER',
    heading: '审核工作台',
    description: '待办与审核记录按 reviewerId 真实归属计算',
    sections: [
      {
        key: 'pending', title: '我的待办', subtitle: '尚未归属当前审核账号的稿件',
        kind: 'news', records: pendingRecords,
        metrics: [{ key: 'pending', label: '待审核', value: pendingRecords.length, color: WARNING }],
        emptyText: '当前没有待审核稿件。'
      },
      {
        key: 'records', title: '我的审核记录', subtitle: '已由当前账号审核通过的稿件',
        kind: 'news', records: reviewedRecords,
        metrics: [{ key: 'records', label: '审核记录', value: reviewedRecords.length, color: SUCCESS }],
        emptyText: '暂无审核记录。'
      },
      {
        key: 'stats', title: '审核统计', subtitle: '已审核、待审核与覆盖稿件互相对应',
        kind: 'stats', records: reviewedRecords, metrics: metrics, emptyText: '暂无审核数据。'
      }
    ]
  };
}

function buildAnalyst(news: NewsItem[], events: EventItem[]): RoleCenterData {
  const highFocusEvents: EventItem[] = events.filter((item: EventItem) => item.focusLevel === 'high');
  const followedEvents: EventItem[] = events.filter((item: EventItem) =>
    item.focusLevel === 'high' || item.focusLevel === 'watch');
  const followedItems: NewsItem[] = news.filter((item: NewsItem) =>
    item.eventId !== undefined && followedEvents.some((event: EventItem) => event.id === item.eventId));
  const sortedFollowed: NewsItem[] = followedItems.slice().sort((left: NewsItem, right: NewsItem) => {
    const leftPinned: boolean = left.eventId !== undefined &&
      highFocusEvents.some((event: EventItem) => event.id === left.eventId);
    const rightPinned: boolean = right.eventId !== undefined &&
      highFocusEvents.some((event: EventItem) => event.id === right.eventId);
    if (leftPinned !== rightPinned) {
      return leftPinned ? -1 : 1;
    }
    return heatScore(right) - heatScore(left);
  });
  const followedRecords: RoleRecord[] = sortedFollowed.map((item: NewsItem) => {
    const pinned: boolean = item.eventId !== undefined &&
      highFocusEvents.some((event: EventItem) => event.id === item.eventId);
    return newsRecord(item, 'analyst-follow',
      (pinned ? '重点关注事件：' : '持续观察事件：') + (item.eventName === undefined ? '未命名事件' : item.eventName),
      pinned ? '重点关注' : '持续观察', pinned ? PRIMARY : BLUE, pinned);
  });
  const trackingCount: number = events.filter((item: EventItem) => item.status === 'tracking').length;
  const metrics: RoleMetric[] = [
    { key: 'follows', label: '关注新闻', value: followedRecords.length, color: PRIMARY },
    { key: 'highEvents', label: '重点事件', value: highFocusEvents.length, color: BLUE },
    { key: 'tracking', label: '追踪事件', value: trackingCount, color: SUCCESS }
  ];
  return {
    roleCode: 'ANALYST',
    heading: '研判工作台',
    description: '重点事件关联新闻以红心置顶，统计按事件关注级别计算',
    sections: [
      {
        key: 'follows', title: '我的关注', subtitle: '重点关注红心置顶，其余按事件聚合',
        kind: 'news', records: followedRecords,
        metrics: [{ key: 'follows', label: '红心置顶', value: followedRecords.length, color: PRIMARY }],
        emptyText: '当前没有重点关注事件关联新闻。'
      },
      {
        key: 'stats', title: '个人研判统计', subtitle: '关注新闻、重点事件与追踪事件实时统计',
        kind: 'stats', records: followedRecords, metrics: metrics, emptyText: '暂无研判数据。'
      }
    ]
  };
}

function buildAdmin(news: NewsItem[], events: EventItem[]): RoleCenterData {
  const operationRecords: RoleRecord[] = [];
  const newsOperations: NewsItem[] = news.slice().sort((left: NewsItem, right: NewsItem) =>
    (right.updateTime === undefined ? '' : right.updateTime).localeCompare(left.updateTime === undefined ? '' : left.updateTime))
    .slice(0, 6);
  const eventOperations: EventItem[] = events.slice().sort((left: EventItem, right: EventItem) =>
    right.updateTime.localeCompare(left.updateTime)).slice(0, 4);
  for (let index: number = 0; index < newsOperations.length; index++) {
    const item: NewsItem = newsOperations[index];
    operationRecords.push(newsRecord(item, 'admin-news', '内容发布操作 · ' +
      (item.submitterName === undefined ? '新闻编辑' : item.submitterName), '发布/更新', BLUE));
  }
  for (let index: number = 0; index < eventOperations.length; index++) {
    operationRecords.push(eventRecord(eventOperations[index], 'admin-event'));
  }
  operationRecords.sort((left: RoleRecord, right: RoleRecord) => right.time.localeCompare(left.time));
  const publishedCount: number = news.filter((item: NewsItem) => item.status === 'published').length;
  const overviewMetrics: RoleMetric[] = [
    { key: 'news', label: '新闻总量', value: news.length, color: BLUE },
    { key: 'events', label: '事件总量', value: events.length, color: SUCCESS },
    { key: 'published', label: '已发布', value: publishedCount, color: PRIMARY },
    { key: 'operations', label: '操作记录', value: operationRecords.length, color: WARNING },
    { key: 'roles', label: '角色数量', value: 5, color: '#7C5CE6' }
  ];
  return {
    roleCode: 'ADMIN',
    heading: '管理概览',
    description: '全局内容、事件与操作记录；不展示收藏和推荐',
    sections: [
      {
        key: 'overview', title: '管理概览', subtitle: '新闻、事件、发布数量与操作记录总览',
        kind: 'stats', records: operationRecords, metrics: overviewMetrics, emptyText: '暂无管理数据。'
      },
      {
        key: 'operations', title: '我的操作记录', subtitle: '最近发布、更新与审核动作，可进入对应内容',
        kind: 'records', records: operationRecords,
        metrics: [{ key: 'operations', label: '操作记录', value: operationRecords.length, color: WARNING }],
        emptyText: '暂无操作记录。'
      }
    ]
  };
}

export function buildRoleCenter(roleCode: string, news: NewsItem[], events: EventItem[],
  historyIds: number[], favoriteIds: number[]): RoleCenterData {
  if (roleCode === 'EDITOR') {
    return buildEditor(news);
  }
  if (roleCode === 'REVIEWER') {
    return buildReviewer(news);
  }
  if (roleCode === 'ANALYST') {
    return buildAnalyst(news, events);
  }
  if (roleCode === 'ADMIN') {
    return buildAdmin(news, events);
  }
  return buildUser(news, historyIds, favoriteIds);
}

export function findRoleSection(data: RoleCenterData, key: string): RoleSection | undefined {
  return data.sections.find((section: RoleSection) => section.key === key);
}
