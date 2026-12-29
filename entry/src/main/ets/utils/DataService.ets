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
import { findDemoUser, localAiAnswer } from './AppLogic';
import { HttpClient } from './HttpClient';
import { Logger } from './Logger';

interface AiStreamMeta {
  sessionId: number;
  messageId: number;
  mode: string;
  model?: string;
  citations?: AiCitation[];
  noRelevantNews?: boolean;
}

interface AiStreamDelta {
  delta: string;
}

export class NewsService {
  static async loadNews(categoryId: number = 0): Promise<DataResult<NewsItem[]>> {
    const categoryQuery: string = categoryId > 0 && categoryId < 10 ? '&categoryId=' + categoryId.toString() : '';
    try {
      const page: PageResult<NewsItem> = await HttpClient.get<PageResult<NewsItem>>(
        '/news?pageNum=1&pageSize=100' + categoryQuery);
      if (page.records.length > 0) {
        return { data: page.records, offline: false };
      }
    } catch (error) {
      Logger.warn('news list fallback: ' + JSON.stringify(error));
    }
    let local: NewsItem[] = MOCK_NEWS.slice();
    if (categoryId > 0 && categoryId < 10) {
      local = local.filter((item: NewsItem) => item.categoryId === categoryId);
    }
    return { data: local, offline: true };
  }

  static async loadNewsDetail(id: number): Promise<DataResult<NewsItem | undefined>> {
    try {
      const item: NewsItem = await HttpClient.get<NewsItem>('/news/' + id.toString());
      return { data: item, offline: false };
    } catch (error) {
      Logger.warn('news detail fallback: ' + JSON.stringify(error));
      return { data: MOCK_NEWS.find((item: NewsItem) => item.id === id), offline: true };
    }
  }

  static async loadRelatedNews(eventId: number, currentId: number): Promise<NewsItem[]> {
    try {
      const page: PageResult<NewsItem> = await HttpClient.get<PageResult<NewsItem>>(
        '/news?eventId=' + eventId.toString() + '&pageNum=1&pageSize=8');
      return page.records.filter((item: NewsItem) => item.id !== currentId).slice(0, 4);
    } catch (error) {
      return MOCK_NEWS.filter((item: NewsItem) => item.eventId === eventId && item.id !== currentId).slice(0, 4);
    }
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
        return { data: events, offline: false };
      }
    } catch (error) {
      Logger.warn('event list fallback: ' + JSON.stringify(error));
    }
    return { data: MOCK_EVENTS.slice(), offline: true };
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

function parseAiStream(raw: string, question: string): AiReply {
  const lines: string[] = raw.split(/\r?\n/);
  let eventName: string = '';
  let meta: AiStreamMeta | undefined = undefined;
  let answer: string = '';
  for (let index: number = 0; index < lines.length; index++) {
    const line: string = lines[index];
    if (line.indexOf('event:') === 0) {
      eventName = line.substring(6).trim();
    } else if (line.indexOf('data:') === 0) {
      const dataText: string = line.substring(5).trim();
      try {
        if (eventName === 'meta') {
          meta = JSON.parse(dataText) as AiStreamMeta;
        } else if (eventName === 'delta') {
          const delta: AiStreamDelta = JSON.parse(dataText) as AiStreamDelta;
          answer += delta.delta;
        }
      } catch (error) {
        Logger.warn('ignore invalid SSE data');
      }
    }
  }
  if (answer.length === 0 || meta === undefined) {
    throw new Error('AI 流式响应为空');
  }
  return {
    question: question,
    answer: answer,
    citations: meta.citations === undefined ? [] : meta.citations,
    sessionId: meta.sessionId,
    messageId: meta.messageId,
    mode: meta.mode,
    model: meta.model === undefined ? '在线模型' : meta.model,
    offline: false
  };
}

export class AiService {
  static async ask(question: string, sessionId: number, token: string): Promise<AiReply> {
    if (isRealToken(token)) {
      try {
        const payload: AiChatPayload = { question: question };
        if (sessionId > 0) {
          payload.sessionId = sessionId;
        }
        const raw: string = await HttpClient.postText('/ai/chat/stream', payload, token, 35000);
        return parseAiStream(raw, question);
      } catch (error) {
        Logger.warn('AI remote fallback: ' + JSON.stringify(error));
      }
    }
    const newsResult: DataResult<NewsItem[]> = await NewsService.loadNews();
    return localAiAnswer(question, newsResult.data);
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
