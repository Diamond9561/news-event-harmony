import http from '@ohos.net.http';
import util from '@ohos.util';
import { API_BASE_URL } from '../constants/Constants';
import { ApiResponse } from '../models/Models';
import { hasAiStreamDone } from './AiStreamParser';
import { Logger } from './Logger';

interface RequestHeaders {
  'Content-Type': string;
  'Authorization'?: string;
}

export class HttpClient {
  private static buildHeaders(token?: string): RequestHeaders {
    const header: RequestHeaders = { 'Content-Type': 'application/json' };
    if (token !== undefined && token.length > 0) {
      header.Authorization = 'Bearer ' + token;
    }
    return header;
  }

  private static async send(method: http.RequestMethod, path: string, body?: Object,
    token?: string, timeout: number = 12000): Promise<string> {
    const request = http.createHttp();
    try {
      const header: RequestHeaders = HttpClient.buildHeaders(token);
      const options: http.HttpRequestOptions = {
        method: method,
        header: header,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 8000,
        readTimeout: timeout
      };
      if (body !== undefined) {
        options.extraData = JSON.stringify(body);
      }
      const response: http.HttpResponse = await request.request(API_BASE_URL + path, options);
      if (response.responseCode < 200 || response.responseCode >= 300) {
        throw new Error('HTTP ' + response.responseCode.toString());
      }
      return response.result as string;
    } catch (error) {
      Logger.warn(method.toString() + ' ' + path + ' failed: ' + JSON.stringify(error));
      throw error as Error;
    } finally {
      request.destroy();
    }
  }

  static async getText(path: string, token?: string, timeout: number = 12000): Promise<string> {
    return HttpClient.send(http.RequestMethod.GET, path, undefined, token, timeout);
  }

  static async postText(path: string, body: Object, token?: string, timeout: number = 12000): Promise<string> {
    return HttpClient.send(http.RequestMethod.POST, path, body, token, timeout);
  }

  static async postEventStream(path: string, body: Object, token: string, timeout: number): Promise<string> {
    return new Promise<string>((resolve: (value: string) => void, reject: (reason: Error) => void) => {
      const request = http.createHttp();
      const decoder: util.TextDecoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });
      let raw: string = '';
      let statusCode: number = 0;
      let statusKnown: boolean = false;
      let streamEnded: boolean = false;
      let settled: boolean = false;
      let timer: number = -1;

      const clearTimer = (): void => {
        if (timer >= 0) {
          clearTimeout(timer);
          timer = -1;
        }
      };

      const fail = (error: Error): void => {
        if (settled) {
          return;
        }
        settled = true;
        clearTimer();
        request.destroy();
        reject(error);
      };

      const succeed = (): void => {
        if (settled) {
          return;
        }
        settled = true;
        clearTimer();
        request.destroy();
        resolve(raw);
      };

      const finishIfReady = (): void => {
        if (settled || !statusKnown || !streamEnded) {
          return;
        }
        if (statusCode >= 200 && statusCode < 300) {
          succeed();
        } else {
          fail(new Error('HTTP ' + statusCode.toString()));
        }
      };

      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.POST,
        header: HttpClient.buildHeaders(token),
        extraData: JSON.stringify(body),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 4500,
        readTimeout: timeout
      };

      timer = setTimeout(() => {
        fail(new Error('AI 请求超时（' + timeout.toString() + ' ms）'));
      }, timeout);

      request.on('dataReceive', (chunk: ArrayBuffer) => {
        if (settled) {
          return;
        }
        raw += decoder.decodeWithStream(new Uint8Array(chunk), { stream: true });
        if (hasAiStreamDone(raw)) {
          streamEnded = true;
          finishIfReady();
        }
      });

      request.on('dataEnd', () => {
        streamEnded = true;
        finishIfReady();
      });

      request.requestInStream(API_BASE_URL + path, options)
        .then((code: number) => {
          statusCode = code;
          statusKnown = true;
          finishIfReady();
        })
        .catch((error: Error) => {
          fail(error);
        });
    });
  }

  static async putText(path: string, body: Object, token?: string): Promise<string> {
    return HttpClient.send(http.RequestMethod.PUT, path, body, token);
  }

  static async deleteText(path: string, token?: string): Promise<string> {
    return HttpClient.send(http.RequestMethod.DELETE, path, undefined, token);
  }

  static async get<T>(path: string, token?: string): Promise<T> {
    const text: string = await HttpClient.getText(path, token);
    const response: ApiResponse<T> = JSON.parse(text) as ApiResponse<T>;
    if (response.code !== 200) {
      throw new Error(response.message.length > 0 ? response.message : '请求失败');
    }
    return response.result;
  }

  static async post<T>(path: string, body: Object, token?: string, timeout: number = 12000): Promise<T> {
    const text: string = await HttpClient.postText(path, body, token, timeout);
    const response: ApiResponse<T> = JSON.parse(text) as ApiResponse<T>;
    if (response.code !== 200) {
      throw new Error(response.message.length > 0 ? response.message : '请求失败');
    }
    return response.result;
  }

  static async put<T>(path: string, body: Object, token?: string): Promise<T> {
    const text: string = await HttpClient.putText(path, body, token);
    const response: ApiResponse<T> = JSON.parse(text) as ApiResponse<T>;
    if (response.code !== 200) {
      throw new Error(response.message.length > 0 ? response.message : '请求失败');
    }
    return response.result;
  }

  static async delete<T>(path: string, token?: string): Promise<T> {
    const text: string = await HttpClient.deleteText(path, token);
    const response: ApiResponse<T> = JSON.parse(text) as ApiResponse<T>;
    if (response.code !== 200) {
      throw new Error(response.message.length > 0 ? response.message : '请求失败');
    }
    return response.result;
  }
}
