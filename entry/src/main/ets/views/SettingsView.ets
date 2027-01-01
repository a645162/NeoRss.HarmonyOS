import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { Chip } from '../components/Chip';
import { Repository } from '../data/Repository';
import { Session } from '../data/Session';
import { AiSettings, AiSettingsUpdate, AiTestResult, User, UserSettings } from '../model/Models';
import { Notifier } from '../push/Notifier';
import { PushManager, PushProviderStatus } from '../push/PushManager';

interface ThemeOption {
  key: string;
  label: string;
}

const THEMES: ThemeOption[] = [
  { key: 'system', label: '跟随系统' },
  { key: 'light', label: '浅色' },
  { key: 'dark', label: '深色' },
];

@Component
export struct SettingsView {
  onLogout: () => void = () => {};
  onThemeChange: (mode: string) => void = () => {};

  @State userName: string = Session.getUserName();
  @State userEmail: string = '';
  @State isAdmin: boolean = Session.isAdmin();
  @State serverUrl: string = Session.getBaseUrl();
  @State themeMode: string = Session.getThemeMode();

  @State pushEnabled: boolean = Session.getPushEnabled();
  @State pushBusy: boolean = false;
  @State pushStatuses: PushProviderStatus[] = [];
  @State notifyAllowed: boolean = true;
  @State pushMessage: string = '';

  @State aiLoaded: boolean = false;
  @State aiLoadError: string = '';
  @State aiEnabled: boolean = false;
  @State aiBaseUrl: string = '';
  @State aiApiKey: string = '';
  @State aiModel: string = '';
  @State aiSummaryLanguage: string = '';
  @State aiEmbeddingModel: string = '';
  @State aiSummaryPrompt: string = '';
  @State aiFilterPrompt: string = '';
  @State aiAutoSummary: boolean = false;
  @State aiAutoFilter: boolean = false;
  @State aiAutoEmbed: boolean = false;
  @State aiMinRelevance: number = 50;
  @State hasApiKey: boolean = false;
  @State savingAi: boolean = false;
  @State testingAi: boolean = false;
  @State aiMessage: string = '';
  @State aiMessageIsError: boolean = false;

  aboutToAppear(): void {
    this.loadAll();
  }

  private async loadAll(): Promise<void> {
    this.loadProfile();
    this.loadPush();
    this.loadAi();
    this.notifyAllowed = await Notifier.isEnabled();
  }

  private async loadProfile(): Promise<void> {
    try {
      const user: User = await Repository.me();
      this.userName = user.displayName !== undefined && user.displayName !== null && user.displayName.length > 0
        ? user.displayName : user.email;
      this.userEmail = user.email;
      this.isAdmin = user.isAdmin === true;
    } catch (err) {
      // fall back to cached profile
    }
  }

  private async loadPush(): Promise<void> {
    try {
      const settings: UserSettings = await Repository.settings();
      if (settings.pushEnabled !== undefined) {
        this.pushEnabled = settings.pushEnabled;
        Session.setPushEnabled(settings.pushEnabled);
      }
    } catch (err) {
      // ignore
    }
    if (this.pushEnabled) {
      await PushManager.sync();
    }
    this.pushStatuses = await PushManager.statuses();
  }

  private updatePushMessage(message: string): void {
    this.getUIContext().animateTo({ duration: 240, curve: Curve.FastOutSlowIn }, () => {
      this.pushMessage = message;
    });
  }

  private updateAiMessage(message: string, isError: boolean): void {
    this.getUIContext().animateTo({ duration: 240, curve: Curve.FastOutSlowIn }, () => {
      this.aiMessage = message;
      this.aiMessageIsError = isError;
    });
  }

  private async loadAi(): Promise<void> {
    this.aiLoadError = '';
    try {
      const ai: AiSettings = await Repository.aiSettings();
      this.applyAi(ai);
      this.getUIContext().animateTo({ duration: 320, curve: Curve.FastOutSlowIn }, () => {
        this.aiLoaded = true;
      });
    } catch (err) {
      const e = err as Error;
      this.aiLoadError = e.message !== undefined ? e.message : '加载 AI 设置失败';
    }
  }

