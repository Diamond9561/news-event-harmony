import { router, promptAction } from '@kit.ArkUI';
import { CoverImage } from '../components/CoverImage';
import {
  DIVIDER,
  NAVY,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB,
  TOKEN_STORAGE_KEY
} from '../constants/Constants';
import { AiCitation, AiMessage, AiReply, AiSession, RouteIdParams } from '../models/Models';
import { AiService } from '../utils/DataService';

const QUICK_QUESTIONS: string[] = [
  '最近有哪些新能源相关新闻？',
  '看看当前新闻热度排行',
  '算力枢纽有什么最新进展？',
  '中欧班列今年开行情况如何？',
  '湿地保护有哪些新报道？'
];

@Component
export struct AiPage {
  @State messages: AiMessage[] = [];
  @State sessions: AiSession[] = [];
  @State question: string = '';
  @State sessionId: number = 0;
  @State isAsking: boolean = false;
  @State showHistory: boolean = false;
  @State offlineMode: boolean = false;
  private token: string = '';
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const storedToken: string | undefined = AppStorage.get<string>(TOKEN_STORAGE_KEY);
    this.token = storedToken === undefined ? '' : storedToken;
    this.refreshSessions();
  }

  private async refreshSessions(): Promise<void> {
    this.sessions = await AiService.loadSessions(this.token);
  }

  private nextKey(prefix: string): string {
    return prefix + '-' + Date.now().toString() + '-' + Math.floor(Math.random() * 10000).toString();
  }

  private scrollToBottom(): void {
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, 80);
  }

  private async sendQuestion(preset: string): Promise<void> {
    const text: string = preset.length > 0 ? preset.trim() : this.question.trim();
    if (text.length === 0) {
      promptAction.showToast({ message: '请先输入想了解的问题', duration: 1600 });
      return;
    }
    if (this.isAsking) {
      return;
    }
    this.question = '';
    this.isAsking = true;
    this.showHistory = false;
    const userKey: string = this.nextKey('user');
    const answerKey: string = this.nextKey('answer');
    const userMessage: AiMessage = {
      key: userKey,
      role: 'user',
      content: text,
      citations: [],
      mode: '',
      model: '',
      messageId: 0,
      feedback: 0,
      streaming: false,
      offline: false
    };
    const pending: AiMessage = {
      key: answerKey,
      role: 'assistant',
      content: '',
      citations: [],
      mode: '',
      model: '',
      messageId: 0,
      feedback: 0,
      streaming: true,
      offline: false
    };
    this.messages = this.messages.concat([userMessage, pending]);
    this.scrollToBottom();
    try {
      const reply: AiReply = await AiService.ask(text, this.sessionId, this.token);
      if (reply.sessionId > 0) {
        this.sessionId = reply.sessionId;
      }
      this.offlineMode = reply.offline;
      const completed: AiMessage = {
        key: answerKey,
        role: 'assistant',
        content: reply.answer,
        citations: reply.citations,
        mode: reply.mode,
        model: reply.model,
        messageId: reply.messageId,
        feedback: 0,
        streaming: false,
        offline: reply.offline
      };
      this.messages = this.messages.map((item: AiMessage) => item.key === answerKey ? completed : item);
      if (reply.offline) {
        promptAction.showToast({ message: '在线 AI 暂不可用，已生成本地模拟回答', duration: 2200 });
      } else {
        this.refreshSessions();
      }
      this.scrollToBottom();
    } catch (error) {
      const failed: AiMessage = {
        key: answerKey,
        role: 'assistant',
        content: '回答生成失败，请稍后重试。',
        citations: [],
        mode: 'ERROR',
        model: 'local',
        messageId: 0,
        feedback: 0,
        streaming: false,
        offline: true
      };
      this.messages = this.messages.map((item: AiMessage) => item.key === answerKey ? failed : item);
    } finally {
      this.isAsking = false;
    }
  }

  private startNewTopic(): void {
    this.messages = [];
    this.sessionId = 0;
    this.offlineMode = false;
    this.showHistory = false;
    promptAction.showToast({ message: '已新建对话', duration: 1300 });
  }

  private async loadSession(session: AiSession): Promise<void> {
    try {
      const history: AiMessage[] = await AiService.loadSessionMessages(session.id, this.token);
      this.messages = history;
      this.sessionId = session.id;
      this.showHistory = false;
      this.offlineMode = session.mode !== 'MODEL';
      this.scrollToBottom();
    } catch (error) {
      promptAction.showToast({ message: '历史会话加载失败，请检查网络', duration: 1800 });
    }
  }

  private async clearCurrent(): Promise<void> {
    try {
      if (this.sessionId > 0 && this.token.indexOf('demo-') !== 0) {
        await AiService.clearSession(this.sessionId, this.token);
      }
    } catch (error) {
      promptAction.showToast({ message: '服务端记录未清空，已仅清除本地会话', duration: 1800 });
    }
    this.messages = [];
    this.sessionId = 0;
    this.offlineMode = false;
    this.refreshSessions();
  }

  private openCitation(citation: AiCitation): void {
    const params: RouteIdParams = { id: citation.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  private async rate(message: AiMessage, score: number): Promise<void> {
    const nextScore: number = message.feedback === score ? 0 : score;
    this.messages = this.messages.map((item: AiMessage) => {
      if (item.key !== message.key) {
        return item;
      }
      return {
        key: item.key,
        role: item.role,
        content: item.content,
        citations: item.citations,
        mode: item.mode,
        model: item.model,
        messageId: item.messageId,
        feedback: nextScore,
        streaming: item.streaming,
        offline: item.offline
      };
    });
    if (message.messageId > 0 && this.token.indexOf('demo-') !== 0) {
      try {
        await AiService.sendFeedback(message.messageId, nextScore, this.token);
      } catch (error) {
        promptAction.showToast({ message: '反馈同步失败，已保留本地选择', duration: 1600 });
      }
    }
  }

  @Builder
  welcomeView() {
    Column({ space: 18 }) {
      Column({ space: 8 }) {
        Stack({ alignContent: Alignment.Center }) {
          Text('AI')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
        }
        .width(62)
        .height(62)
        .backgroundColor(NAVY)
        .borderRadius(20)

        Text('有什么想了解的？')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
        Text('基于新闻库检索、归纳并附上可点击的来源卡片')
          .fontSize(13)
          .fontColor(TEXT_SUB)
          .textAlign(TextAlign.Center)
          .lineHeight(20)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)

      Column({ space: 9 }) {
        Text('试试这样问')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(TEXT_LIGHT)
          .width('100%')
        ForEach(QUICK_QUESTIONS, (item: string) => {
          Row({ space: 9 }) {
            Text('问')
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor(PRIMARY)
              .width(24)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor(PRIMARY_SOFT)
              .borderRadius(8)
            Text(item)
              .fontSize(13)
              .fontColor(TEXT_MAIN)
              .layoutWeight(1)
            Text('›')
              .fontSize(18)
              .fontColor(TEXT_LIGHT)
          }
          .width('100%')
          .padding({ left: 11, right: 11, top: 10, bottom: 10 })
          .backgroundColor(SURFACE)
          .borderRadius(12)
          .border({ width: 1, color: DIVIDER })
          .onClick(() => {
            this.sendQuestion(item);
          })
        }, (item: string) => item)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 24, bottom: 18 })
  }

  @Builder
  citationCard(citation: AiCitation) {
    Row({ space: 10 }) {
      Column() {
        CoverImage({ src: citation.coverImage, imageHeight: 54, radius: 9 })
      }
      .width(74)
      .height(54)

      Column({ space: 4 }) {
        Text(citation.title)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(TEXT_MAIN)
          .lineHeight(17)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(citation.sourceName + '  ·  ' + citation.publishTime.substring(5, 10))
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text('›')
        .fontSize(18)
        .fontColor(TEXT_LIGHT)
    }
    .width('100%')
    .padding(9)
    .backgroundColor('#F8FAFC')
    .borderRadius(12)
    .border({ width: 1, color: DIVIDER })
    .onClick(() => {
      this.openCitation(citation);
    })
  }

  @Builder
  assistantBubble(message: AiMessage) {
    Column({ space: 9 }) {
      Row({ space: 8 }) {
        Text('AI')
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .width(27)
          .height(27)
          .textAlign(TextAlign.Center)
          .backgroundColor(NAVY)
          .borderRadius(9)
        Text(message.streaming ? '正在检索新闻…' : (message.offline ? '本地模拟回答' : (message.model.length > 0 ? message.model : '在线模型')))
          .fontSize(11)
          .fontColor(message.offline ? '#9B5600' : TEXT_SUB)
        if (message.offline && !message.streaming) {
          Text('离线')
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor('#9B5600')
            .backgroundColor('#FFF0D2')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(6)
        }
      }
      .width('100%')

      if (message.streaming) {
        Row({ space: 10 }) {
          ImageAnimator()
            .images([
              { src: $r('app.media.startIcon') },
              { src: $r('app.media.startIcon') },
              { src: $r('app.media.startIcon') }
            ])
            .state(AnimationStatus.Running)
            .duration(900)
            .iterations(-1)
            .width(28)
            .height(28)
          Text('正在理解问题并查找相关报道…')
            .fontSize(13)
            .fontColor(TEXT_SUB)
        }
        .height(42)
      } else {
        Text(message.content)
          .fontSize(14)
          .fontColor(TEXT_MAIN)
          .lineHeight(23)
          .width('100%')
          .copyOption(CopyOptions.LocalDevice)
      }

      if (message.citations.length > 0) {
        Column({ space: 7 }) {
          Text('引用来源 · ' + message.citations.length.toString())
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(TEXT_SUB)
            .width('100%')
          ForEach(message.citations, (citation: AiCitation) => {
            this.citationCard(citation)
          }, (citation: AiCitation) => message.key + '-' + citation.id.toString())
        }
        .width('100%')
      }

      if (!message.streaming) {
        Row({ space: 8 }) {
          Text('这个回答有帮助吗？')
            .fontSize(10)
            .fontColor(TEXT_LIGHT)
          Button(message.feedback === 1 ? '已赞' : '有用')
            .height(28)
            .fontSize(10)
            .fontColor(message.feedback === 1 ? '#FFFFFF' : TEXT_SUB)
            .backgroundColor(message.feedback === 1 ? PRIMARY : '#F0F2F6')
            .borderRadius(9)
            .onClick(() => {
              this.rate(message, 1);
            })
          Button(message.feedback === -1 ? '已记录' : '需改进')
            .height(28)
            .fontSize(10)
            .fontColor(message.feedback === -1 ? '#FFFFFF' : TEXT_SUB)
            .backgroundColor(message.feedback === -1 ? PRIMARY : '#F0F2F6')
            .borderRadius(9)
            .onClick(() => {
              this.rate(message, -1);
            })
        }
        .width('100%')
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius({ topLeft: 5, topRight: 16, bottomLeft: 16, bottomRight: 16 })
    .border({ width: 1, color: DIVIDER })
  }

  build() {
    Column() {
      Row({ space: 9 }) {
        Column({ space: 2 }) {
          Text('AI 问答')
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text('检索新闻库，回答附带引用来源')
            .fontSize(11)
            .fontColor(TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button(this.showHistory ? '收起' : '历史 ' + this.sessions.length.toString())
          .height(36)
          .fontSize(12)
          .fontColor(TEXT_MAIN)
          .backgroundColor('#EEF1F6')
          .borderRadius(11)
          .onClick(() => {
            this.showHistory = !this.showHistory;
            if (this.showHistory) {
              this.refreshSessions();
            }
          })
        Button('新对话')
          .height(36)
          .fontSize(12)
          .fontColor('#FFFFFF')
          .backgroundColor(NAVY)
          .borderRadius(11)
          .onClick(() => {
            this.startNewTopic();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 17, bottom: 10 })

      if (this.showHistory) {
        Column({ space: 8 }) {
          Row() {
            Text('历史会话')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
            Blank()
            if (this.sessionId > 0) {
              Text('清空当前')
                .fontSize(11)
                .fontColor(PRIMARY)
                .onClick(() => {
                  this.clearCurrent();
                })
            }
          }
          .width('100%')

          if (this.sessions.length === 0) {
            Text('暂无云端历史会话。发送问题后，登录用户的会话会自动保存在服务端。')
              .fontSize(12)
              .fontColor(TEXT_SUB)
              .lineHeight(19)
              .width('100%')
              .padding({ top: 8, bottom: 8 })
          } else {
            List({ space: 6 }) {
              ForEach(this.sessions, (session: AiSession) => {
                ListItem() {
                  Row({ space: 10 }) {
                    Column({ space: 3 }) {
                      Text(session.title)
                        .fontSize(13)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(TEXT_MAIN)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(session.messageCount.toString() + ' 条消息  ·  ' + (session.mode === 'MODEL' ? '在线模型' : '本地回答'))
                        .fontSize(10)
                        .fontColor(TEXT_LIGHT)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)
                    Text('打开')
                      .fontSize(11)
                      .fontColor(PRIMARY)
                  }
                  .width('100%')
                  .padding({ left: 11, right: 11, top: 9, bottom: 9 })
                  .backgroundColor(SURFACE)
                  .borderRadius(11)
                  .onClick(() => {
                    this.loadSession(session);
                  })
                }
              }, (session: AiSession) => session.id.toString())
            }
            .width('100%')
            .height(148)
            .scrollBar(BarState.Off)
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 10, bottom: 10 })
        .backgroundColor('#E9EDF3')
        .borderRadius({ bottomLeft: 14, bottomRight: 14 })
        .margin({ left: 16, right: 16, bottom: 8 })
      }

      Scroll(this.scroller) {
        Column({ space: 13 }) {
          if (this.messages.length === 0) {
            this.welcomeView()
          }

          ForEach(this.messages, (message: AiMessage) => {
            if (message.role === 'user') {
              Row() {
                Text(message.content)
                  .fontSize(14)
                  .fontColor('#FFFFFF')
                  .lineHeight(22)
                  .padding({ left: 14, right: 14, top: 11, bottom: 11 })
                  .backgroundColor(PRIMARY)
                  .borderRadius({ topLeft: 16, topRight: 5, bottomLeft: 16, bottomRight: 16 })
                  .constraintSize({ maxWidth: '82%' })
              }
              .width('100%')
              .justifyContent(FlexAlign.End)
            } else {
              this.assistantBubble(message)
            }
          }, (message: AiMessage) => message.key)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 4, bottom: 14 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      Column({ space: 8 }) {
        if (this.messages.length > 0) {
          Scroll() {
            Row({ space: 7 }) {
              ForEach(QUICK_QUESTIONS.slice(0, 3), (item: string) => {
                Text(item)
                  .fontSize(11)
                  .fontColor(TEXT_SUB)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor('#EEF1F6')
                  .borderRadius(10)
                  .onClick(() => {
                    this.sendQuestion(item);
                  })
              }, (item: string) => 'follow-' + item)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
        }

        Row({ space: 8 }) {
          TextInput({ text: $$this.question, placeholder: '输入问题，AI 会查找相关新闻…' })
            .layoutWeight(1)
            .height(46)
            .fontSize(14)
            .fontColor(TEXT_MAIN)
            .placeholderColor(TEXT_LIGHT)
            .backgroundColor('#F2F4F8')
            .borderRadius(14)
            .padding({ left: 13, right: 13 })
            .enabled(!this.isAsking)
            .onSubmit(() => {
              this.sendQuestion('');
            })
          Button(this.isAsking ? '…' : '发送')
            .width(68)
            .height(46)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(this.isAsking ? '#C6CBD4' : PRIMARY)
            .borderRadius(14)
            .enabled(!this.isAsking)
            .onClick(() => {
              this.sendQuestion('');
            })
        }
        .width('100%')

        Text('AI 生成内容可能存在偏差，请以引用来源中的新闻报道为准')
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
          .textAlign(TextAlign.Center)
          .width('100%')
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 9, bottom: 8 })
      .backgroundColor(SURFACE)
      .border({ width: { top: 1 }, color: DIVIDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
