import { ManagedAccount } from '../models/Models';
import { roleName } from './AppLogic';

function twoDigits(value: number): string {
  return value < 10 ? '0' + value.toString() : value.toString();
}

export function currentTimeText(): string {
  const now: Date = new Date();
  return now.getFullYear().toString() + '-' + twoDigits(now.getMonth() + 1) + '-' + twoDigits(now.getDate()) +
    ' ' + twoDigits(now.getHours()) + ':' + twoDigits(now.getMinutes()) + ':' + twoDigits(now.getSeconds());
}

export function defaultManagedAccounts(): ManagedAccount[] {
  return [
    { username: 'admin', realName: '系统管理员', roleCode: 'ADMIN', enabled: true, passwordResetAt: '', updatedAt: '2026-12-29 09:00:00' },
    { username: 'editor', realName: '新闻编辑', roleCode: 'EDITOR', enabled: true, passwordResetAt: '', updatedAt: '2026-12-29 09:00:00' },
    { username: 'reviewer', realName: '审核编辑', roleCode: 'REVIEWER', enabled: true, passwordResetAt: '', updatedAt: '2026-12-29 09:00:00' },
    { username: 'analyst', realName: '研判分析员', roleCode: 'ANALYST', enabled: true, passwordResetAt: '', updatedAt: '2026-12-29 09:00:00' },
    { username: 'user', realName: '普通用户', roleCode: 'USER', enabled: true, passwordResetAt: '', updatedAt: '2026-12-29 09:00:00' }
  ];
}

export function copyManagedAccounts(source: ManagedAccount[]): ManagedAccount[] {
  const copy: ManagedAccount[] = [];
  for (let index: number = 0; index < source.length; index++) {
    const item: ManagedAccount = source[index];
    copy.push({
      username: item.username,
      realName: item.realName,
      roleCode: item.roleCode,
      enabled: item.enabled,
      passwordResetAt: item.passwordResetAt,
      updatedAt: item.updatedAt
    });
  }
  return copy;
}

export function roleDisplay(roleCode: string): string {
  return roleName(roleCode);
}

export function roleCodeFromLabel(label: string): string {
  if (label === '管理员') {
    return 'ADMIN';
  }
  if (label === '编辑') {
    return 'EDITOR';
  }
  if (label === '审核') {
    return 'REVIEWER';
  }
  if (label === '研判') {
    return 'ANALYST';
  }
  return 'USER';
}
