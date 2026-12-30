import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { pushService } from '@kit.PushKit';
import { PushManager } from '../push/PushManager';

const DOMAIN = 0x0000;
const TAG = 'NeoRss';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');
    this.handleEntryWant(want);
    try {
      pushService.on('tokenUpdate', this, (token: string) => {
        PushManager.onTokenRefreshed('hms', token);
      });
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'pushService tokenUpdate listen failed: %{public}s', JSON.stringify(err));
    }
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.handleEntryWant(want);
  }

  private handleEntryWant(want: Want): void {
    const params: Record<string, Object> | undefined = want.parameters;
    if (params === undefined) {
      return;
    }
    const value: Object | undefined = params['entryId'];
    if (value === undefined) {
      return;
    }
    if (typeof value === 'number') {
      const entryId: number = value as number;
      hilog.info(DOMAIN, TAG, 'deep link entryId=%{public}d', entryId);
      if (entryId > 0) {
        AppStorage.setOrCreate('openEntryId', entryId);
      }
    } else if (typeof value === 'string') {
      const parsed: number = parseInt(value as string, 10);
      hilog.info(DOMAIN, TAG, 'deep link entryId(str)=%{public}d', parsed);
      if (parsed > 0) {
        AppStorage.setOrCreate('openEntryId', parsed);
      }
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err) ?? '');
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the content.');
    });
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
  }
}
