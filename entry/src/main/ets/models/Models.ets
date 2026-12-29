export interface ApiResponse<T> {
  code: number;
  message: string;
  result: T;
}

export interface PageResult<T> {
  records: T[];
  total: number;
  pageNum: number;
  pageSize: number;
}

export interface DataResult<T> {
  data: T;
  offline: boolean;
}

export interface User {
  id: number;
  username: string;
  realName: string;
  roleCode: string;
  token: string;
  avatar?: string;
}

export interface NewsTag {
  id: number;
  tagName: string;
  tagType: string;
  status: number;
}

export interface NewsItem {
  id: number;
  title: string;
  summary: string;
  keyPoints?: string;
  content: string;
  coverImage: string;
  contentImage: string;
  contentImageCaption?: string;
  contentImageCredit?: string;
  imageCaption?: string;
  imageCredit?: string;
  sourceName: string;
  sourceUrl?: string;
  eventId?: number;
  eventName?: string;
  categoryId: number;
  categoryName: string;
  region: string;
  status: string;
  viewCount: number;
  likeCount: number;
  createBy?: number;
  reviewerId?: number;
  submitterName?: string;
  priority?: string;
  submitTime?: string;
  publishTime: string;
  updateTime?: string;
  tags?: NewsTag[];
}

export interface EventItem {
  id: number;
  eventName: string;
  eventType: string;
  region: string;
  description: string;
  latestProgress: string;
  coverImage: string;
  imageCaption?: string;
  imageCredit?: string;
  startTime: string;
  endTime?: string;
  focusLevel: string;
  status: string;
  createTime: string;
  updateTime: string;
}

export interface CategoryItem {
  id: number;
  categoryCode: string;
  categoryName: string;
  sortOrder: number;
}

export interface TimelineItem {
  time: string;
  title: string;
  detail: string;
}

export interface AiCitation {
  id: number;
  title: string;
  summary: string;
  coverImage: string;
  sourceName: string;
  publishTime: string;
}

export interface AiMessage {
  key: string;
  role: string;
  content: string;
  citations: AiCitation[];
  mode: string;
  model: string;
  messageId: number;
  feedback: number;
  streaming: boolean;
  offline: boolean;
}

export interface AiSession {
  id: number;
  title: string;
  mode: string;
  messageCount: number;
  lastMessageTime?: string;
  updateTime?: string;
}

export interface AiSessionMessageRecord {
  id: number;
  role: string;
  content: string;
  citationsJson?: string;
  mode?: string;
  feedback?: number;
  createTime?: string;
}

export interface AiReply {
  question: string;
  answer: string;
  citations: AiCitation[];
  sessionId: number;
  messageId: number;
  mode: string;
  model: string;
  offline: boolean;
}

export interface RouteIdParams {
  id: number;
}

export interface ListRouteParams {
  type: string;
  title: string;
}

export interface RoleRouteParams {
  roleCode: string;
  sectionKey: string;
  title: string;
}

export interface ReviewDecision {
  newsId: number;
  decision: string;
  reason: string;
  decidedAt: number;
}

export interface ManagedAccount {
  username: string;
  realName: string;
  roleCode: string;
  enabled: boolean;
  passwordResetAt: string;
  updatedAt: string;
}

export interface AdminOperationRecord {
  id: string;
  actor: string;
  operationType: string;
  objectName: string;
  time: string;
  newsId: number;
  eventId: number;
}

export interface LoginPayload {
  username: string;
  password: string;
}

export interface LoginResult {
  id: number;
  username: string;
  realName: string;
  roleCode: string;
  token: string;
}

export interface FeedbackPayload {
  feedback: number;
}

export interface AiChatPayload {
  question: string;
  sessionId?: number;
}
