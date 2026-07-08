import { http } from '@kit.NetworkKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import {
  IAM_AUTH_URL,
  DEVICE_SHADOW_URL,
  DEVICE_COMMAND_URL
} from '../common/AppConstants'
import {
  DeviceShadowResponse,
  DeviceCommandResponse
} from '../models/DeviceModels'

const DOMAIN = 0x0001
const TAG = 'ApiService'

/**
 * API 服务 - 封装与华为 IoT 平台的通信
 */
export class ApiService {
  private token: string = ''
  private tokenExpireTime: number = 0

  /**
   * 检查当前是否有有效 Token
   */
  hasValidToken(): boolean {
    return this.token.length > 0 && Date.now() < this.tokenExpireTime
  }

  /**
   * 获取 IAM Token（手动构造 JSON 请求体，避免 ArkTS class 序列化差异）
   */
  async fetchToken(): Promise<string> {
    if (this.token && Date.now() < this.tokenExpireTime) {
      return this.token
    }

    try {
      const httpRequest = http.createHttp()

      // 手动构造 JSON 请求体
      const bodyStr = '{"auth":{"identity":{"methods":["password"],"password":{"user":{"domain":{"name":"hid_tsw94ku7azunnfx"},"name":"test001","password":"7rdYz8P!%$T7mhnu"}}},"scope":{"domain":{"id":"019ea0162a9d7482984c184cc87a219e"}}}}'

      const response = await httpRequest.request(IAM_AUTH_URL, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Content-Length': bodyStr.length.toString()
        } as Record<string, string>,
        extraData: bodyStr
      })

      hilog.info(DOMAIN, TAG, `Auth response code: ${response.responseCode}`)

      // 从响应头获取 x-subject-token
      let tokenHeader: string = response.header['x-subject-token'] as string
      if (!tokenHeader) {
        tokenHeader = response.header['X-Subject-Token'] as string
      }

      hilog.info(DOMAIN, TAG, `Token found: ${tokenHeader ? 'yes, len=' + tokenHeader.length : 'NO'}`)
      if (tokenHeader && tokenHeader.length > 0) {
        this.token = tokenHeader
        this.tokenExpireTime = Date.now() + 23 * 60 * 60 * 1000
        hilog.info(DOMAIN, TAG, 'Token fetched successfully')
        return this.token
      } else {
        // 服务端返回非 201 或 Token header 缺失时，打印响应体排查
        const respBody: string = (response.result as string).substring(0, 200)
        hilog.error(DOMAIN, TAG, `Token not found. code=${response.responseCode}, body=${respBody}`)
        return ''
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `fetchToken error: ${JSON.stringify(err)}`)
      return ''
    }
  }

  /**
   * 获取设备状态信息（设备影子）
   */
  async getDeviceShadow(): Promise<DeviceShadowResponse | null> {
    try {
      const token = await this.fetchToken()
      if (!token) {
        hilog.error(DOMAIN, TAG, 'No token available for getDeviceShadow')
        return null
      }

      const httpRequest = http.createHttp()
      const response = await httpRequest.request(DEVICE_SHADOW_URL, {
        method: http.RequestMethod.GET,
        header: {
          'X-Auth-Token': token,
          'Content-Type': 'application/json'
        } as Record<string, string>
      })

      hilog.info(DOMAIN, TAG, `Shadow response code: ${response.responseCode}`)

      if (response.responseCode === 200) {
        const resultStr: string = response.result as string
        hilog.info(DOMAIN, TAG, `Shadow result length: ${resultStr.length}`)
        const result: DeviceShadowResponse = JSON.parse(resultStr) as DeviceShadowResponse
        hilog.info(DOMAIN, TAG, `Shadow parsed, device: ${result.device_id}, shadows: ${result.shadow?.length ?? 0}`)
        return result
      } else {
        hilog.error(DOMAIN, TAG, `getDeviceShadow failed, code: ${response.responseCode}`)
        return null
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `getDeviceShadow error: ${JSON.stringify(err)}`)
      return null
    }
  }

  /**
   * 下发命令 - 开启柜门
   */
  async openDoor(): Promise<DeviceCommandResponse | null> {
    return this.sendCommand('open_door', '{}')
  }

  /**
   * 下发命令 - 强制关闭柜门
   */
  async forceLock(): Promise<DeviceCommandResponse | null> {
    return this.sendCommand('force_lock', '{}')
  }

  /**
   * 下发命令 - 设置取餐码
   * @param code 取餐码，-1 表示清空
   */
  async setCode(code: number): Promise<DeviceCommandResponse | null> {
    return this.sendCommand('set_code', `{"code":${code}}`)
  }

  /**
   * 下发通用命令到设备（手动构造 JSON 避免 ArkTS class 序列化差异）
   */
  private async sendCommand(commandName: string, parasJson: string): Promise<DeviceCommandResponse | null> {
    try {
      const token = await this.fetchToken()
      if (!token) {
        hilog.error(DOMAIN, TAG, 'No token available for sendCommand')
        return null
      }

      const bodyStr = `{"service_id":"SmartFoodLocker","command_name":"${commandName}","paras":${parasJson}}`
      hilog.info(DOMAIN, TAG, `Command body: ${bodyStr}`)

      const httpRequest = http.createHttp()
      const response = await httpRequest.request(DEVICE_COMMAND_URL, {
        method: http.RequestMethod.POST,
        header: {
          'X-Auth-Token': token,
          'Content-Type': 'application/json',
          'Content-Length': bodyStr.length.toString()
        } as Record<string, string>,
        extraData: bodyStr
      })

      if (response.responseCode === 200 || response.responseCode === 201) {
        const resultStr: string = response.result as string
        const result: DeviceCommandResponse = JSON.parse(resultStr) as DeviceCommandResponse
        hilog.info(DOMAIN, TAG, `sendCommand success: ${commandName}`)
        return result
      } else {
        const errBody: string = (response.result as string).substring(0, 200)
        hilog.error(DOMAIN, TAG, `sendCommand failed, code=${response.responseCode}, body=${errBody}`)
        return null
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `sendCommand error: ${JSON.stringify(err)}`)
      return null
    }
  }
}

export const apiService = new ApiService()
