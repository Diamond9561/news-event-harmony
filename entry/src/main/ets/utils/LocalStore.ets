import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { ReviewDecision } from '../models/Models';
import { Logger } from './Logger';

export class LocalStore {
  private static store: relationalStore.RdbStore | undefined = undefined;
  private static favoriteIds: number[] = [];
  private static historyIds: number[] = [];
  private static reviewDecisions: ReviewDecision[] = [];

  static async init(context: common.Context): Promise<void> {
    try {
      const config: relationalStore.StoreConfig = {
        name: 'news_event_local.db',
        securityLevel: relationalStore.SecurityLevel.S1
      };
      LocalStore.store = await relationalStore.getRdbStore(context, config);
      await LocalStore.store.executeSql(
        'CREATE TABLE IF NOT EXISTS favorite_news (news_id INTEGER PRIMARY KEY, created_at INTEGER NOT NULL)');
      await LocalStore.store.executeSql(
        'CREATE TABLE IF NOT EXISTS history_news (news_id INTEGER PRIMARY KEY, viewed_at INTEGER NOT NULL)');
      await LocalStore.store.executeSql(
        'CREATE TABLE IF NOT EXISTS review_decisions (news_id INTEGER PRIMARY KEY, decision TEXT NOT NULL, reason TEXT NOT NULL, decided_at INTEGER NOT NULL)');
      await LocalStore.loadMemory();
      Logger.info('LocalStore initialized');
    } catch (error) {
      Logger.error('LocalStore init failed: ' + JSON.stringify(error));
    }
  }

  private static async loadMemory(): Promise<void> {
    if (LocalStore.store === undefined) {
      return;
    }
    const favorites: number[] = [];
    let result = await LocalStore.store.querySql(
      'SELECT news_id FROM favorite_news ORDER BY created_at DESC');
    while (result.goToNextRow()) {
      favorites.push(result.getLong(result.getColumnIndex('news_id')));
    }
    result.close();
    LocalStore.favoriteIds = favorites;

    const history: number[] = [];
    result = await LocalStore.store.querySql('SELECT news_id FROM history_news ORDER BY viewed_at DESC');
    while (result.goToNextRow()) {
      history.push(result.getLong(result.getColumnIndex('news_id')));
    }
    result.close();
    LocalStore.historyIds = history;

    const decisions: ReviewDecision[] = [];
    result = await LocalStore.store.querySql(
      'SELECT news_id, decision, reason, decided_at FROM review_decisions ORDER BY decided_at DESC');
    while (result.goToNextRow()) {
      decisions.push({
        newsId: result.getLong(result.getColumnIndex('news_id')),
        decision: result.getString(result.getColumnIndex('decision')),
        reason: result.getString(result.getColumnIndex('reason')),
        decidedAt: result.getLong(result.getColumnIndex('decided_at'))
      });
    }
    result.close();
    LocalStore.reviewDecisions = decisions;
  }

  static isFavorite(newsId: number): boolean {
    return LocalStore.favoriteIds.indexOf(newsId) >= 0;
  }

  static async toggleFavorite(newsId: number): Promise<boolean> {
    const index: number = LocalStore.favoriteIds.indexOf(newsId);
    let favorite: boolean = false;
    if (index >= 0) {
      LocalStore.favoriteIds.splice(index, 1);
      if (LocalStore.store !== undefined) {
        try {
          await LocalStore.store.executeSql('DELETE FROM favorite_news WHERE news_id = ?', [newsId]);
        } catch (error) {
          Logger.error('remove favorite failed: ' + JSON.stringify(error));
        }
      }
    } else {
      LocalStore.favoriteIds.unshift(newsId);
      favorite = true;
      if (LocalStore.store !== undefined) {
        try {
          await LocalStore.store.executeSql(
            'INSERT OR REPLACE INTO favorite_news (news_id, created_at) VALUES (?, ?)', [newsId, Date.now()]);
        } catch (error) {
          Logger.error('insert favorite failed: ' + JSON.stringify(error));
        }
      }
    }
    AppStorage.setOrCreate('favorites-revision', Date.now());
    return favorite;
  }

  static getFavoriteIds(): number[] {
    return LocalStore.favoriteIds.slice();
  }

  static getHistoryIds(): number[] {
    return LocalStore.historyIds.slice();
  }

  static async addHistory(newsId: number): Promise<void> {
    const index: number = LocalStore.historyIds.indexOf(newsId);
    if (index >= 0) {
      LocalStore.historyIds.splice(index, 1);
    }
    LocalStore.historyIds.unshift(newsId);
    if (LocalStore.historyIds.length > 80) {
      LocalStore.historyIds.splice(80);
    }
    if (LocalStore.store !== undefined) {
      try {
        await LocalStore.store.executeSql(
          'INSERT OR REPLACE INTO history_news (news_id, viewed_at) VALUES (?, ?)', [newsId, Date.now()]);
      } catch (error) {
        Logger.error('insert history failed: ' + JSON.stringify(error));
      }
    }
    AppStorage.setOrCreate('history-revision', Date.now());
  }

  static async removeHistory(ids: number[]): Promise<boolean> {
    if (ids.length === 0) {
      return true;
    }
    if (LocalStore.store !== undefined) {
      try {
        for (let index: number = 0; index < ids.length; index++) {
          await LocalStore.store.executeSql('DELETE FROM history_news WHERE news_id = ?', [ids[index]]);
        }
      } catch (error) {
        Logger.error('remove history failed: ' + JSON.stringify(error));
        return false;
      }
    }
    LocalStore.historyIds = LocalStore.historyIds.filter((id: number) => ids.indexOf(id) < 0);
    AppStorage.setOrCreate('history-revision', Date.now());
    return true;
  }

  static async clearHistory(): Promise<void> {
    await LocalStore.removeHistory(LocalStore.historyIds.slice());
  }

  static getReviewDecisions(): ReviewDecision[] {
    const copy: ReviewDecision[] = [];
    for (let index: number = 0; index < LocalStore.reviewDecisions.length; index++) {
      const item: ReviewDecision = LocalStore.reviewDecisions[index];
      copy.push({ newsId: item.newsId, decision: item.decision, reason: item.reason, decidedAt: item.decidedAt });
    }
    return copy;
  }

  static async saveReviewDecision(newsId: number, decision: string, reason: string): Promise<boolean> {
    const decidedAt: number = Date.now();
    if (LocalStore.store !== undefined) {
      try {
        await LocalStore.store.executeSql(
          'INSERT OR REPLACE INTO review_decisions (news_id, decision, reason, decided_at) VALUES (?, ?, ?, ?)',
          [newsId, decision, reason, decidedAt]);
      } catch (error) {
        Logger.error('save review decision failed: ' + JSON.stringify(error));
        return false;
      }
    }
    const existing: ReviewDecision | undefined = LocalStore.reviewDecisions.find((item: ReviewDecision) =>
      item.newsId === newsId);
    if (existing !== undefined) {
      existing.decision = decision;
      existing.reason = reason;
      existing.decidedAt = decidedAt;
    } else {
      LocalStore.reviewDecisions.push({ newsId: newsId, decision: decision, reason: reason, decidedAt: decidedAt });
    }
    AppStorage.setOrCreate('role-revision', decidedAt);
    return true;
  }
}
