import { abilityAccessCtrl, common, PermissionRequestResult, Permissions, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Logger } from './Logger';

export class PermissionUtil {
  static readonly CAMERA: Permissions = 'ohos.permission.CAMERA';
  private static readonly SETTINGS_BUNDLE: string = 'com.huawei.hmos.settings';
  private static readonly SETTINGS_ABILITY: string = 'com.huawei.hmos.settings.MainAbility';

  // 以系统返回的授权结果为准，拒绝授权或请求出错都返回 false。
  static async request(context: common.UIAbilityContext, permission: Permissions): Promise<boolean> {
    try {
      const result: PermissionRequestResult =
        await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(context, [permission]);
      return result.authResults[0] === 0;
    } catch (err) {
      PermissionUtil.logFailure('申请权限 ' + permission, err as BusinessError);
      return false;
    }
  }

  // 无法直达应用信息页时尝试打开设置首页。返回 true 仅表示成功打开设置。
  static async openAppSettings(context: common.UIAbilityContext): Promise<boolean> {
    const appInfoWant: Want = {
      bundleName: PermissionUtil.SETTINGS_BUNDLE,
      abilityName: PermissionUtil.SETTINGS_ABILITY,
      uri: 'application_info_entry',
      parameters: { 'pushParams': context.abilityInfo.bundleName }
    };
    try {
      await context.startAbility(appInfoWant);
      return true;
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.warn(`打开“设置”里的应用信息页失败，改为打开“设置”首页：code=${e.code}，message=${e.message}`);
    }
    const settingsWant: Want = {
      bundleName: PermissionUtil.SETTINGS_BUNDLE,
      abilityName: PermissionUtil.SETTINGS_ABILITY
    };
    try {
      await context.startAbility(settingsWant);
      return true;
    } catch (err) {
      PermissionUtil.logFailure('打开“设置”', err as BusinessError);
    }
    return false;
  }

  private static logFailure(action: string, err: BusinessError): void {
    Logger.error(`${action}失败：code=${err.code}，message=${err.message}`);
  }
}
