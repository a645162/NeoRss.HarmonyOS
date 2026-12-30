import { ApiClient } from './ApiClient';
import { Session } from './Session';
import {
  AiSettings,
  AiSettingsUpdate,
  AiTestResult,
  AuthResponse,
  Counts,
  CreateFeedBody,
  EntriesPage,
  Entry,
  Feed,
  FoldersResponse,
  LoginBody,
  MarkAllBody,
  OkResponse,
  PatchEntryBody,
  PatchSettingsBody,
  PushDeviceRequest,
  RefreshReport,
  SemanticResult,
  UpdatedCount,
  User,
  UserSettings,
} from '../model/Models';

function encodeQuery(value: string): string {
  return encodeURIComponent(value);
}

export class Repository {
  static async login(baseUrl: string, email: string, password: string): Promise<AuthResponse> {
    const body: LoginBody = { email: email.trim(), password: password };
    const normalized: string = Session.normalizeBaseUrl(baseUrl);
    const text: string = await ApiClient.post('/api/auth/login', JSON.stringify(body), normalized, '');
    const result: AuthResponse = JSON.parse(text) as AuthResponse;
    Session.setBaseUrl(normalized);
    Session.setToken(result.token);
    return result;
  }

  static async me(): Promise<User> {
    const text: string = await ApiClient.get('/api/auth/me');
    return JSON.parse(text) as User;
  }

  static async logout(): Promise<void> {
    try {
      await ApiClient.post('/api/auth/logout', '{}');
    } finally {
      Session.clearAuth();
    }
  }

  static async counts(): Promise<Counts> {
    const text: string = await ApiClient.get('/api/counts');
    return JSON.parse(text) as Counts;
  }

  static async entries(stream: string, query: string, limit: number, offset: number): Promise<EntriesPage> {
    let path: string = `/api/entries?stream=${encodeQuery(stream)}`;
    if (query.trim().length > 0) {
      path += `&q=${encodeQuery(query.trim())}`;
    }
    path += `&limit=${limit}&offset=${offset}`;
    const text: string = await ApiClient.get(path);
    return JSON.parse(text) as EntriesPage;
  }

  static async entry(id: number): Promise<Entry> {
    const text: string = await ApiClient.get(`/api/entries/${id}`);
    return JSON.parse(text) as Entry;
  }

  static async patchEntry(id: number, isRead?: boolean, isStarred?: boolean): Promise<Entry> {
    const body: PatchEntryBody = {};
    if (isRead !== undefined) {
      body.isRead = isRead;
    }
    if (isStarred !== undefined) {
      body.isStarred = isStarred;
    }
    const text: string = await ApiClient.patch(`/api/entries/${id}`, JSON.stringify(body));
    return JSON.parse(text) as Entry;
  }

  static async markAllRead(stream: string): Promise<UpdatedCount> {
    const body: MarkAllBody = { stream: stream };
    const text: string = await ApiClient.post('/api/entries/mark-all-read', JSON.stringify(body));
    return JSON.parse(text) as UpdatedCount;
  }

  static async analyzeEntry(id: number): Promise<Entry> {
    const text: string = await ApiClient.post(`/api/entries/${id}/analyze`, '{}');
    return JSON.parse(text) as Entry;
  }

  static async semanticSearch(query: string, limit: number): Promise<SemanticResult> {
    const text: string = await ApiClient.get(`/api/search/semantic?q=${encodeQuery(query)}&limit=${limit}`);
    return JSON.parse(text) as SemanticResult;
  }

  static async folders(): Promise<FoldersResponse> {
    const text: string = await ApiClient.get('/api/folders');
    return JSON.parse(text) as FoldersResponse;
  }

  static async feeds(): Promise<Feed[]> {
    const text: string = await ApiClient.get('/api/feeds');
    return JSON.parse(text) as Feed[];
  }

  static async addFeed(url: string, folder?: string): Promise<Feed> {
    const body: CreateFeedBody = { url: url.trim() };
    if (folder !== undefined && folder.trim().length > 0) {
      body.folder = folder.trim();
    }
    const text: string = await ApiClient.post('/api/feeds', JSON.stringify(body));
    return JSON.parse(text) as Feed;
  }

  static async deleteFeed(id: number): Promise<void> {
    await ApiClient.del(`/api/feeds/${id}`);
  }

  static async refreshFeed(id: number): Promise<RefreshReport> {
    const text: string = await ApiClient.post(`/api/feeds/${id}/refresh`, '');
    return JSON.parse(text) as RefreshReport;
  }

  static async markFeedRead(id: number): Promise<void> {
    await ApiClient.post(`/api/feeds/${id}/mark-all-as-read`, '{}');
  }

  static async settings(): Promise<UserSettings> {
    const text: string = await ApiClient.get('/api/settings');
    return JSON.parse(text) as UserSettings;
  }

  static async updateTheme(theme: string): Promise<UserSettings> {
    const body: PatchSettingsBody = { theme: theme };
    const text: string = await ApiClient.put('/api/settings', JSON.stringify(body));
    return JSON.parse(text) as UserSettings;
  }

  static async updatePushEnabled(enabled: boolean): Promise<UserSettings> {
    const body: PatchSettingsBody = { pushEnabled: enabled };
    const text: string = await ApiClient.put('/api/settings', JSON.stringify(body));
    return JSON.parse(text) as UserSettings;
  }

  static async aiSettings(): Promise<AiSettings> {
    const text: string = await ApiClient.get('/api/ai/settings');
    return JSON.parse(text) as AiSettings;
  }

  static async updateAiSettings(update: AiSettingsUpdate): Promise<AiSettings> {
    const text: string = await ApiClient.put('/api/ai/settings', JSON.stringify(update));
    return JSON.parse(text) as AiSettings;
  }

  static async testAi(update: AiSettingsUpdate): Promise<AiTestResult> {
    const text: string = await ApiClient.post('/api/ai/test', JSON.stringify(update));
    return JSON.parse(text) as AiTestResult;
  }

  static async registerPushDevice(provider: string, token: string, deviceName: string): Promise<OkResponse> {
    const body: PushDeviceRequest = {
      platform: 'harmonyos',
      provider: provider,
      token: token,
      deviceName: deviceName,
    };
    const text: string = await ApiClient.post('/api/push/devices', JSON.stringify(body));
    return JSON.parse(text) as OkResponse;
  }

  static async unregisterPushDevice(token: string): Promise<void> {
    await ApiClient.del(`/api/push/devices?token=${encodeQuery(token)}`);
  }
}
