import http from '@ohos.net.http';
import { API_BASE_URL } from '../constants/Constants';
import { ApiResponse } from '../models/Models';
import { Logger } from './Logger';

interface RequestHeaders {
  'Content-Type': string;
  'Authorization'?: string;
}

export class HttpClient {
  private static async send(method: http.RequestMethod, path: string, body?: Object,
    token?: string, timeout: number = 12000): Promise<string> {
    const request = http.createHttp();
    try {
      const header: RequestHeaders = { 'Content-Type': 'application/json' };
      if (token !== undefined && token.length > 0) {
        header.Authorization = 'Bearer ' + token;
      }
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
