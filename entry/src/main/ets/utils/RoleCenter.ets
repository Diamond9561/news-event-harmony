import { BLUE, PRIMARY, SUCCESS, WARNING } from '../constants/Constants';
import { AdminOperationRecord, EventItem, ManagedAccount, NewsItem, ReviewDecision } from '../models/Models';
import { defaultManagedAccounts, roleDisplay } from './AccountCenter';
import { eventStatusColor, eventStatusLabel, heatScore } from './AppLogic';

export interface RoleMetric {
  key: string;
  label: string;
  value: number;
  color: string;
  targetKey: string;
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
  actor: string;
  operationType: string;
  objectName: string;
  categoryName: string;
}

export interface RoleChartItem {
  label: string;
  value: number;
  color: string;
}

export interface RoleChart {
  key: string;
  title: string;
  subtitle: string;
  items: RoleChartItem[];
}

export interface RoleTable {
  title: string;
  columns: string[];
  rows: RoleTableRow[];
}

export interface RoleTableRow {
  key: string;
  cells: string[];
}

export interface RoleSection {
  key: string;
  title: string;
  subtitle: string;
  kind: string;
  records: RoleRecord[];
  metrics: RoleMetric[];
  emptyText: string;
  charts?: RoleChart[];
  table?: RoleTable;
}

export interface RoleCenterData {
  roleCode: string;
  heading: string;
  description: string;
  sections: RoleSection[];
}

const FOLLOWED_CATEGORY_IDS: number[] = [4, 5, 9];
const CATEGORY_LABELS: string[] = ['新闻资讯', '时政', '外交', '国际', '经济', '科技', '社会', '文化', '体育', '生态'];
const CATEGORY_COLORS: string[] = [PRIMARY, '#F08A42', '#F2B134', BLUE, '#4D8DFF', '#29A6A6',
  SUCCESS, '#7C5CE6', '#D45D9E', '#768397'];
const REVIEW_STATUS_LABELS: string[] = ['追踪中', '阶段性完成', '已结束', '暂停追踪'];
const REVIEW_STATUS_CODES: string[] = ['tracking', 'phase_completed', 'ended', 'paused'];
const OPERATION_TYPES: string[] = ['发布', '修改', '审核', '删除', '登录'];

function baseRecord(key: string, newsId: number, eventId: number, title: string, subtitle: string,
  time: string, badge: string, badgeColor: string, pinned: boolean = false): RoleRecord {
  return {
    key: key,
    newsId: newsId,
    eventId: eventId,
    title: title,
    subtitle: subtitle,
    time: time,
    badge: badge,
    badgeColor: badgeColor,
    pinned: pinned,
    actor: '',
    operationType: '',
    objectName: title,
    categoryName: ''
  };
}

function newsRecord(item: NewsItem, keyPrefix: string, subtitle: string, badge: string,
  badgeColor: string = PRIMARY, pinned: boolean = false): RoleRecord {
  const record: RoleRecord = baseRecord(keyPrefix + '-' + item.id.toString(), item.id, 0, item.title, subtitle,
    item.submitTime !== undefined ? item.submitTime : item.publishTime, badge, badgeColor, pinned);
  record.categoryName = item.categoryName;
  return record;
}

function eventRecord(item: EventItem, keyPrefix: string, badge: string = '事件更新'): RoleRecord {
  return baseRecord(keyPrefix + '-' + item.id.toString(), 0, item.id, item.eventName,
    '状态：' + eventStatusLabel(item.status) + ' · ' + item.eventType,
    item.updateTime, badge, eventStatusColor(item.status), item.focusLevel === 'high');
}

function metric(key: string, label: string, value: number, color: string, targetKey: string): RoleMetric {
  return { key: key, label: label, value: value, color: color, targetKey: targetKey };
}

function chartItem(label: string, value: number, color: string): RoleChartItem {
  return { label: label, value: value, color: color };
}

