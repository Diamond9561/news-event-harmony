import { AiCitation, AiReply } from '../models/Models';
import { Logger } from './Logger';

export interface AiStreamMeta {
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

export function hasAiStreamDone(raw: string): boolean {
  return raw.indexOf('event:done') >= 0 || raw.indexOf('event: done') >= 0 || raw.indexOf('"done":true') >= 0;
}

export function parseAiStream(raw: string, question: string): AiReply {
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
