import { pushService } from '@kit.PushKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Repository } from '../data/Repository';
import { Session } from '../data/Session';

const DOMAIN = 0x0000;
const TAG = 'NeoRss';

export interface PushProviderStatus {
  provider: string;
  label: string;
  configured: boolean;
  registered: boolean;
  detail: string;
}

export class PushManager {
  static async getHmsToken(): Promise<string> {
    try {
      const token: string = await pushService.getToken();
      return token !== undefined && token.length > 0 ? token : '';
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'PushKit getToken failed: %{public}s', JSON.stringify(err));
      return '';
    }
  }

  static getDebugToken(): string {
    let token: string = Session.getStoredToken('debug_raw');
    if (token.length === 0) {
      token = `harmony-debug-${deviceInfo.productModel}-${Date.now()}`;
      Session.setStoredToken('debug_raw', token);
    }
    return token;
  }

  private static deviceName(): string {
    const brand: string = deviceInfo.brand !== undefined ? deviceInfo.brand : '';
    const model: string = deviceInfo.productModel !== undefined ? deviceInfo.productModel : 'HarmonyOS';
    return `${brand} ${model}`.trim();
  }

  /**
   * Prefers Huawei Push Kit (HMS) when AGC credentials are configured; falls
   * back to a local debug token otherwise so registration can be verified on
   * emulators without AGC.
   */
  static async sync(): Promise<void> {
    if (!Session.getPushEnabled() || Session.getToken().length === 0) {
      return;
    }
    const hmsToken: string = await PushManager.getHmsToken();
    const provider: string = hmsToken.length > 0 ? 'hms' : 'debug';
    const token: string = hmsToken.length > 0 ? hmsToken : PushManager.getDebugToken();
    if (Session.getStoredToken(provider) === token) {
      return;
    }
    try {
      await Repository.registerPushDevice(provider, token, PushManager.deviceName());
      Session.setStoredToken(provider, token);
      hilog.info(DOMAIN, TAG, 'push device registered provider=%{public}s', provider);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'push register failed: %{public}s', JSON.stringify(err));
    }
  }

  static async onTokenRefreshed(provider: string, token: string): Promise<void> {
    if (!Session.getPushEnabled() || Session.getToken().length === 0 || token.length === 0) {
      return;
    }
    try {
      await Repository.registerPushDevice(provider, token, PushManager.deviceName());
      Session.setStoredToken(provider, token);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'push token refresh register failed: %{public}s', JSON.stringify(err));
    }
  }

  static async unregisterAll(): Promise<void> {
    const providers: string[] = ['hms', 'debug'];
    for (const provider of providers) {
      const stored: string = Session.getStoredToken(provider);
      if (stored.length === 0) {
        continue;
      }
      try {
        await Repository.unregisterPushDevice(stored);
      } catch (err) {
        hilog.warn(DOMAIN, TAG, 'push unregister failed: %{public}s', JSON.stringify(err));
      }
      Session.clearStoredToken(provider);
    }
  }

  static async statuses(): Promise<PushProviderStatus[]> {
    const hmsToken: string = await PushManager.getHmsToken();
    const hmsStored: string = Session.getStoredToken('hms');
    const debugStored: string = Session.getStoredToken('debug');
    const list: PushProviderStatus[] = [];
    list.push({
      provider: 'hms',
      label: '华为 Push Kit',
      configured: hmsToken.length > 0,
      registered: hmsStored.length > 0,
      detail: hmsToken.length > 0
        ? (hmsStored.length > 0 ? `已注册 · ${hmsToken.substring(0, 8)}…` : '已配置，待注册')
        : '未配置（需 AGC 凭据）',
    });
    list.push({
      provider: 'debug',
      label: '调试通道 (无 AGC 凭据时启用)',
      configured: hmsToken.length === 0,
      registered: debugStored.length > 0,
      detail: debugStored.length > 0
        ? `已注册 · ${debugStored.substring(0, 14)}…`
        : (hmsToken.length === 0 ? '已配置，待注册' : '待命'),
    });
    return list;
  }
}