function section(key: string, title: string, subtitle: string, kind: string, records: RoleRecord[],
  metrics: RoleMetric[], emptyText: string, charts?: RoleChart[], table?: RoleTable): RoleSection {
  return {
    key: key,
    title: title,
    subtitle: subtitle,
    kind: kind,
    records: records,
    metrics: metrics,
    emptyText: emptyText,
    charts: charts,
    table: table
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

function categoryCounts(source: NewsItem[]): RoleChartItem[] {
  const items: RoleChartItem[] = [];
  for (let index: number = 0; index < CATEGORY_LABELS.length; index++) {
    const label: string = CATEGORY_LABELS[index];
    const value: number = label === '新闻资讯' ? source.length :
      source.filter((item: NewsItem) => item.categoryName === label).length;
    items.push(chartItem(label, value, CATEGORY_COLORS[index]));
  }
  return items;
}

function eventStatusChart(source: EventItem[], key: string, title: string): RoleChart {
  const items: RoleChartItem[] = [];
  for (let index: number = 0; index < REVIEW_STATUS_CODES.length; index++) {
    const code: string = REVIEW_STATUS_CODES[index];
    items.push(chartItem(REVIEW_STATUS_LABELS[index],
      source.filter((item: EventItem) => item.status === code).length, eventStatusColor(code)));
  }
  return { key: key, title: title, subtitle: '按事件当前追踪状态统计', items: items };
}

function editorState(item: NewsItem): string {
  const bucket: number = item.id % 10;
  if (bucket === 0) {
    return 'draft';
  }
  if (bucket === 1 || bucket === 2) {
    return 'pending';
  }
  if (bucket === 3) {
    return 'rejected';
  }
  return 'published';
}

function editorStateLabel(state: string): string {
  if (state === 'draft') {
    return '草稿';
  }
  if (state === 'pending') {
    return '待审核';
  }
  if (state === 'rejected') {
    return '已驳回';
  }
  return '已发布';
}

function editorStateColor(state: string): string {
  if (state === 'draft') {
    return '#768397';
  }
  if (state === 'pending') {
    return WARNING;
  }
  if (state === 'rejected') {
    return PRIMARY;
  }
  return SUCCESS;
}

function editorRejectReason(item: NewsItem): string {
  const reasons: string[] = ['来源链接待核实', '标题与正文数据口径需统一', '配图说明不够准确', '缺少必要的背景说明'];
  return reasons[item.id % reasons.length];
}

function importState(item: NewsItem): string {
  const bucket: number = item.id % 10;
  if (bucket <= 6) {
    return 'success';
  }
  if (bucket <= 8) {
    return 'duplicate';
  }
  return 'failed';
}

function importStateLabel(state: string): string {
  if (state === 'success') {
    return '成功';
  }
  if (state === 'duplicate') {
    return '重复';
  }
  return '失败';
}

function buildUser(news: NewsItem[], historyIds: number[], favoriteIds: number[]): RoleCenterData {
  const historyItems: NewsItem[] = newsByIds(news, historyIds);
  const favoriteItems: NewsItem[] = newsByIds(news, favoriteIds);
  const followedItems: NewsItem[] = news.filter((item: NewsItem) =>
    FOLLOWED_CATEGORY_IDS.indexOf(item.categoryId) >= 0);
  const excluded: number[] = favoriteIds.concat(historyIds);
  const recommendations: NewsItem[] = news.filter((item: NewsItem) =>
    FOLLOWED_CATEGORY_IDS.indexOf(item.categoryId) >= 0 && excluded.indexOf(item.id) < 0)
    .sort((left: NewsItem, right: NewsItem) => heatScore(right) - heatScore(left)).slice(0, 8);

  const historyRecords: RoleRecord[] = historyItems.map((item: NewsItem) =>
    newsRecord(item, 'user-history', item.categoryName + ' · ' + item.sourceName, '已观看', BLUE));
  const followedRecords: RoleRecord[] = followedItems.map((item: NewsItem) =>
    newsRecord(item, 'user-follow', '关注分类：' + item.categoryName + ' · ' + item.sourceName, item.categoryName));
  const favoriteRecords: RoleRecord[] = favoriteItems.map((item: NewsItem) =>
    newsRecord(item, 'user-favorite', '收藏于本地 · ' + item.sourceName, '已收藏'));
  const recommendRecords: RoleRecord[] = recommendations.map((item: NewsItem) =>
    newsRecord(item, 'user-recommend', '匹配关注分类：' + item.categoryName, '为你推荐', SUCCESS));
  return {
    roleCode: 'USER', heading: '读者个人中心', description: '基于本机观看、收藏与关注分类整理',
    sections: [
      section('history', '观看历史', '本机阅读记录，可进入管理页逐条清理', 'news', historyRecords,
        [metric('history', '观看历史', historyRecords.length, BLUE, 'history')], '还没有观看记录。'),
      section('follows', '我的关注新闻', '关注分类：经济、科技、生态', 'news', followedRecords,
        [metric('follows', '关注新闻', followedRecords.length, PRIMARY, 'follows')], '关注分类下暂无新闻。'),
      section('favorites', '我的收藏', '收藏内容保存在 relationalStore', 'news', favoriteRecords,
        [metric('favorites', '我的收藏', favoriteRecords.length, PRIMARY, 'favorites')], '还没有收藏。'),
      section('recommendations', '按关注分类推荐', '排除已读与收藏后按热度排序', 'news', recommendRecords,
        [metric('recommendations', '推荐篇数', recommendRecords.length, SUCCESS, 'recommendations')], '暂无推荐。')
    ]
  };
}

function buildEditor(news: NewsItem[]): RoleCenterData {
  const manuscripts: NewsItem[] = news.filter((item: NewsItem) => item.createBy === 2);
  const draftItems: NewsItem[] = manuscripts.filter((item: NewsItem) => editorState(item) === 'draft');
  const pendingItems: NewsItem[] = manuscripts.filter((item: NewsItem) => editorState(item) === 'pending');
  const rejectedItems: NewsItem[] = manuscripts.filter((item: NewsItem) => editorState(item) === 'rejected');
  const publishedItems: NewsItem[] = manuscripts.filter((item: NewsItem) => editorState(item) === 'published');
  const successImports: NewsItem[] = manuscripts.filter((item: NewsItem) => importState(item) === 'success');
  const failedImports: NewsItem[] = manuscripts.filter((item: NewsItem) => importState(item) === 'failed');
  const duplicateImports: NewsItem[] = manuscripts.filter((item: NewsItem) => importState(item) === 'duplicate');

  const manuscriptRecords: RoleRecord[] = manuscripts.map((item: NewsItem) => {
    const state: string = editorState(item);
    const subtitle: string = state === 'rejected' ? '驳回理由：' + editorRejectReason(item) :
      item.categoryName + ' · ' + item.sourceName;
    return newsRecord(item, 'editor-manuscript', subtitle, editorStateLabel(state), editorStateColor(state));
  });
  const draftRecords: RoleRecord[] = draftItems.map((item: NewsItem) =>
    newsRecord(item, 'editor-draft', '草稿 · 最近修改 ' + item.publishTime, '草稿', '#768397'));
  const pendingRecords: RoleRecord[] = pendingItems.map((item: NewsItem) =>
    newsRecord(item, 'editor-pending', '待审核 · ' + item.categoryName, '待审核', WARNING));
  const rejectedRecords: RoleRecord[] = rejectedItems.map((item: NewsItem) =>
    newsRecord(item, 'editor-rejected', '驳回理由：' + editorRejectReason(item), '已驳回', PRIMARY));
  const publishedRecords: RoleRecord[] = publishedItems.map((item: NewsItem) =>
    newsRecord(item, 'editor-published', '已发布 · ' + item.sourceName, '已发布', SUCCESS));
  const importRecords: RoleRecord[] = manuscripts.map((item: NewsItem) => {
    const state: string = importState(item);
    const detail: string = state === 'success' ? '采集源字段完整，已写入稿件库' :
      (state === 'duplicate' ? '检测到相同来源与标题，已标记重复' : '来源连接超时，导入失败');
    return newsRecord(item, 'editor-import', '来源：' + item.sourceName + ' · ' + detail,
      importStateLabel(state), state === 'success' ? SUCCESS : (state === 'duplicate' ? WARNING : PRIMARY));
  });
  const importSuccessRecords: RoleRecord[] = successImports.map((item: NewsItem) =>
    newsRecord(item, 'editor-import-success', '导入成功 · ' + item.sourceName, '成功', SUCCESS));
  const importFailedRecords: RoleRecord[] = failedImports.map((item: NewsItem) =>
    newsRecord(item, 'editor-import-failed', '失败原因：来源连接超时', '失败', PRIMARY));
  const importDuplicateRecords: RoleRecord[] = duplicateImports.map((item: NewsItem) =>
    newsRecord(item, 'editor-import-duplicate', '重复原因：相同来源与标题已存在', '重复', WARNING));

  const statusChart: RoleChart = {
    key: 'editor-status', title: '稿件状态分布', subtitle: '草稿、待审核、已驳回与已发布数量',
    items: [
      chartItem('草稿', draftItems.length, '#768397'), chartItem('待审核', pendingItems.length, WARNING),
      chartItem('已驳回', rejectedItems.length, PRIMARY), chartItem('已发布', publishedItems.length, SUCCESS)
    ]
  };
  const importChart: RoleChart = {
    key: 'editor-import', title: '导入结果分布', subtitle: '成功、失败与重复记录数量',
    items: [chartItem('成功', successImports.length, SUCCESS), chartItem('失败', failedImports.length, PRIMARY),
      chartItem('重复', duplicateImports.length, WARNING)]
  };
  const categoryChart: RoleChart = {
    key: 'editor-category', title: '稿件分类贡献', subtitle: '我的稿件在九个分类中的数量',
    items: categoryCounts(manuscripts).slice(1)
  };
  const metrics: RoleMetric[] = [
    metric('manuscripts', '稿件总数', manuscriptRecords.length, BLUE, 'manuscripts'),
    metric('draft', '草稿', draftRecords.length, '#768397', 'metric-editor-draft'),
    metric('pending', '待审核', pendingRecords.length, WARNING, 'metric-editor-pending'),
    metric('rejected', '已驳回', rejectedRecords.length, PRIMARY, 'metric-editor-rejected'),
    metric('published', '已发布', publishedRecords.length, SUCCESS, 'metric-editor-published'),
    metric('importSuccess', '导入成功', importSuccessRecords.length, SUCCESS, 'metric-import-success'),
    metric('importFailed', '导入失败', importFailedRecords.length, PRIMARY, 'metric-import-failed'),
    metric('importDuplicate', '导入重复', importDuplicateRecords.length, WARNING, 'metric-import-duplicate')
  ];
  return {
    roleCode: 'EDITOR', heading: '编辑工作台', description: '稿件状态、导入结果与采编统计由同一批记录计算',
    sections: [
      section('manuscripts', '我的稿件', '顶部查看状态统计，按分类标签筛选稿件', 'editor-manuscripts', manuscriptRecords,
        [metric('pending', '待审核', pendingRecords.length, WARNING, 'metric-editor-pending'),
          metric('published', '已发布', publishedRecords.length, SUCCESS, 'metric-editor-published'),
          metric('draft', '草稿', draftRecords.length, '#768397', 'metric-editor-draft'),
          metric('rejected', '已驳回', rejectedRecords.length, PRIMARY, 'metric-editor-rejected')],
        '当前没有稿件。'),
      section('imports', '我的导入记录', '顶部查看导入结果，按成功/重复/失败标签筛选', 'editor-imports', importRecords,
        [metric('success', '成功', importSuccessRecords.length, SUCCESS, 'metric-import-success'),
          metric('duplicate', '重复', importDuplicateRecords.length, WARNING, 'metric-import-duplicate'),
          metric('failed', '失败', importFailedRecords.length, PRIMARY, 'metric-import-failed')],
        '暂无导入记录。'),
      section('stats', '个人采编统计', '点击任意数字卡查看对应稿件或导入记录', 'stats', manuscriptRecords,
        metrics, '暂无采编数据。', [statusChart, importChart, categoryChart]),
      section('metric-editor-draft', '草稿稿件', '当前仍处于草稿状态的稿件', 'news', draftRecords,
        [metric('draft', '草稿', draftRecords.length, '#768397', 'metric-editor-draft')], '暂无草稿。'),
      section('metric-editor-pending', '待审核稿件', '已提交但尚未完成审核', 'news', pendingRecords,
        [metric('pending', '待审核', pendingRecords.length, WARNING, 'metric-editor-pending')], '暂无待审核稿件。'),
      section('metric-editor-rejected', '已驳回稿件', '包含具体驳回理由', 'news', rejectedRecords,
        [metric('rejected', '已驳回', rejectedRecords.length, PRIMARY, 'metric-editor-rejected')], '暂无驳回稿件。'),
      section('metric-editor-published', '已发布稿件', '已经完成发布的稿件', 'news', publishedRecords,
        [metric('published', '已发布', publishedRecords.length, SUCCESS, 'metric-editor-published')], '暂无已发布稿件。'),
      section('metric-import-success', '导入成功', '来源字段完整并已写入稿件库', 'news', importSuccessRecords,
        [metric('success', '成功', importSuccessRecords.length, SUCCESS, 'metric-import-success')], '暂无成功记录。'),
      section('metric-import-failed', '导入失败', '因来源连接超时失败', 'news', importFailedRecords,
        [metric('failed', '失败', importFailedRecords.length, PRIMARY, 'metric-import-failed')], '暂无失败记录。'),
      section('metric-import-duplicate', '导入重复', '相同来源与标题被标记重复', 'news', importDuplicateRecords,
        [metric('duplicate', '重复', importDuplicateRecords.length, WARNING, 'metric-import-duplicate')], '暂无重复记录。')
    ]
  };
}

function decisionFor(decisions: ReviewDecision[], newsId: number): ReviewDecision | undefined {
  return decisions.find((item: ReviewDecision) => item.newsId === newsId);
}

function uniqueApprovalOpinion(item: NewsItem): string {
  const variants: string[] = [
    '已核对' + item.sourceName + '来源，' + item.categoryName + '稿件字段完整，同意发布',
    '标题与正文口径一致，配图署名清楚，通过' + item.sourceName + '稿件',
    '事件关联与标签匹配，未见事实冲突，审核通过',
    '摘要、要点与正文数据一致，符合' + item.categoryName + '栏目要求',
    '来源链接与发布时间可追溯，图片说明完整，准予发布',
    '正文结构完整，关键数字均有出处，审核意见为通过'
  ];
  return variants[item.id % variants.length] + '（审阅 #' + item.id.toString() + '）';
}

function uniqueRejectOpinion(item: NewsItem): string {
  const variants: string[] = [
    '来源链接需补充原始通报，暂驳回修改',
    '标题中的统计口径与正文不一致，请核对后重提',
    '配图说明与当前正文场景不完全一致，请更换或补充说明',
    '关键数据缺少发布时间与统计范围，需补充来源',
    '正文引用的机构名称未统一，请核对规范表述',
    '摘要结论超出正文证据范围，请收敛表述后重提'
  ];
  return variants[item.id % variants.length] + '（审阅 #' + item.id.toString() + '）';
}

function buildReviewer(news: NewsItem[], decisions: ReviewDecision[]): RoleCenterData {
  const mixedRecords: RoleRecord[] = [];
  const pendingRecords: RoleRecord[] = [];
  const reviewedRecords: RoleRecord[] = [];
  let approvedCount: number = 0;
  let rejectedCount: number = 0;
  for (let index: number = 0; index < news.length; index++) {
    const item: NewsItem = news[index];
    const decision: ReviewDecision | undefined = decisionFor(decisions, item.id);
    let record: RoleRecord;
    if (decision !== undefined && decision.decision === 'rejected') {
      rejectedCount++;
      record = newsRecord(item, 'reviewer-rejected', '驳回理由：' + decision.reason, '已驳回', PRIMARY);
      reviewedRecords.push(record);
    } else if (decision !== undefined) {
      approvedCount++;
      const reason: string = decision.reason.length > 0 ? decision.reason : uniqueApprovalOpinion(item);
      record = newsRecord(item, 'reviewer-approved', '审核意见：' + reason, '已通过', SUCCESS);
      reviewedRecords.push(record);
    } else if (item.reviewerId !== 3) {
      record = newsRecord(item, 'reviewer-pending',
        '待审核：尚未提交审核意见（审阅 #' + item.id.toString() + '）', '待审核', WARNING);
      pendingRecords.push(record);
    } else if (item.id % 9 === 0) {
      rejectedCount++;
      record = newsRecord(item, 'reviewer-rejected',
        '驳回理由：' + uniqueRejectOpinion(item), '已驳回', PRIMARY);
      reviewedRecords.push(record);
    } else {
      approvedCount++;
      record = newsRecord(item, 'reviewer-approved',
        '审核意见：' + uniqueApprovalOpinion(item), '已通过', SUCCESS);
      reviewedRecords.push(record);
    }
    mixedRecords.push(record);
  }
  const summaryChart: RoleChart = {
    key: 'review-result', title: '审核结果分布', subtitle: '通过、驳回与当前待审核',
    items: [chartItem('已通过', approvedCount, SUCCESS), chartItem('已驳回', rejectedCount, PRIMARY),
      chartItem('待审核', pendingRecords.length, WARNING)]
  };
  const categoryChart: RoleChart = {
    key: 'review-category', title: '审核覆盖分类', subtitle: '全部稿件按分类分布', items: categoryCounts(news).slice(1)
  };
  const metrics: RoleMetric[] = [
    metric('reviewed', '已审核', reviewedRecords.length, SUCCESS, 'metric-review-reviewed'),
    metric('pending', '待审核', pendingRecords.length, WARNING, 'pending'),
    metric('covered', '覆盖稿件', mixedRecords.length, BLUE, 'metric-review-covered')
  ];
  return {
    roleCode: 'REVIEWER', heading: '审核工作台', description: '待办可真实通过或填写理由驳回，决定写入本地数据库',
    sections: [
      section('pending', '我的待办', '点击新闻可阅读，使用通过/驳回按钮提交审核', 'review-pending', pendingRecords,
        [metric('pending', '待审核', pendingRecords.length, WARNING, 'pending')], '当前没有待审核稿件。'),
      section('records', '我的审核记录', '通过、驳回、待办混排，每条意见独立', 'review-mixed', mixedRecords,
        [metric('all', '全部', mixedRecords.length, BLUE, 'records'),
          metric('approved', '已通过', approvedCount, SUCCESS, 'records'),
          metric('rejected', '已驳回', rejectedCount, PRIMARY, 'records'),
          metric('todo', '待办', pendingRecords.length, WARNING, 'records')], '暂无审核记录。'),
      section('stats', '审核统计', '点击数字卡查看对应稿件明细', 'stats', reviewedRecords, metrics,
        '暂无审核数据。', [summaryChart, categoryChart], undefined),
      section('metric-review-reviewed', '已审核明细', '已通过和已驳回的审核记录', 'news', reviewedRecords,
        [metric('reviewed', '已审核', reviewedRecords.length, SUCCESS, 'metric-review-reviewed')], '暂无已审核记录。'),
      section('metric-review-covered', '覆盖稿件明细', '全部稿件的通过、驳回与待办状态', 'review-mixed', mixedRecords,
        [metric('covered', '覆盖稿件', mixedRecords.length, BLUE, 'metric-review-covered')], '暂无覆盖稿件。')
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
  const highEventRecords: RoleRecord[] = highFocusEvents.map((item: EventItem) =>
    eventRecord(item, 'analyst-high-event', '重点事件'));
  const trackingEvents: EventItem[] = events.filter((item: EventItem) => item.status === 'tracking');
  const trackingRecords: RoleRecord[] = trackingEvents.map((item: EventItem) =>
    eventRecord(item, 'analyst-tracking', '追踪中'));

  const followCategoryChart: RoleChart = {
    key: 'analyst-follow-category', title: '分类关注占比', subtitle: '我的关注新闻按分类分布',
    items: categoryCounts(followedItems).slice(1)
  };
  const followedEventStatusChart: RoleChart = eventStatusChart(followedEvents, 'analyst-event-status', '关注事件状态分布');

  const trendItems: RoleChartItem[] = [];
  const byTime: NewsItem[] = followedItems.slice().sort((left: NewsItem, right: NewsItem) =>
    right.publishTime.localeCompare(left.publishTime));
  for (let index: number = 0; index < byTime.length; index++) {
    const item: NewsItem = byTime[index];
    const month: string = item.publishTime.substring(0, 7);
    const existing: RoleChartItem | undefined = trendItems.find((entry: RoleChartItem) => entry.label === month);
    if (existing !== undefined) {
      existing.value += Math.round(heatScore(item));
    } else if (trendItems.length < 6) {
      trendItems.push(chartItem(month, Math.round(heatScore(item)), '#7C5CE6'));
    }
  }
  trendItems.reverse();
  const trendChart: RoleChart = {
    key: 'analyst-heat-trend', title: '热度趋势', subtitle: '最近六个月关注新闻累计综合热度', items: trendItems
  };

  const tableRows: RoleTableRow[] = [];
  for (let index: number = 0; index < highFocusEvents.length; index++) {
    const event: EventItem = highFocusEvents[index];
    const related: NewsItem[] = news.filter((item: NewsItem) => item.eventId === event.id);
    let heatTotal: number = 0;
    for (let newsIndex: number = 0; newsIndex < related.length; newsIndex++) {
      heatTotal += heatScore(related[newsIndex]);
    }
    const avgHeat: number = related.length > 0 ? Math.round(heatTotal / related.length) : 0;
    tableRows.push({ key: 'event-' + event.id.toString(),
      cells: [event.eventName, eventStatusLabel(event.status), related.length.toString(), avgHeat.toString()] });
  }
  const researchTable: RoleTable = {
    title: '重点事件研判表', columns: ['重点事件', '状态', '关联新闻', '平均热度'], rows: tableRows
  };
  const metrics: RoleMetric[] = [
    metric('follows', '关注新闻', followedRecords.length, PRIMARY, 'follows'),
    metric('highEvents', '重点事件', highEventRecords.length, BLUE, 'metric-analyst-high-events'),
    metric('tracking', '追踪事件', trackingRecords.length, SUCCESS, 'metric-analyst-tracking')
  ];
  return {
    roleCode: 'ANALYST', heading: '研判工作台', description: '红心置顶重点关注，提供分类、状态、趋势与研判表',
    sections: [
      section('follows', '我的关注', '重点关注红心置顶，其后为持续观察', 'news', followedRecords,
        [metric('follows', '关注新闻', followedRecords.length, PRIMARY, 'follows')], '暂无关注新闻。'),
      section('stats', '个人研判统计', '点击数字卡查看新闻或事件明细', 'stats', followedRecords, metrics,
        '暂无研判数据。', [followCategoryChart, followedEventStatusChart, trendChart], researchTable),
      section('metric-analyst-high-events', '重点事件明细', '高关注级别事件列表', 'records', highEventRecords,
        [metric('highEvents', '重点事件', highEventRecords.length, BLUE, 'metric-analyst-high-events')], '暂无重点事件。'),
      section('metric-analyst-tracking', '追踪事件明细', '当前状态为追踪中的全部事件', 'records', trackingRecords,
        [metric('tracking', '追踪事件', trackingRecords.length, SUCCESS, 'metric-analyst-tracking')], '暂无追踪事件。')
    ]
  };
}

function buildOperationRecords(news: NewsItem[]): RoleRecord[] {
  const records: RoleRecord[] = [];
  for (let index: number = 0; index < 10; index++) {
    const item: NewsItem = news[index % news.length];
    const operationType: string = OPERATION_TYPES[index % OPERATION_TYPES.length];
    let actor: string = '新闻编辑';
    if (operationType === '审核') {
      actor = '审核编辑';
    } else if (operationType === '删除') {
      actor = '系统管理员';
    } else if (operationType === '登录') {
      actor = '普通用户';
    }
    const objectName: string = operationType === '删除' ? '重复导入缓存 #' + item.id.toString() :
      (operationType === '登录' ? '新闻事件通移动端' : item.title);
    const record: RoleRecord = baseRecord('admin-operation-' + index.toString(),
      operationType === '发布' || operationType === '修改' || operationType === '审核' ? item.id : 0, 0,
      operationType + ' · ' + objectName,
      '操作人：' + actor + ' · 操作类型：' + operationType + ' · 对象：' + objectName,
      item.updateTime !== undefined ? item.updateTime : item.publishTime, operationType,
      operationType === '删除' ? PRIMARY : (operationType === '审核' ? SUCCESS :
        (operationType === '登录' ? BLUE : WARNING)));
    record.actor = actor;
    record.operationType = operationType;
    record.objectName = objectName;
    records.push(record);
  }
  return records;
}

function buildAdmin(news: NewsItem[], events: EventItem[], managedAccounts: ManagedAccount[],
  dynamicOperations: AdminOperationRecord[]): RoleCenterData {
  const operationRecords: RoleRecord[] = buildOperationRecords(news);
  for (let index: number = 0; index < dynamicOperations.length; index++) {
    const operation: AdminOperationRecord = dynamicOperations[index];
    const record: RoleRecord = baseRecord('admin-dynamic-' + operation.id, operation.newsId, operation.eventId,
      operation.operationType + ' · ' + operation.objectName,
      '操作人：' + operation.actor + ' · 操作类型：' + operation.operationType + ' · 对象：' + operation.objectName,
      operation.time, operation.operationType, operation.operationType === '删除' ? PRIMARY : WARNING);
    record.actor = operation.actor;
    record.operationType = operation.operationType;
    record.objectName = operation.objectName;
    operationRecords.unshift(record);
  }
  operationRecords.sort((left: RoleRecord, right: RoleRecord) => right.time.localeCompare(left.time));
  const newsRecords: RoleRecord[] = news.map((item: NewsItem) =>
    newsRecord(item, 'admin-news-all', item.categoryName + ' · ' + item.sourceName, '新闻', BLUE));
  const eventRecords: RoleRecord[] = events.map((item: EventItem) =>
    eventRecord(item, 'admin-event-all', '事件'));
  const publishedRecords: RoleRecord[] = news.filter((item: NewsItem) => item.status === 'published')
    .map((item: NewsItem) => newsRecord(item, 'admin-published', '已发布 · ' + item.sourceName, '已发布', SUCCESS));
  const accountRecords: RoleRecord[] = [];
  for (let index: number = 0; index < managedAccounts.length; index++) {
    const account: ManagedAccount = managedAccounts[index];
    const status: string = account.enabled ? '已启用' : '已停用';
    const passwordState: string = account.passwordResetAt.length > 0 ? '密码已重置为123456' : '初始密码';
    const record: RoleRecord = baseRecord('account-' + account.username, 0, 0,
      account.realName + ' · ' + account.username,
      '角色：' + roleDisplay(account.roleCode) + ' · ' + status + ' · ' + passwordState,
      account.updatedAt, status, account.enabled ? SUCCESS : '#768397');
    record.categoryName = account.roleCode;
    accountRecords.push(record);
  }
  const operationChartItems: RoleChartItem[] = [];
  for (let index: number = 0; index < OPERATION_TYPES.length; index++) {
    const type: string = OPERATION_TYPES[index];
    operationChartItems.push(chartItem(type, operationRecords.filter((record: RoleRecord) =>
      record.operationType === type).length, index === 0 ? SUCCESS : (index === 1 ? BLUE :
      (index === 2 ? WARNING : (index === 3 ? PRIMARY : '#7C5CE6')))));
  }
  const categoryChart: RoleChart = {
    key: 'admin-category', title: '内容分类分布', subtitle: '新闻资讯汇总与九个分类', items: categoryCounts(news)
  };
  const statusChart: RoleChart = eventStatusChart(events, 'admin-event-status', '事件状态分布');
  const operationChart: RoleChart = {
    key: 'admin-operation-type', title: '操作类型分布', subtitle: '发布、修改、审核、删除与登录', items: operationChartItems
  };
  const metrics: RoleMetric[] = [
    metric('news', '新闻总量', newsRecords.length, BLUE, 'metric-admin-news'),
    metric('events', '事件总量', eventRecords.length, SUCCESS, 'metric-admin-events'),
    metric('published', '已发布', publishedRecords.length, PRIMARY, 'metric-admin-published'),
    metric('operations', '操作记录', operationRecords.length, WARNING, 'operations'),
    metric('accounts', '用户账户', accountRecords.length, '#7C5CE6', 'metric-admin-accounts')
  ];
  return {
    roleCode: 'ADMIN', heading: '管理概览', description: '全局内容、账户与操作审计；不展示收藏和推荐',
    sections: [
      section('overview', '管理概览', '点击数字卡查看新闻、事件、发布、操作或账户明细', 'stats', operationRecords,
        metrics, '暂无管理数据。', [categoryChart, statusChart, operationChart]),
      section('operations', '我的操作记录', '审计日志：操作人、时间、操作类型与对象', 'audit-log', operationRecords,
        [metric('发布', '发布', operationChartItems[0].value, '#159957', 'operations'),
          metric('修改', '修改', operationChartItems[1].value, BLUE, 'operations'),
          metric('审核', '审核', operationChartItems[2].value, WARNING, 'operations'),
          metric('删除', '删除', operationChartItems[3].value, PRIMARY, 'operations'),
          metric('登录', '登录', operationChartItems[4].value, '#7C5CE6', 'operations')],
        '暂无操作记录。'),
      section('metric-admin-news', '新闻总量明细', '全部已入库新闻', 'news', newsRecords,
        [metric('news', '新闻总量', newsRecords.length, BLUE, 'metric-admin-news')], '暂无新闻。'),
      section('metric-admin-events', '事件总量明细', '全部追踪事件', 'records', eventRecords,
        [metric('events', '事件总量', eventRecords.length, SUCCESS, 'metric-admin-events')], '暂无事件。'),
      section('metric-admin-published', '已发布明细', '当前状态为已发布的新闻', 'news', publishedRecords,
        [metric('published', '已发布', publishedRecords.length, PRIMARY, 'metric-admin-published')], '暂无已发布新闻。'),
      section('metric-admin-accounts', '用户账户管理', '启用/停用、重置密码、修改角色，操作写入审计日志', 'account-manage', accountRecords,
        [metric('accounts', '用户账户', accountRecords.length, '#7C5CE6', 'metric-admin-accounts')], '暂无账户。')
    ]
  };
}

export function buildRoleCenter(roleCode: string, news: NewsItem[], events: EventItem[], historyIds: number[],
  favoriteIds: number[], reviewDecisions: ReviewDecision[] = [],
  managedAccounts: ManagedAccount[] = defaultManagedAccounts(),
  adminOperations: AdminOperationRecord[] = []): RoleCenterData {
  if (roleCode === 'EDITOR') {
    return buildEditor(news);
  }
  if (roleCode === 'REVIEWER') {
    return buildReviewer(news, reviewDecisions);
  }
  if (roleCode === 'ANALYST') {
    return buildAnalyst(news, events);
  }
  if (roleCode === 'ADMIN') {
    return buildAdmin(news, events, managedAccounts, adminOperations);
  }
  return buildUser(news, historyIds, favoriteIds);
}

export function findRoleSection(data: RoleCenterData, key: string): RoleSection | undefined {
  return data.sections.find((item: RoleSection) => item.key === key);
}

export function visibleRoleSections(data: RoleCenterData): RoleSection[] {
  return data.sections.filter((item: RoleSection) => item.key.indexOf('metric-') !== 0);
}

export function filterReviewRecords(records: RoleRecord[], status: string, keyword: string): RoleRecord[] {
  let result: RoleRecord[] = records;
  if (status !== '全部') {
    const targetBadge: string = status === '待办' ? '待审核' : status;
    result = result.filter((record: RoleRecord) => record.badge === targetBadge);
  }
  const query: string = keyword.trim().toLowerCase();
  if (query.length > 0) {
    result = result.filter((record: RoleRecord) => record.title.toLowerCase().indexOf(query) >= 0);
  }
  return result;
}

export function pushSectionKey(history: string[], currentKey: string): string[] {
  return history.concat([currentKey]);
}

export function popSectionKey(history: string[]): string[] {
  return history.length > 0 ? history.slice(0, history.length - 1) : [];
}