  private applyAi(ai: AiSettings): void {
    this.aiEnabled = ai.enabled;
    this.aiBaseUrl = ai.baseUrl;
    this.aiModel = ai.model;
    this.aiSummaryLanguage = ai.summaryLanguage;
    this.aiEmbeddingModel = ai.embeddingModel;
    this.aiSummaryPrompt = ai.summaryPrompt;
    this.aiFilterPrompt = ai.filterPrompt;
    this.aiAutoSummary = ai.autoSummary;
    this.aiAutoFilter = ai.autoFilter;
    this.aiAutoEmbed = ai.autoEmbed;
    this.aiMinRelevance = ai.minRelevance;
    this.hasApiKey = ai.hasApiKey === true;
  }

  private buildAiUpdate(clearKey: boolean): AiSettingsUpdate {
    const update: AiSettingsUpdate = {
      enabled: this.aiEnabled,
      baseUrl: this.aiBaseUrl.trim(),
      model: this.aiModel.trim(),
      summaryPrompt: this.aiSummaryPrompt,
      filterPrompt: this.aiFilterPrompt,
      autoSummary: this.aiAutoSummary,
      autoFilter: this.aiAutoFilter,
      summaryLanguage: this.aiSummaryLanguage.trim(),
      minRelevance: this.aiMinRelevance,
      embeddingModel: this.aiEmbeddingModel.trim(),
      autoEmbed: this.aiAutoEmbed,
      clearApiKey: clearKey,
    };
    if (this.aiApiKey.length > 0) {
      update.apiKey = this.aiApiKey;
    }
    return update;
  }

  private async saveAi(clearKey: boolean): Promise<void> {
    if (this.savingAi) {
      return;
    }
    this.getUIContext().animateTo({ duration: 180, curve: Curve.FastOutSlowIn }, () => {
      this.savingAi = true;
    });
    this.updateAiMessage('', false);
    try {
      const saved: AiSettings = await Repository.updateAiSettings(this.buildAiUpdate(clearKey));
      this.applyAi(saved);
      this.aiApiKey = '';
      this.updateAiMessage(clearKey ? '已清除 API Key' : 'AI 设置已保存', false);
    } catch (err) {
      const e = err as Error;
      this.updateAiMessage(e.message !== undefined ? e.message : '保存失败', true);
    } finally {
      this.getUIContext().animateTo({ duration: 180, curve: Curve.FastOutSlowIn }, () => {
        this.savingAi = false;
      });
    }
  }

  private async testAi(): Promise<void> {
    if (this.testingAi) {
      return;
    }
    this.getUIContext().animateTo({ duration: 180, curve: Curve.FastOutSlowIn }, () => {
      this.testingAi = true;
    });
    this.updateAiMessage('', false);
    try {
      const result: AiTestResult = await Repository.testAi(this.buildAiUpdate(false));
      this.updateAiMessage(`连接成功：${result.reply}`, false);
    } catch (err) {
      const e = err as Error;
      this.updateAiMessage(e.message !== undefined ? e.message : '连接测试失败', true);
    } finally {
      this.getUIContext().animateTo({ duration: 180, curve: Curve.FastOutSlowIn }, () => {
        this.testingAi = false;
      });
    }
  }

  private async setPushEnabled(enabled: boolean): Promise<void> {
    if (this.pushBusy) {
      return;
    }
    this.pushBusy = true;
    this.updatePushMessage('');
    try {
      const saved: UserSettings = await Repository.updatePushEnabled(enabled);
      if (saved.pushEnabled !== undefined) {
        this.pushEnabled = saved.pushEnabled;
      }
      Session.setPushEnabled(enabled);
      if (enabled) {
        await PushManager.sync();
      } else {
        await PushManager.unregisterAll();
      }
      this.pushStatuses = await PushManager.statuses();
      this.updatePushMessage(enabled ? '已开启推送并登记本机设备' : '已关闭推送并注销本机设备');
    } catch (err) {
      const e = err as Error;
      this.updatePushMessage(e.message !== undefined ? e.message : '推送设置失败');
    } finally {
      this.pushBusy = false;
    }
  }

