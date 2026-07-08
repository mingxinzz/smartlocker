/**
 * Application constants for SmartPickup
 */

export class Constants {
  // Huawei Cloud IAM Token URL
  static readonly TOKEN_URL: string =
    'https://iam.cn-south-1.myhuaweicloud.com/v3/auth/tokens';

  // IoT Device API Base
  static readonly IOT_BASE_URL: string =
    'https://05028f5103.st1.iotda-app.cn-south-1.myhuaweicloud.com:443';
  static readonly IOT_PROJECT_ID: string = '019ea770cb73724ca475d09c61443103';
  static readonly DEVICE_ID: string = '6a2b7144c00ccb6d4b5bad12_Food_Locker';
  static readonly PRODUCT_ID: string = '6a2b7144c00ccb6d4b5bad12';
  static readonly SERVICE_ID: string = 'SmartFoodLocker';

  // Auth credentials
  static readonly DOMAIN_NAME: string = 'hid_tsw94ku7azunnfx';
  static readonly DOMAIN_ID: string = '019ea0162a9d7482984c184cc87a219e';
  static readonly USERNAME: string = 'test001';
  static readonly PASSWORD: string = '7rdYz8P!%$T7mhnu';

  // Role constants
  static readonly ROLE_RIDER: string = 'rider';
  static readonly ROLE_CUSTOMER: string = 'customer';

  // Storage keys
  static readonly KEY_TOKEN: string = 'smartpickup_token';
  static readonly KEY_TOKEN_EXPIRY: string = 'smartpickup_token_expiry';
  static readonly KEY_ROLE: string = 'smartpickup_role';
  static readonly KEY_RECORDS: string = 'smartpickup_records';
  static readonly KEY_BOUND_DEVICE: string = 'smartpickup_bound_device';

  // Command names
  static readonly CMD_OPEN_DOOR: string = 'open_door';
  static readonly CMD_FORCE_LOCK: string = 'force_lock';
  static readonly CMD_SET_CODE: string = 'set_code';

  // ---- Yellow Theme Colors ----
  static readonly COLOR_PRIMARY: string = '#F5A623';
  static readonly COLOR_PRIMARY_DARK: string = '#E8961A';
  static readonly COLOR_PRIMARY_LIGHT: string = '#FFF8ED';
  static readonly COLOR_BG: string = '#F5F5F5';
  static readonly COLOR_TEXT_PRIMARY: string = '#1A1A1A';
  static readonly COLOR_TEXT_SECONDARY: string = '#999999';
  static readonly COLOR_BORDER: string = '#E5E5E5';
  static readonly COLOR_DISABLED: string = '#CCCCCC';
  static readonly COLOR_SUCCESS: string = '#34C759';
  static readonly COLOR_ERROR: string = '#FF3B30';
  static readonly COLOR_WHITE: string = '#FFFFFF';

  // ---- DeepSeek AI API ----
  static readonly DEEPSEEK_API_URL: string = 'https://api.deepseek.com/v1/chat/completions';
  static readonly DEEPSEEK_API_KEY: string = 'sk-6b3b57c9e5e14f8b80b4d58b38c27870';
  static readonly DEEPSEEK_MODEL: string = 'deepseek-chat';

  // AI system prompt — context-aware about the Smart Pickup Locker app
  static readonly AI_SYSTEM_PROMPT: string =
    '你是"智能取餐柜"App的AI助手，名字叫"小智"。你的职责是帮助用户使用智能外卖取餐柜。\n' +
    '应用功能包括：\n' +
    '1. 骑手存餐：扫描柜机二维码，输入顾客手机号后4位，柜门自动开启放入外卖\n' +
    '2. 顾客取餐：输入4位取餐码，柜门自动开启取走外卖\n' +
    '3. 存/取餐记录查询：可按手机号或取餐码搜索历史订单\n' +
    '4. 角色切换：支持在骑手和顾客身份之间一键切换\n' +
    '请用友好、简洁的中文回答用户问题，每次回答控制在200字以内。';
}
