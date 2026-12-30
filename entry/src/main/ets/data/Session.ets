import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const DEFAULT_BASE_URL: string = 'https://rss.konghaomin.cn';

export class Session {
  private static store: preferences.Preferences | null = null;

  static init(context: common.Context): void {
    if (Session.store === null) {
      Session.store = preferences.getPreferencesSync(context, { name: 'neorss_session' });
    }
  }

  private static ensure(): preferences.Preferences {
    if (Session.store === null) {
      throw new Error('Session 未初始化');
    }
    return Session.store;
  }

  static normalizeBaseUrl(raw: string): string {
    const trimmed: string = raw.trim().replace(/\/+$/, '');
    if (trimmed.length === 0) {
      return DEFAULT_BASE_URL;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://' + trimmed;
  }

  static getBaseUrl(): string {
    const value: preferences.ValueType = Session.ensure().getSync('base_url', DEFAULT_BASE_URL);
    return typeof value === 'string' ? value : DEFAULT_BASE_URL;
  }

  static setBaseUrl(url: string): void {
    Session.ensure().putSync('base_url', Session.normalizeBaseUrl(url));
    Session.ensure().flushSync();
  }

  static getToken(): string {
    const value: preferences.ValueType = Session.ensure().getSync('token', '');
    return typeof value === 'string' ? value : '';
  }

  static setToken(token: string): void {
    Session.ensure().putSync('token', token);
    Session.ensure().flushSync();
  }

  static getThemeMode(): string {
    const value: preferences.ValueType = Session.ensure().getSync('theme', 'system');
    return typeof value === 'string' ? value : 'system';
  }

  static setThemeMode(mode: string): void {
    Session.ensure().putSync('theme', mode);
    Session.ensure().flushSync();
  }

  static getPushEnabled(): boolean {
    const value: preferences.ValueType = Session.ensure().getSync('push_enabled', true);
    return typeof value === 'boolean' ? value : true;
  }

  static setPushEnabled(enabled: boolean): void {
    Session.ensure().putSync('push_enabled', enabled);
    Session.ensure().flushSync();
  }

  static getStoredToken(provider: string): string {
    const value: preferences.ValueType = Session.ensure().getSync('push_token_' + provider, '');
    return typeof value === 'string' ? value : '';
  }

  static setStoredToken(provider: string, token: string): void {
    Session.ensure().putSync('push_token_' + provider, token);
    Session.ensure().flushSync();
  }

  static clearStoredToken(provider: string): void {
    Session.ensure().deleteSync('push_token_' + provider);
    Session.ensure().flushSync();
  }

  static getUserName(): string {
    const value: preferences.ValueType = Session.ensure().getSync('user_name', '');
    return typeof value === 'string' ? value : '';
  }

  static setUserName(name: string): void {
    Session.ensure().putSync('user_name', name);
    Session.ensure().flushSync();
  }

  static getUserId(): string {
    const value: preferences.ValueType = Session.ensure().getSync('user_id', '');
    return typeof value === 'string' ? value : '';
  }

  static setUserId(id: string): void {
    Session.ensure().putSync('user_id', id);
    Session.ensure().flushSync();
  }

  static isAdmin(): boolean {
    const value: preferences.ValueType = Session.ensure().getSync('user_admin', false);
    return typeof value === 'boolean' ? value : false;
  }

  static setAdmin(admin: boolean): void {
    Session.ensure().putSync('user_admin', admin);
    Session.ensure().flushSync();
  }

  static clearAuth(): void {
    Session.ensure().deleteSync('token');
    Session.ensure().deleteSync('user_name');
    Session.ensure().deleteSync('user_id');
    Session.ensure().deleteSync('user_admin');
    Session.ensure().flushSync();
  }
}
