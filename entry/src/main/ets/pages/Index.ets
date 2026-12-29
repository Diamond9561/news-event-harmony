import { router, promptAction } from '@kit.ArkUI';
import {
  DIVIDER,
  NAVY,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SURFACE,
  TEXT_MAIN,
  TEXT_SUB,
  TAB_STORAGE_KEY,
  TOKEN_STORAGE_KEY,
  USER_STORAGE_KEY
} from '../constants/Constants';
import { DataResult, LoginPayload, User } from '../models/Models';
import { AuthService } from '../utils/DataService';
import { DEMO_ACCOUNTS, roleName, validateLoginInput } from '../utils/AppLogic';

@Entry
@Component
struct Index {
  @State username: string = 'user';
  @State password: string = '123456';
  @State loading: boolean = false;
  @State errorMessage: string = '';
  @State brandScale: number = 1.0;

  onBackPress(): boolean {
    return true;
  }

  private fillDemoAccount(username: string): void {
    this.username = username;
    this.password = '123456';
    this.errorMessage = '';
  }

  private async login(): Promise<void> {
    const validation: string = validateLoginInput(this.username, this.password);
    if (validation.length > 0) {
      this.errorMessage = validation;
      promptAction.showToast({ message: validation, duration: 1800 });
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const payload: LoginPayload = { username: this.username.trim(), password: this.password };
      const result: DataResult<User> = await AuthService.login(payload);
      AppStorage.setOrCreate(USER_STORAGE_KEY, result.data);
      AppStorage.setOrCreate(TOKEN_STORAGE_KEY, result.data.token);
      AppStorage.setOrCreate(TAB_STORAGE_KEY, 0);
      if (result.offline) {
        promptAction.showToast({ message: '服务暂不可用，已使用离线演示账号', duration: 2200 });
      } else {
        promptAction.showToast({ message: '登录成功 · ' + roleName(result.data.roleCode), duration: 1500 });
      }
      await router.pushUrl({ url: 'pages/MainPage' });
    } catch (error) {
      this.errorMessage = (error as Error).message;
      promptAction.showToast({ message: this.errorMessage, duration: 2000 });
    } finally {
      this.loading = false;
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column()
        .width('100%')
        .height(265)
        .linearGradient({
          angle: 145,
          colors: [[NAVY, 0.0], ['#243B68', 1.0]]
        })

      Scroll() {
        Column({ space: 0 }) {
          Column({ space: 10 }) {
            Row({ space: 10 }) {
              Text('N')
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .width(44)
                .height(44)
                .textAlign(TextAlign.Center)
                .backgroundColor(PRIMARY)
                .borderRadius(14)
              Column({ space: 2 }) {
                Text('新闻事件通')
                  .fontSize(27)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                Text('NEWS · EVENT · INSIGHT')
                  .fontSize(10)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#E6EDF9')
                  .letterSpacing(1.8)
              }
              .alignItems(HorizontalAlign.Start)
            }
            .scale({ x: this.brandScale, y: this.brandScale })
            .onAppear(() => {
              this.getUIContext().keyframeAnimateTo({ iterations: 1 }, [
                {
                  duration: 180,
                  curve: Curve.EaseOut,
                  event: () => {
                    this.brandScale = 1.08;
                  }
                },
                {
                  duration: 260,
                  curve: Curve.EaseOut,
                  event: () => {
                    this.brandScale = 1.0;
                  }
                }
              ]);
            })

            Text('看清事件脉络，读懂世界变化')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor('#F4F7FD')
              .margin({ top: 12 })
            Text('真实新闻  ·  事件追踪  ·  AI 研判')
              .fontSize(12)
              .fontColor('#DCE7F8')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 24, right: 24, top: 56, bottom: 34 })
          .linearGradient({
            angle: 145,
            colors: [[NAVY, 0.0], ['#243B68', 1.0]]
          })

          Column({ space: 16 }) {
            Column({ space: 5 }) {
              Text('欢迎登录')
                .fontSize(23)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Text('选择演示身份，或输入自己的账号')
                .fontSize(13)
                .fontColor(TEXT_SUB)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            Column({ space: 8 }) {
              Text('账号')
                .fontSize(12)
                .fontColor(TEXT_SUB)
              TextInput({ text: $$this.username, placeholder: '请输入账号' })
                .height(50)
                .fontSize(15)
                .fontColor(TEXT_MAIN)
                .placeholderColor(TEXT_SUB)
                .backgroundColor('#F6F8FB')
                .borderRadius(13)
                .padding({ left: 14, right: 14 })
                .onChange((value: string) => {
                  this.username = value;
                  this.errorMessage = '';
                })
              Text('密码')
                .fontSize(12)
                .fontColor(TEXT_SUB)
              TextInput({ text: $$this.password, placeholder: '请输入密码' })
                .type(InputType.Password)
                .height(50)
                .fontSize(15)
                .fontColor(TEXT_MAIN)
                .placeholderColor(TEXT_SUB)
                .backgroundColor('#F6F8FB')
                .borderRadius(13)
                .padding({ left: 14, right: 14 })
                .onChange((value: string) => {
                  this.password = value;
                  this.errorMessage = '';
                })
                .onSubmit(() => {
                  this.login();
                })
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            if (this.errorMessage.length > 0) {
              Text('!  ' + this.errorMessage)
                .fontSize(12)
                .fontColor(PRIMARY)
                .width('100%')
                .padding({ left: 12, right: 12, top: 9, bottom: 9 })
                .backgroundColor(PRIMARY_SOFT)
                .borderRadius(10)
            }

            Button(this.loading ? '正在验证身份…' : '登录新闻事件通')
              .width('100%')
              .height(50)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .backgroundColor(PRIMARY)
              .borderRadius(14)
              .enabled(!this.loading)
              .onClick(() => {
                this.login();
              })

            if (this.loading) {
              Progress({ value: 65, total: 100, type: ProgressType.Linear })
                .width('100%')
                .color(PRIMARY)
                .backgroundColor('#F1D7D3')
            }

            Column({ space: 10 }) {
              Row() {
                Text('五角色演示账号')
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(TEXT_MAIN)
                Blank()
                Text('统一密码 123456')
                  .fontSize(11)
                  .fontColor(TEXT_SUB)
              }
              .width('100%')

              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
                ForEach(DEMO_ACCOUNTS, (account: User) => {
                  Row({ space: 2 }) {
                    Radio({ value: account.username, group: 'demo-role' })
                      .checked(this.username === account.username)
                      .width(22)
                      .height(22)
                      .onChange((checked: boolean) => {
                        if (checked) {
                          this.fillDemoAccount(account.username);
                        }
                      })
                    Column({ space: 1 }) {
                      Text(roleName(account.roleCode))
                        .fontSize(12)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(this.username === account.username ? PRIMARY : TEXT_MAIN)
                      Text(account.username)
                        .fontSize(10)
                        .fontColor(TEXT_SUB)
                    }
                    .alignItems(HorizontalAlign.Start)
                  }
                  .width('48%')
                  .padding({ top: 6, bottom: 6 })
                }, (account: User) => account.username)
              }
              .width('100%')
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#F8F9FC')
            .borderRadius(14)
            .border({ width: 1, color: DIVIDER })
          }
          .width('100%')
          .padding({ left: 22, right: 22, top: 26, bottom: 30 })
          .backgroundColor(SURFACE)
          .borderRadius({ topLeft: 28, topRight: 28 })
        }
        .width('100%')
        .backgroundColor(PAGE_BG)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(NAVY)
  }
}
