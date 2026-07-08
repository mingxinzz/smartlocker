/**
 * Local storage service using Preferences
 */
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Constants } from '../common/Constants';
import { DepositRecord } from '../model/DataModels';

export class StorageService {
  private static context: common.Context;

  static init(context: common.Context): void {
    StorageService.context = context;
  }

  private static getContext(): common.Context {
    if (!StorageService.context) {
      throw new Error('StorageService not initialized. Call init() first.');
    }
    return StorageService.context;
  }

  // ---- Token ----

  static async saveToken(token: string): Promise<void> {
    const prefs = await preferences.getPreferences(StorageService.getContext(), Constants.KEY_TOKEN);
    await prefs.put('token', token);
    await prefs.put('expiry', Date.now() + 3600 * 1000); // 1 hour
    await prefs.flush();
  }

  static async getToken(): Promise<string> {
    const prefs = await preferences.getPreferences(StorageService.getContext(), Constants.KEY_TOKEN);
    const token = await prefs.get('token', '') as string;
    return token;
  }

  static async isTokenValid(): Promise<boolean> {
    const prefs = await preferences.getPreferences(StorageService.getContext(), Constants.KEY_TOKEN);
    const expiry = await prefs.get('expiry', 0) as number;
    return Date.now() < expiry;
  }

  // ---- Role ----

  static async saveRole(role: string): Promise<void> {
    const prefs = await preferences.getPreferences(StorageService.getContext(), Constants.KEY_ROLE);
    await prefs.put('role', role);
    await prefs.flush();
  }

  static async getRole(): Promise<string> {
    const prefs = await preferences.getPreferences(StorageService.getContext(), Constants.KEY_ROLE);
    const role = await prefs.get('role', Constants.ROLE_RIDER) as string;
    return role;
  }

  // ---- Bound Device ----

  static async saveBoundDevice(deviceId: string): Promise<void> {
    const prefs = await preferences.getPreferences(StorageService.getContext(), Constants.KEY_BOUND_DEVICE);
    await prefs.put('deviceId', deviceId);
    await prefs.flush();
  }

  static async getBoundDevice(): Promise<string> {
    const prefs = await preferences.getPreferences(StorageService.getContext(), Constants.KEY_BOUND_DEVICE);
    const deviceId = await prefs.get('deviceId', '') as string;
    return deviceId;
  }

  // ---- Records (file-based) ----

  private static getRecordsPath(): string {
    return StorageService.getContext().filesDir + '/smartpickup_records.json';
  }

  static async saveRecords(records: DepositRecord[]): Promise<void> {
    const path = StorageService.getRecordsPath();
    const json = JSON.stringify(records);
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    fileIo.writeSync(file.fd, json);
    fileIo.closeSync(file);
  }

  static async getRecords(): Promise<DepositRecord[]> {
    try {
      const path = StorageService.getRecordsPath();
      const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      const stat = fileIo.statSync(path);
      const buf = new ArrayBuffer(stat.size);
      fileIo.readSync(file.fd, buf);
      fileIo.closeSync(file);
      const decoder = util.TextDecoder.create('utf-8');
      const json = decoder.decodeToString(new Uint8Array(buf));
      return JSON.parse(json) as DepositRecord[];
    } catch (err) {
      return [];
    }
  }

  static async addRecord(record: DepositRecord): Promise<void> {
    const records = await StorageService.getRecords();
    records.unshift(record);
    if (records.length > 100) {
      records.splice(100);
    }
    await StorageService.saveRecords(records);
  }

  /**
   * Mark a pending deposit record as picked up by matching code
   */
  static async markAsPickedUp(code: string): Promise<void> {
    const records = await StorageService.getRecords();
    for (let i = 0; i < records.length; i++) {
      if (records[i].type === 'deposit' && records[i].code === code) {
        records[i].status = 'completed';
        break;
      }
    }
    await StorageService.saveRecords(records);
  }
}
