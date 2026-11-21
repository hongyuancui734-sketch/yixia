import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('zh')];

  /// app.dart — appNavHome
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get appNavHome;

  /// app.dart — appNavLibrary
  ///
  /// In zh, this message translates to:
  /// **'私人资料库'**
  String get appNavLibrary;

  /// app.dart — appNavAssistant
  ///
  /// In zh, this message translates to:
  /// **'AI 智能助手'**
  String get appNavAssistant;

  /// app.dart — appNavSecurity
  ///
  /// In zh, this message translates to:
  /// **'验证码中心'**
  String get appNavSecurity;

  /// app.dart — appNavSettings
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get appNavSettings;

  /// app.dart — appTitle
  ///
  /// In zh, this message translates to:
  /// **'忆匣 · 私人信息保险箱'**
  String get appTitle;

  /// app.dart — appShortLibrary
  ///
  /// In zh, this message translates to:
  /// **'资料库'**
  String get appShortLibrary;

  /// app.dart — appShortAssistant
  ///
  /// In zh, this message translates to:
  /// **'助手'**
  String get appShortAssistant;

  /// app.dart — appShortSecurity
  ///
  /// In zh, this message translates to:
  /// **'验证码'**
  String get appShortSecurity;

  /// app.dart — appSaved
  ///
  /// In zh, this message translates to:
  /// **'资料已加密保存'**
  String get appSaved;

  /// app.dart — appName
  ///
  /// In zh, this message translates to:
  /// **'忆匣'**
  String get appName;

  /// app.dart — appSpaceBreadcrumb
  ///
  /// In zh, this message translates to:
  /// **'个人空间  /  {value1}'**
  String appSpaceBreadcrumb(String value1);

  /// app.dart — appEncrypted
  ///
  /// In zh, this message translates to:
  /// **'已加密'**
  String get appEncrypted;

  /// app.dart — appLockNow
  ///
  /// In zh, this message translates to:
  /// **'立即锁定'**
  String get appLockNow;

  /// app.dart — appMySpace
  ///
  /// In zh, this message translates to:
  /// **'我的空间'**
  String get appMySpace;

  /// app.dart — appTasks
  ///
  /// In zh, this message translates to:
  /// **'待处理事项'**
  String get appTasks;

  /// app.dart — appPrivacyHeading
  ///
  /// In zh, this message translates to:
  /// **'隐私，从边界开始'**
  String get appPrivacyHeading;

  /// app.dart — appPrivacySummary
  ///
  /// In zh, this message translates to:
  /// **'本地加密保存\n闲置超时自动锁定'**
  String get appPrivacySummary;

  /// app.dart — appSecuritySettings
  ///
  /// In zh, this message translates to:
  /// **'安全与同步'**
  String get appSecuritySettings;

  /// app.dart — appVersion
  ///
  /// In zh, this message translates to:
  /// **'忆匣  1.0.1  ·  LOCAL VAULT'**
  String get appVersion;

  /// app.dart — appOverview
  ///
  /// In zh, this message translates to:
  /// **'空间概览'**
  String get appOverview;

  /// app.dart — appOverviewSubtitle
  ///
  /// In zh, this message translates to:
  /// **'收好生活的每一面'**
  String get appOverviewSubtitle;

  /// app.dart — appTipsHeading
  ///
  /// In zh, this message translates to:
  /// **'使用小贴士'**
  String get appTipsHeading;

  /// app.dart — appTips
  ///
  /// In zh, this message translates to:
  /// **'给资料加上标签，下次寻找时会更轻松。\n\n每一次修改与恢复，都需要经过你的确认。'**
  String get appTips;

  /// app.dart — appOfflineAvailable
  ///
  /// In zh, this message translates to:
  /// **'离线可用'**
  String get appOfflineAvailable;

  /// app.dart — appSyncUnconfigured
  ///
  /// In zh, this message translates to:
  /// **'本地加密已启用\n可在设置中连接同步'**
  String get appSyncUnconfigured;

  /// app.dart — appSyncConfigured
  ///
  /// In zh, this message translates to:
  /// **'本地加密已启用\nWebDAV 手动同步已配置'**
  String get appSyncConfigured;

  /// design/components.dart — commonConfirm
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get commonConfirm;

  /// design/components.dart — commonCancel
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// design/components.dart — commonPrivacyNotice
  ///
  /// In zh, this message translates to:
  /// **'资料已加密保存在此设备，闲置超时自动锁定。\n定期导出加密备份，并将恢复码单独保管。'**
  String get commonPrivacyNotice;

  /// features/ai_page.dart — aiInputRequired
  ///
  /// In zh, this message translates to:
  /// **'请输入资料或选择图片。'**
  String get aiInputRequired;

  /// features/ai_page.dart — aiSendTitle
  ///
  /// In zh, this message translates to:
  /// **'发送本次资料给 AI？'**
  String get aiSendTitle;

  /// features/ai_page.dart — aiImageIncluded
  ///
  /// In zh, this message translates to:
  /// **'和这张图片'**
  String get aiImageIncluded;

  /// features/ai_page.dart — aiSendDisclosure
  ///
  /// In zh, this message translates to:
  /// **'接收方：{host}\n仅发送下方文字{value2}。云端会看到明文，本地删除图片不等于服务商删除。提取后仍需你核对保存。'**
  String aiSendDisclosure(String host, String value2);

  /// features/ai_page.dart — aiSendAction
  ///
  /// In zh, this message translates to:
  /// **'发送并提取'**
  String get aiSendAction;

  /// features/ai_page.dart — aiExtractionFailed
  ///
  /// In zh, this message translates to:
  /// **'提取未完成，请重新解锁或重试。'**
  String get aiExtractionFailed;

  /// features/ai_page.dart — aiImagePickerFailed
  ///
  /// In zh, this message translates to:
  /// **'无法打开图片入口，请检查系统相机或文件选择器。'**
  String get aiImagePickerFailed;

  /// features/ai_page.dart — aiImageTitle
  ///
  /// In zh, this message translates to:
  /// **'图片识别'**
  String get aiImageTitle;

  /// features/ai_page.dart — aiAssistantTitle
  ///
  /// In zh, this message translates to:
  /// **'AI 智能助手'**
  String get aiAssistantTitle;

  /// features/ai_page.dart — aiIntroduction
  ///
  /// In zh, this message translates to:
  /// **'把零散资料整理成字段。识别结果由你检查、修改和保存。'**
  String get aiIntroduction;

  /// features/ai_page.dart — aiImageSessionNotice
  ///
  /// In zh, this message translates to:
  /// **'图片仅在本次解锁会话内保留。'**
  String get aiImageSessionNotice;

  /// features/ai_page.dart — aiPickImage
  ///
  /// In zh, this message translates to:
  /// **'选择图片'**
  String get aiPickImage;

  /// features/ai_page.dart — aiTakePhoto
  ///
  /// In zh, this message translates to:
  /// **'拍照识别'**
  String get aiTakePhoto;

  /// features/ai_page.dart — aiInputLabel
  ///
  /// In zh, this message translates to:
  /// **'本次要整理的资料'**
  String get aiInputLabel;

  /// features/ai_page.dart — aiInputHint
  ///
  /// In zh, this message translates to:
  /// **'例如：记住家里的 Wi-Fi 名称和密码…'**
  String get aiInputHint;

  /// features/ai_page.dart — aiExtracting
  ///
  /// In zh, this message translates to:
  /// **'正在提取…'**
  String get aiExtracting;

  /// features/ai_page.dart — aiExtractPreview
  ///
  /// In zh, this message translates to:
  /// **'提取并预览字段'**
  String get aiExtractPreview;

  /// features/autofill_page.dart — autofillMissingPassword
  ///
  /// In zh, this message translates to:
  /// **'此条目没有密码字段。'**
  String get autofillMissingPassword;

  /// features/autofill_page.dart — autofillConfirmTitle
  ///
  /// In zh, this message translates to:
  /// **'填写到这个目标？'**
  String get autofillConfirmTitle;

  /// features/autofill_page.dart — autofillDomainUnavailable
  ///
  /// In zh, this message translates to:
  /// **'未提供'**
  String get autofillDomainUnavailable;

  /// features/autofill_page.dart — autofillTargetMatched
  ///
  /// In zh, this message translates to:
  /// **'匹配已保存的目标。'**
  String get autofillTargetMatched;

  /// features/autofill_page.dart — autofillTargetMismatch
  ///
  /// In zh, this message translates to:
  /// **'此账号未匹配目标，请仔细核对后再填写。'**
  String get autofillTargetMismatch;

  /// features/autofill_page.dart — autofillConfirmTarget
  ///
  /// In zh, this message translates to:
  /// **'应用：{package}\n网站：{value2}\n账号：{title}\n{value4}'**
  String autofillConfirmTarget(
    String package,
    String value2,
    String title,
    String value4,
  );

  /// features/autofill_page.dart — autofillConfirmFill
  ///
  /// In zh, this message translates to:
  /// **'确认填写'**
  String get autofillConfirmFill;

  /// features/autofill_page.dart — autofillRequestExpired
  ///
  /// In zh, this message translates to:
  /// **'自动填写请求已过期，请返回目标应用重新触发。'**
  String get autofillRequestExpired;

  /// features/autofill_page.dart — autofillChooseAccount
  ///
  /// In zh, this message translates to:
  /// **'选择要自动填写的资料'**
  String get autofillChooseAccount;

  /// features/autofill_page.dart — autofillTarget
  ///
  /// In zh, this message translates to:
  /// **'目标应用：{package}\n目标网站：{value2}'**
  String autofillTarget(String package, String value2);

  /// features/autofill_page.dart — autofillNoMatchingAccount
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的资料'**
  String get autofillNoMatchingAccount;

  /// features/autofill_page.dart — autofillShowAllAccounts
  ///
  /// In zh, this message translates to:
  /// **'显示所有可填写的资料'**
  String get autofillShowAllAccounts;

  /// features/backup_page.dart — backupOperationFailed
  ///
  /// In zh, this message translates to:
  /// **'操作未完成，请检查密码长度、网络和解锁状态。'**
  String get backupOperationFailed;

  /// features/backup_page.dart — backupChooseExportLocation
  ///
  /// In zh, this message translates to:
  /// **'请在系统文件选择器中选择保存位置。'**
  String get backupChooseExportLocation;

  /// features/backup_page.dart — backupImportPreview
  ///
  /// In zh, this message translates to:
  /// **'导入预览'**
  String get backupImportPreview;

  /// features/backup_page.dart — backupImportSettings
  ///
  /// In zh, this message translates to:
  /// **'同时导入模型与邮箱配置。'**
  String get backupImportSettings;

  /// features/backup_page.dart — backupKeepLocalSettings
  ///
  /// In zh, this message translates to:
  /// **'保留本机配置。'**
  String get backupKeepLocalSettings;

  /// features/backup_page.dart — backupImportDisclosure
  ///
  /// In zh, this message translates to:
  /// **'{value1}\n冲突保留副本。{value2}'**
  String backupImportDisclosure(String value1, String value2);

  /// features/backup_page.dart — backupConfirmImport
  ///
  /// In zh, this message translates to:
  /// **'确认导入'**
  String get backupConfirmImport;

  /// features/backup_page.dart — backupImportCompleted
  ///
  /// In zh, this message translates to:
  /// **'导入完成。{value1}'**
  String backupImportCompleted(String value1);

  /// features/backup_page.dart — backupSyncPasswordTooShort
  ///
  /// In zh, this message translates to:
  /// **'同步加密口令至少 12 个字符。'**
  String get backupSyncPasswordTooShort;

  /// features/backup_page.dart — backupSyncConfigSaved
  ///
  /// In zh, this message translates to:
  /// **'同步配置已加密保存'**
  String get backupSyncConfigSaved;

  /// features/backup_page.dart — backupSyncPasswordRequired
  ///
  /// In zh, this message translates to:
  /// **'请填写至少 12 字符的同步加密口令。'**
  String get backupSyncPasswordRequired;

  /// features/backup_page.dart — backupCreateRemoteTitle
  ///
  /// In zh, this message translates to:
  /// **'创建远端加密副本？'**
  String get backupCreateRemoteTitle;

  /// features/backup_page.dart — backupSyncPreview
  ///
  /// In zh, this message translates to:
  /// **'同步预览'**
  String get backupSyncPreview;

  /// features/backup_page.dart — backupSyncDisclosure
  ///
  /// In zh, this message translates to:
  /// **'{value1}\n远端：{host}\n服务器仅接收加密文件；AI 密钥、邮箱授权码和本机设置不随同步迁移。'**
  String backupSyncDisclosure(String value1, String host);

  /// features/backup_page.dart — backupConfirmSync
  ///
  /// In zh, this message translates to:
  /// **'确认同步'**
  String get backupConfirmSync;

  /// features/backup_page.dart — backupPreviewChanged
  ///
  /// In zh, this message translates to:
  /// **'预览后资料发生变化，请重新同步。'**
  String get backupPreviewChanged;

  /// features/backup_page.dart — backupSyncCompleted
  ///
  /// In zh, this message translates to:
  /// **'同步成功。{value1}'**
  String backupSyncCompleted(String value1);

  /// features/backup_page.dart — backupTitle
  ///
  /// In zh, this message translates to:
  /// **'加密备份与同步'**
  String get backupTitle;

  /// features/backup_page.dart — backupIntroduction
  ///
  /// In zh, this message translates to:
  /// **'换设备时先创建新保险箱，再导入备份。备份口令独立于主密码，丢失后无法解密。'**
  String get backupIntroduction;

  /// features/backup_page.dart — backupOfflineSection
  ///
  /// In zh, this message translates to:
  /// **'离线备份'**
  String get backupOfflineSection;

  /// features/backup_page.dart — backupPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'备份口令 / 恢复码（至少 12 字符）'**
  String get backupPasswordLabel;

  /// features/backup_page.dart — backupPasswordHelp
  ///
  /// In zh, this message translates to:
  /// **'导出时自行设置或点击下方生成恢复码；导入时填写该备份原有的口令或恢复码。'**
  String get backupPasswordHelp;

  /// features/backup_page.dart — backupRecoveryCodeTitle
  ///
  /// In zh, this message translates to:
  /// **'离线保管这份恢复码'**
  String get backupRecoveryCodeTitle;

  /// features/backup_page.dart — backupRecoveryCodeDisclosure
  ///
  /// In zh, this message translates to:
  /// **'{code}\n\n此码只解密使用它导出的备份。请抄写或保存到独立安全位置，不要仅放在本保险箱中。'**
  String backupRecoveryCodeDisclosure(String code);

  /// features/backup_page.dart — backupRecoveryCodeAcknowledged
  ///
  /// In zh, this message translates to:
  /// **'已妥善保管'**
  String get backupRecoveryCodeAcknowledged;

  /// features/backup_page.dart — backupGenerateRecoveryCode
  ///
  /// In zh, this message translates to:
  /// **'生成随机恢复码'**
  String get backupGenerateRecoveryCode;

  /// features/backup_page.dart — backupIncludeCredentials
  ///
  /// In zh, this message translates to:
  /// **'备份包含模型和邮箱凭据'**
  String get backupIncludeCredentials;

  /// features/backup_page.dart — backupCredentialsHelp
  ///
  /// In zh, this message translates to:
  /// **'凭据取自已保存的模型和邮箱配置，按备份需要选择。'**
  String get backupCredentialsHelp;

  /// features/backup_page.dart — backupExport
  ///
  /// In zh, this message translates to:
  /// **'导出加密备份'**
  String get backupExport;

  /// features/backup_page.dart — backupSelectFile
  ///
  /// In zh, this message translates to:
  /// **'选择备份文件'**
  String get backupSelectFile;

  /// features/backup_page.dart — backupSelectedBytes
  ///
  /// In zh, this message translates to:
  /// **'已读取加密备份 · {count} 字节'**
  String backupSelectedBytes(String count);

  /// features/backup_page.dart — backupImportCredentials
  ///
  /// In zh, this message translates to:
  /// **'同时导入备份中的设置和凭据'**
  String get backupImportCredentials;

  /// features/backup_page.dart — backupImportCredentialsHelp
  ///
  /// In zh, this message translates to:
  /// **'设置和凭据取自所选备份，确认需要后再勾选。'**
  String get backupImportCredentialsHelp;

  /// features/backup_page.dart — backupDecryptPreview
  ///
  /// In zh, this message translates to:
  /// **'解密并预览导入'**
  String get backupDecryptPreview;

  /// features/backup_page.dart — backupWebdavSection
  ///
  /// In zh, this message translates to:
  /// **'端到端加密同步 · WebDAV'**
  String get backupWebdavSection;

  /// features/backup_page.dart — backupWebdavIntroduction
  ///
  /// In zh, this message translates to:
  /// **'先在服务器创建目录，再填写完整文件地址。所有设备使用相同的文件地址和同步加密口令。同步是手动触发，离线编辑不受影响。'**
  String get backupWebdavIntroduction;

  /// features/backup_page.dart — backupAddressLabel
  ///
  /// In zh, this message translates to:
  /// **'文件地址（HTTPS）'**
  String get backupAddressLabel;

  /// features/backup_page.dart — backupAddressHelp
  ///
  /// In zh, this message translates to:
  /// **'从 WebDAV 服务商获取服务器地址，追加已创建的目录和文件名（如 yixia.yxb）。'**
  String get backupAddressHelp;

  /// features/backup_page.dart — backupUsernameLabel
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 用户名'**
  String get backupUsernameLabel;

  /// features/backup_page.dart — backupUsernameHelp
  ///
  /// In zh, this message translates to:
  /// **'从 WebDAV 服务商的账号或连接设置中获取。'**
  String get backupUsernameHelp;

  /// features/backup_page.dart — backupAuthorizationLabel
  ///
  /// In zh, this message translates to:
  /// **'WebDAV 授权码'**
  String get backupAuthorizationLabel;

  /// features/backup_page.dart — backupAuthorizationHelp
  ///
  /// In zh, this message translates to:
  /// **'在 WebDAV 服务商的安全设置中生成；服务商也可能称其为“应用密码”，请按其说明获取。'**
  String get backupAuthorizationHelp;

  /// features/backup_page.dart — backupSyncPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'同步加密口令（与服务器密码不同）'**
  String get backupSyncPasswordLabel;

  /// features/backup_page.dart — backupSyncPasswordHelp
  ///
  /// In zh, this message translates to:
  /// **'首次同步时自行设置至少 12 字符的口令；其他设备填写同一口令。'**
  String get backupSyncPasswordHelp;

  /// features/backup_page.dart — backupSaveSyncConfig
  ///
  /// In zh, this message translates to:
  /// **'保存同步配置'**
  String get backupSaveSyncConfig;

  /// features/backup_page.dart — backupPreviewSync
  ///
  /// In zh, this message translates to:
  /// **'预览并同步'**
  String get backupPreviewSync;

  /// features/backup_page.dart — backupLastSync
  ///
  /// In zh, this message translates to:
  /// **'上次同步：{value1}'**
  String backupLastSync(String value1);

  /// features/centers.dart — centersBackDetail
  ///
  /// In zh, this message translates to:
  /// **'返回详情'**
  String get centersBackDetail;

  /// features/centers.dart — centersTitle
  ///
  /// In zh, this message translates to:
  /// **'修改历史与恢复'**
  String get centersTitle;

  /// features/centers.dart — centersCurrentVersion
  ///
  /// In zh, this message translates to:
  /// **'当前版本'**
  String get centersCurrentVersion;

  /// features/centers.dart — historyVersionFields
  ///
  /// In zh, this message translates to:
  /// **'v{revision} · {count} 个字段'**
  String historyVersionFields(String revision, String count);

  /// features/centers.dart — centersVersionsSection
  ///
  /// In zh, this message translates to:
  /// **'历史版本'**
  String get centersVersionsSection;

  /// features/centers.dart — centersEmptyTitle
  ///
  /// In zh, this message translates to:
  /// **'还没有历史版本'**
  String get centersEmptyTitle;

  /// features/centers.dart — centersEmptyMessage
  ///
  /// In zh, this message translates to:
  /// **'编辑并确认保存后，旧版本会加密保存在此设备。'**
  String get centersEmptyMessage;

  /// features/centers.dart — centersDifferenceSummary
  ///
  /// In zh, this message translates to:
  /// **'对比：{value1}'**
  String centersDifferenceSummary(String value1);

  /// features/centers.dart — centersCompareFields
  ///
  /// In zh, this message translates to:
  /// **'查看字段对比'**
  String get centersCompareFields;

  /// features/centers.dart — centersRestoreTitle
  ///
  /// In zh, this message translates to:
  /// **'恢复到 v{revision}？'**
  String centersRestoreTitle(String revision);

  /// features/centers.dart — centersRestoreDisclosure
  ///
  /// In zh, this message translates to:
  /// **'将生成新的当前版本，并保留恢复前的版本。恢复后会作为当前资料用于查找。'**
  String get centersRestoreDisclosure;

  /// features/centers.dart — centersConfirmRestore
  ///
  /// In zh, this message translates to:
  /// **'确认恢复'**
  String get centersConfirmRestore;

  /// features/centers.dart — centersRestored
  ///
  /// In zh, this message translates to:
  /// **'历史版本已恢复并加密保存'**
  String get centersRestored;

  /// features/centers.dart — centersRestoreVersion
  ///
  /// In zh, this message translates to:
  /// **'确认恢复此版本'**
  String get centersRestoreVersion;

  /// features/centers.dart — centersClearTitle
  ///
  /// In zh, this message translates to:
  /// **'永久清除历史？'**
  String get centersClearTitle;

  /// features/centers.dart — centersClearDisclosure
  ///
  /// In zh, this message translates to:
  /// **'删除后无法从此资料库恢复历史；当前资料保持不变。'**
  String get centersClearDisclosure;

  /// features/centers.dart — centersClearAction
  ///
  /// In zh, this message translates to:
  /// **'清除历史'**
  String get centersClearAction;

  /// features/centers.dart — centersClearHistory
  ///
  /// In zh, this message translates to:
  /// **'永久删除历史'**
  String get centersClearHistory;

  /// features/centers.dart — centersNameChanged
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get centersNameChanged;

  /// features/centers.dart — centersKindChanged
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get centersKindChanged;

  /// features/centers.dart — centersTagsChanged
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get centersTagsChanged;

  /// features/centers.dart — centersIdentical
  ///
  /// In zh, this message translates to:
  /// **'内容相同'**
  String get centersIdentical;

  /// features/centers.dart — historyChanges
  ///
  /// In zh, this message translates to:
  /// **'{value1} 有变化（敏感原值隐藏）'**
  String historyChanges(String value1);

  /// features/centers.dart — centersRevealSensitive
  ///
  /// In zh, this message translates to:
  /// **'显示敏感字段'**
  String get centersRevealSensitive;

  /// features/centers.dart — centersChangedIndicator
  ///
  /// In zh, this message translates to:
  /// **' · 已变化'**
  String get centersChangedIndicator;

  /// features/centers.dart — centersFieldChange
  ///
  /// In zh, this message translates to:
  /// **'{label}{value2}'**
  String centersFieldChange(String label, String value2);

  /// features/centers.dart — centersMissingBefore
  ///
  /// In zh, this message translates to:
  /// **'（无此字段）'**
  String get centersMissingBefore;

  /// features/centers.dart — centersBeforeValue
  ///
  /// In zh, this message translates to:
  /// **'历史：{value1}'**
  String centersBeforeValue(String value1);

  /// features/centers.dart — centersAfterValue
  ///
  /// In zh, this message translates to:
  /// **'当前：{value1}'**
  String centersAfterValue(String value1);

  /// features/centers.dart — centersCloseCompare
  ///
  /// In zh, this message translates to:
  /// **'关闭对比'**
  String get centersCloseCompare;

  /// features/detail.dart — detailBackLibrary
  ///
  /// In zh, this message translates to:
  /// **'返回上一页'**
  String get detailBackLibrary;

  /// features/detail.dart — detailTitle
  ///
  /// In zh, this message translates to:
  /// **'资料详情'**
  String get detailTitle;

  /// features/detail.dart — detailEncrypted
  ///
  /// In zh, this message translates to:
  /// **'已加密'**
  String get detailEncrypted;

  /// features/detail.dart — detailEdit
  ///
  /// In zh, this message translates to:
  /// **'编辑资料'**
  String get detailEdit;

  /// features/detail.dart — detailUnfavorite
  ///
  /// In zh, this message translates to:
  /// **'取消星标'**
  String get detailUnfavorite;

  /// features/detail.dart — detailFavorite
  ///
  /// In zh, this message translates to:
  /// **'添加星标'**
  String get detailFavorite;

  /// features/detail.dart — detailInformationSection
  ///
  /// In zh, this message translates to:
  /// **'资料信息'**
  String get detailInformationSection;

  /// features/detail.dart — detailHideField
  ///
  /// In zh, this message translates to:
  /// **'隐藏{value1}'**
  String detailHideField(String value1);

  /// features/detail.dart — detailShowField
  ///
  /// In zh, this message translates to:
  /// **'显示{value1}'**
  String detailShowField(String value1);

  /// features/detail.dart — detailCopyField
  ///
  /// In zh, this message translates to:
  /// **'复制{value1}'**
  String detailCopyField(String value1);

  /// features/detail.dart — detailCopiedField
  ///
  /// In zh, this message translates to:
  /// **'已复制{value1}，30 秒后尝试清除'**
  String detailCopiedField(String value1);

  /// features/detail.dart — detailHistoryHeading
  ///
  /// In zh, this message translates to:
  /// **'每一次修改，都有迹可循'**
  String get detailHistoryHeading;

  /// features/detail.dart — detailCurrentVersion
  ///
  /// In zh, this message translates to:
  /// **'当前版本 v{revision} · 加密历史'**
  String detailCurrentVersion(String revision);

  /// features/detail.dart — detailOpenHistory
  ///
  /// In zh, this message translates to:
  /// **'查看修改历史'**
  String get detailOpenHistory;

  /// features/detail.dart — detailTimestamps
  ///
  /// In zh, this message translates to:
  /// **'创建时间  {value1}\n最近修改  {value2}'**
  String detailTimestamps(String value1, String value2);

  /// features/detail.dart — detailAutofillTitle
  ///
  /// In zh, this message translates to:
  /// **'启用系统自动填写'**
  String get detailAutofillTitle;

  /// features/detail.dart — detailAutofillHelp
  ///
  /// In zh, this message translates to:
  /// **'请在 Android 设置中选择忆匣作为自动填写服务，再回到目标 App 或网站的登录框。填写前需要解锁并核对目标。'**
  String get detailAutofillHelp;

  /// features/detail.dart — detailAcknowledge
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get detailAcknowledge;

  /// features/detail.dart — detailAutofillLearnMore
  ///
  /// In zh, this message translates to:
  /// **'了解系统自动填写'**
  String get detailAutofillLearnMore;

  /// features/detail.dart — detailDeleteTitle
  ///
  /// In zh, this message translates to:
  /// **'删除这份资料？'**
  String get detailDeleteTitle;

  /// features/detail.dart — detailDeleteDisclosure
  ///
  /// In zh, this message translates to:
  /// **'资料及其加密历史将移入回收站，保留 30 天后彻底删除。同步仍会传播此次删除。'**
  String get detailDeleteDisclosure;

  /// features/detail.dart — detailConfirmDelete
  ///
  /// In zh, this message translates to:
  /// **'确认删除'**
  String get detailConfirmDelete;

  /// features/detail.dart — detailDeleted
  ///
  /// In zh, this message translates to:
  /// **'资料已移入回收站'**
  String get detailDeleted;

  /// features/detail.dart — detailDelete
  ///
  /// In zh, this message translates to:
  /// **'删除资料'**
  String get detailDelete;

  /// features/editor.dart — editorAddFieldTitle
  ///
  /// In zh, this message translates to:
  /// **'添加自定义字段'**
  String get editorAddFieldTitle;

  /// features/editor.dart — editorFieldName
  ///
  /// In zh, this message translates to:
  /// **'字段名称'**
  String get editorFieldName;

  /// features/editor.dart — editorSensitive
  ///
  /// In zh, this message translates to:
  /// **'敏感字段'**
  String get editorSensitive;

  /// features/editor.dart — editorSensitiveHelp
  ///
  /// In zh, this message translates to:
  /// **'默认隐藏，排除在搜索索引之外'**
  String get editorSensitiveHelp;

  /// features/editor.dart — editorAddField
  ///
  /// In zh, this message translates to:
  /// **'添加字段'**
  String get editorAddField;

  /// features/editor.dart — editorFieldExists
  ///
  /// In zh, this message translates to:
  /// **'此字段已存在'**
  String get editorFieldExists;

  /// features/editor.dart — editorSaveTitle
  ///
  /// In zh, this message translates to:
  /// **'确认加密保存资料'**
  String get editorSaveTitle;

  /// features/editor.dart — editorSaveDisclosure
  ///
  /// In zh, this message translates to:
  /// **'名称：{value1}\n分类：{value2}\n字段：{count} 项\n\n将加密保存在这台设备，不会发送至 AI。'**
  String editorSaveDisclosure(String value1, String value2, String count);

  /// features/editor.dart — editorConfirmSave
  ///
  /// In zh, this message translates to:
  /// **'确认保存'**
  String get editorConfirmSave;

  /// features/editor.dart — editorBack
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get editorBack;

  /// features/editor.dart — editorDiscardTitle
  ///
  /// In zh, this message translates to:
  /// **'放弃本次编辑？'**
  String get editorDiscardTitle;

  /// features/editor.dart — editorDiscardDisclosure
  ///
  /// In zh, this message translates to:
  /// **'尚未确认的内容不会保存。'**
  String get editorDiscardDisclosure;

  /// features/editor.dart — editorDiscard
  ///
  /// In zh, this message translates to:
  /// **'放弃编辑'**
  String get editorDiscard;

  /// features/editor.dart — editorNewTitle
  ///
  /// In zh, this message translates to:
  /// **'新建资料'**
  String get editorNewTitle;

  /// features/editor.dart — editorEditTitle
  ///
  /// In zh, this message translates to:
  /// **'编辑资料'**
  String get editorEditTitle;

  /// features/editor.dart — editorEncrypted
  ///
  /// In zh, this message translates to:
  /// **'加密保存'**
  String get editorEncrypted;

  /// features/editor.dart — editorName
  ///
  /// In zh, this message translates to:
  /// **'资料名称'**
  String get editorName;

  /// features/editor.dart — editorNameRequired
  ///
  /// In zh, this message translates to:
  /// **'请填写资料名称'**
  String get editorNameRequired;

  /// features/editor.dart — editorKind
  ///
  /// In zh, this message translates to:
  /// **'资料类型'**
  String get editorKind;

  /// features/editor.dart — editorFieldsSection
  ///
  /// In zh, this message translates to:
  /// **'结构化字段'**
  String get editorFieldsSection;

  /// features/editor.dart — editorGeneratePasswordTooltip
  ///
  /// In zh, this message translates to:
  /// **'设置并生成随机密码'**
  String get editorGeneratePasswordTooltip;

  /// features/editor.dart — editorReplacePasswordTitle
  ///
  /// In zh, this message translates to:
  /// **'替换当前输入的密码？'**
  String get editorReplacePasswordTitle;

  /// features/editor.dart — editorReplacePasswordDisclosure
  ///
  /// In zh, this message translates to:
  /// **'将生成新的随机密码，保存前仍可修改。'**
  String get editorReplacePasswordDisclosure;

  /// features/editor.dart — editorGeneratePassword
  ///
  /// In zh, this message translates to:
  /// **'生成密码'**
  String get editorGeneratePassword;

  /// features/editor.dart — editorPasswordGenerated
  ///
  /// In zh, this message translates to:
  /// **'已生成随机密码，请确认后保存'**
  String get editorPasswordGenerated;

  /// features/editor.dart — editorSensitiveFieldHelp
  ///
  /// In zh, this message translates to:
  /// **'敏感字段 · 不加入搜索索引'**
  String get editorSensitiveFieldHelp;

  /// features/editor.dart — editorTags
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get editorTags;

  /// features/editor.dart — editorTagsHelp
  ///
  /// In zh, this message translates to:
  /// **'使用逗号分隔，例如：工作，设计'**
  String get editorTagsHelp;

  /// features/editor.dart — editorPreviewSave
  ///
  /// In zh, this message translates to:
  /// **'预览并确认保存'**
  String get editorPreviewSave;

  /// features/home.dart — homeSearchInputRequired
  ///
  /// In zh, this message translates to:
  /// **'输入资料名称，或点击下方快捷入口'**
  String get homeSearchInputRequired;

  /// features/home.dart — homeHeading
  ///
  /// In zh, this message translates to:
  /// **'把重要的事，\n安心放在这里。'**
  String get homeHeading;

  /// features/home.dart — homeSubtitle
  ///
  /// In zh, this message translates to:
  /// **'少一点记忆负担，多一点从容。'**
  String get homeSubtitle;

  /// features/home.dart — homeInputHeading
  ///
  /// In zh, this message translates to:
  /// **'让忆匣帮你记得'**
  String get homeInputHeading;

  /// features/home.dart — homeLocalSearch
  ///
  /// In zh, this message translates to:
  /// **'本地搜索'**
  String get homeLocalSearch;

  /// features/home.dart — homeInputHint
  ///
  /// In zh, this message translates to:
  /// **'查找资料，或记住一件事…'**
  String get homeInputHint;

  /// features/home.dart — homeSubmitInput
  ///
  /// In zh, this message translates to:
  /// **'提交智能输入'**
  String get homeSubmitInput;

  /// features/home.dart — homeInputHelp
  ///
  /// In zh, this message translates to:
  /// **'输入名称本地查找，或用「记住…」整理新资料'**
  String get homeInputHelp;

  /// features/home.dart — homeQuickRecord
  ///
  /// In zh, this message translates to:
  /// **'快速记录'**
  String get homeQuickRecord;

  /// features/home.dart — homeQuickRecordHint
  ///
  /// In zh, this message translates to:
  /// **'留住重要信息'**
  String get homeQuickRecordHint;

  /// features/home.dart — homeImageRecognition
  ///
  /// In zh, this message translates to:
  /// **'图片识别'**
  String get homeImageRecognition;

  /// features/home.dart — homeImageRecognitionHint
  ///
  /// In zh, this message translates to:
  /// **'提取图片信息'**
  String get homeImageRecognitionHint;

  /// features/home.dart — homeSecurityCodes
  ///
  /// In zh, this message translates to:
  /// **'验证码'**
  String get homeSecurityCodes;

  /// features/home.dart — homeSecurityCodesHint
  ///
  /// In zh, this message translates to:
  /// **'集中查看'**
  String get homeSecurityCodesHint;

  /// features/home.dart — homePendingHeading
  ///
  /// In zh, this message translates to:
  /// **'待你确认'**
  String get homePendingHeading;

  /// features/home.dart — homeViewAll
  ///
  /// In zh, this message translates to:
  /// **'查看全部  →'**
  String get homeViewAll;

  /// features/home.dart — homeTasksTitle
  ///
  /// In zh, this message translates to:
  /// **'查看待处理事项'**
  String get homeTasksTitle;

  /// features/home.dart — homeTasksHint
  ///
  /// In zh, this message translates to:
  /// **'在验证码中心读取并检查安全邮件'**
  String get homeTasksHint;

  /// features/home.dart — homeRecentHeading
  ///
  /// In zh, this message translates to:
  /// **'最近使用'**
  String get homeRecentHeading;

  /// features/home.dart — homeOpenLibrary
  ///
  /// In zh, this message translates to:
  /// **'打开资料库  →'**
  String get homeOpenLibrary;

  /// features/home.dart — homeEmptyTitle
  ///
  /// In zh, this message translates to:
  /// **'从第一份资料开始'**
  String get homeEmptyTitle;

  /// features/home.dart — homeEmptyMessage
  ///
  /// In zh, this message translates to:
  /// **'这里没有预置数据。手动记录后即可离线查找。'**
  String get homeEmptyMessage;

  /// features/home.dart — homeCreateFirstItem
  ///
  /// In zh, this message translates to:
  /// **'记录第一份资料'**
  String get homeCreateFirstItem;

  /// features/library.dart — libraryTitle
  ///
  /// In zh, this message translates to:
  /// **'私人资料库'**
  String get libraryTitle;

  /// features/library.dart — librarySubtitle
  ///
  /// In zh, this message translates to:
  /// **'妥善收纳，每一份重要。'**
  String get librarySubtitle;

  /// features/library.dart — libraryCreateTooltip
  ///
  /// In zh, this message translates to:
  /// **'新建资料'**
  String get libraryCreateTooltip;

  /// features/library.dart — libraryItemCount
  ///
  /// In zh, this message translates to:
  /// **'{count} 份资料'**
  String libraryItemCount(String count);

  /// features/library.dart — libraryLocalOnly
  ///
  /// In zh, this message translates to:
  /// **'仅保存在此设备'**
  String get libraryLocalOnly;

  /// features/library.dart — libraryEncrypted
  ///
  /// In zh, this message translates to:
  /// **'已加密'**
  String get libraryEncrypted;

  /// features/library.dart — librarySearchHint
  ///
  /// In zh, this message translates to:
  /// **'搜索名称、账号或标签'**
  String get librarySearchHint;

  /// features/library.dart — libraryClearSearch
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get libraryClearSearch;

  /// features/library.dart — libraryAllItems
  ///
  /// In zh, this message translates to:
  /// **'全部资料'**
  String get libraryAllItems;

  /// features/library.dart — libraryFavorites
  ///
  /// In zh, this message translates to:
  /// **'星标'**
  String get libraryFavorites;

  /// features/library.dart — libraryResultCount
  ///
  /// In zh, this message translates to:
  /// **'资料  /  {count}'**
  String libraryResultCount(String count);

  /// features/library.dart — librarySortRecent
  ///
  /// In zh, this message translates to:
  /// **'最近更新'**
  String get librarySortRecent;

  /// features/library.dart — librarySortRecentNotice
  ///
  /// In zh, this message translates to:
  /// **'按最近修改顺序展示'**
  String get librarySortRecentNotice;

  /// features/library.dart — libraryLoadingTitle
  ///
  /// In zh, this message translates to:
  /// **'正在读取资料'**
  String get libraryLoadingTitle;

  /// features/library.dart — libraryLoadingMessage
  ///
  /// In zh, this message translates to:
  /// **'演示加载状态 · 可在下方切换'**
  String get libraryLoadingMessage;

  /// features/library.dart — libraryErrorTitle
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取资料'**
  String get libraryErrorTitle;

  /// features/library.dart — libraryErrorMessage
  ///
  /// In zh, this message translates to:
  /// **'界面预览状态，已保存的加密资料不受影响。'**
  String get libraryErrorMessage;

  /// features/library.dart — libraryReload
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get libraryReload;

  /// features/library.dart — libraryEmptyTitle
  ///
  /// In zh, this message translates to:
  /// **'还没有找到资料'**
  String get libraryEmptyTitle;

  /// features/library.dart — libraryEmptyMessage
  ///
  /// In zh, this message translates to:
  /// **'试试其他关键词，或记录一份新资料。'**
  String get libraryEmptyMessage;

  /// features/library.dart — libraryPreviewTitle
  ///
  /// In zh, this message translates to:
  /// **'界面状态预览'**
  String get libraryPreviewTitle;

  /// features/library.dart — libraryReadyState
  ///
  /// In zh, this message translates to:
  /// **'正常'**
  String get libraryReadyState;

  /// features/library.dart — libraryLoadingState
  ///
  /// In zh, this message translates to:
  /// **'加载'**
  String get libraryLoadingState;

  /// features/library.dart — libraryEmptyState
  ///
  /// In zh, this message translates to:
  /// **'空状态'**
  String get libraryEmptyState;

  /// features/library.dart — libraryErrorState
  ///
  /// In zh, this message translates to:
  /// **'错误'**
  String get libraryErrorState;

  /// features/mail_page.dart — mailAccountRequired
  ///
  /// In zh, this message translates to:
  /// **'请填写邮箱地址；QQ 邮箱还需填写专用授权码。'**
  String get mailAccountRequired;

  /// features/mail_page.dart — mailConfigSaved
  ///
  /// In zh, this message translates to:
  /// **'邮箱配置已加密保存；请在验证码中心读取验证连接。'**
  String get mailConfigSaved;

  /// features/mail_page.dart — mailDisconnectTitle
  ///
  /// In zh, this message translates to:
  /// **'解除邮箱连接？'**
  String get mailDisconnectTitle;

  /// features/mail_page.dart — mailGmailDisconnectDisclosure
  ///
  /// In zh, this message translates to:
  /// **'将请求 Google 撤销授权，并删除本地连接。'**
  String get mailGmailDisconnectDisclosure;

  /// features/mail_page.dart — mailQqDisconnectDisclosure
  ///
  /// In zh, this message translates to:
  /// **'删除本地授权码。QQ 邮箱服务端授权码请到邮箱设置撤销。'**
  String get mailQqDisconnectDisclosure;

  /// features/mail_page.dart — mailDisconnect
  ///
  /// In zh, this message translates to:
  /// **'解除连接'**
  String get mailDisconnect;

  /// features/mail_page.dart — mailRevokeFailed
  ///
  /// In zh, this message translates to:
  /// **'撤销未成功，请在 Google 账号第三方授权页面撤销后重试。'**
  String get mailRevokeFailed;

  /// features/mail_page.dart — mailSettingsTitle
  ///
  /// In zh, this message translates to:
  /// **'邮箱授权管理'**
  String get mailSettingsTitle;

  /// features/mail_page.dart — mailSettingsIntroduction
  ///
  /// In zh, this message translates to:
  /// **'Gmail 通过系统授权，只读邮件；QQ 邮箱通过 IMAP TLS 加密连接，使用专用授权码，只读邮件。'**
  String get mailSettingsIntroduction;

  /// features/mail_page.dart — mailConfiguredSection
  ///
  /// In zh, this message translates to:
  /// **'已配置邮箱'**
  String get mailConfiguredSection;

  /// features/mail_page.dart — mailProviderQq
  ///
  /// In zh, this message translates to:
  /// **'QQ 邮箱'**
  String get mailProviderQq;

  /// features/mail_page.dart — mailProviderStatus
  ///
  /// In zh, this message translates to:
  /// **'{value1} · 读取时验证授权'**
  String mailProviderStatus(String value1);

  /// features/mail_page.dart — mailAddSection
  ///
  /// In zh, this message translates to:
  /// **'添加或更新'**
  String get mailAddSection;

  /// features/mail_page.dart — mailProviderLabel
  ///
  /// In zh, this message translates to:
  /// **'邮箱服务'**
  String get mailProviderLabel;

  /// features/mail_page.dart — mailProviderHelp
  ///
  /// In zh, this message translates to:
  /// **'按已有邮箱选择 Gmail 或 QQ 邮箱。'**
  String get mailProviderHelp;

  /// features/mail_page.dart — mailAddressLabel
  ///
  /// In zh, this message translates to:
  /// **'邮箱地址'**
  String get mailAddressLabel;

  /// features/mail_page.dart — mailAddressHelp
  ///
  /// In zh, this message translates to:
  /// **'从 Gmail 或 QQ 邮箱的账号信息中复制完整邮箱地址。'**
  String get mailAddressHelp;

  /// features/mail_page.dart — mailAuthorizationLabel
  ///
  /// In zh, this message translates to:
  /// **'专用授权码（不是 QQ 密码）'**
  String get mailAuthorizationLabel;

  /// features/mail_page.dart — mailAuthorizationHelp
  ///
  /// In zh, this message translates to:
  /// **'在 QQ 邮箱网页版的设置 → 账号中开启 IMAP，并生成专用授权码。'**
  String get mailAuthorizationHelp;

  /// features/mail_page.dart — mailSaveConfig
  ///
  /// In zh, this message translates to:
  /// **'加密保存邮箱配置'**
  String get mailSaveConfig;

  /// features/mail_page.dart — mailGmailRequirement
  ///
  /// In zh, this message translates to:
  /// **'Gmail 需要设备具备 Google Play 服务；在验证码中心读取时按系统提示授权。'**
  String get mailGmailRequirement;

  /// features/mail_page.dart — mailGmailHelpTitle
  ///
  /// In zh, this message translates to:
  /// **'Gmail 连接帮助（含开发者设置）'**
  String get mailGmailHelpTitle;

  /// features/mail_page.dart — mailGmailDeveloperHelp
  ///
  /// In zh, this message translates to:
  /// **'开发者设置：在 Google Cloud 启用 Gmail API，注册本应用的 Android OAuth 客户端（包名与签名 SHA-1），把自己的邮箱加入测试用户。详细步骤见交付操作清单。'**
  String get mailGmailDeveloperHelp;

  /// features/mail_page.dart — mailFilterAll
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get mailFilterAll;

  /// features/mail_page.dart — mailAuthorizationPending
  ///
  /// In zh, this message translates to:
  /// **'请完成系统授权，返回后继续读取。'**
  String get mailAuthorizationPending;

  /// features/mail_page.dart — mailReadCount
  ///
  /// In zh, this message translates to:
  /// **'读取成功 · {count} 封相关邮件'**
  String mailReadCount(String count);

  /// features/mail_page.dart — mailAuthorizationFailed
  ///
  /// In zh, this message translates to:
  /// **'授权未完成。请检查 Google Play 服务，并在设置 → 邮箱授权管理中查看 Gmail 连接帮助后重试。'**
  String get mailAuthorizationFailed;

  /// features/mail_page.dart — mailEnvelope
  ///
  /// In zh, this message translates to:
  /// **'发件人：{value1}\n邮箱：{value2}\n{value3}'**
  String mailEnvelope(String value1, String value2, String value3);

  /// features/mail_page.dart — mailUnknownDomain
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get mailUnknownDomain;

  /// features/mail_page.dart — mailLinkDomain
  ///
  /// In zh, this message translates to:
  /// **'链接域名：{value1}'**
  String mailLinkDomain(String value1);

  /// features/mail_page.dart — mailLinkCopied
  ///
  /// In zh, this message translates to:
  /// **'链接已复制，请先核对发件人和域名'**
  String get mailLinkCopied;

  /// features/mail_page.dart — mailCopyLink
  ///
  /// In zh, this message translates to:
  /// **'复制此验证链接'**
  String get mailCopyLink;

  /// features/mail_page.dart — mailClose
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get mailClose;

  /// features/mail_page.dart — mailTasksTitle
  ///
  /// In zh, this message translates to:
  /// **'待处理事项'**
  String get mailTasksTitle;

  /// features/mail_page.dart — mailSecurityTitle
  ///
  /// In zh, this message translates to:
  /// **'验证码与安全中心'**
  String get mailSecurityTitle;

  /// features/mail_page.dart — mailSessionNotice
  ///
  /// In zh, this message translates to:
  /// **'仅本次解锁会话保留。验证码可能已失效，以服务端为准。'**
  String get mailSessionNotice;

  /// features/mail_page.dart — mailReading
  ///
  /// In zh, this message translates to:
  /// **'正在读取…'**
  String get mailReading;

  /// features/mail_page.dart — mailReadLatest
  ///
  /// In zh, this message translates to:
  /// **'读取最新邮件 / 重新授权'**
  String get mailReadLatest;

  /// features/mail_page.dart — mailNoAccountTitle
  ///
  /// In zh, this message translates to:
  /// **'尚未连接邮箱'**
  String get mailNoAccountTitle;

  /// features/mail_page.dart — mailNoAccountMessage
  ///
  /// In zh, this message translates to:
  /// **'请在设置 → 邮箱授权管理中添加 Gmail 或 QQ 邮箱。'**
  String get mailNoAccountMessage;

  /// features/mail_page.dart — mailEmptyTitle
  ///
  /// In zh, this message translates to:
  /// **'没有相关邮件'**
  String get mailEmptyTitle;

  /// features/mail_page.dart — mailEmptyMessage
  ///
  /// In zh, this message translates to:
  /// **'读取最近 2 天、最多 30 封邮件；不会下载远程图片或执行邮件内容。'**
  String get mailEmptyMessage;

  /// features/mail_page.dart — mailPossiblyExpired
  ///
  /// In zh, this message translates to:
  /// **'可能已过期'**
  String get mailPossiblyExpired;

  /// features/mail_page.dart — mailRecentlyReceived
  ///
  /// In zh, this message translates to:
  /// **'最近收到'**
  String get mailRecentlyReceived;

  /// features/mail_page.dart — mailCopyCode
  ///
  /// In zh, this message translates to:
  /// **'复制验证码'**
  String get mailCopyCode;

  /// features/mail_page.dart — mailCodeCopied
  ///
  /// In zh, this message translates to:
  /// **'已复制，30 秒后自动清除'**
  String get mailCodeCopied;

  /// features/mail_page.dart — mailViewMail
  ///
  /// In zh, this message translates to:
  /// **'查看邮件与链接'**
  String get mailViewMail;

  /// features/mail_page.dart — mailPendingTitle
  ///
  /// In zh, this message translates to:
  /// **'待核对 · {value1}'**
  String mailPendingTitle(String value1);

  /// features/mail_page.dart — mailCreateAccount
  ///
  /// In zh, this message translates to:
  /// **'核对并创建账号'**
  String get mailCreateAccount;

  /// features/mail_page.dart — mailMarkProcessed
  ///
  /// In zh, this message translates to:
  /// **'标记已处理'**
  String get mailMarkProcessed;

  /// features/mail_page.dart — mailCheckLibrary
  ///
  /// In zh, this message translates to:
  /// **'检查资料库记录'**
  String get mailCheckLibrary;

  /// features/recovery_page.dart — recoveryReadFailed
  ///
  /// In zh, this message translates to:
  /// **'无法读取备份，请重新选择文件。'**
  String get recoveryReadFailed;

  /// features/recovery_page.dart — recoveryFileRequired
  ///
  /// In zh, this message translates to:
  /// **'请先选择备份文件。'**
  String get recoveryFileRequired;

  /// features/recovery_page.dart — recoveryPasswordInvalid
  ///
  /// In zh, this message translates to:
  /// **'新主密码至少 12 字符，两次输入须一致。'**
  String get recoveryPasswordInvalid;

  /// features/recovery_page.dart — recoveryConfirmTitle
  ///
  /// In zh, this message translates to:
  /// **'恢复保险箱？'**
  String get recoveryConfirmTitle;

  /// features/recovery_page.dart — recoveryDisclosure
  ///
  /// In zh, this message translates to:
  /// **'备份中有 {count} 条资料。将创建新的设备密钥并设置新主密码。当前设备的旧库如存在，会保留为加密归档，不合并也不删除。'**
  String recoveryDisclosure(String count);

  /// features/recovery_page.dart — recoveryConfirm
  ///
  /// In zh, this message translates to:
  /// **'确认恢复'**
  String get recoveryConfirm;

  /// features/recovery_page.dart — recoveryFailed
  ///
  /// In zh, this message translates to:
  /// **'恢复未完成，原始文件保留。请检查空间后重试。'**
  String get recoveryFailed;

  /// features/recovery_page.dart — recoveryTitle
  ///
  /// In zh, this message translates to:
  /// **'从加密备份恢复'**
  String get recoveryTitle;

  /// features/recovery_page.dart — recoveryIntroduction
  ///
  /// In zh, this message translates to:
  /// **'用于换机、主密码遗忘或设备密钥丢失。需要以前导出的 .yxb 文件和它对应的备份口令/恢复码。'**
  String get recoveryIntroduction;

  /// features/recovery_page.dart — recoverySelectFile
  ///
  /// In zh, this message translates to:
  /// **'选择加密备份'**
  String get recoverySelectFile;

  /// features/recovery_page.dart — recoverySelectedBytes
  ///
  /// In zh, this message translates to:
  /// **'已选择 {count} 字节，点击更换'**
  String recoverySelectedBytes(String count);

  /// features/recovery_page.dart — recoveryPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'该备份的口令 / 恢复码'**
  String get recoveryPasswordLabel;

  /// features/recovery_page.dart — recoveryNewPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'为恢复后的库设置新主密码'**
  String get recoveryNewPasswordLabel;

  /// features/recovery_page.dart — recoveryRepeatPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'再次输入新主密码'**
  String get recoveryRepeatPasswordLabel;

  /// features/recovery_page.dart — recoveryRecovering
  ///
  /// In zh, this message translates to:
  /// **'正在校验和恢复…'**
  String get recoveryRecovering;

  /// features/recovery_page.dart — recoveryDecryptPreview
  ///
  /// In zh, this message translates to:
  /// **'解密并预览恢复'**
  String get recoveryDecryptPreview;

  /// features/settings.dart — settingsModelConfigSaved
  ///
  /// In zh, this message translates to:
  /// **'模型配置和密钥已加密保存'**
  String get settingsModelConfigSaved;

  /// features/settings.dart — settingsModelConfigSaveFailed
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请检查 HTTPS 地址和解锁状态。'**
  String get settingsModelConfigSaveFailed;

  /// features/settings.dart — settingsModelConnectionSucceeded
  ///
  /// In zh, this message translates to:
  /// **'连接成功，模型已返回内容'**
  String get settingsModelConnectionSucceeded;

  /// features/settings.dart — settingsEndpointLabel
  ///
  /// In zh, this message translates to:
  /// **'接口地址'**
  String get settingsEndpointLabel;

  /// features/settings.dart — settingsEndpointHelp
  ///
  /// In zh, this message translates to:
  /// **'从火山方舟控制台或服务商的接口文档获取。'**
  String get settingsEndpointHelp;

  /// features/settings.dart — settingsKeyLabel
  ///
  /// In zh, this message translates to:
  /// **'密钥'**
  String get settingsKeyLabel;

  /// features/settings.dart — settingsKeyHelp
  ///
  /// In zh, this message translates to:
  /// **'在火山方舟控制台或服务商的密钥管理中创建；只保存在加密保险箱中。'**
  String get settingsKeyHelp;

  /// features/settings.dart — settingsModelLabel
  ///
  /// In zh, this message translates to:
  /// **'模型标识'**
  String get settingsModelLabel;

  /// features/settings.dart — settingsModelHelp
  ///
  /// In zh, this message translates to:
  /// **'从火山方舟控制台或服务商的模型列表复制。'**
  String get settingsModelHelp;

  /// features/settings.dart — settingsProtocolLabel
  ///
  /// In zh, this message translates to:
  /// **'接口协议'**
  String get settingsProtocolLabel;

  /// features/settings.dart — settingsProtocolHelp
  ///
  /// In zh, this message translates to:
  /// **'按服务商接口文档选择，使用默认服务时保留默认选项。'**
  String get settingsProtocolHelp;

  /// features/settings.dart — settingsPromptLabel
  ///
  /// In zh, this message translates to:
  /// **'自定义提示词（可留空）'**
  String get settingsPromptLabel;

  /// features/settings.dart — settingsPromptHelp
  ///
  /// In zh, this message translates to:
  /// **'按自己的提取要求填写，无需获取，不填则保持为空。'**
  String get settingsPromptHelp;

  /// features/settings.dart — settingsAiTitle
  ///
  /// In zh, this message translates to:
  /// **'AI 模型配置'**
  String get settingsAiTitle;

  /// features/settings.dart — settingsAiIntroduction
  ///
  /// In zh, this message translates to:
  /// **'默认豆包 Pro；文字与图片可共用一套服务。'**
  String get settingsAiIntroduction;

  /// features/settings.dart — settingsTextModelSection
  ///
  /// In zh, this message translates to:
  /// **'文字模型'**
  String get settingsTextModelSection;

  /// features/settings.dart — settingsSeparateVision
  ///
  /// In zh, this message translates to:
  /// **'图片模型独立配置'**
  String get settingsSeparateVision;

  /// features/settings.dart — settingsSeparateVisionHelp
  ///
  /// In zh, this message translates to:
  /// **'需要时从服务商获取图片模型配置；关闭时共用文字模型。'**
  String get settingsSeparateVisionHelp;

  /// features/settings.dart — settingsVisionModelSection
  ///
  /// In zh, this message translates to:
  /// **'图片识别模型'**
  String get settingsVisionModelSection;

  /// features/settings.dart — settingsConnecting
  ///
  /// In zh, this message translates to:
  /// **'连接中…'**
  String get settingsConnecting;

  /// features/settings.dart — settingsTestTextConnection
  ///
  /// In zh, this message translates to:
  /// **'测试文字连接'**
  String get settingsTestTextConnection;

  /// features/settings.dart — settingsTestVisionConnection
  ///
  /// In zh, this message translates to:
  /// **'测试图片模型连接'**
  String get settingsTestVisionConnection;

  /// features/settings.dart — settingsSaveModelConfig
  ///
  /// In zh, this message translates to:
  /// **'加密保存配置'**
  String get settingsSaveModelConfig;

  /// features/settings.dart — settingsModelTestNotice
  ///
  /// In zh, this message translates to:
  /// **'连接测试只发送虚构文字。文字与图片系统提示词均已内置并自动生效；图片能力请用虚构测试卡验证。'**
  String get settingsModelTestNotice;

  /// features/settings.dart — settingsAiAuditSection
  ///
  /// In zh, this message translates to:
  /// **'最近提取记录'**
  String get settingsAiAuditSection;

  /// features/settings.dart — settingsAuditImage
  ///
  /// In zh, this message translates to:
  /// **'图片'**
  String get settingsAuditImage;

  /// features/settings.dart — settingsAuditText
  ///
  /// In zh, this message translates to:
  /// **'文字'**
  String get settingsAuditText;

  /// features/settings.dart — settingsAiAudit
  ///
  /// In zh, this message translates to:
  /// **'{value1} · {value2} · {value3}'**
  String settingsAiAudit(String value1, String value2, String value3);

  /// features/settings.dart — settingsAuditPrivacy
  ///
  /// In zh, this message translates to:
  /// **'只记录时间、类型和结果，不记录资料正文。'**
  String get settingsAuditPrivacy;

  /// features/settings.dart — settingsTitle
  ///
  /// In zh, this message translates to:
  /// **'安全与同步'**
  String get settingsTitle;

  /// features/settings.dart — settingsIntroduction
  ///
  /// In zh, this message translates to:
  /// **'资料加密保存在此设备，完全离线可用。'**
  String get settingsIntroduction;

  /// features/settings.dart — settingsProtectionSection
  ///
  /// In zh, this message translates to:
  /// **'解锁与保护'**
  String get settingsProtectionSection;

  /// features/settings.dart — settingsPasswordConfigured
  ///
  /// In zh, this message translates to:
  /// **'主密码已设置'**
  String get settingsPasswordConfigured;

  /// features/settings.dart — settingsPasswordPurpose
  ///
  /// In zh, this message translates to:
  /// **'用于解封此设备上的资料库'**
  String get settingsPasswordPurpose;

  /// features/settings.dart — settingsBiometric
  ///
  /// In zh, this message translates to:
  /// **'指纹 / 人脸解锁'**
  String get settingsBiometric;

  /// features/settings.dart — settingsBiometricHelp
  ///
  /// In zh, this message translates to:
  /// **'仅支持系统强生物识别；不可用时使用主密码'**
  String get settingsBiometricHelp;

  /// features/settings.dart — settingsIdleLock
  ///
  /// In zh, this message translates to:
  /// **'无操作自动锁定'**
  String get settingsIdleLock;

  /// features/settings.dart — settingsIdleLockHelp
  ///
  /// In zh, this message translates to:
  /// **'切后台保留会话；闲置超时或重新启动需解锁'**
  String get settingsIdleLockHelp;

  /// features/settings.dart — settingsLockDurationLabel
  ///
  /// In zh, this message translates to:
  /// **'锁定时间'**
  String get settingsLockDurationLabel;

  /// features/settings.dart — settingsLockMinutes
  ///
  /// In zh, this message translates to:
  /// **'{n} 分钟'**
  String settingsLockMinutes(String n);

  /// features/settings.dart — settingsScreenProtection
  ///
  /// In zh, this message translates to:
  /// **'截屏与录屏保护'**
  String get settingsScreenProtection;

  /// features/settings.dart — settingsScreenProtectionHelp
  ///
  /// In zh, this message translates to:
  /// **'防止系统截屏、录屏与任务预览泄露'**
  String get settingsScreenProtectionHelp;

  /// features/settings.dart — settingsAllowCaptureTitle
  ///
  /// In zh, this message translates to:
  /// **'允许截屏与录屏？'**
  String get settingsAllowCaptureTitle;

  /// features/settings.dart — settingsAllowCaptureDisclosure
  ///
  /// In zh, this message translates to:
  /// **'关闭后，系统截图、录屏和投屏可能捕获当前解锁资料。'**
  String get settingsAllowCaptureDisclosure;

  /// features/settings.dart — settingsAllowCapture
  ///
  /// In zh, this message translates to:
  /// **'允许截屏'**
  String get settingsAllowCapture;

  /// features/settings.dart — settingsLockNow
  ///
  /// In zh, this message translates to:
  /// **'立即锁定资料库'**
  String get settingsLockNow;

  /// features/settings.dart — settingsChangePassword
  ///
  /// In zh, this message translates to:
  /// **'更改主密码'**
  String get settingsChangePassword;

  /// features/settings.dart — settingsIntegrationSection
  ///
  /// In zh, this message translates to:
  /// **'Android 系统集成'**
  String get settingsIntegrationSection;

  /// features/settings.dart — settingsEnableAutofill
  ///
  /// In zh, this message translates to:
  /// **'启用系统自动填写'**
  String get settingsEnableAutofill;

  /// features/settings.dart — settingsAddShortcuts
  ///
  /// In zh, this message translates to:
  /// **'添加桌面长按快捷方式'**
  String get settingsAddShortcuts;

  /// features/settings.dart — settingsShowNotification
  ///
  /// In zh, this message translates to:
  /// **'显示隐私状态通知'**
  String get settingsShowNotification;

  /// features/settings.dart — settingsNotificationPrivacy
  ///
  /// In zh, this message translates to:
  /// **'只显示打开入口，不显示任何密码或验证码'**
  String get settingsNotificationPrivacy;

  /// features/settings.dart — settingsAppearanceSection
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get settingsAppearanceSection;

  /// features/settings.dart — settingsLightTheme
  ///
  /// In zh, this message translates to:
  /// **'浅色外观'**
  String get settingsLightTheme;

  /// features/settings.dart — settingsConnectionsSection
  ///
  /// In zh, this message translates to:
  /// **'连接与配置'**
  String get settingsConnectionsSection;

  /// features/settings.dart — settingsAiSettingsSummary
  ///
  /// In zh, this message translates to:
  /// **'豆包 Pro · 可配置文字与图片模型'**
  String get settingsAiSettingsSummary;

  /// features/settings.dart — settingsOpenMailSettings
  ///
  /// In zh, this message translates to:
  /// **'邮箱授权管理'**
  String get settingsOpenMailSettings;

  /// features/settings.dart — settingsMailboxCount
  ///
  /// In zh, this message translates to:
  /// **'已配置 {count} 个邮箱'**
  String settingsMailboxCount(String count);

  /// features/settings.dart — settingsSyncSection
  ///
  /// In zh, this message translates to:
  /// **'同步与恢复'**
  String get settingsSyncSection;

  /// features/settings.dart — settingsOpenBackup
  ///
  /// In zh, this message translates to:
  /// **'加密备份、恢复与 WebDAV 同步'**
  String get settingsOpenBackup;

  /// features/settings.dart — settingsSystemRequested
  ///
  /// In zh, this message translates to:
  /// **'已请求系统操作'**
  String get settingsSystemRequested;

  /// features/settings.dart — settingsSystemUnavailable
  ///
  /// In zh, this message translates to:
  /// **'系统操作不可用，请在 Android 设置中检查。'**
  String get settingsSystemUnavailable;

  /// features/settings.dart — settingsCurrentPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'当前主密码'**
  String get settingsCurrentPasswordLabel;

  /// features/settings.dart — settingsNewPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'新主密码（至少 12 字符）'**
  String get settingsNewPasswordLabel;

  /// features/settings.dart — settingsRepeatPasswordLabel
  ///
  /// In zh, this message translates to:
  /// **'再次输入新主密码'**
  String get settingsRepeatPasswordLabel;

  /// features/settings.dart — settingsChangePasswordNotice
  ///
  /// In zh, this message translates to:
  /// **'更改后需重新启用生物识别；已有备份仍使用各自的备份口令。'**
  String get settingsChangePasswordNotice;

  /// features/settings.dart — settingsCancelChange
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get settingsCancelChange;

  /// features/settings.dart — settingsPasswordInvalid
  ///
  /// In zh, this message translates to:
  /// **'新密码至少 12 字符，且两次输入须一致'**
  String get settingsPasswordInvalid;

  /// features/settings.dart — settingsConfirmPasswordChange
  ///
  /// In zh, this message translates to:
  /// **'确认更改'**
  String get settingsConfirmPasswordChange;

  /// features/settings.dart — settingsPasswordChanged
  ///
  /// In zh, this message translates to:
  /// **'主密码已更新'**
  String get settingsPasswordChanged;

  /// features/unlock.dart — unlockBrand
  ///
  /// In zh, this message translates to:
  /// **'忆匣 · 私人资料库'**
  String get unlockBrand;

  /// features/unlock.dart — unlockUnavailable
  ///
  /// In zh, this message translates to:
  /// **'资料库暂不可用'**
  String get unlockUnavailable;

  /// features/unlock.dart — unlockSetupGreeting
  ///
  /// In zh, this message translates to:
  /// **'为重要的事，\n设置一把钥匙。'**
  String get unlockSetupGreeting;

  /// features/unlock.dart — unlockGreeting
  ///
  /// In zh, this message translates to:
  /// **'欢迎回来。\n解锁你的私人空间。'**
  String get unlockGreeting;

  /// features/unlock.dart — unlockSetupTitle
  ///
  /// In zh, this message translates to:
  /// **'设置主密码'**
  String get unlockSetupTitle;

  /// features/unlock.dart — unlockPasswordTitle
  ///
  /// In zh, this message translates to:
  /// **'主密码解锁'**
  String get unlockPasswordTitle;

  /// features/unlock.dart — unlockOfflineNotice
  ///
  /// In zh, this message translates to:
  /// **'本地解锁 · 无需联网'**
  String get unlockOfflineNotice;

  /// features/unlock.dart — unlockRecoverBackup
  ///
  /// In zh, this message translates to:
  /// **'从加密备份恢复'**
  String get unlockRecoverBackup;

  /// features/unlock.dart — unlockMasterPassword
  ///
  /// In zh, this message translates to:
  /// **'主密码'**
  String get unlockMasterPassword;

  /// features/unlock.dart — unlockPasswordHelp
  ///
  /// In zh, this message translates to:
  /// **'至少 12 个字符，建议使用较长的独有词组'**
  String get unlockPasswordHelp;

  /// features/unlock.dart — unlockHidePassword
  ///
  /// In zh, this message translates to:
  /// **'隐藏主密码'**
  String get unlockHidePassword;

  /// features/unlock.dart — unlockShowPassword
  ///
  /// In zh, this message translates to:
  /// **'显示主密码'**
  String get unlockShowPassword;

  /// features/unlock.dart — unlockPasswordRequired
  ///
  /// In zh, this message translates to:
  /// **'请输入主密码'**
  String get unlockPasswordRequired;

  /// features/unlock.dart — unlockPasswordTooShort
  ///
  /// In zh, this message translates to:
  /// **'主密码至少 12 个字符'**
  String get unlockPasswordTooShort;

  /// features/unlock.dart — unlockRepeatPassword
  ///
  /// In zh, this message translates to:
  /// **'再次输入主密码'**
  String get unlockRepeatPassword;

  /// features/unlock.dart — unlockPasswordMismatch
  ///
  /// In zh, this message translates to:
  /// **'两次输入不一致'**
  String get unlockPasswordMismatch;

  /// features/unlock.dart — unlockRecoveryWarning
  ///
  /// In zh, this message translates to:
  /// **'请妥善记住主密码，并及时导出加密备份、单独保管恢复码。忘记主密码后可用备份恢复；没有备份、可用主密码或生物识别时，无法找回资料。'**
  String get unlockRecoveryWarning;

  /// features/unlock.dart — unlockAcknowledgeRisk
  ///
  /// In zh, this message translates to:
  /// **'我已理解本地存储与无法找回的风险'**
  String get unlockAcknowledgeRisk;

  /// features/unlock.dart — unlockProcessing
  ///
  /// In zh, this message translates to:
  /// **'正在安全处理…'**
  String get unlockProcessing;

  /// features/unlock.dart — unlockCreateVault
  ///
  /// In zh, this message translates to:
  /// **'创建加密资料库'**
  String get unlockCreateVault;

  /// features/unlock.dart — unlockUnlockVault
  ///
  /// In zh, this message translates to:
  /// **'解锁资料库'**
  String get unlockUnlockVault;

  /// features/unlock.dart — unlockBiometric
  ///
  /// In zh, this message translates to:
  /// **'使用指纹 / 人脸解锁'**
  String get unlockBiometric;

  /// features/unlock.dart — unlockRecheckFile
  ///
  /// In zh, this message translates to:
  /// **'重新检查原文件'**
  String get unlockRecheckFile;

  /// features/unlock.dart — unlockPrivacyNotice
  ///
  /// In zh, this message translates to:
  /// **'本地加密保存\n仅在解锁期间访问资料'**
  String get unlockPrivacyNotice;

  /// main.dart — startupFrameworkFailure
  ///
  /// In zh, this message translates to:
  /// **'界面暂时不可用，请锁定后重试。'**
  String get startupFrameworkFailure;

  /// main.dart — startupSecurityFailure
  ///
  /// In zh, this message translates to:
  /// **'设备安全组件暂不可用。请重新启动应用，勿卸载或清除数据。'**
  String get startupSecurityFailure;

  /// security/failure.dart — failureLocked
  ///
  /// In zh, this message translates to:
  /// **'资料库已锁定，请重新解锁。'**
  String get failureLocked;

  /// security/failure.dart — failureWrongPassword
  ///
  /// In zh, this message translates to:
  /// **'主密码不正确，或密钥文件已损坏。原文件未改动。'**
  String get failureWrongPassword;

  /// security/failure.dart — failureCorrupt
  ///
  /// In zh, this message translates to:
  /// **'资料库完整性检查失败。已停止读取，原文件保留；请勿卸载应用。'**
  String get failureCorrupt;

  /// security/failure.dart — failureUnsupported
  ///
  /// In zh, this message translates to:
  /// **'资料库格式不受支持。请使用兼容版本，原文件未改动。'**
  String get failureUnsupported;

  /// security/failure.dart — failureDeviceKey
  ///
  /// In zh, this message translates to:
  /// **'Android 设备密钥不可用。请勿卸载或清除应用数据。'**
  String get failureDeviceKey;

  /// security/failure.dart — failureBiometricUnavailable
  ///
  /// In zh, this message translates to:
  /// **'当前设备未配置可用的强生物识别，请使用主密码。'**
  String get failureBiometricUnavailable;

  /// security/failure.dart — failureBiometricKey
  ///
  /// In zh, this message translates to:
  /// **'生物识别密钥暂不可用，请重试或使用主密码。已有资料不受影响。'**
  String get failureBiometricKey;

  /// security/failure.dart — failureBiometricInvalidated
  ///
  /// In zh, this message translates to:
  /// **'生物识别已失效，请用主密码解锁后在设置中关闭并重新开启。已有资料不受影响。'**
  String get failureBiometricInvalidated;

  /// security/failure.dart — failureCancelled
  ///
  /// In zh, this message translates to:
  /// **'生物识别已取消，请使用主密码或重试。'**
  String get failureCancelled;

  /// security/failure.dart — failureBusy
  ///
  /// In zh, this message translates to:
  /// **'正在处理，请稍候。'**
  String get failureBusy;

  /// security/failure.dart — failureStorage
  ///
  /// In zh, this message translates to:
  /// **'本地读写失败，请检查可用空间后重试。原资料未被重置。'**
  String get failureStorage;

  /// security/failure.dart — failurePasswordPolicy
  ///
  /// In zh, this message translates to:
  /// **'主密码至少 12 个字符，且 UTF-8 编码不超过 1024 字节。'**
  String get failurePasswordPolicy;

  /// security/failure.dart — failureInterrupted
  ///
  /// In zh, this message translates to:
  /// **'发现中断的初始化文件。为保护数据，已停止自动创建资料库。'**
  String get failureInterrupted;

  /// services/ai_service.dart — aiErrorConfig
  ///
  /// In zh, this message translates to:
  /// **'请填写有效的接口地址、模型标识和密钥。'**
  String get aiErrorConfig;

  /// services/ai_service.dart — aiErrorStructuredResponse
  ///
  /// In zh, this message translates to:
  /// **'模型未返回可用的结构化资料。请补充原始资料后重试或手动录入。'**
  String get aiErrorStructuredResponse;

  /// services/ai_service.dart — aiErrorInputLimit
  ///
  /// In zh, this message translates to:
  /// **'单次文字最多 30000 字符，图片最多 8 MB。'**
  String get aiErrorInputLimit;

  /// services/ai_service.dart — aiErrorAuthorization
  ///
  /// In zh, this message translates to:
  /// **'模型授权失败（{status}），请检查密钥和模型权限。'**
  String aiErrorAuthorization(String status);

  /// services/ai_service.dart — aiErrorRateLimit
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁或额度不足，请稍后重试。'**
  String get aiErrorRateLimit;

  /// services/ai_service.dart — aiErrorRequest
  ///
  /// In zh, this message translates to:
  /// **'模型请求失败（{status}），请检查模型标识和接口地址。'**
  String aiErrorRequest(String status);

  /// services/ai_service.dart — aiErrorMissingText
  ///
  /// In zh, this message translates to:
  /// **'模型响应缺少文本内容。'**
  String get aiErrorMissingText;

  /// services/backup_service.dart — backupErrorVersion
  ///
  /// In zh, this message translates to:
  /// **'不支持的备份版本。'**
  String get backupErrorVersion;

  /// services/backup_service.dart — backupErrorRecordCount
  ///
  /// In zh, this message translates to:
  /// **'备份记录数超出限制或存在重复。'**
  String get backupErrorRecordCount;

  /// services/backup_service.dart — backupErrorHistory
  ///
  /// In zh, this message translates to:
  /// **'备份历史不完整。'**
  String get backupErrorHistory;

  /// services/backup_service.dart — backupErrorDeletion
  ///
  /// In zh, this message translates to:
  /// **'删除记录格式无效。'**
  String get backupErrorDeletion;

  /// services/backup_service.dart — backupErrorTotalLimit
  ///
  /// In zh, this message translates to:
  /// **'资料与历史总量超过备份上限，请整理历史后重试。'**
  String get backupErrorTotalLimit;

  /// services/backup_service.dart — backupErrorSizeLimit
  ///
  /// In zh, this message translates to:
  /// **'备份超过 24 MB，请先整理历史版本。'**
  String get backupErrorSizeLimit;

  /// services/backup_service.dart — backupErrorFileSize
  ///
  /// In zh, this message translates to:
  /// **'备份文件过大。'**
  String get backupErrorFileSize;

  /// services/backup_service.dart — backupErrorDecrypt
  ///
  /// In zh, this message translates to:
  /// **'无法解密备份：密码错误、文件损坏或格式不兼容。原资料未改动。'**
  String get backupErrorDecrypt;

  /// services/backup_service.dart — backupPlanSummary
  ///
  /// In zh, this message translates to:
  /// **'新增 {added} 条 · 更新 {changed} 条 · 删除 {removed} 条 · 冲突副本 {conflicts} 条'**
  String backupPlanSummary(
    String added,
    String changed,
    String removed,
    String conflicts,
  );

  /// services/mail_service.dart — mailErrorSessionEnded
  ///
  /// In zh, this message translates to:
  /// **'邮箱会话已结束。'**
  String get mailErrorSessionEnded;

  /// services/mail_service.dart — mailErrorAccountMismatch
  ///
  /// In zh, this message translates to:
  /// **'Gmail 授权账号与配置不一致，请重新选择账号。'**
  String get mailErrorAccountMismatch;

  /// services/mail_service.dart — mailErrorGmailRead
  ///
  /// In zh, this message translates to:
  /// **'Gmail 读取失败（{status}），请重新授权或检查 Gmail API 是否启用。'**
  String mailErrorGmailRead(String status);

  /// services/mail_service.dart — mailNoSubject
  ///
  /// In zh, this message translates to:
  /// **'(无主题)'**
  String get mailNoSubject;

  /// services/mail_service.dart — mailErrorQqConnection
  ///
  /// In zh, this message translates to:
  /// **'QQ 邮箱连接失败，请检查网络、IMAP 开关和专用授权码。'**
  String get mailErrorQqConnection;

  /// services/secure_http.dart — networkInvalidContent
  ///
  /// In zh, this message translates to:
  /// **'服务返回的内容格式不正确。'**
  String get networkInvalidContent;

  /// services/secure_http.dart — networkInvalidEndpoint
  ///
  /// In zh, this message translates to:
  /// **'请输入不含用户名、密码或片段的 HTTPS 地址。'**
  String get networkInvalidEndpoint;

  /// services/secure_http.dart — networkSessionEnded
  ///
  /// In zh, this message translates to:
  /// **'会话已结束，请重新操作。'**
  String get networkSessionEnded;

  /// services/secure_http.dart — networkResponseTooLarge
  ///
  /// In zh, this message translates to:
  /// **'响应过大，已停止读取。'**
  String get networkResponseTooLarge;

  /// services/secure_http.dart — networkTimeout
  ///
  /// In zh, this message translates to:
  /// **'连接超时，请检查网络后重试。'**
  String get networkTimeout;

  /// services/secure_http.dart — networkConnectionFailed
  ///
  /// In zh, this message translates to:
  /// **'网络连接失败，请检查地址、网络或授权。'**
  String get networkConnectionFailed;

  /// services/sync_service.dart — syncReadFailed
  ///
  /// In zh, this message translates to:
  /// **'同步读取失败（{status}），请检查地址和 WebDAV 授权。'**
  String syncReadFailed(String status);

  /// services/sync_service.dart — syncStrongEtagRequired
  ///
  /// In zh, this message translates to:
  /// **'服务器必须提供强 ETag 才能安全同步，请更换 WebDAV 配置。'**
  String get syncStrongEtagRequired;

  /// services/sync_service.dart — syncConflict
  ///
  /// In zh, this message translates to:
  /// **'远端已被另一台设备更新，请重新同步。本地资料未改动。'**
  String get syncConflict;

  /// services/sync_service.dart — syncWriteFailed
  ///
  /// In zh, this message translates to:
  /// **'同步写入失败（{status}），本地资料未改动。'**
  String syncWriteFailed(String status);

  /// utils/time_format.dart — timeJustNow
  ///
  /// In zh, this message translates to:
  /// **'刚刚'**
  String get timeJustNow;

  /// utils/time_format.dart — timeMinutesAgo
  ///
  /// In zh, this message translates to:
  /// **'{value1} 分钟前'**
  String timeMinutesAgo(String value1);

  /// utils/time_format.dart — timeToday
  ///
  /// In zh, this message translates to:
  /// **'今天 {value1}:{value2}'**
  String timeToday(String value1, String value2);

  /// utils/time_format.dart — timeYesterday
  ///
  /// In zh, this message translates to:
  /// **'昨天'**
  String get timeYesterday;

  /// utils/time_format.dart — timeDate
  ///
  /// In zh, this message translates to:
  /// **'{value1}年{value2}月{value3}日'**
  String timeDate(String value1, String value2, String value3);

  /// libraryKindAccount — libraryKindAccount
  ///
  /// In zh, this message translates to:
  /// **'账号密码'**
  String get libraryKindAccount;

  /// 类型模板 — libraryKindFinance
  ///
  /// In zh, this message translates to:
  /// **'银行卡与金融'**
  String get libraryKindFinance;

  /// libraryKindIdentity — libraryKindIdentity
  ///
  /// In zh, this message translates to:
  /// **'身份证件'**
  String get libraryKindIdentity;

  /// libraryKindDevice — libraryKindDevice
  ///
  /// In zh, this message translates to:
  /// **'设备与网络'**
  String get libraryKindDevice;

  /// libraryKindNote — libraryKindNote
  ///
  /// In zh, this message translates to:
  /// **'私人笔记'**
  String get libraryKindNote;

  /// appRomanizedBrand — appRomanizedBrand
  ///
  /// In zh, this message translates to:
  /// **'Y I X I A'**
  String get appRomanizedBrand;

  /// homeEyebrow — homeEyebrow
  ///
  /// In zh, this message translates to:
  /// **'YOUR PRIVATE SPACE'**
  String get homeEyebrow;

  /// commonItemMetadata — commonItemMetadata
  ///
  /// In zh, this message translates to:
  /// **'{kind}  ·  {modified}'**
  String commonItemMetadata(String kind, String modified);

  /// historyVersionTitle — historyVersionTitle
  ///
  /// In zh, this message translates to:
  /// **'v{revision} · {title}'**
  String historyVersionTitle(String revision, String title);

  /// historyCompareTitle — historyCompareTitle
  ///
  /// In zh, this message translates to:
  /// **'v{before} → v{after}'**
  String historyCompareTitle(String before, String after);

  /// detailTag — detailTag
  ///
  /// In zh, this message translates to:
  /// **'# {tag}'**
  String detailTag(String tag);

  /// mailReadState — mailReadState
  ///
  /// In zh, this message translates to:
  /// **'{email}：{state}'**
  String mailReadState(String email, String state);

  /// mailReceivedMetadata — mailReceivedMetadata
  ///
  /// In zh, this message translates to:
  /// **'{sender}\n{account} · {time}'**
  String mailReceivedMetadata(String sender, String account, String time);

  /// backupFileAddressExample — backupFileAddressExample
  ///
  /// In zh, this message translates to:
  /// **'https://dav.example.com/vault/yixia.yxb'**
  String get backupFileAddressExample;

  /// settingsProtocolOpenAi — settingsProtocolOpenAi
  ///
  /// In zh, this message translates to:
  /// **'OpenAI 兼容'**
  String get settingsProtocolOpenAi;

  /// settingsProtocolAnthropic — settingsProtocolAnthropic
  ///
  /// In zh, this message translates to:
  /// **'Anthropic'**
  String get settingsProtocolAnthropic;

  /// mailProviderGmail — mailProviderGmail
  ///
  /// In zh, this message translates to:
  /// **'Gmail'**
  String get mailProviderGmail;

  /// mailCategoryCode — mailCategoryCode
  ///
  /// In zh, this message translates to:
  /// **'验证码'**
  String get mailCategoryCode;

  /// mailCategoryReset — mailCategoryReset
  ///
  /// In zh, this message translates to:
  /// **'密码重置'**
  String get mailCategoryReset;

  /// mailCategoryWelcome — mailCategoryWelcome
  ///
  /// In zh, this message translates to:
  /// **'注册成功'**
  String get mailCategoryWelcome;

  /// mailCategoryNotice — mailCategoryNotice
  ///
  /// In zh, this message translates to:
  /// **'安全提醒'**
  String get mailCategoryNotice;

  /// 同步冲突副本的标题，保留既有生成格式
  ///
  /// In zh, this message translates to:
  /// **'{title}（冲突副本）'**
  String backupConflictTitle(String title);

  /// 类型模板 — templateChoose
  ///
  /// In zh, this message translates to:
  /// **'选择资料模板'**
  String get templateChoose;

  /// 类型模板 — templateChooseHelp
  ///
  /// In zh, this message translates to:
  /// **'先选一种模板，只填写需要的核心信息。'**
  String get templateChooseHelp;

  /// 类型模板 — templateCommon
  ///
  /// In zh, this message translates to:
  /// **'常用模板'**
  String get templateCommon;

  /// 类型模板 — templateOther
  ///
  /// In zh, this message translates to:
  /// **'其他模板'**
  String get templateOther;

  /// 类型模板 — templateCustom
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get templateCustom;

  /// 类型模板 — templateWebAccount
  ///
  /// In zh, this message translates to:
  /// **'网站/应用账号'**
  String get templateWebAccount;

  /// 类型模板 — templateEmailAccount
  ///
  /// In zh, this message translates to:
  /// **'邮箱账号'**
  String get templateEmailAccount;

  /// 类型模板 — templateBankCard
  ///
  /// In zh, this message translates to:
  /// **'银行卡'**
  String get templateBankCard;

  /// 类型模板 — templateSecurities
  ///
  /// In zh, this message translates to:
  /// **'证券/基金账户'**
  String get templateSecurities;

  /// 类型模板 — templatePayment
  ///
  /// In zh, this message translates to:
  /// **'支付/理财账户'**
  String get templatePayment;

  /// 类型模板 — templateCnId
  ///
  /// In zh, this message translates to:
  /// **'居民身份证'**
  String get templateCnId;

  /// 类型模板 — templatePassport
  ///
  /// In zh, this message translates to:
  /// **'护照'**
  String get templatePassport;

  /// 类型模板 — templateDriver
  ///
  /// In zh, this message translates to:
  /// **'驾驶证'**
  String get templateDriver;

  /// 类型模板 — templateSocial
  ///
  /// In zh, this message translates to:
  /// **'社保卡/医保卡'**
  String get templateSocial;

  /// 类型模板 — templateOtherId
  ///
  /// In zh, this message translates to:
  /// **'其他证件'**
  String get templateOtherId;

  /// 类型模板 — templateWifi
  ///
  /// In zh, this message translates to:
  /// **'Wi-Fi'**
  String get templateWifi;

  /// 类型模板 — templateDevice
  ///
  /// In zh, this message translates to:
  /// **'路由器/设备'**
  String get templateDevice;

  /// 类型模板 — templateNote
  ///
  /// In zh, this message translates to:
  /// **'普通笔记'**
  String get templateNote;

  /// 类型模板 — templateRecovery
  ///
  /// In zh, this message translates to:
  /// **'恢复码/安全笔记'**
  String get templateRecovery;

  /// 类型模板 — templateCore
  ///
  /// In zh, this message translates to:
  /// **'核心信息'**
  String get templateCore;

  /// 类型模板 — templateMore
  ///
  /// In zh, this message translates to:
  /// **'更多字段'**
  String get templateMore;

  /// 类型模板 — templateExtra
  ///
  /// In zh, this message translates to:
  /// **'自定义字段'**
  String get templateExtra;

  /// 类型模板 — templateChange
  ///
  /// In zh, this message translates to:
  /// **'更换模板'**
  String get templateChange;

  /// 类型模板 — templateRequired
  ///
  /// In zh, this message translates to:
  /// **'请填写此项'**
  String get templateRequired;

  /// 类型模板 — templateCardLength
  ///
  /// In zh, this message translates to:
  /// **'卡号须为 13–19 位数字'**
  String get templateCardLength;

  /// 类型模板 — templateLuhn
  ///
  /// In zh, this message translates to:
  /// **'卡号校验未通过，请核对'**
  String get templateLuhn;

  /// 类型模板 — templateExpiryInvalid
  ///
  /// In zh, this message translates to:
  /// **'请填写有效月份，格式为 MM/YY'**
  String get templateExpiryInvalid;

  /// 类型模板 — templateDateInvalid
  ///
  /// In zh, this message translates to:
  /// **'请填写有效日期，格式为 YYYY-MM-DD'**
  String get templateDateInvalid;

  /// 类型模板 — templateRangeInvalid
  ///
  /// In zh, this message translates to:
  /// **'请填写起止日期，终止日期须晚于起始日期；终止可填长期'**
  String get templateRangeInvalid;

  /// 类型模板 — templateIdInvalid
  ///
  /// In zh, this message translates to:
  /// **'请填写 18 位身份证号码，出生日期须有效'**
  String get templateIdInvalid;

  /// 类型模板 — templateIdChecksum
  ///
  /// In zh, this message translates to:
  /// **'校验位不符，请核对；确认号码后可继续保存'**
  String get templateIdChecksum;

  /// 类型模板 — templateIdLegacy
  ///
  /// In zh, this message translates to:
  /// **'一代身份证已停用，请核对'**
  String get templateIdLegacy;

  /// 类型模板 — templateCvvInvalid
  ///
  /// In zh, this message translates to:
  /// **'安全码须为 3–4 位数字'**
  String get templateCvvInvalid;

  /// 类型模板 — templatePinWarning
  ///
  /// In zh, this message translates to:
  /// **'取款密码通常为 6 位数字，请核对'**
  String get templatePinWarning;

  /// 类型模板 — templatePhoneWarning
  ///
  /// In zh, this message translates to:
  /// **'可能不是大陆手机号'**
  String get templatePhoneWarning;

  /// 类型模板 — templateEmailInvalid
  ///
  /// In zh, this message translates to:
  /// **'请填写包含 @ 和完整域名的邮箱地址'**
  String get templateEmailInvalid;

  /// 类型模板 — templateUrlInvalid
  ///
  /// In zh, this message translates to:
  /// **'请填写网址或域名，例如 taobao.com；网站的中文名请写在资料名称里'**
  String get templateUrlInvalid;

  /// 类型模板 — templatePackageInvalid
  ///
  /// In zh, this message translates to:
  /// **'请填写有效的应用包名，每行一个，例如 com.tencent.mm'**
  String get templatePackageInvalid;

  /// 类型模板 — templateAccountRequired
  ///
  /// In zh, this message translates to:
  /// **'账号、密码至少填写一项；第三方登录可在更多字段选择登录方式'**
  String get templateAccountRequired;

  /// 类型模板 — templateWhitespace
  ///
  /// In zh, this message translates to:
  /// **'账号或密码首尾含空格，确认保留？'**
  String get templateWhitespace;

  /// 类型模板 — templateConfirmWarnings
  ///
  /// In zh, this message translates to:
  /// **'请核对以下提示'**
  String get templateConfirmWarnings;

  /// 类型模板 — templateKeepValues
  ///
  /// In zh, this message translates to:
  /// **'核对无误，继续'**
  String get templateKeepValues;

  /// 类型模板 — templateNoAutofill
  ///
  /// In zh, this message translates to:
  /// **'未填写网站或应用包名，系统自动填写时不会自动匹配此账号'**
  String get templateNoAutofill;

  /// 类型模板 — templateWeak
  ///
  /// In zh, this message translates to:
  /// **'密码强度：弱'**
  String get templateWeak;

  /// 类型模板 — templateMedium
  ///
  /// In zh, this message translates to:
  /// **'密码强度：中'**
  String get templateMedium;

  /// 类型模板 — templateStrong
  ///
  /// In zh, this message translates to:
  /// **'密码强度：强'**
  String get templateStrong;

  /// 类型模板 — templateWifiWarning
  ///
  /// In zh, this message translates to:
  /// **'WPA / WPA2 密码通常为 8–63 位，请核对'**
  String get templateWifiWarning;

  /// 类型模板 — templateArchiveWarning
  ///
  /// In zh, this message translates to:
  /// **'档案编号通常为 12 位数字，请核对'**
  String get templateArchiveWarning;

  /// 类型模板 — templateIdentityMismatch
  ///
  /// In zh, this message translates to:
  /// **'性别或出生日期与号码不一致，请核对'**
  String get templateIdentityMismatch;

  /// 类型模板 — templateRangeWarning
  ///
  /// In zh, this message translates to:
  /// **'证件有效期限通常为 5、10 或 20 年，请核对'**
  String get templateRangeWarning;

  /// 类型模板 — templateRecoveryNotice
  ///
  /// In zh, this message translates to:
  /// **'忆匣自己的备份恢复码须另存在资料库之外，否则忘记主密码时无法取出。'**
  String get templateRecoveryNotice;

  /// 类型模板 — templateExpired
  ///
  /// In zh, this message translates to:
  /// **'已过期'**
  String get templateExpired;

  /// 类型模板 — templateExpiring
  ///
  /// In zh, this message translates to:
  /// **'即将到期'**
  String get templateExpiring;

  /// 类型模板 — templateCopyReceipt
  ///
  /// In zh, this message translates to:
  /// **'复制收款信息'**
  String get templateCopyReceipt;

  /// 类型模板 — templateCopiedReceipt
  ///
  /// In zh, this message translates to:
  /// **'收款信息已复制，30 秒后清除'**
  String get templateCopiedReceipt;

  /// 类型模板 — templateCvvHint
  ///
  /// In zh, this message translates to:
  /// **'卡背面签名栏旁的 3 位数字'**
  String get templateCvvHint;

  /// 类型模板 — templateLongTerm
  ///
  /// In zh, this message translates to:
  /// **'长期'**
  String get templateLongTerm;

  /// 类型模板 — templateUsed
  ///
  /// In zh, this message translates to:
  /// **'已使用'**
  String get templateUsed;

  /// 类型模板 — templateMarkUsed
  ///
  /// In zh, this message translates to:
  /// **'标记已使用'**
  String get templateMarkUsed;

  /// 类型模板 — templateOpenWebsite
  ///
  /// In zh, this message translates to:
  /// **'打开网站'**
  String get templateOpenWebsite;

  /// 类型模板 — templateOpenFailed
  ///
  /// In zh, this message translates to:
  /// **'无法打开网站，请检查网址或系统浏览器'**
  String get templateOpenFailed;

  /// 类型模板 — templateNoPassword
  ///
  /// In zh, this message translates to:
  /// **'无独立密码'**
  String get templateNoPassword;

  /// 类型模板 — templateDomainHint
  ///
  /// In zh, this message translates to:
  /// **'例如 taobao.com'**
  String get templateDomainHint;

  /// 类型模板 — templateDateHint
  ///
  /// In zh, this message translates to:
  /// **'YYYY-MM-DD'**
  String get templateDateHint;

  /// 类型模板 — templateRangeHint
  ///
  /// In zh, this message translates to:
  /// **'YYYY-MM-DD 至 YYYY-MM-DD，或长期'**
  String get templateRangeHint;

  /// 类型模板 — templateExpiryHint
  ///
  /// In zh, this message translates to:
  /// **'MM/YY'**
  String get templateExpiryHint;

  /// 类型模板 — templateTail
  ///
  /// In zh, this message translates to:
  /// **'•••• {tail}'**
  String templateTail(String tail);

  /// 类型模板 — templateBankSubtitle
  ///
  /// In zh, this message translates to:
  /// **'{bank} · {type} · 尾号 {tail}'**
  String templateBankSubtitle(String bank, String type, String tail);

  /// 类型模板 — templateAccountSubtitle
  ///
  /// In zh, this message translates to:
  /// **'{account} · {domain}'**
  String templateAccountSubtitle(String account, String domain);

  /// 类型模板 — templateBankTitle
  ///
  /// In zh, this message translates to:
  /// **'{bank} {type} · 尾号 {tail}'**
  String templateBankTitle(String bank, String type, String tail);

  /// 类型模板 — templateNamedTitle
  ///
  /// In zh, this message translates to:
  /// **'{template} · {name}'**
  String templateNamedTitle(String template, String name);

  /// 类型模板 — templateReceipt
  ///
  /// In zh, this message translates to:
  /// **'户名：{holder}\n卡号：{number}\n开户行：{bank}'**
  String templateReceipt(String holder, String number, String bank);

  /// 类型模板 — templateCodeCount
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 个备用码'**
  String templateCodeCount(String count);

  /// 类型模板 — templateFederated
  ///
  /// In zh, this message translates to:
  /// **'通过{method}登录，无独立密码'**
  String templateFederated(String method);

  /// 类型模板 — templateWarningField
  ///
  /// In zh, this message translates to:
  /// **'{field}：{warning}'**
  String templateWarningField(String field, String warning);

  /// 半开放字段的常用名单入口
  ///
  /// In zh, this message translates to:
  /// **'常用选项'**
  String get templateChooseValue;

  /// features/template_field.dart — suggestionSearchHint
  ///
  /// In zh, this message translates to:
  /// **'输入名称或拼音搜索'**
  String get suggestionSearchHint;

  /// No description provided for @autofillReasonAssociated.
  ///
  /// In zh, this message translates to:
  /// **'已关联此应用'**
  String get autofillReasonAssociated;

  /// No description provided for @autofillReasonWebsite.
  ///
  /// In zh, this message translates to:
  /// **'同网站'**
  String get autofillReasonWebsite;

  /// No description provided for @autofillReasonFrequent.
  ///
  /// In zh, this message translates to:
  /// **'常用'**
  String get autofillReasonFrequent;

  /// No description provided for @autofillNewLogin.
  ///
  /// In zh, this message translates to:
  /// **'检测到新的登录信息'**
  String get autofillNewLogin;

  /// No description provided for @autofillSharedDraft.
  ///
  /// In zh, this message translates to:
  /// **'分享的资料'**
  String get autofillSharedDraft;

  /// No description provided for @templateDial.
  ///
  /// In zh, this message translates to:
  /// **'拨打客服'**
  String get templateDial;

  /// No description provided for @detailCreateRelated.
  ///
  /// In zh, this message translates to:
  /// **'再记一个同类'**
  String get detailCreateRelated;

  /// No description provided for @detailDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'复制为新条目'**
  String get detailDuplicate;

  /// No description provided for @detailDuplicateTitle.
  ///
  /// In zh, this message translates to:
  /// **'{title} 副本'**
  String detailDuplicateTitle(String title);

  /// No description provided for @generatorTitle.
  ///
  /// In zh, this message translates to:
  /// **'密码生成器'**
  String get generatorTitle;

  /// No description provided for @generatorLength.
  ///
  /// In zh, this message translates to:
  /// **'长度：{length}'**
  String generatorLength(int length);

  /// No description provided for @generatorUpper.
  ///
  /// In zh, this message translates to:
  /// **'大写字母'**
  String get generatorUpper;

  /// No description provided for @generatorLower.
  ///
  /// In zh, this message translates to:
  /// **'小写字母'**
  String get generatorLower;

  /// No description provided for @generatorDigits.
  ///
  /// In zh, this message translates to:
  /// **'数字'**
  String get generatorDigits;

  /// No description provided for @generatorSymbols.
  ///
  /// In zh, this message translates to:
  /// **'符号'**
  String get generatorSymbols;

  /// No description provided for @generatorExclude.
  ///
  /// In zh, this message translates to:
  /// **'排除易混字符'**
  String get generatorExclude;

  /// No description provided for @generatorEmpty.
  ///
  /// In zh, this message translates to:
  /// **'请至少选择一种字符集'**
  String get generatorEmpty;

  /// No description provided for @aiModeExtract.
  ///
  /// In zh, this message translates to:
  /// **'录入解析'**
  String get aiModeExtract;

  /// No description provided for @aiModeSearch.
  ///
  /// In zh, this message translates to:
  /// **'自然语言查找'**
  String get aiModeSearch;

  /// No description provided for @aiModeOrganize.
  ///
  /// In zh, this message translates to:
  /// **'整理建议'**
  String get aiModeOrganize;

  /// No description provided for @aiModeMaintain.
  ///
  /// In zh, this message translates to:
  /// **'补全与维护'**
  String get aiModeMaintain;

  /// No description provided for @aiRunTask.
  ///
  /// In zh, this message translates to:
  /// **'请管家帮忙'**
  String get aiRunTask;

  /// No description provided for @aiTaskIntroduction.
  ///
  /// In zh, this message translates to:
  /// **'Boss，把杂乱资料交给管家，或用自然语言查找、整理和检查保险库。建议均先核对再保存。'**
  String get aiTaskIntroduction;

  /// No description provided for @aiVaultDisclosure.
  ///
  /// In zh, this message translates to:
  /// **'本次会把保险库资料发送到所配置的 AI 服务，用于查找、整理或维护；结果不会自动修改资料。'**
  String get aiVaultDisclosure;

  /// No description provided for @aiReviewNotice.
  ///
  /// In zh, this message translates to:
  /// **'AI 建议仅供核对；不确定项已标记。请与原始资料核实后保存，缺失信息请自行补充。'**
  String get aiReviewNotice;

  /// No description provided for @aiNoResults.
  ///
  /// In zh, this message translates to:
  /// **'没有找到可确认的资料或建议，请换一种描述。'**
  String get aiNoResults;

  /// No description provided for @aiReviewProposal.
  ///
  /// In zh, this message translates to:
  /// **'核对并编辑建议'**
  String get aiReviewProposal;

  /// No description provided for @aiInvalidResult.
  ///
  /// In zh, this message translates to:
  /// **'AI 返回的结构或资料引用无效，请重试。'**
  String get aiInvalidResult;

  /// No description provided for @aiParseWithAi.
  ///
  /// In zh, this message translates to:
  /// **'交给 AI 整理'**
  String get aiParseWithAi;

  /// No description provided for @aiDraftHelp.
  ///
  /// In zh, this message translates to:
  /// **'规则未能完整归类，原文已保留。可让 AI 整理，再核对草稿。'**
  String get aiDraftHelp;

  /// No description provided for @aiUnavailableKeptDraft.
  ///
  /// In zh, this message translates to:
  /// **'AI 暂不可用，已保留原文与规则草稿，可手动补充或重试。'**
  String get aiUnavailableKeptDraft;

  /// No description provided for @aiEditorAssist.
  ///
  /// In zh, this message translates to:
  /// **'AI 整理当前草稿'**
  String get aiEditorAssist;

  /// No description provided for @aiMaintainItem.
  ///
  /// In zh, this message translates to:
  /// **'AI 检查与整理'**
  String get aiMaintainItem;

  /// No description provided for @aiUncertain.
  ///
  /// In zh, this message translates to:
  /// **'需 Boss 核对'**
  String get aiUncertain;

  /// No description provided for @librarySortTitle.
  ///
  /// In zh, this message translates to:
  /// **'按名称'**
  String get librarySortTitle;

  /// No description provided for @librarySortOldest.
  ///
  /// In zh, this message translates to:
  /// **'最早修改'**
  String get librarySortOldest;

  /// No description provided for @librarySortLabel.
  ///
  /// In zh, this message translates to:
  /// **'排序方式'**
  String get librarySortLabel;

  /// No description provided for @autofillSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索可填写资料'**
  String get autofillSearch;

  /// No description provided for @handoffWaiting.
  ///
  /// In zh, this message translates to:
  /// **'已保留新的带入内容，请先完成或退出当前操作，再处理下一份。'**
  String get handoffWaiting;

  /// No description provided for @editorLeaveTitle.
  ///
  /// In zh, this message translates to:
  /// **'离开当前草稿？'**
  String get editorLeaveTitle;

  /// No description provided for @editorLeaveMessage.
  ///
  /// In zh, this message translates to:
  /// **'尚未保存的修改会丢失，是否放弃并离开？'**
  String get editorLeaveMessage;

  /// No description provided for @editorLeaveAction.
  ///
  /// In zh, this message translates to:
  /// **'放弃并离开'**
  String get editorLeaveAction;

  /// No description provided for @aiDailyCleared.
  ///
  /// In zh, this message translates to:
  /// **'前一天的 AI 输入与历史已清理，请重新输入。'**
  String get aiDailyCleared;

  /// No description provided for @aiFieldReview.
  ///
  /// In zh, this message translates to:
  /// **'{field}：需 Boss 核对字段归类或原始内容。'**
  String aiFieldReview(String field);

  /// No description provided for @aiMaintenanceCount.
  ///
  /// In zh, this message translates to:
  /// **'有 {count} 份资料的核心字段尚不完整，可请管家列出补全建议。'**
  String aiMaintenanceCount(int count);

  /// No description provided for @passwordHealthTitle.
  ///
  /// In zh, this message translates to:
  /// **'密码检查'**
  String get passwordHealthTitle;

  /// No description provided for @passwordHealthHelp.
  ///
  /// In zh, this message translates to:
  /// **'在本机检查短密码与重复密码，点选资料可修改；检查结果不会上传。'**
  String get passwordHealthHelp;

  /// No description provided for @passwordHealthClear.
  ///
  /// In zh, this message translates to:
  /// **'暂未发现短密码或重复密码。'**
  String get passwordHealthClear;

  /// No description provided for @passwordHealthReused.
  ///
  /// In zh, this message translates to:
  /// **'与其他资料使用了相同密码，建议改用独立密码。'**
  String get passwordHealthReused;

  /// No description provided for @passwordHealthWeak.
  ///
  /// In zh, this message translates to:
  /// **'密码较短或字符重复，建议生成更长的密码。'**
  String get passwordHealthWeak;

  /// No description provided for @autofillLoginQuestion.
  ///
  /// In zh, this message translates to:
  /// **'登录成功了吗？'**
  String get autofillLoginQuestion;

  /// No description provided for @autofillLoginExplanation.
  ///
  /// In zh, this message translates to:
  /// **'只有你确认成功，忆匣才会记住此次资料与应用或网站的关联。忽略或选择失败都不会学习。'**
  String get autofillLoginExplanation;

  /// No description provided for @autofillLoginSucceeded.
  ///
  /// In zh, this message translates to:
  /// **'成功，记住关联'**
  String get autofillLoginSucceeded;

  /// No description provided for @autofillLoginFailed.
  ///
  /// In zh, this message translates to:
  /// **'失败，不记住'**
  String get autofillLoginFailed;

  /// No description provided for @trashTitle.
  ///
  /// In zh, this message translates to:
  /// **'回收站'**
  String get trashTitle;

  /// No description provided for @trashDescription.
  ///
  /// In zh, this message translates to:
  /// **'删除的资料保留 30 天，到期后彻底删除。恢复会保留内容，并作为新的资料重新加入，避免旧的同步删除记录再次生效。'**
  String get trashDescription;

  /// No description provided for @trashEmpty.
  ///
  /// In zh, this message translates to:
  /// **'回收站为空'**
  String get trashEmpty;

  /// No description provided for @trashEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'删除的资料会暂存在这里。'**
  String get trashEmptyMessage;

  /// No description provided for @trashRestore.
  ///
  /// In zh, this message translates to:
  /// **'恢复'**
  String get trashRestore;

  /// No description provided for @trashRestored.
  ///
  /// In zh, this message translates to:
  /// **'资料已恢复'**
  String get trashRestored;

  /// No description provided for @trashDeleteForever.
  ///
  /// In zh, this message translates to:
  /// **'彻底删除'**
  String get trashDeleteForever;

  /// No description provided for @trashDeleteQuestion.
  ///
  /// In zh, this message translates to:
  /// **'彻底删除这份资料？'**
  String get trashDeleteQuestion;

  /// No description provided for @trashDeleteWarning.
  ///
  /// In zh, this message translates to:
  /// **'资料及其历史将从本机彻底删除，无法从回收站恢复。同步删除记录仍会保留。'**
  String get trashDeleteWarning;

  /// No description provided for @trashEmptyAction.
  ///
  /// In zh, this message translates to:
  /// **'清空回收站'**
  String get trashEmptyAction;

  /// No description provided for @trashEmptyQuestion.
  ///
  /// In zh, this message translates to:
  /// **'清空回收站？'**
  String get trashEmptyQuestion;

  /// No description provided for @trashEmptyWarning.
  ///
  /// In zh, this message translates to:
  /// **'回收站中的全部资料及历史将从本机彻底删除，此操作无法撤销。'**
  String get trashEmptyWarning;

  /// No description provided for @trashDeletedAt.
  ///
  /// In zh, this message translates to:
  /// **'删除于 {date}'**
  String trashDeletedAt(String date);

  /// No description provided for @trashDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已彻底删除'**
  String get trashDeleted;

  /// No description provided for @credentialPasskey.
  ///
  /// In zh, this message translates to:
  /// **'通行密钥'**
  String get credentialPasskey;

  /// No description provided for @credentialTitle.
  ///
  /// In zh, this message translates to:
  /// **'密码与通行密钥'**
  String get credentialTitle;

  /// No description provided for @credentialFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法完成凭据请求，请取消后从原应用重试。'**
  String get credentialFailed;

  /// No description provided for @credentialCreatePasskey.
  ///
  /// In zh, this message translates to:
  /// **'创建通行密钥'**
  String get credentialCreatePasskey;

  /// No description provided for @credentialStorageHelp.
  ///
  /// In zh, this message translates to:
  /// **'通行密钥将加密保存在保险库中，并随加密备份和同步迁移；删除后进入回收站。'**
  String get credentialStorageHelp;

  /// No description provided for @credentialNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有可用的凭据'**
  String get credentialNoMatch;

  /// No description provided for @credentialNoMatchHelp.
  ///
  /// In zh, this message translates to:
  /// **'该凭据可能已被删除或更改，请返回原应用重新选择。'**
  String get credentialNoMatchHelp;

  /// No description provided for @credentialSelectHelp.
  ///
  /// In zh, this message translates to:
  /// **'点选凭据以确认向上方来源提供登录信息。此通道不会再次询问登录是否成功。'**
  String get credentialSelectHelp;

  /// No description provided for @credentialProvider.
  ///
  /// In zh, this message translates to:
  /// **'系统密码与通行密钥提供器'**
  String get credentialProvider;

  /// No description provided for @credentialStatusLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取系统状态…'**
  String get credentialStatusLoading;

  /// No description provided for @credentialUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'需要 Android 14 或更高版本；原自动填写仍可使用。'**
  String get credentialUnsupported;

  /// No description provided for @credentialEnabled.
  ///
  /// In zh, this message translates to:
  /// **'已启用 · 点按管理系统设置'**
  String get credentialEnabled;

  /// No description provided for @credentialDisabled.
  ///
  /// In zh, this message translates to:
  /// **'未启用 · 点按前往系统设置'**
  String get credentialDisabled;

  /// No description provided for @credentialTarget.
  ///
  /// In zh, this message translates to:
  /// **'请求来源：{target}'**
  String credentialTarget(String target);

  /// No description provided for @credentialPasskeySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{username} · {site} · 通行密钥'**
  String credentialPasskeySubtitle(String username, String site);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
