import { abilityAccessCtrl, common, PermissionRequestResult, Permissions, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Logger } from './Logger';

// 根据系统申请结果判断权限，拒绝后可引导用户前往设置。
export class PermissionUtil {
  static readonly CAMERA: Permissions = 'ohos.permission.CAMERA';
  // 系统“设置”应用的包名与入口 Ability
  private static readonly SETTINGS_BUNDLE: string = 'com.huawei.hmos.settings';
  private static readonly SETTINGS_ABILITY: string = 'com.huawei.hmos.settings.MainAbility';

  // 传入页面的 UIAbility 上下文。已授权或本次允许时返回 true；拒绝或申请出错时返回 false。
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

  // 先打开应用信息页，失败时尝试设置首页。两次都失败才返回 false。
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
