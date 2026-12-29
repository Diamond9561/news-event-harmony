import {
  AiChatPayload,
  AiCitation,
  AiMessage,
  AiReply,
  AiSession,
  AiSessionMessageRecord,
  CategoryItem,
  DataResult,
  EventItem,
  FeedbackPayload,
  LoginPayload,
  LoginResult,
  NewsItem,
  PageResult,
  User
} from '../models/Models';
import { MOCK_CATEGORIES, MOCK_EVENTS, MOCK_NEWS } from '../testdata/MockData';
import { AI_REQUEST_TIMEOUT_MS } from '../constants/Constants';
import { findDemoUser, localAiAnswer } from './AppLogic';
import { parseAiStream } from './AiStreamParser';
import { HttpClient } from './HttpClient';
import { applyEventImageFix, applyNewsImageFix } from './ImageAudit';
import { Logger } from './Logger';

export class NewsService {
  static async loadNews(categoryId: number = 0): Promise<DataResult<NewsItem[]>> {
    const categoryQuery: string = categoryId > 0 && categoryId < 10 ? '&categoryId=' + categoryId.toString() : '';
    try {
      const page: PageResult<NewsItem> = await HttpClient.get<PageResult<NewsItem>>(
        '/news?pageNum=1&pageSize=100' + categoryQuery);
      if (page.records.length > 0) {
        return { data: page.records.map((item: NewsItem) => applyNewsImageFix(item)), offline: false };
      }
    } catch (error) {
      Logger.warn('news list fallback: ' + JSON.stringify(error));
    }
    let local: NewsItem[] = MOCK_NEWS.slice();
    if (categoryId > 0 && categoryId < 10) {
      local = local.filter((item: NewsItem) => item.categoryId === categoryId);
    }
    return { data: local.map((item: NewsItem) => applyNewsImageFix(item)), offline: true };
  }

  static async loadNewsDetail(id: number): Promise<DataResult<NewsItem | undefined>> {
    try {
      const item: NewsItem = await HttpClient.get<NewsItem>('/news/' + id.toString());
      return { data: applyNewsImageFix(item), offline: false };
    } catch (error) {
      Logger.warn('news detail fallback: ' + JSON.stringify(error));
      const local: NewsItem | undefined = MOCK_NEWS.find((item: NewsItem) => item.id === id);
      return { data: local === undefined ? undefined : applyNewsImageFix(local), offline: true };
    }
  }

  static async loadRelatedNews(eventId: number, currentId: number): Promise<NewsItem[]> {
    try {
      const page: PageResult<NewsItem> = await HttpClient.get<PageResult<NewsItem>>(
        '/news?eventId=' + eventId.toString() + '&pageNum=1&pageSize=8');
      return page.records.filter((item: NewsItem) => item.id !== currentId)
        .slice(0, 4).map((item: NewsItem) => applyNewsImageFix(item));
    } catch (error) {
      return MOCK_NEWS.filter((item: NewsItem) => item.eventId === eventId && item.id !== currentId)
        .slice(0, 4).map((item: NewsItem) => applyNewsImageFix(item));
    }
  }

  static findLocalNews(id: number): NewsItem | undefined {
    const item: NewsItem | undefined = MOCK_NEWS.find((news: NewsItem) => news.id === id);
    return item === undefined ? undefined : applyNewsImageFix(item);
  }

  static async loadCategories(): Promise<DataResult<CategoryItem[]>> {
    try {
      const categories: CategoryItem[] = await HttpClient.get<CategoryItem[]>('/categories');
      if (categories.length > 0) {
        return { data: categories, offline: false };
      }
    } catch (error) {
      Logger.warn('category fallback: ' + JSON.stringify(error));
    }
    return { data: MOCK_CATEGORIES.slice(), offline: true };
  }
}