  private async requestNotificationPermission(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await Notifier.requestEnable(context);
    this.notifyAllowed = await Notifier.isEnabled();
  }

  private changeTheme(mode: string): void {
    if (this.themeMode === mode) {
      return;
    }
    this.themeMode = mode;
    Session.setThemeMode(mode);
    this.onThemeChange(mode);
    Repository.updateTheme(mode).catch((err: Error) => {
      promptAction.showToast({ message: '主题同步到服务器失败' });
    });
  }

  private async logout(): Promise<void> {
    try {
      await PushManager.unregisterAll();
    } catch (err) {
      // ignoring push cleanup failures on logout
    }
    try {
      await Repository.logout();
    } catch (err) {
      Session.clearAuth();
    }
    promptAction.showToast({ message: '已退出登录' });
    this.onLogout();
  }

  private sectionTitle(title: string): void {
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Text('设置')
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .margin({ bottom: 4 })

        // Account
        Column({ space: 4 }) {
          Row() {
            Text(this.userName.length > 0 ? this.userName : '未登录')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .id('settings_user')
            if (this.isAdmin) {
              Text('管理员')
                .fontSize(11)
                .fontColor($r('app.color.brand'))
                .backgroundColor($r('app.color.badge_bg'))
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(6)
                .margin({ left: 8 })
            }
          }
          .width('100%')
          if (this.userEmail.length > 0) {
            Text(this.userEmail)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
          }
          Text(`服务器：${this.serverUrl}`)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
            .id('settings_server')
          Button('退出登录')
            .id('settings_logout')
            .height(38)
            .fontSize(14)
            .fontColor($r('app.color.error'))
            .backgroundColor($r('app.color.page_bg'))
            .margin({ top: 8 })
            .onClick(() => {
              this.logout();
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor($r('app.color.card_bg'))
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)

        // Appearance
        Text('外观')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
        Row({ space: 8 }) {
          ForEach(THEMES, (item: ThemeOption) => {
            Chip({
              label: item.label,
              selected: this.themeMode === item.key,
              chipId: `theme_${item.key}`,
              onTap: () => {
                this.changeTheme(item.key);
              },
            })
          }, (item: ThemeOption) => item.key)
        }
        .width('100%')

        Divider().color($r('app.color.divider')).strokeWidth(0.5)

        // Push
        Text('通知与推送')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
        Text('通过华为 Push Kit 系统通道送达，不驻留后台、不轮询，兼容系统冻结与省电策略。')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
        Row() {
          Text('新文章推送')
            .fontSize(15)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.pushEnabled })
            .id('push_enabled')
            .selectedColor($r('app.color.brand'))
            .enabled(!this.pushBusy)
            .onChange((isOn: boolean) => {
              this.setPushEnabled(isOn);
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 10, bottom: 10 })
        .backgroundColor($r('app.color.card_bg'))
        .borderRadius(16)

        if (this.notifyAllowed) {
          Text('通知权限已授予')
            .fontSize(12)
            .fontColor($r('app.color.brand'))
            .width('100%')
            .id('push_permission_granted')
        } else {
          Row({ space: 8 }) {
            Button('授予通知权限')
              .id('push_request_permission')
              .height(36)
              .fontSize(13)
              .onClick(() => {
                this.requestNotificationPermission();
              })
          }
          .width('100%')
        }

        Column({ space: 6 }) {
          ForEach(this.pushStatuses, (status: PushProviderStatus) => {
            Row() {
              Text(status.label)
                .fontSize(13)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Text(status.detail)
                .fontSize(12)
                .fontColor(status.registered ? $r('app.color.brand') : $r('app.color.text_secondary'))
                .id(`push_status_${status.provider}`)
            }
            .width('100%')
          }, (status: PushProviderStatus) => status.provider + status.detail)
          if (this.pushMessage.length > 0) {
            Text(this.pushMessage)
              .fontSize(12)
              .fontColor($r('app.color.brand'))
              .width('100%')
              .id('push_message')
              .transition(TransitionEffect.OPACITY
                .combine(TransitionEffect.translate({ y: -6 }))
                .animation({ duration: 240, curve: Curve.FastOutSlowIn }))
          }
          Button('发送测试通知')
            .id('push_test_notify')
            .height(36)
            .fontSize(13)
            .fontColor($r('app.color.brand'))
            .backgroundColor($r('app.color.page_bg'))
            .onClick(() => {
              Notifier.publishEntry('NeoRss 测试通知', '点击这条通知可跳转到文章阅读页', 1);
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor($r('app.color.card_bg'))
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)

        Divider().color($r('app.color.divider')).strokeWidth(0.5)

        // AI
        Text('AI 大模型')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
        Text('调用服务端配置的 OpenAI 兼容模型，用于摘要、标签、相关度打分与语义检索。')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')

        if (this.aiLoadError.length > 0 && !this.aiLoaded) {
          Column({ space: 8 }) {
            Text(this.aiLoadError)
              .fontSize(13)
              .fontColor($r('app.color.error'))
              .id('settings_ai_error')
            Button('重试').onClick(() => {
              this.loadAi();
            })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: 10 }))
            .animation({ duration: 280, curve: Curve.FastOutSlowIn }))
        } else if (!this.aiLoaded) {
          LoadingProgress()
            .width(32)
            .height(32)
            .color($r('app.color.brand'))
            .transition(TransitionEffect.OPACITY.animation({ duration: 220 }))
        } else {
          Column({ space: 10 }) {
            Row() {
              Text('启用 AI 分析')
                .fontSize(15)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.aiEnabled })
                .id('ai_enabled')
                .selectedColor($r('app.color.brand'))
                .onChange((isOn: boolean) => {
                  this.aiEnabled = isOn;
                })
            }
            .width('100%')

            this.aiLabel('API Base URL')
            TextInput({ text: this.aiBaseUrl, placeholder: 'https://api.openai.com/v1' })
              .id('ai_base_url')
              .height(44)
              .backgroundColor($r('app.color.page_bg'))
              .borderRadius(10)
              .onChange((value: string) => {
                this.aiBaseUrl = value;
              })

            this.aiLabel('API Key')
            TextInput({ text: this.aiApiKey, placeholder: this.hasApiKey ? '已保存（留空保持不变）' : '输入 API Key' })
              .id('ai_api_key')
              .type(InputType.Password)
              .height(44)
              .backgroundColor($r('app.color.page_bg'))
              .borderRadius(10)
              .onChange((value: string) => {
                this.aiApiKey = value;
              })

            this.aiLabel('对话模型')
            TextInput({ text: this.aiModel, placeholder: '如 gpt-4o-mini / qwen2.5:7b' })
              .id('ai_model')
              .height(44)
              .backgroundColor($r('app.color.page_bg'))
              .borderRadius(10)
              .onChange((value: string) => {
                this.aiModel = value;
              })

            this.aiLabel('摘要语言')
            TextInput({ text: this.aiSummaryLanguage, placeholder: '如 中文 / English' })
              .id('ai_summary_language')
              .height(44)
              .backgroundColor($r('app.color.page_bg'))
              .borderRadius(10)
              .onChange((value: string) => {
                this.aiSummaryLanguage = value;
              })

            this.aiLabel('Embedding 模型（语义搜索）')
            TextInput({ text: this.aiEmbeddingModel, placeholder: '留空关闭语义搜索' })
              .id('ai_embedding_model')
              .height(44)
              .backgroundColor($r('app.color.page_bg'))
              .borderRadius(10)
              .onChange((value: string) => {
                this.aiEmbeddingModel = value;
              })

            Row() {
              Text(`最低相关度：${Math.round(this.aiMinRelevance)}`)
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
            }
            .width('100%')
            Slider({ value: this.aiMinRelevance, min: 0, max: 100, step: 5 })
              .id('ai_min_relevance')
              .selectedColor($r('app.color.brand'))
              .onChange((value: number) => {
                this.aiMinRelevance = value;
              })

            Row() {
              Text('自动摘要新文章')
                .fontSize(14)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.aiAutoSummary })
                .id('ai_auto_summary')
                .selectedColor($r('app.color.brand'))
                .onChange((isOn: boolean) => {
                  this.aiAutoSummary = isOn;
                })
            }
            .width('100%')

            Row() {
              Text('自动过滤低相关文章')
                .fontSize(14)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.aiAutoFilter })
                .id('ai_auto_filter')
                .selectedColor($r('app.color.brand'))
                .onChange((isOn: boolean) => {
                  this.aiAutoFilter = isOn;
                })
            }
            .width('100%')

            Row() {
              Text('自动向量化（语义搜索）')
                .fontSize(14)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.aiAutoEmbed })
                .id('ai_auto_embed')
                .selectedColor($r('app.color.brand'))
                .onChange((isOn: boolean) => {
                  this.aiAutoEmbed = isOn;
                })
            }
            .width('100%')

            this.aiLabel('摘要 Prompt')
            TextArea({ text: this.aiSummaryPrompt, placeholder: '摘要 Prompt' })
              .id('ai_summary_prompt')
              .height(88)
              .backgroundColor($r('app.color.page_bg'))
              .borderRadius(10)
              .onChange((value: string) => {
                this.aiSummaryPrompt = value;
              })

            this.aiLabel('相关性过滤 Prompt')
            TextArea({ text: this.aiFilterPrompt, placeholder: '相关性过滤 Prompt' })
              .id('ai_filter_prompt')
              .height(88)
              .backgroundColor($r('app.color.page_bg'))
              .borderRadius(10)
              .onChange((value: string) => {
                this.aiFilterPrompt = value;
              })

            if (this.aiMessage.length > 0) {
              Text(this.aiMessage)
                .fontSize(12)
                .fontColor(this.aiMessageIsError ? $r('app.color.error') : $r('app.color.brand'))
                .width('100%')
                .id('ai_message')
                .transition(TransitionEffect.OPACITY
                  .combine(TransitionEffect.translate({ y: -6 }))
                  .animation({ duration: 240, curve: Curve.FastOutSlowIn }))
            }

            Row({ space: 8 }) {
              Button(this.savingAi ? '保存中…' : '保存')
                .id('ai_save')
                .height(40)
                .fontSize(14)
                .enabled(!this.savingAi)
                .onClick(() => {
                  this.saveAi(false);
                })
              Button(this.testingAi ? '测试中…' : '测试连接')
                .id('ai_test')
                .height(40)
                .fontSize(14)
                .fontColor($r('app.color.brand'))
                .backgroundColor($r('app.color.brand_soft'))
                .enabled(!this.testingAi)
                .onClick(() => {
                  this.testAi();
                })
              if (this.hasApiKey) {
                Button('清除 Key')
                  .id('ai_clear_key')
                  .height(40)
                  .fontSize(14)
                  .fontColor($r('app.color.error'))
                  .backgroundColor($r('app.color.page_bg'))
                  .enabled(!this.savingAi)
                  .onClick(() => {
                    this.saveAi(true);
                  })
              }
            }
            .width('100%')
            .margin({ top: 4 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.card_bg'))
          .borderRadius(16)
          .alignItems(HorizontalAlign.Start)
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: 12 }))
            .animation({ duration: 340, delay: 40, curve: Curve.FastOutSlowIn }))
        }

        Text('NeoRss HarmonyOS 0.2.0')
          .fontSize(11)
          .fontColor($r('app.color.text_tertiary'))
          .width('100%')
          .margin({ top: 12, bottom: 24 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  aiLabel(text: string) {
    Text(text)
      .fontSize(12)
      .fontColor($r('app.color.text_secondary'))
      .width('100%')
  }
}
