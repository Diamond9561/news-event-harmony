import { router, promptAction } from '@kit.ArkUI';
import {
  BLUE,
  DIVIDER,
  NAVY,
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
import { ListRouteParams, User } from '../models/Models';
import { roleName } from '../utils/AppLogic';
import { LocalStore } from '../utils/LocalStore';

const EMPTY_USER: User = { id: 0, username: '', realName: '读者', roleCode: 'USER', token: '' };

interface MineNavItem {
  icon: string;
  title: string;
  subtitle: string;
  type: string;
  color: string;
}

const MINE_NAV_ITEMS: MineNavItem[] = [
  { icon: '藏', title: '我的收藏', subtitle: '稍后再读', type: 'favorites', color: '#E64A3B' },
  { icon: '阅', title: '观看历史', subtitle: '最近读过', type: 'history', color: '#246BFD' },
  { icon: '信', title: '消息通知', subtitle: '重要进展', type: 'messages', color: '#E58B16' },
  { icon: '关', title: '我的关注', subtitle: '持续追踪', type: 'follows', color: '#159957' }
];

@Component
export struct MinePage {
  @StorageProp('my-user') currentUser: User = EMPTY_USER;
  @StorageProp('history-revision') historyRevision: number = 0;
  @State notificationEnabled: boolean = true;
  @State fontLabel: string = '标准';
  @State avatarFailed: boolean = false;

  private displayName(): string {
    return this.currentUser.realName.length > 0 ? this.currentUser.realName : this.currentUser.username;
  }

  private initials(): string {
    const name: string = this.displayName();
    return name.length > 0 ? name.substring(0, 1) : '读';
  }

  private historyCount(): number {
    return this.historyRevision >= 0 ? LocalStore.getHistoryIds().length : 0;
  }

  private openList(type: string, title: string): void {
    const params: ListRouteParams = { type: type, title: title };
    router.pushUrl({ url: 'pages/ListPage', params: params });
  }

  private openRoleWorkspace(): void {
    const role: string = this.currentUser.roleCode;
    if (role === 'EDITOR') {
      this.openList('editor', '我的稿件');
    } else if (role === 'REVIEWER') {
      this.openList('reviewer', '我的待办');
    } else if (role === 'ADMIN') {
      this.openList('admin', '管理概览');
    } else if (role === 'ANALYST') {
      this.openList('analyst', '我的关注');
    } else {
      this.openList('recommend', '收藏推荐');
    }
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
      primaryButton: {
        value: '继续使用',
        action: () => {
        }
      },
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
  navItem(item: MineNavItem) {
    Column({ space: 7 }) {
      Text(item.icon)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(item.color)
        .width(38)
        .height(38)
        .textAlign(TextAlign.Center)
        .backgroundColor(item.color + '18')
        .borderRadius(12)
      Text(item.title)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(TEXT_MAIN)
      Text(item.subtitle)
        .fontSize(9)
        .fontColor(TEXT_LIGHT)
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .onClick(() => {
      this.openList(item.type, item.title);
    })
  }

  @Builder
  rolePanel() {
    Column({ space: 11 }) {
      Row() {
        Column({ space: 3 }) {
          Text(this.currentUser.roleCode === 'EDITOR' ? '我的稿件' :
            (this.currentUser.roleCode === 'REVIEWER' ? '我的待办' :
              (this.currentUser.roleCode === 'ADMIN' ? '管理概览' :
                (this.currentUser.roleCode === 'ANALYST' ? '我的关注' : '收藏推荐'))))
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text(this.currentUser.roleCode === 'USER' ? '根据观看与收藏偏好整理' : '按当前角色展示专属工作入口')
            .fontSize(11)
            .fontColor(TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('进入  ›')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(PRIMARY)
      }
      .width('100%')

      if (this.currentUser.roleCode === 'EDITOR') {
        Row({ space: 8 }) {
          this.metricCard('82', '已发布稿件', BLUE)
          this.metricCard('6', '本周编辑', SUCCESS)
          this.metricCard('3', '待补图', WARNING)
        }
        .width('100%')
      } else if (this.currentUser.roleCode === 'REVIEWER') {
        Row({ space: 8 }) {
          this.metricCard('5', '待审核', PRIMARY)
          this.metricCard('82', '已审核', SUCCESS)
          this.metricCard('2', '高优先级', WARNING)
        }
        .width('100%')
      } else if (this.currentUser.roleCode === 'ADMIN') {
        Progress({ value: 82, total: 100, type: ProgressType.Linear })
          .width('100%')
          .color(PRIMARY)
          .backgroundColor('#F0D7D2')
        Row({ space: 8 }) {
          this.metricCard('82', '新闻总量', BLUE)
          this.metricCard('25', '追踪事件', SUCCESS)
          this.metricCard('5', '用户角色', WARNING)
        }
        .width('100%')
      } else if (this.currentUser.roleCode === 'ANALYST') {
        Row({ space: 8 }) {
          this.metricCard('15', '持续追踪', BLUE)
          this.metricCard('6', '阶段完成', SUCCESS)
          this.metricCard('4', '已结束', '#7B8494')
        }
        .width('100%')
      } else {
        Row({ space: 8 }) {
          this.metricCard('0', '我的收藏', PRIMARY)
          this.metricCard(this.historyCount().toString(), '观看历史', BLUE)
          this.metricCard('5', '推荐主题', SUCCESS)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(15)
    .backgroundColor(SURFACE)
    .borderRadius(17)
    .border({ width: 1, color: DIVIDER })
    .onClick(() => {
      this.openRoleWorkspace();
    })
  }

  @Builder
  metricCard(value: string, label: string, color: string) {
    Column({ space: 2 }) {
      Text(value)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(label)
        .fontSize(10)
        .fontColor(TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 8, bottom: 8 })
    .backgroundColor('#F7F9FC')
    .borderRadius(11)
  }

  build() {
    Scroll() {
      Column({ space: 13 }) {
        Stack({ alignContent: Alignment.BottomStart }) {
          Column()
            .width('100%')
            .height(214)
            .linearGradient({ angle: 145, colors: [[NAVY, 0.0], ['#2B426D', 1.0]] })
            .borderRadius({ bottomLeft: 26, bottomRight: 26 })
          Column({ space: 11 }) {
            Row({ space: 13 }) {
              if (this.currentUser.avatar !== undefined && this.currentUser.avatar.length > 0 && !this.avatarFailed) {
                Image(this.currentUser.avatar)
                  .width(64)
                  .height(64)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(20)
                  .border({ width: 2, color: '#FFFFFF66' })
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
                  .backgroundColor(PRIMARY)
                  .borderRadius(20)
              }
              Column({ space: 5 }) {
                Text(this.displayName())
                  .fontSize(23)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                Row({ space: 7 }) {
                  Text(roleName(this.currentUser.roleCode))
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(NAVY)
                    .backgroundColor('#FFFFFF')
                    .padding({ left: 9, right: 9, top: 3, bottom: 3 })
                    .borderRadius(9)
                  Text('@' + this.currentUser.username)
                    .fontSize(11)
                    .fontColor('#FFFFFFB8')
                }
              }
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')

            Text(this.currentUser.roleCode === 'USER' ? '记录你关心的新闻与事件' : '角色工作台已为你开放专属入口')
              .fontSize(12)
              .fontColor('#FFFFFFB8')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 20, right: 20, bottom: 25 })
        }
        .width('100%')
        .height(214)

        Column({ space: 13 }) {
          this.rolePanel()

          Column({ space: 4 }) {
            Text('我的内容')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .width('100%')
            GridRow({ columns: 4, gutter: 6 }) {
              ForEach(MINE_NAV_ITEMS, (item: MineNavItem) => {
                GridCol({ span: 1 }) {
                  this.navItem(item)
                }
              }, (item: MineNavItem) => item.type)
            }
            .width('100%')
          }
          .width('100%')
          .padding({ left: 13, right: 13, top: 13, bottom: 10 })
          .backgroundColor(SURFACE)
          .borderRadius(17)
          .border({ width: 1, color: DIVIDER })

          Column({ space: 0 }) {
            Text('工具与设置')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .width('100%')
              .padding({ left: 4, bottom: 8 })

            Row({ space: 12 }) {
              Text('字')
                .fontSize(13)
                .fontColor(PRIMARY)
                .width(34)
                .height(34)
                .textAlign(TextAlign.Center)
                .backgroundColor(PRIMARY_SOFT)
                .borderRadius(10)
              Text('正文字号')
                .fontSize(14)
                .fontColor(TEXT_MAIN)
                .layoutWeight(1)
              Text(this.fontLabel + '  ›')
                .fontSize(12)
                .fontColor(TEXT_SUB)
            }
            .width('100%')
            .padding({ top: 11, bottom: 11 })
            .onClick(() => {
              this.showFontPicker();
            })

            Divider().color(DIVIDER)

            Row({ space: 12 }) {
              Text('铃')
                .fontSize(13)
                .fontColor(BLUE)
                .width(34)
                .height(34)
                .textAlign(TextAlign.Center)
                .backgroundColor('#EAF1FF')
                .borderRadius(10)
              Column({ space: 2 }) {
                Text('事件进展通知')
                  .fontSize(14)
                  .fontColor(TEXT_MAIN)
                Text('追踪事件有新进展时提醒')
                  .fontSize(10)
                  .fontColor(TEXT_LIGHT)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.notificationEnabled })
                .selectedColor(PRIMARY)
                .onChange((isOn: boolean) => {
                  this.notificationEnabled = isOn;
                  promptAction.showToast({ message: isOn ? '已开启事件进展通知' : '已关闭事件进展通知', duration: 1400 });
                })
            }
            .width('100%')
            .padding({ top: 11, bottom: 11 })

            Divider().color(DIVIDER)

            Row({ space: 12 }) {
              Text('清')
                .fontSize(13)
                .fontColor(WARNING)
                .width(34)
                .height(34)
                .textAlign(TextAlign.Center)
                .backgroundColor('#FFF3E2')
                .borderRadius(10)
              Text('清除观看历史')
                .fontSize(14)
                .fontColor(TEXT_MAIN)
                .layoutWeight(1)
              Text('管理  ›')
                .fontSize(12)
                .fontColor(TEXT_SUB)
            }
            .width('100%')
            .padding({ top: 11, bottom: 11 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/HistoryManagePage' });
            })

            Divider().color(DIVIDER)

            Row({ space: 12 }) {
              Text('i')
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(SUCCESS)
                .width(34)
                .height(34)
                .textAlign(TextAlign.Center)
                .backgroundColor('#E8F7EF')
                .borderRadius(10)
              Text('关于新闻事件通')
                .fontSize(14)
                .fontColor(TEXT_MAIN)
                .layoutWeight(1)
              Text('v1.1  ›')
                .fontSize(12)
                .fontColor(TEXT_SUB)
            }
            .width('100%')
            .padding({ top: 11, bottom: 11 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/AboutPage' });
            })
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 13, bottom: 5 })
          .backgroundColor(SURFACE)
          .borderRadius(17)
          .border({ width: 1, color: DIVIDER })

          Button('退出登录')
            .width('100%')
            .height(48)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(PRIMARY)
            .backgroundColor(SURFACE)
            .borderRadius(14)
            .border({ width: 1, color: '#F0C7C2' })
            .onClick(() => {
              this.confirmLogout();
            })

          Text('新闻事件通 · HarmonyOS 课程项目')
            .fontSize(10)
            .fontColor(TEXT_LIGHT)
            .padding({ bottom: 20 })
        }
        .width('100%')
        .padding({ left: 14, right: 14 })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
