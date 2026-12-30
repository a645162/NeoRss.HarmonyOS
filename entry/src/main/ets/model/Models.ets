export interface User {
  id: string;
  email: string;
  displayName?: string | null;
  isAdmin?: boolean;
  createdAt?: string | null;
}

export interface AuthResponse {
  token: string;
  user: User;
}

export interface ErrorBody {
  error?: string;
  retryAfter?: number;
}

export interface Feed {
  id: number;
  url?: string;
  siteUrl?: string | null;
  title?: string;
  description?: string | null;
  iconUrl?: string | null;
  folder?: string;
  folderId?: string | null;
  position?: number;
  lastFetchedAt?: string | null;
  lastError?: string | null;
  errorCount?: number;
  fetchIntervalSecs?: number;
  randomInterval?: boolean;
  maxEntries?: number;
  isActive?: boolean;
  unread?: number;
  total?: number;
}

export interface Entry {
  id: number;
  feedId: number;
  guid?: string;
  title?: string;
  author?: string | null;
  url?: string | null;
  contentHtml?: string;
  summary?: string;
  publishedAt?: string;
  fetchedAt?: string;
  isRead?: boolean;
  isStarred?: boolean;
  stateUpdatedAt?: string | null;
  aiSummary?: string | null;
  aiTags?: string[];
  aiScore?: number | null;
  aiAnalyzedAt?: string | null;
  aiFiltered?: boolean;
  feedTitle?: string;
  feedIcon?: string | null;
  folder?: string;
  feedSiteUrl?: string | null;
  feedUrl?: string | null;
}

export interface EntriesPage {
  entries: Entry[];
  hasMore: boolean;
  offset: number;
  limit: number;
}

export interface Counts {
  total: number;
  unread: number;
  starred: number;
  feeds: number;
}

export interface Folder {
  id: string;
  name: string;
  path: string;
  parentId?: string | null;
  depth: number;
  position: number;
  unread: number;
  total: number;
}

export interface FoldersResponse {
  maxDepth: number;
  folders: Folder[];
}

export interface UserSettings {
  theme?: string;
  markReadOnOpen?: boolean;
  refreshIntervalSecs?: number;
  showAiOnly?: boolean;
  pushEnabled?: boolean;
}

export interface AiSettings {
  enabled: boolean;
  baseUrl: string;
  apiKey?: string;
  model: string;
  summaryPrompt: string;
  filterPrompt: string;
  autoSummary: boolean;
  autoFilter: boolean;
  summaryLanguage: string;
  minRelevance: number;
  embeddingModel: string;
  autoEmbed: boolean;
  hasApiKey?: boolean;
}

export interface AiSettingsUpdate {
  enabled: boolean;
  baseUrl: string;
  model: string;
  summaryPrompt: string;
  filterPrompt: string;
  autoSummary: boolean;
  autoFilter: boolean;
  summaryLanguage: string;
  minRelevance: number;
  embeddingModel: string;
  autoEmbed: boolean;
  apiKey?: string;
  clearApiKey?: boolean;
}

export interface AiTestResult {
  ok: boolean;
  reply: string;
}

export interface SemanticResult {
  entries: Entry[];
  model: string;
}

export interface UpdatedCount {
  updated: number;
}

export interface RefreshReport {
  feedId?: number;
  newEntries?: number;
  totalEntries?: number;
  notModified?: boolean;
  title?: string;
}

export interface OkResponse {
  ok: boolean;
}

export interface PushDeviceRequest {
  platform: string;
  provider: string;
  token: string;
  deviceName: string;
}

export interface PatchEntryBody {
  isRead?: boolean;
  isStarred?: boolean;
}

export interface LoginBody {
  email: string;
  password: string;
}

export interface MarkAllBody {
  stream: string;
}

export interface CreateFeedBody {
  url: string;
  folder?: string;
}

export interface PatchSettingsBody {
  theme?: string;
  pushEnabled?: boolean;
}
