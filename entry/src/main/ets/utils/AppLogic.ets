import { AiCitation, AiReply, EventItem, NewsItem, TimelineItem, User } from '../models/Models';

export const DEMO_PASSWORD: string = '123456';

export const DEMO_ACCOUNTS: User[] = [
  { id: 1, username: 'admin', realName: '系统管理员', roleCode: 'ADMIN', token: 'demo-admin' },
  { id: 2, username: 'editor', realName: '新闻编辑', roleCode: 'EDITOR', token: 'demo-editor' },
  { id: 3, username: 'reviewer', realName: '审核编辑', roleCode: 'REVIEWER', token: 'demo-reviewer' },
  { id: 4, username: 'analyst', realName: '研判分析员', roleCode: 'ANALYST', token: 'demo-analyst' },
  { id: 5, username: 'user', realName: '普通用户', roleCode: 'USER', token: 'demo-user' }
];

export function validateLoginInput(username: string, password: string): string {
  if (username.trim().length === 0 && password.trim().length === 0) {
    return '请输入账号和密码';
  }
  if (username.trim().length === 0) {
    return '请输入账号';
  }
  if (password.trim().length === 0) {
    return '请输入密码';
  }
  if (password.length < 6) {
    return '密码至少需要 6 位';
  }
  return '';
}

export function findDemoUser(username: string, password: string): User | undefined {
  if (password !== DEMO_PASSWORD) {
    return undefined;
  }
  return DEMO_ACCOUNTS.find((item: User) => item.username === username.trim());
}

export function roleName(roleCode: string): string {
  switch (roleCode) {
    case 'ADMIN':
      return '管理员';
    case 'EDITOR':
      return '编辑';
    case 'REVIEWER':
      return '审核';
    case 'ANALYST':
      return '研判';
    default:
      return '普通用户';
  }
}

export function filterNews(news: NewsItem[], keyword: string, categoryId: number = 0): NewsItem[] {
  const query: string = keyword.trim().toLowerCase();
  return news.filter((item: NewsItem) => {
    const categoryMatched: boolean = categoryId === 0 || item.categoryId === categoryId;
    if (!categoryMatched) {
      return false;
    }
    if (query.length === 0) {
      return true;
    }
    const haystack: string = (item.title + item.summary + item.categoryName + item.sourceName +
      (item.eventName === undefined ? '' : item.eventName)).toLowerCase();
    return haystack.indexOf(query) >= 0;
  });
}

export function filterEvents(events: EventItem[], status: string): EventItem[] {
  if (status === 'all') {
    return events.slice();
  }
  return events.filter((item: EventItem) => item.status === status);
}

export function eventStatusLabel(status: string): string {
  switch (status) {
    case 'tracking':
      return '追踪中';
    case 'phase_completed':
      return '阶段性完成';
    case 'ended':
      return '已结束';
    case 'paused':
      return '暂停追踪';
    default:
      return '持续关注';
  }
}

export function eventStatusColor(status: string): string {
  switch (status) {
    case 'tracking':
      return '#246BFD';
    case 'phase_completed':
      return '#159957';
    case 'ended':
      return '#7B8494';
    case 'paused':
      return '#E58B16';
    default:
      return '#687386';
  }
}

export function formatCount(count: number): string {
  if (count >= 10000) {
    return (count / 10000).toFixed(1) + '万';
  }
  return count.toString();
}

export function heatScore(item: NewsItem): number {
  return item.viewCount + item.likeCount * 80 + (item.categoryId === 1 || item.categoryId === 2 ? 500 : 0);
}

export function formatDate(value: string | undefined): string {
  if (value === undefined || value.length < 10) {
    return '时间待更新';
  }
  return value.substring(0, 16).replace('T', ' ');
}

export function splitParagraphs(content: string): string[] {
  return content.split(/\n+/).filter((item: string) => item.trim().length > 0);
}

export function buildTimeline(event: EventItem): TimelineItem[] {
  const paragraphs: string[] = splitParagraphs(event.description);
  const timeline: TimelineItem[] = [];
  const start: string = formatDate(event.startTime);
  const updated: string = formatDate(event.updateTime);
  const background: string = paragraphs.length > 0 ? paragraphs[0] : event.description;
  timeline.push({ time: start, title: '进入事件追踪', detail: background });
  for (let index: number = 1; index < paragraphs.length && index < 4; index++) {
    timeline.push({
      time: updated,
      title: index === paragraphs.length - 1 ? '跟踪主体与后续看点' : '公开进展 ' + index.toString(),
      detail: paragraphs[index]
    });
  }
  const progress: string = splitParagraphs(event.latestProgress)[0];
  if (progress.length > 0) {
    timeline.unshift({ time: updated, title: '最新进展', detail: progress });
  }
  return timeline;
}

function citationFromNews(item: NewsItem): AiCitation {
  return {
    id: item.id,
    title: item.title,
    summary: item.summary,
    coverImage: item.coverImage,
    sourceName: item.sourceName,
    publishTime: item.publishTime
  };
}

export function localAiAnswer(question: string, news: NewsItem[]): AiReply {
  const normalized: string = question.trim();
  let matched: NewsItem[] = [];
  if (normalized.indexOf('热度') >= 0 || normalized.indexOf('排行') >= 0 || normalized.indexOf('最热') >= 0) {
    matched = news.slice().sort((left: NewsItem, right: NewsItem) => heatScore(right) - heatScore(left)).slice(0, 3);
  } else {
    const keywords: string[] = ['新能源', '光伏', '算力', '中欧班列', '湿地', '芯片', '体育', '健康', '机器人',
      '气候', '文化', '经济', '高铁', '航天', '粮食', '低空'];
    const hits: string[] = keywords.filter((word: string) => normalized.indexOf(word) >= 0);
    if (hits.length > 0) {
      matched = news.filter((item: NewsItem) => {
        const body: string = item.title + item.summary + item.content;
        return hits.some((word: string) => body.indexOf(word) >= 0);
      }).slice(0, 3);
    }
    if (matched.length === 0) {
      const terms: string[] = normalized.replace(/[，。？！、,.?!\s]/g, ' ').split(' ')
        .filter((word: string) => word.length >= 2);
      matched = news.filter((item: NewsItem) => {
        const body: string = item.title + item.summary + item.content;
        return terms.some((word: string) => body.indexOf(word) >= 0);
      }).slice(0, 3);
    }
    if (matched.length === 0) {
      matched = news.slice().sort((left: NewsItem, right: NewsItem) => heatScore(right) - heatScore(left)).slice(0, 3);
    }
  }
  const citations: AiCitation[] = matched.map((item: NewsItem) => citationFromNews(item));
  const lines: string[] = matched.map((item: NewsItem, index: number) =>
    (index + 1).toString() + '. ' + item.title + '：' + item.summary);
  const answer: string = '以下内容由本地测试数据生成，联网后可获得在线模型回答：\n\n' + lines.join('\n\n');
  return {
    question: normalized,
    answer: answer,
    citations: citations,
    sessionId: 0,
    messageId: 0,
    mode: 'LOCAL_FALLBACK',
    model: 'local-mock',
    offline: true
  };
}

export function isSafeBackTarget(previousPath: string): boolean {
  return previousPath === 'pages/MainPage';
}

export function toggleSelectedId(selectedIds: number[], id: number): number[] {
  if (selectedIds.indexOf(id) >= 0) {
    return selectedIds.filter((item: number) => item !== id);
  }
  return selectedIds.concat([id]);
}

export function removeSelectedIds(ids: number[], selectedIds: number[]): number[] {
  return ids.filter((id: number) => selectedIds.indexOf(id) < 0);
}
