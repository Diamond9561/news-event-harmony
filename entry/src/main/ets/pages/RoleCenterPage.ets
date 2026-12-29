import { router, promptAction } from '@kit.ArkUI';
import { PageHeader } from '../components/PageHeader';
import {
  DIVIDER,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB
} from '../constants/Constants';
import {
  AdminOperationRecord,
  DataResult,
  EventItem,
  ManagedAccount,
  NewsItem,
  RoleRouteParams,
  RouteIdParams
} from '../models/Models';
import { MOCK_EVENTS, MOCK_NEWS } from '../testdata/MockData';
import { formatDate } from '../utils/AppLogic';
import { EventService, NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';
import {
  buildRoleCenter,
  filterReviewRecords,
  findRoleSection,
  popSectionKey,
  pushSectionKey,
  RoleCenterData,
  RoleChart,
  RoleChartItem,
  RoleMetric,
  RoleRecord,
  RoleSection,
  RoleTable,
  RoleTableRow
} from '../utils/RoleCenter';
import { currentTimeText, roleCodeFromLabel, roleDisplay } from '../utils/AccountCenter';

const IMPORT_FILTERS: string[] = ['全部', '成功', '重复', '失败'];
const OPERATION_FILTERS: string[] = ['全部', '发布', '修改', '审核', '删除', '登录'];
const REVIEW_FILTERS: string[] = ['全部', '已通过', '已驳回', '待办'];

@CustomDialog
struct RejectReasonDialog {
  controller?: CustomDialogController;
  newsTitle: string = '';
  @State reason: string = '';
  onConfirm: (reason: string) => void = (reason: string): void => {};

  build() {
    Column({ space: 14 }) {
      Text('填写驳回理由')
        .fontSize(19)
        .fontWeight(FontWeight.Bold)
        .fontColor(TEXT_MAIN)
        .width('100%')
      Text(this.newsTitle)
        .fontSize(13)
        .fontColor(TEXT_SUB)
        .lineHeight(20)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      TextInput({ text: $$this.reason, placeholder: '请输入具体驳回原因（至少 2 个字）' })
        .width('100%')
        .height(76)
        .fontSize(14)
        .placeholderColor(TEXT_SUB)
        .backgroundColor('#F3F5F9')
        .borderRadius(12)
        .padding(12)
        .onChange((value: string) => {
          this.reason = value;
        })
      Row({ space: 10 }) {
        Button('取消')
          .layoutWeight(1)
          .height(44)
          .fontColor(TEXT_MAIN)
          .backgroundColor('#EDF0F5')
          .borderRadius(12)
          .onClick(() => {
            this.controller?.close();
          })
        Button('确认驳回')
          .layoutWeight(1)
          .height(44)
          .fontColor('#FFFFFF')
          .backgroundColor(PRIMARY)
          .borderRadius(12)
          .enabled(this.reason.trim().length >= 2)
          .opacity(this.reason.trim().length >= 2 ? 1.0 : 0.45)
          .onClick(() => {
            this.onConfirm(this.reason.trim());
            this.controller?.close();
          })
      }
      .width('100%')
    }
    .width('88%')
    .padding(18)
    .backgroundColor(SURFACE)
    .borderRadius(18)
  }
}

@Entry
@Component
struct RoleCenterPage {
  @State roleCode: string = 'USER';
  @State sectionKey: string = 'history';
  @State news: NewsItem[] = MOCK_NEWS.slice();
  @State events: EventItem[] = MOCK_EVENTS.slice();
  @State roleData: RoleCenterData = buildRoleCenter('USER', MOCK_NEWS, MOCK_EVENTS, [], [], []);
  @State section: RoleSection = buildRoleCenter('USER', MOCK_NEWS, MOCK_EVENTS, [], [], []).sections[0];
  @State loading: boolean = true;
  @State rejectNewsTitle: string = '';
  @State selectedCategory: string = '全部';
  @State selectedImportStatus: string = '全部';
  @State selectedOperationType: string = '全部';
  @State selectedReviewStatus: string = '全部';
  @State reviewKeyword: string = '';
  @State sectionHistory: string[] = [];
  private pageTitle: string = '个人中心';
  private titleHistory: string[] = [];
  private rejectNewsId: number = 0;
  private rejectController: CustomDialogController = new CustomDialogController({
    builder: RejectReasonDialog({
      newsTitle: this.rejectNewsTitle,
      onConfirm: (reason: string): void => {
        this.saveDecision(this.rejectNewsId, 'rejected', reason);
      }
    }),
    autoCancel: true,
    customStyle: true,
    alignment: DialogAlignment.Center
  });

  aboutToAppear(): void {
    const params: RoleRouteParams = router.getParams() as RoleRouteParams;
    if (params !== undefined) {
      this.roleCode = params.roleCode;
      this.sectionKey = params.sectionKey;
      this.pageTitle = params.title;
    }
    this.refreshSection();
    this.loadData();
  }

  onBackPress(): boolean {
    if (this.sectionHistory.length > 0) {
      this.handleBack();
      return true;
    }
    return false;
  }

  private handleBack(): void {
    if (this.sectionHistory.length === 0) {
      router.back();
      return;
    }
    const previousKey: string = this.sectionHistory[this.sectionHistory.length - 1];
    this.sectionHistory = popSectionKey(this.sectionHistory);
    const previousTitle: string = this.titleHistory.length > 0 ? this.titleHistory.pop() as string :
      this.roleData.heading;
    const target: RoleSection | undefined = findRoleSection(this.roleData, previousKey);
    if (target !== undefined) {
      this.section = target;
      this.sectionKey = target.key;
      this.pageTitle = previousTitle;
    }
  }

  private refreshSection(): void {
    this.roleData = buildRoleCenter(this.roleCode, this.news, this.events,
      LocalStore.getHistoryIds(), LocalStore.getFavoriteIds(), LocalStore.getReviewDecisions(),
      LocalStore.getManagedAccounts(), LocalStore.getAdminOperations());
    const target: RoleSection | undefined = findRoleSection(this.roleData, this.sectionKey);
    if (target !== undefined) {
      this.section = target;
    }
  }

  private async loadData(): Promise<void> {
    this.loading = true;
    const newsPromise: Promise<DataResult<NewsItem[]>> = NewsService.loadNews();
    const eventPromise: Promise<DataResult<EventItem[]>> = EventService.loadEvents();
    const newsResult: DataResult<NewsItem[]> = await newsPromise;
    const eventResult: DataResult<EventItem[]> = await eventPromise;
    this.news = newsResult.data;
    this.events = eventResult.data;
    this.refreshSection();
    this.loading = false;
  }

  private openRecord(record: RoleRecord): void {
    if (record.newsId > 0) {
      LocalStore.addHistory(record.newsId);
      const params: RouteIdParams = { id: record.newsId };
      router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
    } else if (record.eventId > 0) {
      const params: RouteIdParams = { id: record.eventId };
      router.pushUrl({ url: 'pages/EventDetailPage', params: params });
    }
  }

  private openMetric(metric: RoleMetric): void {
    const target: RoleSection | undefined = findRoleSection(this.roleData, metric.targetKey);
    if (target !== undefined) {
      if (target.key !== this.section.key) {
        this.sectionHistory = pushSectionKey(this.sectionHistory, this.section.key);
        this.titleHistory.push(this.pageTitle);
      }
      this.section = target;
      this.sectionKey = target.key;
      this.pageTitle = metric.label;
    }
  }

  private confirmApprove(record: RoleRecord): void {
    AlertDialog.show({
      title: '通过审核',
      message: '确认通过《' + record.title + '》吗？通过后将从待办移入审核记录。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '确认通过',
        fontColor: PRIMARY,
        action: () => {
          this.saveDecision(record.newsId, 'approved', '来源、正文与图片核对通过');
        }
      }
    });
  }

  private openReject(record: RoleRecord): void {
    this.rejectNewsId = record.newsId;
    this.rejectNewsTitle = record.title;
    this.rejectController.open();
  }

  private async saveDecision(newsId: number, decision: string, reason: string): Promise<void> {
    const success: boolean = await LocalStore.saveReviewDecision(newsId, decision, reason);
    if (!success) {
      promptAction.showToast({ message: '审核决定保存失败，请重试', duration: 1800 });
      return;
    }
    this.refreshSection();
    promptAction.showToast({
      message: decision === 'approved' ? '审核通过，已移入审核记录' : '已驳回并记录理由', duration: 1800
    });
  }

  private findManagedAccount(username: string): ManagedAccount | undefined {
    return LocalStore.getManagedAccounts().find((item: ManagedAccount) => item.username === username);
  }

  private async persistAccountChange(original: ManagedAccount, enabled: boolean, roleCode: string,
    passwordResetAt: string, operationText: string): Promise<void> {
    const now: string = currentTimeText();
    const updated: ManagedAccount = {
      username: original.username,
      realName: original.realName,
      roleCode: roleCode,
      enabled: enabled,
      passwordResetAt: passwordResetAt,
      updatedAt: now
    };
    const saved: boolean = await LocalStore.saveManagedAccount(updated);
    if (!saved) {
      promptAction.showToast({ message: '账户状态保存失败，请重试', duration: 1800 });
      return;
    }
    const operation: AdminOperationRecord = {
      id: 'account-' + original.username + '-' + Date.now().toString(),
      actor: '系统管理员',
      operationType: '修改',
      objectName: '用户账户 ' + original.username + '：' + operationText,
      time: now,
      newsId: 0,
      eventId: 0
    };
    await LocalStore.saveAdminOperation(operation);
    this.refreshSection();
    promptAction.showToast({ message: operationText + '，已写入操作记录', duration: 1800 });
  }

  private confirmToggleAccount(account: ManagedAccount): void {
    const nextEnabled: boolean = !account.enabled;
    AlertDialog.show({
      title: nextEnabled ? '启用账户' : '停用账户',
      message: '确认' + (nextEnabled ? '启用' : '停用') + '账号 ' + account.username + ' 吗？',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: nextEnabled ? '确认启用' : '确认停用',
        fontColor: PRIMARY,
        action: () => {
          this.persistAccountChange(account, nextEnabled, account.roleCode, account.passwordResetAt,
            nextEnabled ? '启用账户' : '停用账户');
        }
      }
    });
  }

  private confirmResetPassword(account: ManagedAccount): void {
    AlertDialog.show({
      title: '重置密码',
      message: '确认将账号 ' + account.username + ' 的密码重置为 123456 吗？',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '确认重置',
        fontColor: PRIMARY,
        action: () => {
          this.persistAccountChange(account, account.enabled, account.roleCode, currentTimeText(),
            '重置密码为123456');
        }
      }
    });
  }

  private chooseAccountRole(account: ManagedAccount): void {
    const labels: string[] = ['管理员', '编辑', '审核', '研判', '普通用户'];
    TextPickerDialog.show({
      range: labels,
      selected: Math.max(0, labels.indexOf(roleDisplay(account.roleCode))),
      onAccept: (result: TextPickerResult) => {
        const label: string = result.value as string;
        const roleCode: string = roleCodeFromLabel(label);
        if (roleCode !== account.roleCode) {
          this.persistAccountChange(account, account.enabled, roleCode, account.passwordResetAt,
            '角色 ' + roleDisplay(account.roleCode) + '→' + label);
        }
      }
    });
  }

  private maxChartValue(chart: RoleChart): number {
    let maxValue: number = 0;
    for (let index: number = 0; index < chart.items.length; index++) {
      if (chart.items[index].value > maxValue) {
        maxValue = chart.items[index].value;
      }
    }
    return maxValue;
  }

  private chartWidth(chart: RoleChart, value: number): string {
    const maxValue: number = this.maxChartValue(chart);
    return (maxValue > 0 ? value / maxValue * 100 : 0) + '%';
  }

  private displayTime(time: string): string {
    return time.length >= 10 ? formatDate(time) : time;
  }

  private visibleRecords(): RoleRecord[] {
    let records: RoleRecord[] = this.section.records;
    if (this.section.kind === 'editor-manuscripts' && this.selectedCategory !== '全部') {
      records = records.filter((record: RoleRecord) => record.categoryName === this.selectedCategory);
    }
    if (this.section.kind === 'editor-imports' && this.selectedImportStatus !== '全部') {
      records = records.filter((record: RoleRecord) => record.badge === this.selectedImportStatus);
    }
    if (this.section.kind === 'audit-log' && this.selectedOperationType !== '全部') {
      records = records.filter((record: RoleRecord) =>
        record.operationType === this.selectedOperationType);
    }
    if (this.roleCode === 'REVIEWER' && this.section.key === 'records') {
      records = filterReviewRecords(records, this.selectedReviewStatus, this.reviewKeyword);
    }
    return records;
  }

  private editorCategories(): string[] {
    const categories: string[] = ['全部'];
    for (let index: number = 0; index < this.section.records.length; index++) {
      const name: string = this.section.records[index].categoryName;
      if (name.length > 0 && categories.indexOf(name) < 0) {
        categories.push(name);
      }
    }
    return categories;
  }

  @Builder
  miniMetric(metric: RoleMetric) {
    Column({ space: 3 }) {
      Text(metric.value.toString())
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(metric.color)
      Text(metric.label)
        .fontSize(10)
        .fontColor(TEXT_SUB)
        .maxLines(1)
    }
    .layoutWeight(1)
    .padding({ top: 9, bottom: 9 })
    .backgroundColor('#F7F9FC')
    .borderRadius(10)
    .onClick(() => {
      if (this.section.kind === 'audit-log') {
        this.selectedOperationType = metric.label;
      } else {
        this.openMetric(metric);
      }
    })
  }

  @Builder
  manuscriptFilterBar() {
    Column({ space: 8 }) {
      Row({ space: 6 }) {
        ForEach(this.section.metrics, (metric: RoleMetric) => {
          this.miniMetric(metric)
        }, (metric: RoleMetric) => 'manuscript-mini-' + metric.key)
      }
      .width('100%')
      Scroll() {
        Row() {
          ForEach(this.editorCategories(), (category: string) => {
            Text(category)
              .fontSize(12)
              .fontWeight(this.selectedCategory === category ? FontWeight.Bold : FontWeight.Regular)
              .fontColor(this.selectedCategory === category ? '#FFFFFF' : TEXT_SUB)
              .backgroundColor(this.selectedCategory === category ? PRIMARY : '#EEF1F6')
              .border({ width: 1, color: this.selectedCategory === category ? PRIMARY : '#E1E6EE' })
              .padding({ left: 11, right: 11, top: 6, bottom: 6 })
              .borderRadius(10)
              .margin({ right: 7 })
              .onClick(() => {
                this.selectedCategory = category;
              })
          }, (category: string) => 'manuscript-category-' + category)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  importFilterBar() {
    Column({ space: 8 }) {
      Row({ space: 6 }) {
        ForEach(this.section.metrics, (metric: RoleMetric) => {
          this.miniMetric(metric)
        }, (metric: RoleMetric) => 'import-mini-' + metric.key)
      }
      .width('100%')
      Scroll() {
        Row() {
          ForEach(IMPORT_FILTERS, (status: string) => {
            Text(status)
              .fontSize(12)
              .fontWeight(this.selectedImportStatus === status ? FontWeight.Bold : FontWeight.Regular)
              .fontColor(this.selectedImportStatus === status ? '#FFFFFF' : TEXT_SUB)
              .backgroundColor(this.selectedImportStatus === status ? PRIMARY : '#EEF1F6')
              .border({ width: 1, color: this.selectedImportStatus === status ? PRIMARY : '#E1E6EE' })
              .padding({ left: 11, right: 11, top: 6, bottom: 6 })
              .borderRadius(10)
              .margin({ right: 7 })
              .onClick(() => {
                this.selectedImportStatus = status;
              })
          }, (status: string) => 'import-filter-' + status)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  auditFilterBar() {
    Column({ space: 8 }) {
      Row({ space: 5 }) {
        ForEach(this.section.metrics, (metric: RoleMetric) => {
          this.miniMetric(metric)
        }, (metric: RoleMetric) => 'audit-mini-' + metric.key)
      }
      .width('100%')
      Scroll() {
        Row() {
          ForEach(OPERATION_FILTERS, (type: string) => {
            Text(type)
              .fontSize(12)
              .fontWeight(this.selectedOperationType === type ? FontWeight.Bold : FontWeight.Regular)
              .fontColor(this.selectedOperationType === type ? '#FFFFFF' : TEXT_SUB)
              .backgroundColor(this.selectedOperationType === type ? PRIMARY : '#EEF1F6')
              .border({ width: 1, color: this.selectedOperationType === type ? PRIMARY : '#E1E6EE' })
              .padding({ left: 11, right: 11, top: 6, bottom: 6 })
              .borderRadius(10)
              .margin({ right: 7 })
              .onClick(() => {
                this.selectedOperationType = type;
              })
          }, (type: string) => 'operation-filter-' + type)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  reviewMetric(metric: RoleMetric) {
    Column({ space: 3 }) {
      Text(metric.value.toString())
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(metric.color)
      Text(metric.label)
        .fontSize(10)
        .fontColor(TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 9, bottom: 9 })
    .backgroundColor(this.selectedReviewStatus === metric.label ? '#FFF0ED' : '#F7F9FC')
    .borderRadius(10)
    .border({ width: 1, color: this.selectedReviewStatus === metric.label ? PRIMARY : '#E1E6EE' })
    .onClick(() => {
      this.selectedReviewStatus = metric.label;
    })
  }

  @Builder
  reviewFilterBar() {
    Column({ space: 9 }) {
      Row({ space: 6 }) {
        ForEach(this.section.metrics, (metric: RoleMetric) => {
          this.reviewMetric(metric)
        }, (metric: RoleMetric) => 'review-metric-' + metric.key)
      }
      .width('100%')
      Scroll() {
        Row() {
          ForEach(REVIEW_FILTERS, (status: string) => {
            Text(status)
              .fontSize(12)
              .fontWeight(this.selectedReviewStatus === status ? FontWeight.Bold : FontWeight.Regular)
              .fontColor(this.selectedReviewStatus === status ? '#FFFFFF' : TEXT_SUB)
              .backgroundColor(this.selectedReviewStatus === status ? PRIMARY : '#EEF1F6')
              .border({ width: 1, color: this.selectedReviewStatus === status ? PRIMARY : '#E1E6EE' })
              .padding({ left: 11, right: 11, top: 6, bottom: 6 })
              .borderRadius(10)
              .margin({ right: 7 })
              .onClick(() => {
                this.selectedReviewStatus = status;
              })
          }, (status: string) => 'review-filter-' + status)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      Search({ value: this.reviewKeyword, placeholder: '搜索审核记录标题' })
        .width('100%')
        .height(44)
        .textFont({ size: 14 })
        .placeholderColor(TEXT_SUB)
        .backgroundColor('#F3F5F9')
        .borderRadius(12)
        .onChange((value: string) => {
          this.reviewKeyword = value;
        })

      Row() {
        Text('审核记录')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_SUB)
        Blank()
        Text('筛选结果 ' + this.visibleRecords().length.toString() + ' 条')
          .fontSize(11)
          .fontColor(PRIMARY)
      }
      .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: DIVIDER })
  }

  @Builder
  accountCard(account: ManagedAccount) {
    Column({ space: 10 }) {
      Row({ space: 9 }) {
        Column({ space: 3 }) {
          Text(account.realName)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text('@' + account.username)
            .fontSize(11)
            .fontColor(TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(roleDisplay(account.roleCode))
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor('#7C5CE6')
          .backgroundColor('#F2ECFF')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(8)
        Text(account.enabled ? '已启用' : '已停用')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(account.enabled ? '#159957' : '#687386')
          .backgroundColor(account.enabled ? '#E8F7EF' : '#EEF1F5')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(8)
      }
      .width('100%')

      Row({ space: 7 }) {
        Text(account.passwordResetAt.length > 0 ? '密码：已重置为 123456' : '密码：初始密码')
          .fontSize(11)
          .fontColor(account.passwordResetAt.length > 0 ? '#D97706' : TEXT_SUB)
        Blank()
        Text(this.displayTime(account.updatedAt))
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
      }
      .width('100%')

      Row({ space: 7 }) {
        Button(account.enabled ? '停用' : '启用')
          .layoutWeight(1)
          .height(36)
          .fontSize(12)
          .fontColor(account.enabled ? PRIMARY : '#159957')
          .backgroundColor(account.enabled ? PRIMARY_SOFT : '#E8F7EF')
          .borderRadius(9)
          .onClick(() => {
            this.confirmToggleAccount(account);
          })
        Button('重置密码')
          .layoutWeight(1)
          .height(36)
          .fontSize(12)
          .fontColor('#246BFD')
          .backgroundColor('#EAF1FF')
          .borderRadius(9)
          .onClick(() => {
            this.confirmResetPassword(account);
          })
        Button('改角色')
          .layoutWeight(1)
          .height(36)
          .fontSize(12)
          .fontColor('#7C5CE6')
          .backgroundColor('#F2ECFF')
          .borderRadius(9)
          .onClick(() => {
            this.chooseAccountRole(account);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: account.enabled ? DIVIDER : '#C7CED8' })
  }

  @Builder
  accountManageList() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Text('ACCOUNT ADMIN')
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor('#4B6584')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(7)
        Text('账户变更将实时写入管理员操作记录')
          .fontSize(11)
          .fontColor(TEXT_SUB)
      }
      .width('100%')
      ForEach(LocalStore.getManagedAccounts(), (account: ManagedAccount) => {
        this.accountCard(account)
      }, (account: ManagedAccount) => account.username + '-' + account.updatedAt)
    }
    .width('100%')
  }

  @Builder
  auditLogRow(record: RoleRecord) {
    Row({ space: 10 }) {
      Column() {
        Row()
          .width(14)
          .height(14)
          .backgroundColor(record.badgeColor)
          .borderRadius(7)
          .margin({ top: 5 })
        Divider()
          .vertical(true)
          .strokeWidth(2)
          .height(94)
          .color('#DDE3EC')
          .margin({ top: 4 })
      }
      .width(16)
      .alignItems(HorizontalAlign.Center)

      Column({ space: 6 }) {
        Row({ space: 7 }) {
          Text(record.operationType)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(record.badgeColor)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(7)
          Text(this.displayTime(record.time))
            .fontSize(10)
            .fontColor(TEXT_LIGHT)
            .layoutWeight(1)
          if (record.newsId > 0) {
            Text('查看对象  ›').fontSize(10).fontColor(PRIMARY)
          }
        }
        .width('100%')
        Text(record.objectName)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .lineHeight(20)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Text('操作人：' + record.actor)
          .fontSize(11)
          .fontColor(TEXT_SUB)
          .width('100%')
        Text('审计编号：' + record.key)
          .fontSize(9)
          .fontColor(TEXT_LIGHT)
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .padding(12)
      .backgroundColor(SURFACE)
      .borderRadius(12)
      .border({ width: { left: 3, top: 1, right: 1, bottom: 1 }, color: record.badgeColor })
      .onClick(() => {
        this.openRecord(record);
      })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  metricCard(metric: RoleMetric) {
    Column({ space: 5 }) {
      Text(metric.value.toString())
        .fontSize(25)
        .fontWeight(FontWeight.Bold)
        .fontColor(metric.color)
      Text(metric.label)
        .fontSize(11)
        .fontColor(TEXT_SUB)
      Text('查看明细  ›')
        .fontSize(9)
        .fontColor(metric.color)
    }
    .width('31.5%')
    .padding({ top: 12, bottom: 11 })
    .margin({ bottom: 8 })
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: DIVIDER })
    .onClick(() => {
      this.openMetric(metric);
    })
  }

  @Builder
  chartCard(chart: RoleChart) {
    Column({ space: 9 }) {
      Column({ space: 2 }) {
        Text(chart.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .width('100%')
        Text(chart.subtitle)
          .fontSize(10)
          .fontColor(TEXT_SUB)
          .width('100%')
      }
      ForEach(chart.items, (item: RoleChartItem) => {
        Row({ space: 7 }) {
          Text(item.label)
            .fontSize(11)
            .fontColor(TEXT_SUB)
            .width(66)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Stack({ alignContent: Alignment.Start }) {
            Row().width('100%').height(9).backgroundColor('#EDF0F5').borderRadius(5)
            Row().width(this.chartWidth(chart, item.value)).height(9).backgroundColor(item.color).borderRadius(5)
          }
          .layoutWeight(1)
          .height(9)
          Text(item.value.toString())
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(item.color)
            .width(30)
            .textAlign(TextAlign.End)
        }
        .width('100%')
      }, (item: RoleChartItem) => chart.key + '-' + item.label)
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(15)
    .border({ width: 1, color: DIVIDER })
  }

  @Builder
  researchTable(table: RoleTable) {
    Column({ space: 8 }) {
      Text(table.title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(TEXT_MAIN)
        .width('100%')
      Row() {
        ForEach(table.columns, (column: string, index: number) => {
          Text(column)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_SUB)
            .width(index === 0 ? '40%' : '20%')
            .textAlign(index === 0 ? TextAlign.Start : TextAlign.Center)
        }, (column: string) => table.title + '-col-' + column)
      }
      .width('100%')
      .padding({ top: 7, bottom: 7 })
      Divider().color(DIVIDER)
      ForEach(table.rows, (row: RoleTableRow) => {
        Row() {
          ForEach(row.cells, (cell: string, index: number) => {
            Text(cell)
              .fontSize(10)
              .fontColor(index === 0 ? TEXT_MAIN : TEXT_SUB)
              .fontWeight(index === 0 ? FontWeight.Medium : FontWeight.Regular)
              .width(index === 0 ? '40%' : '20%')
              .maxLines(index === 0 ? 2 : 1)
              .textAlign(index === 0 ? TextAlign.Start : TextAlign.Center)
          }, (cell: string, index: number) => row.key + '-cell-' + index.toString())
        }
        .width('100%')
        .padding({ top: 7, bottom: 7 })
        .border({ width: { bottom: 1 }, color: '#EEF1F5' })
      }, (row: RoleTableRow) => row.key)
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(15)
    .border({ width: 1, color: DIVIDER })
  }

  @Builder
  recordContent(record: RoleRecord) {
    Column({ space: 7 }) {
      Row({ space: 7 }) {
        if (record.pinned) {
          Text('♥').fontSize(15).fontColor(PRIMARY)
        }
        Text(record.title)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .lineHeight(21)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(record.badge)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(record.badgeColor)
          .backgroundColor(record.badge === '重点关注' || record.badge === '已驳回' ? PRIMARY_SOFT : '#F0F3F8')
          .padding({ left: 7, right: 7, top: 4, bottom: 4 })
          .borderRadius(8)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      if (record.operationType.length > 0) {
        Text('操作人：' + record.actor)
          .fontSize(12).fontColor(TEXT_SUB).width('100%')
        Text('操作类型：' + record.operationType + ' · 操作对象：' + record.objectName)
          .fontSize(12).fontColor(TEXT_SUB).lineHeight(18).width('100%')
      } else {
        Text(record.subtitle)
          .fontSize(12)
          .fontColor(TEXT_SUB)
          .lineHeight(18)
          .width('100%')
      }
      Row() {
        Text(this.displayTime(record.time))
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
        Blank()
        if (record.newsId > 0 || record.eventId > 0) {
          Text(record.newsId > 0 ? '查看新闻  ›' : '查看事件  ›')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(PRIMARY)
        }
      }
      .width('100%')
    }
    .width('100%')
    .onClick(() => {
      this.openRecord(record);
    })
  }

  @Builder
  recordCard(record: RoleRecord) {
    Column({ space: 10 }) {
      this.recordContent(record)
      if (this.roleCode === 'REVIEWER' && this.section.key === 'pending') {
        Row({ space: 9 }) {
          Button('通过')
            .layoutWeight(1)
            .height(38)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#159957')
            .borderRadius(10)
            .onClick(() => {
              this.confirmApprove(record);
            })
          Button('驳回并填写理由')
            .layoutWeight(1)
            .height(38)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(PRIMARY)
            .backgroundColor(PRIMARY_SOFT)
            .borderRadius(10)
            .onClick(() => {
              this.openReject(record);
            })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: record.pinned ? '#F2C6BF' : DIVIDER })
  }

  build() {
    Column() {
      PageHeader({
        title: this.pageTitle,
        subtitle: this.roleData.heading,
        badgeText: this.visibleRecords().length.toString() + ' 条',
        badgeColor: PRIMARY,
        badgeBackground: PRIMARY_SOFT,
        onBack: (): void => {
          this.handleBack();
        }
      })

      if (this.loading) {
        Progress({ value: 55, total: 100, type: ProgressType.Linear })
          .width('100%').height(2).color(PRIMARY)
      }

      Scroll() {
        Column({ space: 12 }) {
          Column({ space: 4 }) {
            Text(this.section.title).fontSize(20).fontWeight(FontWeight.Bold).fontColor(TEXT_MAIN).width('100%')
            Text(this.section.subtitle).fontSize(12).fontColor(TEXT_SUB).lineHeight(19).width('100%')
          }
          .width('100%')

          if (this.section.kind === 'editor-manuscripts') {
            this.manuscriptFilterBar()
          } else if (this.section.kind === 'editor-imports') {
            this.importFilterBar()
          } else if (this.section.kind === 'account-manage') {
            this.accountManageList()
          } else if (this.section.kind === 'audit-log') {
            Row({ space: 7 }) {
              Text('AUDIT LOG')
                .fontSize(10)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .backgroundColor('#4B6584')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(7)
              Text('管理员审计日志 · 按时间与操作类型记录')
                .fontSize(11)
                .fontColor(TEXT_SUB)
            }
            .width('100%')
            .padding({ top: 2 })
            this.auditFilterBar()
          }
          if (this.roleCode === 'REVIEWER' && this.section.key === 'records') {
            this.reviewFilterBar()
          }

          if (this.section.kind === 'stats') {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              ForEach(this.section.metrics, (metric: RoleMetric) => {
                this.metricCard(metric)
              }, (metric: RoleMetric) => metric.key)
            }
            .width('100%')
            if (this.section.charts !== undefined) {
              ForEach(this.section.charts, (chart: RoleChart) => {
                this.chartCard(chart)
              }, (chart: RoleChart) => chart.key)
            }
            if (this.section.table !== undefined) {
              this.researchTable(this.section.table)
            }
            Text('统计明细记录 · ' + this.section.records.length.toString() + ' 条')
              .fontSize(13).fontWeight(FontWeight.Bold).fontColor(TEXT_MAIN).width('100%').padding({ top: 5 })
          }

          if (this.visibleRecords().length === 0) {
            Column({ space: 10 }) {
              Text('暂无记录').fontSize(19).fontWeight(FontWeight.Bold).fontColor(TEXT_MAIN)
              Text(this.section.kind === 'editor-manuscripts' || this.section.kind === 'editor-imports' ||
                this.section.kind === 'audit-log' || (this.roleCode === 'REVIEWER' && this.section.key === 'records') ?
                '当前筛选条件下没有记录，请切换标签或搜索词。' : this.section.emptyText)
                .fontSize(13).fontColor(TEXT_SUB).lineHeight(20)
                .textAlign(TextAlign.Center).width('82%')
            }
            .width('100%').padding({ top: 65, bottom: 65 })
          } else if (this.section.kind === 'audit-log') {
            ForEach(this.visibleRecords(), (record: RoleRecord) => {
              this.auditLogRow(record)
            }, (record: RoleRecord) => 'audit-' + record.key)
          } else {
            ForEach(this.visibleRecords(), (record: RoleRecord) => {
              this.recordCard(record)
            }, (record: RoleRecord) => this.section.key + '-' + record.key)
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14, bottom: 24 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
