import { notificationManager } from '@kit.NotificationKit';
import { common, wantAgent, WantAgent, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'NeoRss';

export class Notifier {
  static async isEnabled(): Promise<boolean> {
    try {
      return await notificationManager.isNotificationEnabled();
    } catch (err) {
      return false;
    }
  }

  static async requestEnable(context: common.UIAbilityContext): Promise<void> {
    try {
      hilog.info(DOMAIN, TAG, 'requestEnableNotification start');
      await notificationManager.requestEnableNotification(context);
      hilog.info(DOMAIN, TAG, 'requestEnableNotification resolved');
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'requestEnableNotification failed: %{public}s', JSON.stringify(err));
    }
  }

  static async publishEntry(title: string, body: string, entryId: number): Promise<void> {
    const enabled: boolean = await Notifier.isEnabled();
    if (!enabled) {
      return;
    }
    const want: Want = {
      bundleName: 'cn.konghaomin.rss',
      abilityName: 'EntryAbility',
      parameters: { 'entryId': entryId },
    };
    let agent: WantAgent | null = null;
    try {
      const info: wantAgent.WantAgentInfo = {
        wants: [want],
        operationType: wantAgent.OperationType.START_ABILITY,
        requestCode: 0,
        wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG],
      };
      agent = await wantAgent.getWantAgent(info);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'getWantAgent failed: %{public}s', JSON.stringify(err));
    }
    const request: notificationManager.NotificationRequest = {
      id: entryId > 0 ? (entryId % 100000) + 100 : Math.floor(Math.random() * 10000) + 100,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: {
          title: title,
          text: body,
          additionalText: 'NeoRss',
        },
      },
    };
    if (agent !== null) {
      request.wantAgent = agent;
    }
    try {
      await notificationManager.publish(request);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'publish notification failed: %{public}s', JSON.stringify(err));
    }
  }
}
