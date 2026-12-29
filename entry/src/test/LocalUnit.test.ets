import { describe, it, expect } from '@ohos/hypium';
import { AiReply, EventItem, NewsItem, User } from '../main/ets/models/Models';
import { MOCK_CATEGORIES, MOCK_EVENTS, MOCK_NEWS } from '../main/ets/testdata/MockData';
import {
  DEMO_ACCOUNTS,
  eventStatusColor,
  eventStatusLabel,
  filterEvents,
  filterNews,
  findDemoUser,
  heatScore,
  localAiAnswer,
  removeSelectedIds,
  roleName,
  toggleSelectedId,
  validateLoginInput
} from '../main/ets/utils/AppLogic';
import { hasAiStreamDone, parseAiStream } from '../main/ets/utils/AiStreamParser';
import {
  buildDashboard,
  DashboardAnalytics,
  StatusAnalytics
} from '../main/ets/utils/Analytics';
import { applyEventImageFix, applyNewsImageFix, NEWS_IMAGE_FIXES } from '../main/ets/utils/ImageAudit';
import { buildRoleCenter, findRoleSection, RoleCenterData, RoleSection } from '../main/ets/utils/RoleCenter';

export default function localUnitTest() {
  describe('新闻事件通核心逻辑', () => {
    it('空账号校验', 0, () => {
      expect(validateLoginInput('', '123456')).assertEqual('请输入账号');
    });

    it('空密码校验', 0, () => {
      expect(validateLoginInput('user', '')).assertEqual('请输入密码');
    });

    it('账号密码同时为空提示', 0, () => {
      expect(validateLoginInput('', '')).assertEqual('请输入账号和密码');
    });

    it('错误密码不可匹配演示账号', 0, () => {
      expect(findDemoUser('user', '000000')).assertUndefined();
    });

    it('普通用户正确登录', 0, () => {
      const user: User | undefined = findDemoUser('user', '123456');
      expect(user !== undefined).assertTrue();
      expect(user?.roleCode).assertEqual('USER');
      expect(user?.realName).assertEqual('普通用户');
    });

    it('五种演示角色均可登录', 0, () => {
      expect(DEMO_ACCOUNTS.length).assertEqual(5);
      const roles: string[] = DEMO_ACCOUNTS.map((item: User) => item.roleCode);
      expect(roles).assertContain('USER');
      expect(roles).assertContain('EDITOR');
      expect(roles).assertContain('REVIEWER');
      expect(roles).assertContain('ADMIN');
      expect(roles).assertContain('ANALYST');
      expect(roleName('ADMIN')).assertEqual('管理员');
      expect(roleName('ANALYST')).assertEqual('研判');
    });

    it('模拟新闻不少于20条且标题唯一', 0, () => {
      expect(MOCK_NEWS.length >= 20).assertTrue();
      const titles: string[] = MOCK_NEWS.map((item: NewsItem) => item.title);
      const uniqueTitles: string[] = Array.from(new Set(titles));
      expect(uniqueTitles.length).assertEqual(titles.length);
    });

    it('新闻模型字段完整且封面可区分', 0, () => {
      MOCK_NEWS.forEach((item: NewsItem) => {
        expect(item.title.length > 0).assertTrue();
        expect(item.content.length > 0).assertTrue();
        expect(item.coverImage.length > 0).assertTrue();
        expect(item.contentImage.length > 0).assertTrue();
        expect(item.sourceName.length > 0).assertTrue();
      });
    });

    it('搜索按标题来源与摘要真实过滤', 0, () => {
      const result: NewsItem[] = filterNews(MOCK_NEWS, '新能源', 0);
      expect(result.length > 0).assertTrue();
      result.forEach((item: NewsItem) => {
        const text: string = item.title + item.summary + item.categoryName + item.sourceName;
        expect(text.indexOf('新能源') >= 0).assertTrue();
      });
      expect(filterNews(MOCK_NEWS, '不存在的测试关键词XYZ', 0).length).assertEqual(0);
    });

    it('分类过滤只保留目标分类', 0, () => {
      const economy: NewsItem[] = filterNews(MOCK_NEWS, '', 4);
      expect(economy.length > 0).assertTrue();
      economy.forEach((item: NewsItem) => {
        expect(item.categoryId).assertEqual(4);
        expect(item.categoryName).assertEqual('经济');
      });
    });

    it('分类页签覆盖九分类加新闻资讯', 0, () => {
      expect(MOCK_CATEGORIES.length).assertEqual(10);
      expect(MOCK_CATEGORIES[0].categoryName).assertEqual('新闻资讯');
      const names: string[] = MOCK_CATEGORIES.map((item) => item.categoryName);
      ['时政', '外交', '国际', '经济', '科技', '社会', '文化', '体育', '生态'].forEach((name: string) => {
        expect(names).assertContain(name);
      });
    });

    it('事件数量与状态筛选正确', 0, () => {
      expect(MOCK_EVENTS.length >= 8).assertTrue();
      const tracking: EventItem[] = filterEvents(MOCK_EVENTS, 'tracking');
      expect(tracking.length > 0).assertTrue();
      tracking.forEach((item: EventItem) => {
        expect(item.status).assertEqual('tracking');
      });
      expect(filterEvents(MOCK_EVENTS, 'all').length).assertEqual(MOCK_EVENTS.length);
      expect(filterEvents(MOCK_EVENTS, 'paused').length > 0).assertTrue();
    });

    it('事件状态标签与颜色互不混淆', 0, () => {
      expect(eventStatusLabel('tracking')).assertEqual('追踪中');
      expect(eventStatusLabel('phase_completed')).assertEqual('阶段性完成');
      expect(eventStatusLabel('ended')).assertEqual('已结束');
      expect(eventStatusLabel('paused')).assertEqual('暂停追踪');
      const colors: string[] = ['tracking', 'phase_completed', 'ended', 'paused'].map((status: string) =>
        eventStatusColor(status));
      expect(Array.from(new Set(colors)).length).assertEqual(4);
    });

    it('离线AI回答包含本地标记和可点击来源', 0, () => {
      const reply: AiReply = localAiAnswer('最近有哪些新能源相关新闻？', MOCK_NEWS);
      expect(reply.offline).assertTrue();
      expect(reply.mode).assertEqual('LOCAL_FALLBACK');
      expect(reply.answer.indexOf('本地测试数据') >= 0).assertTrue();
      expect(reply.citations.length > 0).assertTrue();
      expect(reply.citations[0].id > 0).assertTrue();
    });

    it('热度排行按综合热度降序', 0, () => {
      const sorted: NewsItem[] = MOCK_NEWS.slice().sort((left: NewsItem, right: NewsItem) =>
        heatScore(right) - heatScore(left));
      expect(heatScore(sorted[0]) >= heatScore(sorted[1])).assertTrue();
      expect(heatScore(sorted[1]) >= heatScore(sorted[2])).assertTrue();
      expect(heatScore(sorted[0]) > 0).assertTrue();
    });

    it('观看历史勾选支持逐项切换', 0, () => {
      const selected: number[] = toggleSelectedId([], 82);
      expect(selected).assertContain(82);
      let next: number[] = toggleSelectedId(selected, 70);
      expect(next).assertContain(70);
      next = toggleSelectedId(next, 82);
      expect(next.indexOf(82)).assertEqual(-1);
      expect(next).assertContain(70);
    });

    it('观看历史只删除已勾选记录', 0, () => {
      const remaining: number[] = removeSelectedIds([82, 70, 64, 86], [70, 86]);
      expect(remaining.length).assertEqual(2);
      expect(remaining).assertContain(82);
      expect(remaining).assertContain(64);
      expect(remaining.indexOf(70)).assertEqual(-1);
      expect(remaining.indexOf(86)).assertEqual(-1);
    });

    it('AI流式响应解析出回答与引用来源', 0, () => {
      const raw: string = 'event:meta\n' +
        'data:{"sessionId":12,"messageId":31,"mode":"MODEL","model":"qwen-plus",' +
        '"citations":[{"id":82,"title":"非洲光带","summary":"光伏援助","coverImage":"/a.webp",' +
        '"sourceName":"经济日报","publishTime":"2026-10-15 09:15"}]}\n\n' +
        'event:delta\ndata:{"delta":"算力枢纽"}\n\n' +
        'event:delta\ndata:{"delta":"最新进展如下。"}\n\n' +
        'event:done\ndata:{"done":true}\n';
      const reply = parseAiStream(raw, '算力枢纽有什么最新进展？');
      expect(reply.answer).assertEqual('算力枢纽最新进展如下。');
      expect(reply.sessionId).assertEqual(12);
      expect(reply.messageId).assertEqual(31);
      expect(reply.citations.length).assertEqual(1);
      expect(reply.citations[0].id).assertEqual(82);
      expect(reply.offline).assertFalse();
    });

    it('AI流式完成事件可提前结束等待', 0, () => {
      expect(hasAiStreamDone('event:delta\ndata:{"delta":"处理中"}\n')).assertFalse();
      expect(hasAiStreamDone('event:done\ndata:{"done":true}\n')).assertTrue();
    });

    it('数据页分类占比与新闻总数一致', 0, () => {
      const dashboard: DashboardAnalytics = buildDashboard(MOCK_NEWS, MOCK_EVENTS, MOCK_CATEGORIES);
      expect(dashboard.totalNews).assertEqual(MOCK_NEWS.length);
      expect(dashboard.categories.length).assertEqual(10);
      expect(dashboard.categories[0].name).assertEqual('新闻资讯');
      expect(dashboard.categories[0].count).assertEqual(MOCK_NEWS.length);
      let nineCategoryTotal: number = 0;
      for (let index: number = 1; index < dashboard.categories.length; index++) {
        nineCategoryTotal += dashboard.categories[index].count;
      }
      expect(nineCategoryTotal).assertEqual(MOCK_NEWS.length);
    });

    it('数据页事件状态统计覆盖四态且总数一致', 0, () => {
      const dashboard: DashboardAnalytics = buildDashboard(MOCK_NEWS, MOCK_EVENTS, MOCK_CATEGORIES);
      expect(dashboard.statuses.length).assertEqual(4);
      let statusTotal: number = 0;
      dashboard.statuses.forEach((item: StatusAnalytics) => {
        statusTotal += item.count;
      });
      expect(statusTotal).assertEqual(MOCK_EVENTS.length);
      expect(dashboard.statuses[0].label).assertEqual('追踪中');
      expect(dashboard.statuses[3].label).assertEqual('暂停追踪');
    });

    it('数据页Top10降序且中国国际数量守恒', 0, () => {
      const dashboard: DashboardAnalytics = buildDashboard(MOCK_NEWS, MOCK_EVENTS, MOCK_CATEGORIES);
      expect(dashboard.topNews.length).assertEqual(10);
      expect(heatScore(dashboard.topNews[0]) >= heatScore(dashboard.topNews[1])).assertTrue();
      expect(dashboard.topNews[9].id > 0).assertTrue();
      expect(dashboard.region.chinaCount + dashboard.region.internationalCount).assertEqual(MOCK_NEWS.length);
      expect(Number.parseFloat(dashboard.region.chinaPercentText) +
        Number.parseFloat(dashboard.region.internationalPercentText) > 99.8).assertTrue();
    });

    it('全量图片修订后新闻封面正文与事件图均不重复', 0, () => {
      expect(NEWS_IMAGE_FIXES.length).assertEqual(5);
      expect(MOCK_NEWS.length).assertEqual(82);
      expect(MOCK_EVENTS.length).assertEqual(25);
      const news: NewsItem[] = MOCK_NEWS.map((item: NewsItem) => applyNewsImageFix(item));
      const events: EventItem[] = MOCK_EVENTS.map((item: EventItem) => applyEventImageFix(item));
      const covers: string[] = news.map((item: NewsItem) => item.coverImage);
      const content: string[] = news.map((item: NewsItem) => item.contentImage);
      const eventImages: string[] = events.map((item: EventItem) => item.coverImage);
      expect(Array.from(new Set(covers)).length).assertEqual(news.length);
      expect(Array.from(new Set(content)).length).assertEqual(news.length);
      expect(Array.from(new Set(eventImages)).length).assertEqual(events.length);
      expect(news.find((item: NewsItem) => item.id === 42)?.coverImage).assertEqual('/images/demo/news-194.webp');
      expect(news.find((item: NewsItem) => item.id === 89)?.coverImage).assertEqual('/images/demo/news-063.webp');
      expect(news.find((item: NewsItem) => item.id === 63)?.coverImage).assertEqual('/images/demo/news-145.webp');
      expect(news.find((item: NewsItem) => item.id === 21)?.coverImage).assertEqual('/images/demo/news-057.webp');
    });

    it('普通用户个人中心包含历史关注收藏与推荐', 0, () => {
      const data: RoleCenterData = buildRoleCenter('USER', MOCK_NEWS, MOCK_EVENTS, [82, 70], [87]);
      expect(data.sections.map((item: RoleSection) => item.key).join(',')).assertEqual('history,follows,favorites,recommendations');
      expect(findRoleSection(data, 'history')?.records.length).assertEqual(2);
      expect(findRoleSection(data, 'favorites')?.records.length).assertEqual(1);
      expect((findRoleSection(data, 'follows')?.records.length ?? 0) > 0).assertTrue();
      expect(findRoleSection(data, 'recommendations')?.records.length).assertEqual(8);
    });

    it('编辑稿件导入与采编统计口径一致', 0, () => {
      const data: RoleCenterData = buildRoleCenter('EDITOR', MOCK_NEWS, MOCK_EVENTS, [], []);
      const manuscripts: RoleSection | undefined = findRoleSection(data, 'manuscripts');
      const imports: RoleSection | undefined = findRoleSection(data, 'imports');
      const stats: RoleSection | undefined = findRoleSection(data, 'stats');
      expect(manuscripts?.records.length).assertEqual(MOCK_NEWS.length);
      expect(imports?.records.length).assertEqual(12);
      expect(stats?.metrics[0].value).assertEqual(manuscripts?.records.length);
      expect(stats?.metrics[1].value).assertEqual(MOCK_NEWS.length);
      expect(stats?.metrics[2].value).assertEqual(MOCK_NEWS.length);
    });

    it('审核待办记录与统计覆盖全部稿件', 0, () => {
      const data: RoleCenterData = buildRoleCenter('REVIEWER', MOCK_NEWS, MOCK_EVENTS, [], []);
      const pending: RoleSection | undefined = findRoleSection(data, 'pending');
      const records: RoleSection | undefined = findRoleSection(data, 'records');
      const stats: RoleSection | undefined = findRoleSection(data, 'stats');
      expect(pending?.records.length).assertEqual(2);
      expect(records?.records.length).assertEqual(80);
      expect((pending?.records.length ?? 0) + (records?.records.length ?? 0)).assertEqual(MOCK_NEWS.length);
      expect(stats?.metrics[2].value).assertEqual(MOCK_NEWS.length);
    });

    it('研判关注以红心置顶且统计真实事件数', 0, () => {
      const data: RoleCenterData = buildRoleCenter('ANALYST', MOCK_NEWS, MOCK_EVENTS, [], []);
      const follows: RoleSection | undefined = findRoleSection(data, 'follows');
      const stats: RoleSection | undefined = findRoleSection(data, 'stats');
      expect((follows?.records.length ?? 0) > 0).assertTrue();
      let outsidePinnedBlock = false;
      let pinnedCount = 0;
      follows?.records.forEach((record) => {
        if (record.pinned) {
          expect(outsidePinnedBlock).assertFalse();
          expect(record.badge).assertEqual('重点关注');
          pinnedCount++;
        } else {
          outsidePinnedBlock = true;
          expect(record.badge).assertEqual('持续观察');
        }
      });
      expect(pinnedCount > 0).assertTrue();
      expect(outsidePinnedBlock).assertTrue();
      expect(stats?.metrics[1].value).assertEqual(11);
      expect(stats?.metrics[2].value).assertEqual(15);
    });

    it('管理员只有概览与操作记录且无收藏推荐', 0, () => {
      const data: RoleCenterData = buildRoleCenter('ADMIN', MOCK_NEWS, MOCK_EVENTS, [82], [87]);
      expect(data.sections.map((item: RoleSection) => item.key).join(',')).assertEqual('overview,operations');
      expect(findRoleSection(data, 'favorites')).assertUndefined();
      expect(findRoleSection(data, 'recommendations')).assertUndefined();
      const overview: RoleSection | undefined = findRoleSection(data, 'overview');
      const operations: RoleSection | undefined = findRoleSection(data, 'operations');
      expect(operations?.records.length).assertEqual(10);
      expect(overview?.metrics[0].value).assertEqual(MOCK_NEWS.length);
      expect(overview?.metrics[1].value).assertEqual(MOCK_EVENTS.length);
      expect(overview?.metrics[3].value).assertEqual(operations?.records.length);
      expect(overview?.metrics[4].value).assertEqual(5);
    });
  });
}
