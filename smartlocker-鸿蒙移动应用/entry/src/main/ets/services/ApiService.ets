/**
 * Huawei Cloud IoT API Service
 * Handles token authentication, device shadow queries, and command dispatch
 */
import { http } from '@kit.NetworkKit';
import { Constants } from '../common/Constants';
import { StorageService } from './StorageService';
import {
  TokenAuthBody,
  TokenAuth,
  TokenIdentity,
  TokenPassword,
  TokenUser,
  TokenScope,
  TokenDomainName,
  TokenDomainId,
  TokenResult,
  DeviceShadowResponse,
  CommandResponse,
  CommandRequest,
  CommandParas,
  HttpResult
} from '../model/DataModels';

export class ApiService {
  private static httpClient: http.HttpRequest | null = null;

  private static getClient(): http.HttpRequest {
    if (!ApiService.httpClient) {
      ApiService.httpClient = http.createHttp();
    }
    return ApiService.httpClient;
  }

  // ---- Token Management ----

  /**
   * Obtain X-Subject-Token from Huawei Cloud IAM
   */
  static async fetchToken(): Promise<HttpResult> {
    try {
      // Build auth body with explicitly typed intermediate variables (ArkTS strict mode)
      const domainNameObj: TokenDomainName = { name: Constants.DOMAIN_NAME };
      const domainIdObj: TokenDomainId = { id: Constants.DOMAIN_ID };
      const userObj: TokenUser = {
        domain: domainNameObj,
        name: Constants.USERNAME,
        password: Constants.PASSWORD
      };
      const passwordObj: TokenPassword = { user: userObj };
      const identityObj: TokenIdentity = {
        methods: ['password'],
        password: passwordObj
      };
      const scopeObj: TokenScope = { domain: domainIdObj };
      const authObj: TokenAuth = {
        identity: identityObj,
        scope: scopeObj
      };
      const body: TokenAuthBody = { auth: authObj };

      const client = ApiService.getClient();
      const response = await client.request(Constants.TOKEN_URL, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json'
        },
        extraData: JSON.stringify(body),
        expectDataType: http.HttpDataType.STRING
      });

      if (response.responseCode === 201) {
        // HarmonyOS lowercases response header keys: X-Subject-Token → x-subject-token
        const token = (response.header['x-subject-token'] ||
          response.header['X-Subject-Token'] || '') as string;
        if (token) {
          await StorageService.saveToken(token);
          const tokenData: TokenResult = { token: token, expiresAt: '' };
          const result: HttpResult = { success: true, data: tokenData };
          return result;
        }
        const failResult: HttpResult = {
          success: false,
          error: 'Token not found in response headers'
        };
        return failResult;
      }

