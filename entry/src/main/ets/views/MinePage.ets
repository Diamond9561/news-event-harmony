import { router, promptAction } from '@kit.ArkUI';
import {
  BLUE,
  DIVIDER,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SUCCESS,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB,
  WARNING
} from '../constants/Constants';
import {
  DataResult,
  EventItem,
  NewsItem,
  RoleRouteParams,
  User
} from '../models/Models';
import { MOCK_EVENTS, MOCK_NEWS } from '../testdata/MockData';
import { roleName } from '../utils/AppLogic';
import { EventService, NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';
import {
  buildRoleCenter,
  RoleCenterData,
  RoleMetric,
  RoleRecord,
  RoleSection,
  visibleRoleSections
} from '../utils/RoleCenter';

const EMPTY_USER: User = { id: 0, username: '', realName: '读者', roleCode: 'USER', token: '' };

@Component
export struct MinePage {
  @StorageProp('my-user') currentUser: User = EMPTY_USER;
  @StorageProp('history-revision') historyRevision: number = 0;
  @StorageProp('favorites-revision') favoritesRevision: number = 0;
  @StorageProp('role-revision') roleRevision: number = 0;
  @State news: NewsItem[] = MOCK_NEWS.slice();
  @State events: EventItem[] = MOCK_EVENTS.slice();
  @State notificationEnabled: boolean = true;
  @State fontLabel: string = '标准';
  @State avatarFailed: boolean = false;
  @State loadingRoleData: boolean = true;

  aboutToAppear(): void {
    this.loadRoleData();
  }

  private async loadRoleData(): Promise<void> {
    this.loadingRoleData = true;
    const newsPromise: Promise<DataResult<NewsItem[]>> = NewsService.loadNews();
    const eventPromise: Promise<DataResult<EventItem[]>> = EventService.loadEvents();
    const newsResult: DataResult<NewsItem[]> = await newsPromise;
    const eventResult: DataResult<EventItem[]> = await eventPromise;
    this.news = newsResult.data;
    this.events = eventResult.data;
    this.loadingRoleData = false;
  }

  private roleData(): RoleCenterData {
    // 读取两个 revision 使本地收藏/历史变化后当前视图重新计算。
    const revisionToken: number = this.historyRevision + this.favoritesRevision + this.roleRevision;
    return revisionToken >= 0 ? buildRoleCenter(this.currentUser.roleCode, this.news, this.events,
      LocalStore.getHistoryIds(), LocalStore.getFavoriteIds(), LocalStore.getReviewDecisions(),
      LocalStore.getManagedAccounts(), LocalStore.getAdminOperations()) :
      buildRoleCenter(this.currentUser.roleCode, this.news, this.events, [], [], [], [], []);
  }

  private visibleSections(): RoleSection[] {
    return visibleRoleSections(this.roleData());
  }

  private displayName(): string {
    return this.currentUser.realName.length > 0 ? this.currentUser.realName : this.currentUser.username;
  }

  private initials(): string {
    const name: string = this.displayName();
    return name.length > 0 ? name.substring(0, 1) : '读';
  }

  private headerBackground(): string {
    if (this.currentUser.roleCode === 'EDITOR') {
      return '#BFE7D0';
    }
    if (this.currentUser.roleCode === 'REVIEWER') {
      return '#FFD9A3';
    }
    if (this.currentUser.roleCode === 'ANALYST') {
      return '#D4C4FF';
    }
    if (this.currentUser.roleCode === 'ADMIN') {
      return '#C9DBEA';
    }
    return '#C4DEFF';
  }

  private headerAccent(): string {
    if (this.currentUser.roleCode === 'EDITOR') {
      return '#159957';
    }
    if (this.currentUser.roleCode === 'REVIEWER') {
      return '#D97706';
    }
    if (this.currentUser.roleCode === 'ANALYST') {
      return '#7C5CE6';
    }
    if (this.currentUser.roleCode === 'ADMIN') {
      return '#4B6584';
    }
    return '#246BFD';
  }

  private openSection(section: RoleSection): void {
    if (this.currentUser.roleCode === 'USER' && section.key === 'history') {
      router.pushUrl({ url: 'pages/HistoryManagePage' });
      return;
    }
    const params: RoleRouteParams = {
      roleCode: this.currentUser.roleCode,
      sectionKey: section.key,
      title: section.title
    };
    router.pushUrl({ url: 'pages/RoleCenterPage', params: params });
  }

  private openMetric(metric: RoleMetric): void {
    const params: RoleRouteParams = {
      roleCode: this.currentUser.roleCode,
      sectionKey: metric.targetKey,
      title: metric.label
    };
    router.pushUrl({ url: 'pages/RoleCenterPage', params: params });
  }

  private showFontPicker(): void {
    TextPickerDialog.show({
      range: ['小号', '标准', '大号', '特大'],
      selected: 1,
      onAccept: (result: TextPickerResult) => {
        this.fontLabel = result.value as string;
        promptAction.showToast({ message: '字号已设为' + this.fontLabel, duration: 1500 });
      }
    });
  }

  private confirmLogout(): void {
    AlertDialog.show({
      title: '退出登录',
      message: '将清空登录状态和当前账号的页面会话，返回登录页后无法通过返回键回到主界面。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: { value: '继续使用', action: () => {} },
      secondaryButton: {
        value: '退出登录',
        fontColor: PRIMARY,
        action: () => {
          this.logout();
        }
      }
    });
  }

  private logout(): void {
    AppStorage.clear();
    router.clear();
    router.replaceUrl({ url: 'pages/Index' });
  }

  @Builder
  metricTile(metric: RoleMetric) {
    Column({ space: 3 }) {
      Text(metric.value.toString())
        .fontSize(21)
        .fontWeight(FontWeight.Bold)
        .fontColor(metric.color)
      Text(metric.label)
        .fontSize(10)
        .fontColor(TEXT_SUB)
        .maxLines(1)
    }
    .width('100%')
    .padding({ top: 9, bottom: 9 })
    .backgroundColor('#F7F9FC')
    .borderRadius(11)
    .onClick(() => {
      this.openMetric(metric);
    })
  }

  @Builder
  previewRecord(record: RoleRecord) {
    Row({ space: 7 }) {
      if (record.pinned) {
        Text('♥')
          .fontSize(14)
          .fontColor(PRIMARY)
      }
      Column({ space: 2 }) {
        Text(record.title)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(TEXT_MAIN)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(record.subtitle)
          .fontSize(10)
          .fontColor(TEXT_SUB)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(record.badge)
        .fontSize(9)
        .fontWeight(FontWeight.Bold)
        .fontColor(record.badgeColor)
        .backgroundColor(record.pinned ? PRIMARY_SOFT : '#F0F3F8')
        .padding({ left: 6, right: 6, top: 3, bottom: 3 })
        .borderRadius(7)
    }
    .width('100%')
    .padding({ top: 7, bottom: 7, left: 9, right: 9 })
    .backgroundColor('#F8FAFC')
    .borderRadius(10)
  }

  @Builder
  sectionCard(section: RoleSection) {
    Column({ space: 9 }) {
      Row({ space: 8 }) {
        Column({ space: 3 }) {
          Text(section.title)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text(section.subtitle)
            .fontSize(11)
            .fontColor(TEXT_SUB)
            .maxLines(2)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(section.records.length.toString() + ' 条  ›')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(PRIMARY)
      }
      .width('100%')
      .onClick(() => {
        this.openSection(section);
      })

      if (section.kind === 'stats') {
        GridRow({ columns: 6, gutter: 6 }) {
          ForEach(section.metrics, (metric: RoleMetric) => {
            GridCol({ span: 2 }) {
              this.metricTile(metric)
            }
          }, (metric: RoleMetric) => section.key + '-' + metric.key)
        }
        .width('100%')
      } else if (section.records.length === 0) {
        Text(section.emptyText)
          .fontSize(12)
          .fontColor(TEXT_SUB)
          .lineHeight(19)
          .width('100%')
          .padding({ top: 7, bottom: 7 })
      } else {
        ForEach(section.records.slice(0, 2), (record: RoleRecord) => {
          Column() {
            this.previewRecord(record)
          }
          .width('100%')
          .onClick(() => {
            this.openSection(section);
          })
        }, (record: RoleRecord) => section.key + '-preview-' + record.key)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(SURFACE)
    .borderRadius(17)
    .border({ width: 1, color: DIVIDER })
  }

  build() {
    Scroll() {
      Column({ space: 13 }) {
        Stack({ alignContent: Alignment.Center }) {
          Column()
            .width('100%')
            .height(170)
            .backgroundColor(this.headerBackground())
            .borderRadius(22)
            .border({ width: 1, color: this.headerAccent() })
          Column({ space: 11 }) {
            Row({ space: 13 }) {
              if (this.currentUser.avatar !== undefined && this.currentUser.avatar.length > 0 && !this.avatarFailed) {
                Image(this.currentUser.avatar)
                  .width(64)
                  .height(64)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(20)
                  .onError(() => {
                    this.avatarFailed = true;
                  })
              } else {
                Text(this.initials())
                  .fontSize(25)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .width(64)
                  .height(64)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(this.headerAccent())
                  .borderRadius(20)
              }
              Column({ space: 5 }) {
                Text(this.displayName())
                  .fontSize(23)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#14213D')
                Row({ space: 7 }) {
                  Text(roleName(this.currentUser.roleCode))
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.headerAccent())
                    .backgroundColor('#FFFFFFCC')
                    .padding({ left: 9, right: 9, top: 3, bottom: 3 })
                    .borderRadius(9)
                  Text('@' + this.currentUser.username)
                    .fontSize(11)
                    .fontColor('#42526A')
                }
              }
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            Text(this.roleData().description)
              .fontSize(12)
              .fontColor('#344763')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 20, right: 20, top: 18, bottom: 18 })
        }
        .width('100%')
        .height(170)

        Column({ space: 12 }) {
          Row() {
            Column({ space: 2 }) {
              Text(this.roleData().heading)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Text('以下板块均按当前角色身份展示，点击可查看完整记录')
                .fontSize(11)
                .fontColor(TEXT_SUB)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            if (this.loadingRoleData) {
              LoadingProgress().width(22).height(22).color(PRIMARY)
            }
          }
          .width('100%')
          .padding({ left: 2, right: 2 })

          ForEach(this.visibleSections(), (section: RoleSection) => {
            this.sectionCard(section)
          }, (section: RoleSection) => this.currentUser.roleCode + '-' + section.key)
        }
        .width('100%')

        Column({ space: 0 }) {
          Text('工具与设置')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
            .width('100%')
            .padding({ left: 4, bottom: 8 })
          Row({ space: 12 }) {
            Text('字').fontSize(13).fontColor(PRIMARY).width(34).height(34).textAlign(TextAlign.Center)
              .backgroundColor(PRIMARY_SOFT).borderRadius(10)
            Text('正文字号').fontSize(14).fontColor(TEXT_MAIN).layoutWeight(1)
            Text(this.fontLabel + '  ›').fontSize(12).fontColor(TEXT_SUB)
          }
          .width('100%').padding({ top: 11, bottom: 11 }).onClick(() => {
            this.showFontPicker();
          })
          Divider().color(DIVIDER)
          Row({ space: 12 }) {
            Text('铃').fontSize(13).fontColor(BLUE).width(34).height(34).textAlign(TextAlign.Center)
              .backgroundColor('#EAF1FF').borderRadius(10)
            Column({ space: 2 }) {
              Text('事件进展通知').fontSize(14).fontColor(TEXT_MAIN)
              Text('追踪事件有新进展时提醒').fontSize(10).fontColor(TEXT_SUB)
            }
            .alignItems(HorizontalAlign.Start).layoutWeight(1)
            Toggle({ type: ToggleType.Switch, isOn: this.notificationEnabled })
              .selectedColor(PRIMARY)
              .onChange((isOn: boolean) => {
                this.notificationEnabled = isOn;
              })
          }
          .width('100%').padding({ top: 11, bottom: 11 })
          Divider().color(DIVIDER)
          Row({ space: 12 }) {
            Text('i').fontSize(14).fontWeight(FontWeight.Bold).fontColor(SUCCESS).width(34).height(34)
              .textAlign(TextAlign.Center).backgroundColor('#E8F7EF').borderRadius(10)
            Text('关于新闻事件通').fontSize(14).fontColor(TEXT_MAIN).layoutWeight(1)
            Text('v1.9  ›').fontSize(12).fontColor(TEXT_SUB)
          }
          .width('100%').padding({ top: 11, bottom: 11 }).onClick(() => {
            router.pushUrl({ url: 'pages/AboutPage' });
          })
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 13, bottom: 5 })
        .backgroundColor(SURFACE)
        .borderRadius(17)
        .border({ width: 1, color: DIVIDER })

        Button('退出登录')
          .width('100%').height(48).fontSize(15).fontWeight(FontWeight.Medium).fontColor(PRIMARY)
          .backgroundColor(SURFACE).borderRadius(14).border({ width: 1, color: '#F0C7C2' })
          .onClick(() => {
            this.confirmLogout();
          })
        Text('新闻事件通 · HarmonyOS 课程项目')
          .fontSize(10).fontColor(TEXT_LIGHT).padding({ bottom: 20 })
      }
      .width('100%')
      .padding({ left: 14, right: 14 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
