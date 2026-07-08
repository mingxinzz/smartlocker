/**
 * 数据模型 - 对应 IoT 平台 API 数据结构
 */

// ========== 认证相关 ==========

/** IAM Token 认证请求 */
export class IamAuthRequest {
  auth: IamAuthBody = new IamAuthBody()
}

export class IamAuthBody {
  identity: IamIdentity = new IamIdentity()
  scope: IamScope = new IamScope()
}

export class IamIdentity {
  methods: string[] = ['password']
  password: IamPassword = new IamPassword()
}

export class IamPassword {
  user: IamUser = new IamUser()
}

export class IamUser {
  domain: IamDomainName = new IamDomainName()
  name: string = 'test001'
  password: string = '7rdYz8P!%$T7mhnu'
}

export class IamDomainName {
  name: string = 'hid_tsw94ku7azunnfx'
}

export class IamScope {
  domain: IamDomainId = new IamDomainId()
}

export class IamDomainId {
  id: string = '019ea0162a9d7482984c184cc87a219e'
}

// ========== HTTP 请求选项 ==========

// ========== 设备影子相关 ==========

export class DeviceShadow {
  service_id: string = 'SmartFoodLocker'
  desired: DevicePropertiesEvent | null = null
  reported: DevicePropertiesEvent | null = null
  version: number = 0
}

export class DevicePropertiesEvent {
  properties: DeviceProperties | null = null
  event_time: string | null = null
}

/** 设备属性 */
export class DeviceProperties {
  temperature: string = '0'
  humidity: string = '0'
  door_status: string = 'closed'
  compartment_id: string = ''
  occupied: string = '0'
  order_id: string = ''
  order_status: string = 'idle'
  store_duration: string = '0m0s'
  code: string = ''
}

/** 设备影子查询响应 */
export class DeviceShadowResponse {
  device_id: string = ''
  shadow: DeviceShadow[] = []
}

// ========== 命令相关 ==========

/** 设备命令请求 */
export class DeviceCommandRequest {
  service_id: string = 'SmartFoodLocker'
  command_name: string = ''
  paras: Record<string, string | number> = {}
}

/** 设备命令响应 */
export class DeviceCommandResponse {
  command_id: string = ''
  response: CommandResult = new CommandResult()
}

export class CommandResult {
  result_code: number = -1
  response_name: string = ''
  paras: CommandParas = new CommandParas()
}

export class CommandParas {
  result: string = ''
}

// ========== 故障报修 ==========

/** 故障报修数据 */
export class FaultReportData {
  cabinetId: string = ''
  cabinetName: string = ''
  faultType: string = ''
  faultTypeLabel: string = ''
  description: string = ''
  deviceStatus: DeviceProperties | null = null
  reportTime: string = ''
}

// ========== 业务枚举 ==========

export enum PickupCodeState {
  EMPTY = 'empty',
  INPUTTING = 'inputting',
  COMPLETE = 'complete',
  VALIDATING = 'validating',
  SUCCESS = 'success',
  ERROR = 'error'
}

export enum PageMode {
  SCAN_QR = 'scan_qr',
  INPUT_CODE = 'input_code',
  FAULT_REPORT = 'fault_report'
}