      const failResult: HttpResult = {
        success: false,
        error: `Auth failed with code: ${response.responseCode}`
      };
      return failResult;
    } catch (err) {
      const errorResult: HttpResult = {
        success: false,
        error: `Token fetch error: ${JSON.stringify(err)}`
      };
      return errorResult;
    }
  }

  /**
   * Get a valid token (cached or fresh)
   */
  static async getValidToken(): Promise<string> {
    const isValid = await StorageService.isTokenValid();
    if (isValid) {
      const cached = await StorageService.getToken();
      if (cached) {
        return cached;
      }
    }
    const result = await ApiService.fetchToken();
    if (result.success) {
      return await StorageService.getToken();
    }
    throw new Error(result.error || 'Failed to obtain token');
  }

  // ---- Device Shadow ----

  /**
   * Get device shadow (current device state)
   */
  static async getDeviceShadow(): Promise<HttpResult> {
    try {
      const token = await ApiService.getValidToken();
      const url = `${Constants.IOT_BASE_URL}/v5/iot/${Constants.IOT_PROJECT_ID}/devices/${Constants.DEVICE_ID}/shadow`;

      const client = ApiService.getClient();
      const response = await client.request(url, {
        method: http.RequestMethod.GET,
        header: {
          'Content-Type': 'application/json',
          'x-auth-token': token
        },
        expectDataType: http.HttpDataType.STRING
      });

      if (response.responseCode === 200) {
        const data = JSON.parse(response.result as string) as DeviceShadowResponse;
        const successResult: HttpResult = { success: true, data: data };
        return successResult;
      }

      // Token may have expired, try refreshing
      if (response.responseCode === 401) {
        await ApiService.fetchToken();
        return await ApiService.getDeviceShadow();
      }

      const failResult: HttpResult = {
        success: false,
        error: `Shadow query failed: ${response.responseCode}`
      };
      return failResult;
    } catch (err) {
      const errorResult: HttpResult = {
        success: false,
        error: `Shadow error: ${JSON.stringify(err)}`
      };
      return errorResult;
    }
  }

  // ---- Commands ----

  /**
   * Send a command to the device
   */
  static async sendCommand(commandName: string, paras: CommandParas): Promise<HttpResult> {
    try {
      const token = await ApiService.getValidToken();
      const url = `${Constants.IOT_BASE_URL}/v5/iot/${Constants.IOT_PROJECT_ID}/devices/${Constants.DEVICE_ID}/commands`;

      const body: CommandRequest = {
        service_id: Constants.SERVICE_ID,
        command_name: commandName,
        paras: paras
      };

      const client = ApiService.getClient();
      const response = await client.request(url, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'x-auth-token': token
        },
        extraData: JSON.stringify(body),
        expectDataType: http.HttpDataType.STRING
      });

      if (response.responseCode === 200 || response.responseCode === 201) {
        const data = JSON.parse(response.result as string) as CommandResponse;
        if (data.response && data.response.result_code === 0) {
          const successResult: HttpResult = { success: true, data: data };
          return successResult;
        }
        const failResult: HttpResult = {
          success: false,
          error: `Command failed: result_code=${data.response.result_code}`
        };
        return failResult;
      }

      if (response.responseCode === 401) {
        await ApiService.fetchToken();
        return await ApiService.sendCommand(commandName, paras);
      }

      const failResult: HttpResult = {
        success: false,
        error: `Command failed: ${response.responseCode}`
      };
      return failResult;
    } catch (err) {
      const errorResult: HttpResult = {
        success: false,
        error: `Command error: ${JSON.stringify(err)}`
      };
      return errorResult;
    }
  }

  /**
   * Open the locker door
   */
  static async openDoor(): Promise<HttpResult> {
    const emptyParas: CommandParas = {};
    return await ApiService.sendCommand(Constants.CMD_OPEN_DOOR, emptyParas);
  }

  /**
   * Force lock the door
   */
  static async forceLock(): Promise<HttpResult> {
    const emptyParas: CommandParas = {};
    return await ApiService.sendCommand(Constants.CMD_FORCE_LOCK, emptyParas);
  }

  /**
   * Set the pickup code
   */
  static async setCode(code: string | number): Promise<HttpResult> {
    const paras: CommandParas = { code: code };
    return await ApiService.sendCommand(Constants.CMD_SET_CODE, paras);
  }

  /**
   * Get the current code from device shadow
   */
  static async getCurrentCode(): Promise<string> {
    const result = await ApiService.getDeviceShadow();
    if (result.success && result.data) {
      const shadow = result.data as DeviceShadowResponse;
      if (shadow.shadow && shadow.shadow.length > 0) {
        const props = shadow.shadow[0].reported.properties;
        return props.code || '';
      }
    }
    return '';
  }

  /**
   * Get the current order_status from device shadow
   */
  static async getOrderStatus(): Promise<string> {
    const result = await ApiService.getDeviceShadow();
    if (result.success && result.data) {
      const shadow = result.data as DeviceShadowResponse;
      if (shadow.shadow && shadow.shadow.length > 0) {
        const props = shadow.shadow[0].reported.properties;
        return props.order_status || 'idle';
      }
    }
    return 'idle';
  }

  /**
   * Check if the locker is available (code is empty or -1)
   */
  static async isLockerAvailable(): Promise<boolean> {
    const code = await ApiService.getCurrentCode();
    return code === '' || code === '-1';
  }
}
