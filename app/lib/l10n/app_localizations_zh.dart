// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appNavHome => '首页';

  @override
  String get appNavLibrary => '私人资料库';

  @override
  String get appNavAssistant => 'AI 智能助手';

  @override
  String get appNavSecurity => '验证码中心';

  @override
  String get appNavSettings => '设置';

  @override
  String get appTitle => '忆匣 · 私人信息保险箱';

  @override
  String get appShortLibrary => '资料库';

  @override
  String get appShortAssistant => '助手';

  @override
  String get appShortSecurity => '验证码';

  @override
  String get appSaved => '资料已加密保存';

  @override
  String get appName => '忆匣';

  @override
  String appSpaceBreadcrumb(String value1) {
    return '个人空间  /  $value1';
  }

  @override
  String get appEncrypted => '已加密';

  @override
  String get appLockNow => '立即锁定';

  @override
  String get appMySpace => '我的空间';

  @override
  String get appTasks => '待处理事项';

  @override
  String get appPrivacyHeading => '隐私，从边界开始';

  @override
  String get appPrivacySummary => '本地加密保存\n闲置超时自动锁定';

  @override
  String get appSecuritySettings => '安全与同步';

  @override
  String get appVersion => '忆匣  1.0.1  ·  LOCAL VAULT';

  @override
  String get appOverview => '空间概览';

  @override
  String get appOverviewSubtitle => '收好生活的每一面';

  @override
  String get appTipsHeading => '使用小贴士';

  @override
  String get appTips => '给资料加上标签，下次寻找时会更轻松。\n\n每一次修改与恢复，都需要经过你的确认。';

  @override
  String get appOfflineAvailable => '离线可用';

  @override
  String get appSyncUnconfigured => '本地加密已启用\n可在设置中连接同步';

  @override
  String get appSyncConfigured => '本地加密已启用\nWebDAV 手动同步已配置';

  @override
  String get commonConfirm => '确认';

  @override
  String get commonCancel => '取消';

  @override
  String get commonPrivacyNotice =>
      '资料已加密保存在此设备，闲置超时自动锁定。\n定期导出加密备份，并将恢复码单独保管。';

  @override
  String get aiInputRequired => '请输入资料或选择图片。';

  @override
  String get aiSendTitle => '发送本次资料给 AI？';

  @override
  String get aiImageIncluded => '和这张图片';

  @override
  String aiSendDisclosure(String host, String value2) {
    return '接收方：$host\n仅发送下方文字$value2。云端会看到明文，本地删除图片不等于服务商删除。提取后仍需你核对保存。';
  }

  @override
  String get aiSendAction => '发送并提取';

  @override
  String get aiExtractionFailed => '提取未完成，请重新解锁或重试。';

  @override
  String get aiImagePickerFailed => '无法打开图片入口，请检查系统相机或文件选择器。';

  @override
  String get aiImageTitle => '图片识别';

  @override
  String get aiAssistantTitle => 'AI 智能助手';

  @override
  String get aiIntroduction => '把零散资料整理成字段。识别结果由你检查、修改和保存。';

  @override
  String get aiImageSessionNotice => '图片仅在本次解锁会话内保留。';

  @override
  String get aiPickImage => '选择图片';

  @override
  String get aiTakePhoto => '拍照识别';

  @override
  String get aiInputLabel => '本次要整理的资料';

  @override
  String get aiInputHint => '例如：记住家里的 Wi-Fi 名称和密码…';

  @override
  String get aiExtracting => '正在提取…';

  @override
  String get aiExtractPreview => '提取并预览字段';

  @override
  String get autofillMissingPassword => '此条目没有密码字段。';

  @override
  String get autofillConfirmTitle => '填写到这个目标？';

  @override
  String get autofillDomainUnavailable => '未提供';

  @override
  String get autofillTargetMatched => '匹配已保存的目标。';

  @override
  String get autofillTargetMismatch => '此账号未匹配目标，请仔细核对后再填写。';

  @override
  String autofillConfirmTarget(
    String package,
    String value2,
    String title,
    String value4,
  ) {
    return '应用：$package\n网站：$value2\n账号：$title\n$value4';
  }

  @override
  String get autofillConfirmFill => '确认填写';

  @override
  String get autofillRequestExpired => '自动填写请求已过期，请返回目标应用重新触发。';

  @override
  String get autofillChooseAccount => '选择要自动填写的资料';

  @override
  String autofillTarget(String package, String value2) {
    return '目标应用：$package\n目标网站：$value2';
  }

  @override
  String get autofillNoMatchingAccount => '没有匹配的资料';

  @override
  String get autofillShowAllAccounts => '显示所有可填写的资料';

  @override
  String get backupOperationFailed => '操作未完成，请检查密码长度、网络和解锁状态。';

  @override
  String get backupChooseExportLocation => '请在系统文件选择器中选择保存位置。';

  @override
  String get backupImportPreview => '导入预览';

  @override
  String get backupImportSettings => '同时导入模型与邮箱配置。';

  @override
  String get backupKeepLocalSettings => '保留本机配置。';

  @override
  String backupImportDisclosure(String value1, String value2) {
    return '$value1\n冲突保留副本。$value2';
  }

  @override
  String get backupConfirmImport => '确认导入';

  @override
  String backupImportCompleted(String value1) {
    return '导入完成。$value1';
  }

  @override
  String get backupSyncPasswordTooShort => '同步加密口令至少 12 个字符。';

  @override
  String get backupSyncConfigSaved => '同步配置已加密保存';

  @override
  String get backupSyncPasswordRequired => '请填写至少 12 字符的同步加密口令。';

  @override
  String get backupCreateRemoteTitle => '创建远端加密副本？';

  @override
  String get backupSyncPreview => '同步预览';

  @override
  String backupSyncDisclosure(String value1, String host) {
    return '$value1\n远端：$host\n服务器仅接收加密文件；AI 密钥、邮箱授权码和本机设置不随同步迁移。';
  }

  @override
  String get backupConfirmSync => '确认同步';

  @override
  String get backupPreviewChanged => '预览后资料发生变化，请重新同步。';

  @override
  String backupSyncCompleted(String value1) {
    return '同步成功。$value1';
  }

  @override
  String get backupTitle => '加密备份与同步';

  @override
  String get backupIntroduction => '换设备时先创建新保险箱，再导入备份。备份口令独立于主密码，丢失后无法解密。';

  @override
  String get backupOfflineSection => '离线备份';

  @override
  String get backupPasswordLabel => '备份口令 / 恢复码（至少 12 字符）';

  @override
  String get backupPasswordHelp => '导出时自行设置或点击下方生成恢复码；导入时填写该备份原有的口令或恢复码。';

  @override
  String get backupRecoveryCodeTitle => '离线保管这份恢复码';

  @override
  String backupRecoveryCodeDisclosure(String code) {
    return '$code\n\n此码只解密使用它导出的备份。请抄写或保存到独立安全位置，不要仅放在本保险箱中。';
  }

  @override
  String get backupRecoveryCodeAcknowledged => '已妥善保管';

  @override
  String get backupGenerateRecoveryCode => '生成随机恢复码';

  @override
  String get backupIncludeCredentials => '备份包含模型和邮箱凭据';

  @override
  String get backupCredentialsHelp => '凭据取自已保存的模型和邮箱配置，按备份需要选择。';

  @override
  String get backupExport => '导出加密备份';

  @override
  String get backupSelectFile => '选择备份文件';

  @override
  String backupSelectedBytes(String count) {
    return '已读取加密备份 · $count 字节';
  }

  @override
  String get backupImportCredentials => '同时导入备份中的设置和凭据';

  @override
  String get backupImportCredentialsHelp => '设置和凭据取自所选备份，确认需要后再勾选。';

  @override
  String get backupDecryptPreview => '解密并预览导入';

  @override
  String get backupWebdavSection => '端到端加密同步 · WebDAV';

  @override
  String get backupWebdavIntroduction =>
      '先在服务器创建目录，再填写完整文件地址。所有设备使用相同的文件地址和同步加密口令。同步是手动触发，离线编辑不受影响。';

  @override
  String get backupAddressLabel => '文件地址（HTTPS）';

  @override
  String get backupAddressHelp =>
      '从 WebDAV 服务商获取服务器地址，追加已创建的目录和文件名（如 yixia.yxb）。';

  @override
  String get backupUsernameLabel => 'WebDAV 用户名';

  @override
  String get backupUsernameHelp => '从 WebDAV 服务商的账号或连接设置中获取。';

  @override
  String get backupAuthorizationLabel => 'WebDAV 授权码';

  @override
  String get backupAuthorizationHelp =>
      '在 WebDAV 服务商的安全设置中生成；服务商也可能称其为“应用密码”，请按其说明获取。';

  @override
  String get backupSyncPasswordLabel => '同步加密口令（与服务器密码不同）';

  @override
  String get backupSyncPasswordHelp => '首次同步时自行设置至少 12 字符的口令；其他设备填写同一口令。';

  @override
  String get backupSaveSyncConfig => '保存同步配置';

  @override
  String get backupPreviewSync => '预览并同步';

  @override
  String backupLastSync(String value1) {
    return '上次同步：$value1';
  }

  @override
  String get centersBackDetail => '返回详情';

  @override
  String get centersTitle => '修改历史与恢复';

  @override
  String get centersCurrentVersion => '当前版本';

  @override
  String historyVersionFields(String revision, String count) {
    return 'v$revision · $count 个字段';
  }

  @override
  String get centersVersionsSection => '历史版本';

  @override
  String get centersEmptyTitle => '还没有历史版本';

  @override
  String get centersEmptyMessage => '编辑并确认保存后，旧版本会加密保存在此设备。';

  @override
  String centersDifferenceSummary(String value1) {
    return '对比：$value1';
  }

  @override
  String get centersCompareFields => '查看字段对比';

  @override
  String centersRestoreTitle(String revision) {
    return '恢复到 v$revision？';
  }

  @override
  String get centersRestoreDisclosure => '将生成新的当前版本，并保留恢复前的版本。恢复后会作为当前资料用于查找。';

  @override
  String get centersConfirmRestore => '确认恢复';

  @override
  String get centersRestored => '历史版本已恢复并加密保存';

  @override
  String get centersRestoreVersion => '确认恢复此版本';

  @override
  String get centersClearTitle => '永久清除历史？';

  @override
  String get centersClearDisclosure => '删除后无法从此资料库恢复历史；当前资料保持不变。';

  @override
  String get centersClearAction => '清除历史';

  @override
  String get centersClearHistory => '永久删除历史';

  @override
  String get centersNameChanged => '名称';

  @override
  String get centersKindChanged => '类型';

  @override
  String get centersTagsChanged => '标签';

  @override
  String get centersIdentical => '内容相同';

  @override
  String historyChanges(String value1) {
    return '$value1 有变化（敏感原值隐藏）';
  }

  @override
  String get centersRevealSensitive => '显示敏感字段';

  @override
  String get centersChangedIndicator => ' · 已变化';

  @override
  String centersFieldChange(String label, String value2) {
    return '$label$value2';
  }

  @override
  String get centersMissingBefore => '（无此字段）';

  @override
  String centersBeforeValue(String value1) {
    return '历史：$value1';
  }

  @override
  String centersAfterValue(String value1) {
    return '当前：$value1';
  }

  @override
  String get centersCloseCompare => '关闭对比';

  @override
  String get detailBackLibrary => '返回上一页';

  @override
  String get detailTitle => '资料详情';

  @override
  String get detailEncrypted => '已加密';

  @override
  String get detailEdit => '编辑资料';

  @override
  String get detailUnfavorite => '取消星标';

  @override
  String get detailFavorite => '添加星标';

  @override
  String get detailInformationSection => '资料信息';

  @override
  String detailHideField(String value1) {
    return '隐藏$value1';
  }

  @override
  String detailShowField(String value1) {
    return '显示$value1';
  }

  @override
  String detailCopyField(String value1) {
    return '复制$value1';
  }

  @override
  String detailCopiedField(String value1) {
    return '已复制$value1，30 秒后尝试清除';
  }

  @override
  String get detailHistoryHeading => '每一次修改，都有迹可循';

  @override
  String detailCurrentVersion(String revision) {
    return '当前版本 v$revision · 加密历史';
  }

  @override
  String get detailOpenHistory => '查看修改历史';

  @override
  String detailTimestamps(String value1, String value2) {
    return '创建时间  $value1\n最近修改  $value2';
  }

  @override
  String get detailAutofillTitle => '启用系统自动填写';

  @override
  String get detailAutofillHelp =>
      '请在 Android 设置中选择忆匣作为自动填写服务，再回到目标 App 或网站的登录框。填写前需要解锁并核对目标。';

  @override
  String get detailAcknowledge => '知道了';

  @override
  String get detailAutofillLearnMore => '了解系统自动填写';

  @override
  String get detailDeleteTitle => '删除这份资料？';

  @override
  String get detailDeleteDisclosure =>
      '资料及其加密历史将移入回收站，保留 30 天后彻底删除。同步仍会传播此次删除。';

  @override
  String get detailConfirmDelete => '确认删除';

  @override
  String get detailDeleted => '资料已移入回收站';

  @override
  String get detailDelete => '删除资料';

  @override
  String get editorAddFieldTitle => '添加自定义字段';

  @override
  String get editorFieldName => '字段名称';

  @override
  String get editorSensitive => '敏感字段';

  @override
  String get editorSensitiveHelp => '默认隐藏，排除在搜索索引之外';

  @override
  String get editorAddField => '添加字段';

  @override
  String get editorFieldExists => '此字段已存在';

  @override
  String get editorSaveTitle => '确认加密保存资料';

  @override
  String editorSaveDisclosure(String value1, String value2, String count) {
    return '名称：$value1\n分类：$value2\n字段：$count 项\n\n将加密保存在这台设备，不会发送至 AI。';
  }

  @override
  String get editorConfirmSave => '确认保存';

  @override
  String get editorBack => '返回';

  @override
  String get editorDiscardTitle => '放弃本次编辑？';

  @override
  String get editorDiscardDisclosure => '尚未确认的内容不会保存。';

  @override
  String get editorDiscard => '放弃编辑';

  @override
  String get editorNewTitle => '新建资料';

  @override
  String get editorEditTitle => '编辑资料';

  @override
  String get editorEncrypted => '加密保存';

  @override
  String get editorName => '资料名称';

  @override
  String get editorNameRequired => '请填写资料名称';

  @override
  String get editorKind => '资料类型';

  @override
  String get editorFieldsSection => '结构化字段';

  @override
  String get editorGeneratePasswordTooltip => '设置并生成随机密码';

  @override
  String get editorReplacePasswordTitle => '替换当前输入的密码？';

  @override
  String get editorReplacePasswordDisclosure => '将生成新的随机密码，保存前仍可修改。';

  @override
  String get editorGeneratePassword => '生成密码';

  @override
  String get editorPasswordGenerated => '已生成随机密码，请确认后保存';

  @override
  String get editorSensitiveFieldHelp => '敏感字段 · 不加入搜索索引';

  @override
  String get editorTags => '标签';

  @override
  String get editorTagsHelp => '使用逗号分隔，例如：工作，设计';

  @override
  String get editorPreviewSave => '预览并确认保存';

  @override
  String get homeSearchInputRequired => '输入资料名称，或点击下方快捷入口';

  @override
  String get homeHeading => '把重要的事，\n安心放在这里。';

  @override
  String get homeSubtitle => '少一点记忆负担，多一点从容。';

  @override
  String get homeInputHeading => '让忆匣帮你记得';

  @override
  String get homeLocalSearch => '本地搜索';

  @override
  String get homeInputHint => '查找资料，或记住一件事…';

  @override
  String get homeSubmitInput => '提交智能输入';

  @override
  String get homeInputHelp => '输入名称本地查找，或用「记住…」整理新资料';

  @override
  String get homeQuickRecord => '快速记录';

  @override
  String get homeQuickRecordHint => '留住重要信息';

  @override
  String get homeImageRecognition => '图片识别';

  @override
  String get homeImageRecognitionHint => '提取图片信息';

  @override
  String get homeSecurityCodes => '验证码';

  @override
  String get homeSecurityCodesHint => '集中查看';

  @override
  String get homePendingHeading => '待你确认';

  @override
  String get homeViewAll => '查看全部  →';

  @override
  String get homeTasksTitle => '查看待处理事项';

  @override
  String get homeTasksHint => '在验证码中心读取并检查安全邮件';

  @override
  String get homeRecentHeading => '最近使用';

  @override
  String get homeOpenLibrary => '打开资料库  →';

  @override
  String get homeEmptyTitle => '从第一份资料开始';

  @override
  String get homeEmptyMessage => '这里没有预置数据。手动记录后即可离线查找。';

  @override
  String get homeCreateFirstItem => '记录第一份资料';

  @override
  String get libraryTitle => '私人资料库';

  @override
  String get librarySubtitle => '妥善收纳，每一份重要。';

  @override
  String get libraryCreateTooltip => '新建资料';

  @override
  String libraryItemCount(String count) {
    return '$count 份资料';
  }

  @override
  String get libraryLocalOnly => '仅保存在此设备';

  @override
  String get libraryEncrypted => '已加密';

  @override
  String get librarySearchHint => '搜索名称、账号或标签';

  @override
  String get libraryClearSearch => '清除搜索';

  @override
  String get libraryAllItems => '全部资料';

  @override
  String get libraryFavorites => '星标';

  @override
  String libraryResultCount(String count) {
    return '资料  /  $count';
  }

  @override
  String get librarySortRecent => '最近更新';

  @override
  String get librarySortRecentNotice => '按最近修改顺序展示';

  @override
  String get libraryLoadingTitle => '正在读取资料';

  @override
  String get libraryLoadingMessage => '演示加载状态 · 可在下方切换';

  @override
  String get libraryErrorTitle => '暂时无法读取资料';

  @override
  String get libraryErrorMessage => '界面预览状态，已保存的加密资料不受影响。';

  @override
  String get libraryReload => '重新加载';

  @override
  String get libraryEmptyTitle => '还没有找到资料';

  @override
  String get libraryEmptyMessage => '试试其他关键词，或记录一份新资料。';

  @override
  String get libraryPreviewTitle => '界面状态预览';

  @override
  String get libraryReadyState => '正常';

  @override
  String get libraryLoadingState => '加载';

  @override
  String get libraryEmptyState => '空状态';

  @override
  String get libraryErrorState => '错误';

  @override
  String get mailAccountRequired => '请填写邮箱地址；QQ 邮箱还需填写专用授权码。';

  @override
  String get mailConfigSaved => '邮箱配置已加密保存；请在验证码中心读取验证连接。';

  @override
  String get mailDisconnectTitle => '解除邮箱连接？';

  @override
  String get mailGmailDisconnectDisclosure => '将请求 Google 撤销授权，并删除本地连接。';

  @override
  String get mailQqDisconnectDisclosure => '删除本地授权码。QQ 邮箱服务端授权码请到邮箱设置撤销。';

  @override
  String get mailDisconnect => '解除连接';

  @override
  String get mailRevokeFailed => '撤销未成功，请在 Google 账号第三方授权页面撤销后重试。';

  @override
  String get mailSettingsTitle => '邮箱授权管理';

  @override
  String get mailSettingsIntroduction =>
      'Gmail 通过系统授权，只读邮件；QQ 邮箱通过 IMAP TLS 加密连接，使用专用授权码，只读邮件。';

  @override
  String get mailConfiguredSection => '已配置邮箱';

  @override
  String get mailProviderQq => 'QQ 邮箱';

  @override
  String mailProviderStatus(String value1) {
    return '$value1 · 读取时验证授权';
  }

  @override
  String get mailAddSection => '添加或更新';

  @override
  String get mailProviderLabel => '邮箱服务';

  @override
  String get mailProviderHelp => '按已有邮箱选择 Gmail 或 QQ 邮箱。';

  @override
  String get mailAddressLabel => '邮箱地址';

  @override
  String get mailAddressHelp => '从 Gmail 或 QQ 邮箱的账号信息中复制完整邮箱地址。';

  @override
  String get mailAuthorizationLabel => '专用授权码（不是 QQ 密码）';

  @override
  String get mailAuthorizationHelp => '在 QQ 邮箱网页版的设置 → 账号中开启 IMAP，并生成专用授权码。';

  @override
  String get mailSaveConfig => '加密保存邮箱配置';

  @override
  String get mailGmailRequirement =>
      'Gmail 需要设备具备 Google Play 服务；在验证码中心读取时按系统提示授权。';

  @override
  String get mailGmailHelpTitle => 'Gmail 连接帮助（含开发者设置）';

  @override
  String get mailGmailDeveloperHelp =>
      '开发者设置：在 Google Cloud 启用 Gmail API，注册本应用的 Android OAuth 客户端（包名与签名 SHA-1），把自己的邮箱加入测试用户。详细步骤见交付操作清单。';

  @override
  String get mailFilterAll => '全部';

  @override
  String get mailAuthorizationPending => '请完成系统授权，返回后继续读取。';

  @override
  String mailReadCount(String count) {
    return '读取成功 · $count 封相关邮件';
  }

  @override
  String get mailAuthorizationFailed =>
      '授权未完成。请检查 Google Play 服务，并在设置 → 邮箱授权管理中查看 Gmail 连接帮助后重试。';

  @override
  String mailEnvelope(String value1, String value2, String value3) {
    return '发件人：$value1\n邮箱：$value2\n$value3';
  }

  @override
  String get mailUnknownDomain => '未知';

  @override
  String mailLinkDomain(String value1) {
    return '链接域名：$value1';
  }

  @override
  String get mailLinkCopied => '链接已复制，请先核对发件人和域名';

  @override
  String get mailCopyLink => '复制此验证链接';

  @override
  String get mailClose => '关闭';

  @override
  String get mailTasksTitle => '待处理事项';

  @override
  String get mailSecurityTitle => '验证码与安全中心';

  @override
  String get mailSessionNotice => '仅本次解锁会话保留。验证码可能已失效，以服务端为准。';

  @override
  String get mailReading => '正在读取…';

  @override
  String get mailReadLatest => '读取最新邮件 / 重新授权';

  @override
  String get mailNoAccountTitle => '尚未连接邮箱';

  @override
  String get mailNoAccountMessage => '请在设置 → 邮箱授权管理中添加 Gmail 或 QQ 邮箱。';

  @override
  String get mailEmptyTitle => '没有相关邮件';

  @override
  String get mailEmptyMessage => '读取最近 2 天、最多 30 封邮件；不会下载远程图片或执行邮件内容。';

  @override
  String get mailPossiblyExpired => '可能已过期';

  @override
  String get mailRecentlyReceived => '最近收到';

  @override
  String get mailCopyCode => '复制验证码';

  @override
  String get mailCodeCopied => '已复制，30 秒后自动清除';

  @override
  String get mailViewMail => '查看邮件与链接';

  @override
  String mailPendingTitle(String value1) {
    return '待核对 · $value1';
  }

  @override
  String get mailCreateAccount => '核对并创建账号';

  @override
  String get mailMarkProcessed => '标记已处理';

  @override
  String get mailCheckLibrary => '检查资料库记录';

  @override
  String get recoveryReadFailed => '无法读取备份，请重新选择文件。';

  @override
  String get recoveryFileRequired => '请先选择备份文件。';

  @override
  String get recoveryPasswordInvalid => '新主密码至少 12 字符，两次输入须一致。';

  @override
  String get recoveryConfirmTitle => '恢复保险箱？';

  @override
  String recoveryDisclosure(String count) {
    return '备份中有 $count 条资料。将创建新的设备密钥并设置新主密码。当前设备的旧库如存在，会保留为加密归档，不合并也不删除。';
  }

  @override
  String get recoveryConfirm => '确认恢复';

  @override
  String get recoveryFailed => '恢复未完成，原始文件保留。请检查空间后重试。';

  @override
  String get recoveryTitle => '从加密备份恢复';

  @override
  String get recoveryIntroduction =>
      '用于换机、主密码遗忘或设备密钥丢失。需要以前导出的 .yxb 文件和它对应的备份口令/恢复码。';

  @override
  String get recoverySelectFile => '选择加密备份';

  @override
  String recoverySelectedBytes(String count) {
    return '已选择 $count 字节，点击更换';
  }

  @override
  String get recoveryPasswordLabel => '该备份的口令 / 恢复码';

  @override
  String get recoveryNewPasswordLabel => '为恢复后的库设置新主密码';

  @override
  String get recoveryRepeatPasswordLabel => '再次输入新主密码';

  @override
  String get recoveryRecovering => '正在校验和恢复…';

  @override
  String get recoveryDecryptPreview => '解密并预览恢复';

  @override
  String get settingsModelConfigSaved => '模型配置和密钥已加密保存';

  @override
  String get settingsModelConfigSaveFailed => '保存失败，请检查 HTTPS 地址和解锁状态。';

  @override
  String get settingsModelConnectionSucceeded => '连接成功，模型已返回内容';

  @override
  String get settingsEndpointLabel => '接口地址';

  @override
  String get settingsEndpointHelp => '从火山方舟控制台或服务商的接口文档获取。';

  @override
  String get settingsKeyLabel => '密钥';

  @override
  String get settingsKeyHelp => '在火山方舟控制台或服务商的密钥管理中创建；只保存在加密保险箱中。';

  @override
  String get settingsModelLabel => '模型标识';

  @override
  String get settingsModelHelp => '从火山方舟控制台或服务商的模型列表复制。';

  @override
  String get settingsProtocolLabel => '接口协议';

  @override
  String get settingsProtocolHelp => '按服务商接口文档选择，使用默认服务时保留默认选项。';

  @override
  String get settingsPromptLabel => '自定义提示词（可留空）';

  @override
  String get settingsPromptHelp => '按自己的提取要求填写，无需获取，不填则保持为空。';

  @override
  String get settingsAiTitle => 'AI 模型配置';

  @override
  String get settingsAiIntroduction => '默认豆包 Pro；文字与图片可共用一套服务。';

  @override
  String get settingsTextModelSection => '文字模型';

  @override
  String get settingsSeparateVision => '图片模型独立配置';

  @override
  String get settingsSeparateVisionHelp => '需要时从服务商获取图片模型配置；关闭时共用文字模型。';

  @override
  String get settingsVisionModelSection => '图片识别模型';

  @override
  String get settingsConnecting => '连接中…';

  @override
  String get settingsTestTextConnection => '测试文字连接';

  @override
  String get settingsTestVisionConnection => '测试图片模型连接';

  @override
  String get settingsSaveModelConfig => '加密保存配置';

  @override
  String get settingsModelTestNotice =>
      '连接测试只发送虚构文字。文字与图片系统提示词均已内置并自动生效；图片能力请用虚构测试卡验证。';

  @override
  String get settingsAiAuditSection => '最近提取记录';

  @override
  String get settingsAuditImage => '图片';

  @override
  String get settingsAuditText => '文字';

  @override
  String settingsAiAudit(String value1, String value2, String value3) {
    return '$value1 · $value2 · $value3';
  }

  @override
  String get settingsAuditPrivacy => '只记录时间、类型和结果，不记录资料正文。';

  @override
  String get settingsTitle => '安全与同步';

  @override
  String get settingsIntroduction => '资料加密保存在此设备，完全离线可用。';

  @override
  String get settingsProtectionSection => '解锁与保护';

  @override
  String get settingsPasswordConfigured => '主密码已设置';

  @override
  String get settingsPasswordPurpose => '用于解封此设备上的资料库';

  @override
  String get settingsBiometric => '指纹 / 人脸解锁';

  @override
  String get settingsBiometricHelp => '仅支持系统强生物识别；不可用时使用主密码';

  @override
  String get settingsIdleLock => '无操作自动锁定';

  @override
  String get settingsIdleLockHelp => '切后台保留会话；闲置超时或重新启动需解锁';

  @override
  String get settingsLockDurationLabel => '锁定时间';

  @override
  String settingsLockMinutes(String n) {
    return '$n 分钟';
  }

  @override
  String get settingsScreenProtection => '截屏与录屏保护';

  @override
  String get settingsScreenProtectionHelp => '防止系统截屏、录屏与任务预览泄露';

  @override
  String get settingsAllowCaptureTitle => '允许截屏与录屏？';

  @override
  String get settingsAllowCaptureDisclosure => '关闭后，系统截图、录屏和投屏可能捕获当前解锁资料。';

  @override
  String get settingsAllowCapture => '允许截屏';

  @override
  String get settingsLockNow => '立即锁定资料库';

  @override
  String get settingsChangePassword => '更改主密码';

  @override
  String get settingsIntegrationSection => 'Android 系统集成';

  @override
  String get settingsEnableAutofill => '启用系统自动填写';

  @override
  String get settingsAddShortcuts => '添加桌面长按快捷方式';

  @override
  String get settingsShowNotification => '显示隐私状态通知';

  @override
  String get settingsNotificationPrivacy => '只显示打开入口，不显示任何密码或验证码';

  @override
  String get settingsAppearanceSection => '外观';

  @override
  String get settingsLightTheme => '浅色外观';

  @override
  String get settingsConnectionsSection => '连接与配置';

  @override
  String get settingsAiSettingsSummary => '豆包 Pro · 可配置文字与图片模型';

  @override
  String get settingsOpenMailSettings => '邮箱授权管理';

  @override
  String settingsMailboxCount(String count) {
    return '已配置 $count 个邮箱';
  }

  @override
  String get settingsSyncSection => '同步与恢复';

  @override
  String get settingsOpenBackup => '加密备份、恢复与 WebDAV 同步';

  @override
  String get settingsSystemRequested => '已请求系统操作';

  @override
  String get settingsSystemUnavailable => '系统操作不可用，请在 Android 设置中检查。';

  @override
  String get settingsCurrentPasswordLabel => '当前主密码';

  @override
  String get settingsNewPasswordLabel => '新主密码（至少 12 字符）';

  @override
  String get settingsRepeatPasswordLabel => '再次输入新主密码';

  @override
  String get settingsChangePasswordNotice => '更改后需重新启用生物识别；已有备份仍使用各自的备份口令。';

  @override
  String get settingsCancelChange => '取消';

  @override
  String get settingsPasswordInvalid => '新密码至少 12 字符，且两次输入须一致';

  @override
  String get settingsConfirmPasswordChange => '确认更改';

  @override
  String get settingsPasswordChanged => '主密码已更新';

  @override
  String get unlockBrand => '忆匣 · 私人资料库';

  @override
  String get unlockUnavailable => '资料库暂不可用';

  @override
  String get unlockSetupGreeting => '为重要的事，\n设置一把钥匙。';

  @override
  String get unlockGreeting => '欢迎回来。\n解锁你的私人空间。';

  @override
  String get unlockSetupTitle => '设置主密码';

  @override
  String get unlockPasswordTitle => '主密码解锁';

  @override
  String get unlockOfflineNotice => '本地解锁 · 无需联网';

  @override
  String get unlockRecoverBackup => '从加密备份恢复';

  @override
  String get unlockMasterPassword => '主密码';

  @override
  String get unlockPasswordHelp => '至少 12 个字符，建议使用较长的独有词组';

  @override
  String get unlockHidePassword => '隐藏主密码';

  @override
  String get unlockShowPassword => '显示主密码';

  @override
  String get unlockPasswordRequired => '请输入主密码';

  @override
  String get unlockPasswordTooShort => '主密码至少 12 个字符';

  @override
  String get unlockRepeatPassword => '再次输入主密码';

  @override
  String get unlockPasswordMismatch => '两次输入不一致';

  @override
  String get unlockRecoveryWarning =>
      '请妥善记住主密码，并及时导出加密备份、单独保管恢复码。忘记主密码后可用备份恢复；没有备份、可用主密码或生物识别时，无法找回资料。';

  @override
  String get unlockAcknowledgeRisk => '我已理解本地存储与无法找回的风险';

  @override
  String get unlockProcessing => '正在安全处理…';

  @override
  String get unlockCreateVault => '创建加密资料库';

  @override
  String get unlockUnlockVault => '解锁资料库';

  @override
  String get unlockBiometric => '使用指纹 / 人脸解锁';

  @override
  String get unlockRecheckFile => '重新检查原文件';

  @override
  String get unlockPrivacyNotice => '本地加密保存\n仅在解锁期间访问资料';

  @override
  String get startupFrameworkFailure => '界面暂时不可用，请锁定后重试。';

  @override
  String get startupSecurityFailure => '设备安全组件暂不可用。请重新启动应用，勿卸载或清除数据。';

  @override
  String get failureLocked => '资料库已锁定，请重新解锁。';

  @override
  String get failureWrongPassword => '主密码不正确，或密钥文件已损坏。原文件未改动。';

  @override
  String get failureCorrupt => '资料库完整性检查失败。已停止读取，原文件保留；请勿卸载应用。';

  @override
  String get failureUnsupported => '资料库格式不受支持。请使用兼容版本，原文件未改动。';

  @override
  String get failureDeviceKey => 'Android 设备密钥不可用。请勿卸载或清除应用数据。';

  @override
  String get failureBiometricUnavailable => '当前设备未配置可用的强生物识别，请使用主密码。';

  @override
  String get failureBiometricKey => '生物识别密钥暂不可用，请重试或使用主密码。已有资料不受影响。';

  @override
  String get failureBiometricInvalidated =>
      '生物识别已失效，请用主密码解锁后在设置中关闭并重新开启。已有资料不受影响。';

  @override
  String get failureCancelled => '生物识别已取消，请使用主密码或重试。';

  @override
  String get failureBusy => '正在处理，请稍候。';

  @override
  String get failureStorage => '本地读写失败，请检查可用空间后重试。原资料未被重置。';

  @override
  String get failurePasswordPolicy => '主密码至少 12 个字符，且 UTF-8 编码不超过 1024 字节。';

  @override
  String get failureInterrupted => '发现中断的初始化文件。为保护数据，已停止自动创建资料库。';

  @override
  String get aiErrorConfig => '请填写有效的接口地址、模型标识和密钥。';

  @override
  String get aiErrorStructuredResponse => '模型未返回可用的结构化资料。请补充原始资料后重试或手动录入。';

  @override
  String get aiErrorInputLimit => '单次文字最多 30000 字符，图片最多 8 MB。';

  @override
  String aiErrorAuthorization(String status) {
    return '模型授权失败（$status），请检查密钥和模型权限。';
  }

  @override
  String get aiErrorRateLimit => '请求过于频繁或额度不足，请稍后重试。';

  @override
  String aiErrorRequest(String status) {
    return '模型请求失败（$status），请检查模型标识和接口地址。';
  }

  @override
  String get aiErrorMissingText => '模型响应缺少文本内容。';

  @override
  String get backupErrorVersion => '不支持的备份版本。';

  @override
  String get backupErrorRecordCount => '备份记录数超出限制或存在重复。';

  @override
  String get backupErrorHistory => '备份历史不完整。';

  @override
  String get backupErrorDeletion => '删除记录格式无效。';

  @override
  String get backupErrorTotalLimit => '资料与历史总量超过备份上限，请整理历史后重试。';

  @override
  String get backupErrorSizeLimit => '备份超过 24 MB，请先整理历史版本。';

  @override
  String get backupErrorFileSize => '备份文件过大。';

  @override
  String get backupErrorDecrypt => '无法解密备份：密码错误、文件损坏或格式不兼容。原资料未改动。';

  @override
  String backupPlanSummary(
    String added,
    String changed,
    String removed,
    String conflicts,
  ) {
    return '新增 $added 条 · 更新 $changed 条 · 删除 $removed 条 · 冲突副本 $conflicts 条';
  }

  @override
  String get mailErrorSessionEnded => '邮箱会话已结束。';

  @override
  String get mailErrorAccountMismatch => 'Gmail 授权账号与配置不一致，请重新选择账号。';

  @override
  String mailErrorGmailRead(String status) {
    return 'Gmail 读取失败（$status），请重新授权或检查 Gmail API 是否启用。';
  }

  @override
  String get mailNoSubject => '(无主题)';

  @override
  String get mailErrorQqConnection => 'QQ 邮箱连接失败，请检查网络、IMAP 开关和专用授权码。';

  @override
  String get networkInvalidContent => '服务返回的内容格式不正确。';

  @override
  String get networkInvalidEndpoint => '请输入不含用户名、密码或片段的 HTTPS 地址。';

  @override
  String get networkSessionEnded => '会话已结束，请重新操作。';

  @override
  String get networkResponseTooLarge => '响应过大，已停止读取。';

  @override
  String get networkTimeout => '连接超时，请检查网络后重试。';

  @override
  String get networkConnectionFailed => '网络连接失败，请检查地址、网络或授权。';

  @override
  String syncReadFailed(String status) {
    return '同步读取失败（$status），请检查地址和 WebDAV 授权。';
  }

  @override
  String get syncStrongEtagRequired => '服务器必须提供强 ETag 才能安全同步，请更换 WebDAV 配置。';

  @override
  String get syncConflict => '远端已被另一台设备更新，请重新同步。本地资料未改动。';

  @override
  String syncWriteFailed(String status) {
    return '同步写入失败（$status），本地资料未改动。';
  }

  @override
  String get timeJustNow => '刚刚';

  @override
  String timeMinutesAgo(String value1) {
    return '$value1 分钟前';
  }

  @override
  String timeToday(String value1, String value2) {
    return '今天 $value1:$value2';
  }

  @override
  String get timeYesterday => '昨天';

  @override
  String timeDate(String value1, String value2, String value3) {
    return '$value1年$value2月$value3日';
  }

  @override
  String get libraryKindAccount => '账号密码';

  @override
  String get libraryKindFinance => '银行卡与金融';

  @override
  String get libraryKindIdentity => '身份证件';

  @override
  String get libraryKindDevice => '设备与网络';

  @override
  String get libraryKindNote => '私人笔记';

  @override
  String get appRomanizedBrand => 'Y I X I A';

  @override
  String get homeEyebrow => 'YOUR PRIVATE SPACE';

  @override
  String commonItemMetadata(String kind, String modified) {
    return '$kind  ·  $modified';
  }

  @override
  String historyVersionTitle(String revision, String title) {
    return 'v$revision · $title';
  }

  @override
  String historyCompareTitle(String before, String after) {
    return 'v$before → v$after';
  }

  @override
  String detailTag(String tag) {
    return '# $tag';
  }

  @override
  String mailReadState(String email, String state) {
    return '$email：$state';
  }

  @override
  String mailReceivedMetadata(String sender, String account, String time) {
    return '$sender\n$account · $time';
  }

  @override
  String get backupFileAddressExample =>
      'https://dav.example.com/vault/yixia.yxb';

  @override
  String get settingsProtocolOpenAi => 'OpenAI 兼容';

  @override
  String get settingsProtocolAnthropic => 'Anthropic';

  @override
  String get mailProviderGmail => 'Gmail';

  @override
  String get mailCategoryCode => '验证码';

  @override
  String get mailCategoryReset => '密码重置';

  @override
  String get mailCategoryWelcome => '注册成功';

  @override
  String get mailCategoryNotice => '安全提醒';

  @override
  String backupConflictTitle(String title) {
    return '$title（冲突副本）';
  }

  @override
  String get templateChoose => '选择资料模板';

  @override
  String get templateChooseHelp => '先选一种模板，只填写需要的核心信息。';

  @override
  String get templateCommon => '常用模板';

  @override
  String get templateOther => '其他模板';

  @override
  String get templateCustom => '自定义';

  @override
  String get templateWebAccount => '网站/应用账号';

  @override
  String get templateEmailAccount => '邮箱账号';

  @override
  String get templateBankCard => '银行卡';

  @override
  String get templateSecurities => '证券/基金账户';

  @override
  String get templatePayment => '支付/理财账户';

  @override
  String get templateCnId => '居民身份证';

  @override
  String get templatePassport => '护照';

  @override
  String get templateDriver => '驾驶证';

  @override
  String get templateSocial => '社保卡/医保卡';

  @override
  String get templateOtherId => '其他证件';

  @override
  String get templateWifi => 'Wi-Fi';

  @override
  String get templateDevice => '路由器/设备';

  @override
  String get templateNote => '普通笔记';

  @override
  String get templateRecovery => '恢复码/安全笔记';

  @override
  String get templateCore => '核心信息';

  @override
  String get templateMore => '更多字段';

  @override
  String get templateExtra => '自定义字段';

  @override
  String get templateChange => '更换模板';

  @override
  String get templateRequired => '请填写此项';

  @override
  String get templateCardLength => '卡号须为 13–19 位数字';

  @override
  String get templateLuhn => '卡号校验未通过，请核对';

  @override
  String get templateExpiryInvalid => '请填写有效月份，格式为 MM/YY';

  @override
  String get templateDateInvalid => '请填写有效日期，格式为 YYYY-MM-DD';

  @override
  String get templateRangeInvalid => '请填写起止日期，终止日期须晚于起始日期；终止可填长期';

  @override
  String get templateIdInvalid => '请填写 18 位身份证号码，出生日期须有效';

  @override
  String get templateIdChecksum => '校验位不符，请核对；确认号码后可继续保存';

  @override
  String get templateIdLegacy => '一代身份证已停用，请核对';

  @override
  String get templateCvvInvalid => '安全码须为 3–4 位数字';

  @override
  String get templatePinWarning => '取款密码通常为 6 位数字，请核对';

  @override
  String get templatePhoneWarning => '可能不是大陆手机号';

  @override
  String get templateEmailInvalid => '请填写包含 @ 和完整域名的邮箱地址';

  @override
  String get templateUrlInvalid => '请填写网址或域名，例如 taobao.com；网站的中文名请写在资料名称里';

  @override
  String get templatePackageInvalid => '请填写有效的应用包名，每行一个，例如 com.tencent.mm';

  @override
  String get templateAccountRequired => '账号、密码至少填写一项；第三方登录可在更多字段选择登录方式';

  @override
  String get templateWhitespace => '账号或密码首尾含空格，确认保留？';

  @override
  String get templateConfirmWarnings => '请核对以下提示';

  @override
  String get templateKeepValues => '核对无误，继续';

  @override
  String get templateNoAutofill => '未填写网站或应用包名，系统自动填写时不会自动匹配此账号';

  @override
  String get templateWeak => '密码强度：弱';

  @override
  String get templateMedium => '密码强度：中';

  @override
  String get templateStrong => '密码强度：强';

  @override
  String get templateWifiWarning => 'WPA / WPA2 密码通常为 8–63 位，请核对';

  @override
  String get templateArchiveWarning => '档案编号通常为 12 位数字，请核对';

  @override
  String get templateIdentityMismatch => '性别或出生日期与号码不一致，请核对';

  @override
  String get templateRangeWarning => '证件有效期限通常为 5、10 或 20 年，请核对';

  @override
  String get templateRecoveryNotice => '忆匣自己的备份恢复码须另存在资料库之外，否则忘记主密码时无法取出。';

  @override
  String get templateExpired => '已过期';

  @override
  String get templateExpiring => '即将到期';

  @override
  String get templateCopyReceipt => '复制收款信息';

  @override
  String get templateCopiedReceipt => '收款信息已复制，30 秒后清除';

  @override
  String get templateCvvHint => '卡背面签名栏旁的 3 位数字';

  @override
  String get templateLongTerm => '长期';

  @override
  String get templateUsed => '已使用';

  @override
  String get templateMarkUsed => '标记已使用';

  @override
  String get templateOpenWebsite => '打开网站';

  @override
  String get templateOpenFailed => '无法打开网站，请检查网址或系统浏览器';

  @override
  String get templateNoPassword => '无独立密码';

  @override
  String get templateDomainHint => '例如 taobao.com';

  @override
  String get templateDateHint => 'YYYY-MM-DD';

  @override
  String get templateRangeHint => 'YYYY-MM-DD 至 YYYY-MM-DD，或长期';

  @override
  String get templateExpiryHint => 'MM/YY';

  @override
  String templateTail(String tail) {
    return '•••• $tail';
  }

  @override
  String templateBankSubtitle(String bank, String type, String tail) {
    return '$bank · $type · 尾号 $tail';
  }

  @override
  String templateAccountSubtitle(String account, String domain) {
    return '$account · $domain';
  }

  @override
  String templateBankTitle(String bank, String type, String tail) {
    return '$bank $type · 尾号 $tail';
  }

  @override
  String templateNamedTitle(String template, String name) {
    return '$template · $name';
  }

  @override
  String templateReceipt(String holder, String number, String bank) {
    return '户名：$holder\n卡号：$number\n开户行：$bank';
  }

  @override
  String templateCodeCount(String count) {
    return '共 $count 个备用码';
  }

  @override
  String templateFederated(String method) {
    return '通过$method登录，无独立密码';
  }

  @override
  String templateWarningField(String field, String warning) {
    return '$field：$warning';
  }

  @override
  String get templateChooseValue => '常用选项';

  @override
  String get suggestionSearchHint => '输入名称或拼音搜索';

  @override
  String get autofillReasonAssociated => '已关联此应用';

  @override
  String get autofillReasonWebsite => '同网站';

  @override
  String get autofillReasonFrequent => '常用';

  @override
  String get autofillNewLogin => '检测到新的登录信息';

  @override
  String get autofillSharedDraft => '分享的资料';

  @override
  String get templateDial => '拨打客服';

  @override
  String get detailCreateRelated => '再记一个同类';

  @override
  String get detailDuplicate => '复制为新条目';

  @override
  String detailDuplicateTitle(String title) {
    return '$title 副本';
  }

  @override
  String get generatorTitle => '密码生成器';

  @override
  String generatorLength(int length) {
    return '长度：$length';
  }

  @override
  String get generatorUpper => '大写字母';

  @override
  String get generatorLower => '小写字母';

  @override
  String get generatorDigits => '数字';

  @override
  String get generatorSymbols => '符号';

  @override
  String get generatorExclude => '排除易混字符';

  @override
  String get generatorEmpty => '请至少选择一种字符集';

  @override
  String get aiModeExtract => '录入解析';

  @override
  String get aiModeSearch => '自然语言查找';

  @override
  String get aiModeOrganize => '整理建议';

  @override
  String get aiModeMaintain => '补全与维护';

  @override
  String get aiRunTask => '请管家帮忙';

  @override
  String get aiTaskIntroduction =>
      'Boss，把杂乱资料交给管家，或用自然语言查找、整理和检查保险库。建议均先核对再保存。';

  @override
  String get aiVaultDisclosure =>
      '本次会把保险库资料发送到所配置的 AI 服务，用于查找、整理或维护；结果不会自动修改资料。';

  @override
  String get aiReviewNotice => 'AI 建议仅供核对；不确定项已标记。请与原始资料核实后保存，缺失信息请自行补充。';

  @override
  String get aiNoResults => '没有找到可确认的资料或建议，请换一种描述。';

  @override
  String get aiReviewProposal => '核对并编辑建议';

  @override
  String get aiInvalidResult => 'AI 返回的结构或资料引用无效，请重试。';

  @override
  String get aiParseWithAi => '交给 AI 整理';

  @override
  String get aiDraftHelp => '规则未能完整归类，原文已保留。可让 AI 整理，再核对草稿。';

  @override
  String get aiUnavailableKeptDraft => 'AI 暂不可用，已保留原文与规则草稿，可手动补充或重试。';

  @override
  String get aiEditorAssist => 'AI 整理当前草稿';

  @override
  String get aiMaintainItem => 'AI 检查与整理';

  @override
  String get aiUncertain => '需 Boss 核对';

  @override
  String get librarySortTitle => '按名称';

  @override
  String get librarySortOldest => '最早修改';

  @override
  String get librarySortLabel => '排序方式';

  @override
  String get autofillSearch => '搜索可填写资料';

  @override
  String get handoffWaiting => '已保留新的带入内容，请先完成或退出当前操作，再处理下一份。';

  @override
  String get editorLeaveTitle => '离开当前草稿？';

  @override
  String get editorLeaveMessage => '尚未保存的修改会丢失，是否放弃并离开？';

  @override
  String get editorLeaveAction => '放弃并离开';

  @override
  String get aiDailyCleared => '前一天的 AI 输入与历史已清理，请重新输入。';

  @override
  String aiFieldReview(String field) {
    return '$field：需 Boss 核对字段归类或原始内容。';
  }

  @override
  String aiMaintenanceCount(int count) {
    return '有 $count 份资料的核心字段尚不完整，可请管家列出补全建议。';
  }

  @override
  String get passwordHealthTitle => '密码检查';

  @override
  String get passwordHealthHelp => '在本机检查短密码与重复密码，点选资料可修改；检查结果不会上传。';

  @override
  String get passwordHealthClear => '暂未发现短密码或重复密码。';

  @override
  String get passwordHealthReused => '与其他资料使用了相同密码，建议改用独立密码。';

  @override
  String get passwordHealthWeak => '密码较短或字符重复，建议生成更长的密码。';

  @override
  String get autofillLoginQuestion => '登录成功了吗？';

  @override
  String get autofillLoginExplanation =>
      '只有你确认成功，忆匣才会记住此次资料与应用或网站的关联。忽略或选择失败都不会学习。';

  @override
  String get autofillLoginSucceeded => '成功，记住关联';

  @override
  String get autofillLoginFailed => '失败，不记住';

  @override
  String get trashTitle => '回收站';

  @override
  String get trashDescription =>
      '删除的资料保留 30 天，到期后彻底删除。恢复会保留内容，并作为新的资料重新加入，避免旧的同步删除记录再次生效。';

  @override
  String get trashEmpty => '回收站为空';

  @override
  String get trashEmptyMessage => '删除的资料会暂存在这里。';

  @override
  String get trashRestore => '恢复';

  @override
  String get trashRestored => '资料已恢复';

  @override
  String get trashDeleteForever => '彻底删除';

  @override
  String get trashDeleteQuestion => '彻底删除这份资料？';

  @override
  String get trashDeleteWarning => '资料及其历史将从本机彻底删除，无法从回收站恢复。同步删除记录仍会保留。';

  @override
  String get trashEmptyAction => '清空回收站';

  @override
  String get trashEmptyQuestion => '清空回收站？';

  @override
  String get trashEmptyWarning => '回收站中的全部资料及历史将从本机彻底删除，此操作无法撤销。';

  @override
  String trashDeletedAt(String date) {
    return '删除于 $date';
  }

  @override
  String get trashDeleted => '已彻底删除';

  @override
  String get credentialPasskey => '通行密钥';

  @override
  String get credentialTitle => '密码与通行密钥';

  @override
  String get credentialFailed => '无法完成凭据请求，请取消后从原应用重试。';

  @override
  String get credentialCreatePasskey => '创建通行密钥';

  @override
  String get credentialStorageHelp => '通行密钥将加密保存在保险库中，并随加密备份和同步迁移；删除后进入回收站。';

  @override
  String get credentialNoMatch => '没有可用的凭据';

  @override
  String get credentialNoMatchHelp => '该凭据可能已被删除或更改，请返回原应用重新选择。';

  @override
  String get credentialSelectHelp => '点选凭据以确认向上方来源提供登录信息。此通道不会再次询问登录是否成功。';

  @override
  String get credentialProvider => '系统密码与通行密钥提供器';

  @override
  String get credentialStatusLoading => '正在读取系统状态…';

  @override
  String get credentialUnsupported => '需要 Android 14 或更高版本；原自动填写仍可使用。';

  @override
  String get credentialEnabled => '已启用 · 点按管理系统设置';

  @override
  String get credentialDisabled => '未启用 · 点按前往系统设置';

  @override
  String credentialTarget(String target) {
    return '请求来源：$target';
  }

  @override
  String credentialPasskeySubtitle(String username, String site) {
    return '$username · $site · 通行密钥';
  }
}
