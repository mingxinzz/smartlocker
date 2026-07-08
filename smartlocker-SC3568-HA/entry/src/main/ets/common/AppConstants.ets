/**
 * 应用全局常量
 */

// IoT 平台 API 基础地址
export const IOT_API_BASE = 'https://05028f5103.st1.iotda-app.cn-south-1.myhuaweicloud.com:443'

// IoT 平台项目 ID
export const IOT_PROJECT_ID = '019ea770cb73724ca475d09c61443103'

// 设备 ID
export const DEVICE_ID = '6a2b7144c00ccb6d4b5bad12_Food_Locker'

// IAM 认证地址
export const IAM_AUTH_URL = 'https://iam.cn-south-1.myhuaweicloud.com/v3/auth/tokens'

// 设备影子 API
export const DEVICE_SHADOW_URL =
  `${IOT_API_BASE}/v5/iot/${IOT_PROJECT_ID}/devices/${DEVICE_ID}/shadow`

// 设备命令 API
export const DEVICE_COMMAND_URL =
  `${IOT_API_BASE}/v5/iot/${IOT_PROJECT_ID}/devices/${DEVICE_ID}/commands`

// 机柜信息
export const CABINET_NAME = '智能外卖取餐柜'
export const CABINET_LOCATION = '学生活动中心'
export const CUSTOMER_SERVICE_PHONE = '13152633707'

// 取餐码长度
export const PICKUP_CODE_LENGTH = 4

// 颜色常量
export const COLOR_PRIMARY = '#FF7700'
export const COLOR_PRIMARY_DARK = '#FF6600'
export const COLOR_BLUE = '#409EFF'
export const COLOR_BLUE_LINK = '#0066ff'
export const COLOR_SUCCESS = '#67C23A'
export const COLOR_DANGER = '#F56C6C'
export const COLOR_WARNING = '#E6A23C'
export const COLOR_INFO = '#909399'
export const COLOR_WHITE = '#FFFFFF'
export const COLOR_BG_GRAY = '#F5F5F5'
export const COLOR_TEXT_PRIMARY = '#303133'
export const COLOR_TEXT_REGULAR = '#606266'
export const COLOR_TEXT_SECONDARY = '#909399'
export const COLOR_TEXT_PLACEHOLDER = '#C0C4CC'
export const COLOR_BORDER = '#DCDFE6'
export const COLOR_DISABLED = '#CCCCCC'

// 故障类型选项
export const FAULT_TYPES: Array<FaultTypeOption> = [
  { label: '柜门卡死', value: 'door_stuck', icon: $r('app.media.ic_warn') },
  { label: '扫码失效', value: 'qr_failure', icon: $r('app.media.ic_qrcode') },
  { label: '无网络连接', value: 'no_network', icon: $r('app.media.ic_signal') }
]

export interface FaultTypeOption {
  label: string
  value: string
  icon: Resource
}
