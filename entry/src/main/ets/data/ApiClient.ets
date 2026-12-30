import { http } from '@kit.NetworkKit';
import { ErrorBody } from '../model/Models';
import { Session } from './Session';

export class ApiError extends Error {
  code: number;

  constructor(code: number, message: string) {
    super(message);
    this.code = code;
  }
}

export class ApiClient {
  private static async request(
    method: http.RequestMethod,
    path: string,
    body?: string,
    baseUrlOverride?: string,
    tokenOverride?: string,
  ): Promise<string> {
    const request = http.createHttp();
    const base: string = baseUrlOverride !== undefined ? Session.normalizeBaseUrl(baseUrlOverride) : Session.getBaseUrl();
    const url: string = base + path;
    const headers: Record<string, string> = { 'Accept': 'application/json' };
    const token: string = tokenOverride !== undefined ? tokenOverride : Session.getToken();
    if (token.length > 0) {
      headers['Authorization'] = 'Bearer ' + token;
    }
    if (body !== undefined) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }
    try {
      const options: http.HttpRequestOptions = {
        method: method,
        header: headers,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 90000,
      };
      if (body !== undefined) {
        options.extraData = body;
      }
      const response: http.HttpResponse = await request.request(url, options);
      const code: number = response.responseCode;
      const text: string = typeof response.result === 'string' ? response.result : JSON.stringify(response.result);
      if (code >= 200 && code < 300) {
        return text;
      }
      let message: string = '';
      try {
        const parsed: ErrorBody = JSON.parse(text) as ErrorBody;
        if (parsed.error !== undefined) {
          message = parsed.error;
        }
      } catch (parseErr) {
        message = '';
      }
      if (message.length === 0) {
        if (code === 401) {
          message = '登录已过期或凭据无效，请重新登录';
        } else if (code === 403) {
          message = '没有权限执行该操作';
        } else if (code === 404) {
          message = '请求的资源不存在';
        } else if (code === 409) {
          message = '资源已存在';
        } else if (code === 429) {
          message = '请求过于频繁，请稍后再试';
        } else {
          message = `服务器错误 (${code})`;
        }
      }
      throw new ApiError(code, message);
    } catch (err) {
      if (err instanceof ApiError) {
        throw err;
      }
      const error: Error = err as Error;
      throw new ApiError(0, '无法连接服务器：' + (error.message !== undefined ? error.message : '网络错误'));
    } finally {
      request.destroy();
    }
  }

  static async get(path: string, baseUrlOverride?: string, tokenOverride?: string): Promise<string> {
    return ApiClient.request(http.RequestMethod.GET, path, undefined, baseUrlOverride, tokenOverride);
  }

  static async post(path: string, body: string, baseUrlOverride?: string, tokenOverride?: string): Promise<string> {
    return ApiClient.request(http.RequestMethod.POST, path, body, baseUrlOverride, tokenOverride);
  }

  static async put(path: string, body: string): Promise<string> {
    return ApiClient.request(http.RequestMethod.PUT, path, body);
  }

  static async patch(path: string, body: string): Promise<string> {
    return ApiClient.request(http.RequestMethod.PATCH, path, body);
  }

  static async del(path: string): Promise<string> {
    return ApiClient.request(http.RequestMethod.DELETE, path);
  }
}