export class EventService {
  static async loadEvents(): Promise<DataResult<EventItem[]>> {
    try {
      const events: EventItem[] = await HttpClient.get<EventItem[]>('/events');
      if (events.length > 0) {
        return { data: events.map((item: EventItem) => applyEventImageFix(item)), offline: false };
      }
    } catch (error) {
      Logger.warn('event list fallback: ' + JSON.stringify(error));
    }
    return { data: MOCK_EVENTS.map((item: EventItem) => applyEventImageFix(item)), offline: true };
  }

  static findLocalEvent(id: number): EventItem | undefined {
    const item: EventItem | undefined = MOCK_EVENTS.find((event: EventItem) => event.id === id);
    return item === undefined ? undefined : applyEventImageFix(item);
  }
}

export class AuthService {
  static async login(payload: LoginPayload): Promise<DataResult<User>> {
    try {
      const result: LoginResult = await HttpClient.post<LoginResult>('/auth/login', payload);
      const user: User = {
        id: result.id,
        username: result.username,
        realName: result.realName,
        roleCode: result.roleCode,
        token: result.token
      };
      return { data: user, offline: false };
    } catch (error) {
      Logger.warn('remote login failed, checking demo account');
      const demo: User | undefined = findDemoUser(payload.username, payload.password);
      if (demo !== undefined) {
        return { data: demo, offline: true };
      }
      throw new Error('账号或密码错误');
    }
  }
}

function isRealToken(token: string): boolean {
  return token.length > 20 && token.indexOf('demo-') !== 0;
}

export class AiService {
  static async ask(question: string, sessionId: number, token: string): Promise<AiReply> {
    if (isRealToken(token)) {
      try {
        const payload: AiChatPayload = { question: question };
        if (sessionId > 0) {
          payload.sessionId = sessionId;
        }
        const raw: string = await HttpClient.postEventStream(
          '/ai/chat/stream', payload, token, AI_REQUEST_TIMEOUT_MS);
        return parseAiStream(raw, question);
      } catch (error) {
        Logger.warn('AI remote fallback: ' + JSON.stringify(error));
      }
    }
    // 在线请求超时或失败后立即使用随包数据兜底，不再等待第二次新闻网络请求。
    return localAiAnswer(question, MOCK_NEWS);
  }

  static async loadSessions(token: string): Promise<AiSession[]> {
    if (!isRealToken(token)) {
      return [];
    }
    try {
      return await HttpClient.get<AiSession[]>('/ai/chat/sessions', token);
    } catch (error) {
      Logger.warn('load AI sessions failed');
      return [];
    }
  }

  static async loadSessionMessages(sessionId: number, token: string): Promise<AiMessage[]> {
    const records: AiSessionMessageRecord[] = await HttpClient.get<AiSessionMessageRecord[]>(
      '/ai/chat/sessions/' + sessionId.toString() + '/messages', token);
    const messages: AiMessage[] = [];
    for (let index: number = 0; index < records.length; index++) {
      const record: AiSessionMessageRecord = records[index];
      let citations: AiCitation[] = [];
      if (record.citationsJson !== undefined && record.citationsJson.length > 0) {
        try {
          citations = JSON.parse(record.citationsJson) as AiCitation[];
        } catch (error) {
          citations = [];
        }
      }
      messages.push({
        key: 'history-' + record.id.toString(),
        role: record.role,
        content: record.content,
        citations: citations,
        mode: record.mode === undefined ? '' : record.mode,
        model: record.mode === 'MODEL' ? '在线模型' : 'local-v1',
        messageId: record.id,
        feedback: record.feedback === undefined ? 0 : record.feedback,
        streaming: false,
        offline: record.mode !== 'MODEL'
      });
    }
    return messages;
  }

  static async sendFeedback(messageId: number, feedback: number, token: string): Promise<void> {
    const payload: FeedbackPayload = { feedback: feedback };
    await HttpClient.put<void>('/ai/chat/messages/' + messageId.toString() + '/feedback', payload, token);
  }

  static async clearSession(sessionId: number, token: string): Promise<void> {
    await HttpClient.delete<void>('/ai/chat/sessions/' + sessionId.toString() + '/messages', token);
  }
}
