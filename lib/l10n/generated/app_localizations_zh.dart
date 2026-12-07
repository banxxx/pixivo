// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get detailCustomBookmark => '自定义收藏';

  @override
  String get detailBookmarkPublic => '收藏到公开';

  @override
  String get detailBookmarkPrivate => '收藏到私密';

  @override
  String detailBookmarkCount(int count) {
    return '$count 收藏';
  }

  @override
  String get detailTagLimit => '最多 10 个';

  @override
  String get detailTagInput => '添加标签，回车确认';

  @override
  String get detailEmptyTags => '还没有收藏标签';

  @override
  String get detailEmptyTagsHint => '添加标签后，收藏会出现在对应标签下';

  @override
  String get detailSuggestedTags => '推荐';

  @override
  String get detailPublicHint => '显示在个人主页，任何人可见';

  @override
  String get detailPrivateHint => '仅自己可见，可随时更改';

  @override
  String get detailBookmarkUncertain => '收藏结果尚未确认，请先核对，避免重复写入。';

  @override
  String get detailShareTitle => '分享作品';

  @override
  String get detailSystemShare => '系统分享';

  @override
  String get detailCopyLink => '复制链接';

  @override
  String get detailPoster => '生成海报';

  @override
  String get detailQr => '二维码';

  @override
  String get detailPosterUnavailable => '海报生成尚未接入';

  @override
  String get detailQrUnavailable => '二维码生成尚未接入';

  @override
  String get detailShareExtrasUnavailable => '海报与二维码生成暂不可用';

  @override
  String get detailOpenBrowser => '在浏览器打开';

  @override
  String get detailOpenBrowserHint => '在 pixiv.net 查看原作品';

  @override
  String get detailReportHint => '将跳转 Pixiv 网页处理';

  @override
  String get detailActionFailed => '操作未完成，请重试';

  @override
  String get detailLinkCopied => '已复制作品链接';

  @override
  String get detailIllustration => '插画';

  @override
  String get detailManga => '漫画';

  @override
  String get detailAnimation => '动图';

  @override
  String get detailUnknownKind => '作品';

  @override
  String get detailAi => 'AI生成';

  @override
  String get detailPublished => '投稿';

  @override
  String get detailTranslationUnavailable => '作品说明翻译尚未接入';

  @override
  String get detailLikeUnavailable => '点赞数据与写入尚未接入';

  @override
  String get detailViews => '浏览次数';

  @override
  String get detailPublicSaved => '已公开收藏';

  @override
  String get detailPrivateSaved => '已私密收藏';

  @override
  String get detailBookmarkBehavior => '收藏行为';

  @override
  String get detailBookmarkBehaviorHint => '默认可见性与点击行为，仅保存在本机。';

  @override
  String get detailDefaultVisibility => '默认可见性';

  @override
  String get detailLastVisibilityHint => '沿用上一次收藏的可见性';

  @override
  String get detailClickAndNotice => '点击与提示';

  @override
  String get detailLongPress => '长按打开收藏设置';

  @override
  String get detailLongPressHint => '添加标签或修改可见性';

  @override
  String get detailEnabled => '已启用';

  @override
  String get detailNoticeHint => '显示可关闭的收藏成功提示';

  @override
  String get detailBookmarkBehaviorNote =>
      'Pixiv 无账号级默认可见性设置，偏好仅保存在本机；长按收藏可修改可见性和标签。';

  @override
  String get translationSessionKey => '本次会话已填写；输入可更换';

  @override
  String get translationTitle => 'AI 翻译';

  @override
  String get translationSubtitle => '管理厂商与漫画翻译模型';

  @override
  String get translationEmptySubtitle => '添加厂商后，选择一个文字翻译模型';

  @override
  String get translationVendorTitle => '厂商配置';

  @override
  String get translationVendorSubtitle => '独立保存此厂商的地址、凭据与模型';

  @override
  String get translationCurrent => '当前使用';

  @override
  String get translationPending => '待启用';

  @override
  String get translationUnconfigured => '未配置';

  @override
  String get translationCurrentPassed => '最近测试通过';

  @override
  String get translationVendors => '模型厂商';

  @override
  String get translationAdd => '添加';

  @override
  String get translationAddVendor => '添加厂商';

  @override
  String get translationSwitch => '切换模型';

  @override
  String get translationTest => '测试模型';

  @override
  String get translationChangeNote => '切换只影响下一次翻译，已完成的译文会保留。';

  @override
  String get translationDataNote => '翻译时会将识别到的文字发送给当前厂商。';

  @override
  String get translationDone => '完成';

  @override
  String get translationReturn => '返回漫画';

  @override
  String get translationReturnNote => '从阅读器进入时，完成后回到原阅读位置';

  @override
  String get translationEmptyTitle => '先添加一个模型厂商';

  @override
  String get translationEmptyNote => '支持多个厂商，也可以使用自定义兼容服务。';

  @override
  String get translationStep1 => '填写厂商配置';

  @override
  String get translationStep1Note => '服务地址与 API Key 按厂商要求填写';

  @override
  String get translationStep2 => '选择或添加模型';

  @override
  String get translationStep2Note => '从服务获取列表，或手动输入模型 ID';

  @override
  String get translationStep3 => '测试后启用';

  @override
  String get translationStep3Note => '用示例短句确认模型可以回复';

  @override
  String get translationSendNote => '只有主动开始翻译，才会发送漫画中识别到的文字。';

  @override
  String get translationSkip => '暂不设置';

  @override
  String get translationName => '名称';

  @override
  String get translationProtocol => '接口协议';

  @override
  String get translationBaseUrl => '服务地址 · Base URL';

  @override
  String get translationApiKey => 'API Key';

  @override
  String get translationSavedKey => '已保存；输入新 Key 即可更换';

  @override
  String get translationKeyNote => 'Key 仅保存在本机；不同厂商分别管理。';

  @override
  String get translationKeyVisible => '已显示当前输入，离开页面后自动隐藏。';

  @override
  String get translationShowKey => '显示当前输入';

  @override
  String get translationHideKey => '隐藏当前输入';

  @override
  String get translationSaveNote => '保存配置后可稍后测试；测试通过才能启用。';

  @override
  String get translationSave => '保存配置';

  @override
  String get translationUsage => '测试仅发送示例短句，可能产生少量用量。';

  @override
  String get translationNoModel => '选择或添加模型';

  @override
  String get translationAddTitle => '添加模型厂商';

  @override
  String get translationTemplateNote => '选择模板，再填写自己的服务配置';

  @override
  String get translationTemplateFooter => '模板仅预填接口，模型以你的服务为准。';

  @override
  String get translationCustom => '自定义兼容服务';

  @override
  String get translationCustomNote => '手动填写地址与协议';

  @override
  String get translationQwen => '通义千问';

  @override
  String get translationCompatible => 'OpenAI 兼容';

  @override
  String get translationUnavailable => '尚未接入';

  @override
  String get translationSwitchTitle => '切换翻译模型';

  @override
  String get translationSwitchSubtitle => '先选择厂商，再选择模型';

  @override
  String get translationChooseTest => '选择测试模型';

  @override
  String get translationSearch => '搜索模型名称或 ID';

  @override
  String get translationDiscover => '获取模型';

  @override
  String get translationManual => '手动添加';

  @override
  String get translationSelected => '已选择 · 尚未测试';

  @override
  String get translationTested => '测试通过';

  @override
  String get translationUntested => '尚未测试';

  @override
  String get translationNeedTest => '所选模型需要先测试';

  @override
  String get translationDiscoverNote => '获取模型只读取列表，不验证翻译能力。';

  @override
  String get translationListUsage => '获取模型的用量规则以服务方为准。';

  @override
  String get translationTestSwitch => '测试并切换';

  @override
  String get translationUse => '使用此模型';

  @override
  String get translationPick => '选用此模型';

  @override
  String get translationEmptyModels => '暂无匹配模型，可获取列表或手动添加。';

  @override
  String get translationNoResults => '服务返回空列表，已保留现有模型。';

  @override
  String get translationManualTitle => '手动添加模型';

  @override
  String get translationManualSubtitle => '模型未列出时，可输入完整模型 ID';

  @override
  String get translationModelId => '模型 ID';

  @override
  String get translationModelName => '显示名称（可选）';

  @override
  String get translationModelNote => '请按服务方提供的 ID 填写，添加后仍需测试。';

  @override
  String get translationAddModel => '添加到此厂商';

  @override
  String get translationProtocolNote => '按服务方的接口文档选择';

  @override
  String get translationProtocolChange => '更改协议后，需要重新获取模型并测试。';

  @override
  String get translationUseProtocol => '使用此协议';

  @override
  String get translationNoAuth => '服务方明确无需 API Key';

  @override
  String get translationTestTitle => '测试翻译模型';

  @override
  String get translationTestSubtitle => '使用固定短句，不发送当前漫画';

  @override
  String get translationSample => '示例原文 · 英语 → 简体中文';

  @override
  String get translationReply => '模型回复';

  @override
  String get translationWaiting => '等待模型回复…';

  @override
  String get translationNoReply => '未收到回复';

  @override
  String get translationTesting => '正在测试模型…';

  @override
  String get translationTestingNote => '正在验证当前配置的模型响应，可随时取消。';

  @override
  String get translationPassedNote => '已收到有效翻译回复，可以保存并启用。';

  @override
  String get translationSaveUse => '保存并使用';

  @override
  String get translationCancelTest => '取消测试';

  @override
  String get translationModify => '修改配置';

  @override
  String get translationRetry => '重新测试';

  @override
  String get translationCancel => '取消';

  @override
  String get translationClose => '关闭';

  @override
  String get translationInvalid => '请填写有效名称、HTTPS 地址、凭据和模型；模型 ID 不能重复或含空白。';

  @override
  String get translationUnsupported => '此协议尚未接入，请选择已支持的 Chat Completions。';

  @override
  String get translationAuthFailure => '认证失败 · 401';

  @override
  String get translationAuthNote => '请检查此厂商的 API Key，修改后重新测试。';

  @override
  String get translationPermission => '服务拒绝访问，请检查模型权限。';

  @override
  String get translationMissing => '模型或接口不存在，请核对地址和完整模型 ID。';

  @override
  String get translationRate => '请求过于频繁，请稍后手动重试。';

  @override
  String get translationNetwork => '连接失败，请检查服务地址与网络。';

  @override
  String get translationTimeout => '请求超时，可稍后重新测试。';

  @override
  String get translationEmptyReply => '未取得有效文本回复，请检查模型是否支持文字翻译。';

  @override
  String get translationMalformed => '响应格式不受支持，请核对接口协议。';

  @override
  String get translationStorage => '无法保存或读取配置，请重试。';

  @override
  String get translationConflict => '配置已变更，请重新载入后编辑。';

  @override
  String get translationUnknown => '保存结果未能确认，请重新载入核对，暂不可重复保存。';

  @override
  String get translationCancelled => '已取消';

  @override
  String get translationReload => '重新载入';

  @override
  String get translationDiscardTitle => '放弃未保存配置？';

  @override
  String get translationDiscardNote => '当前会话的未保存内容将被清除。';

  @override
  String get translationDiscard => '放弃并返回';

  @override
  String get translationKeep => '继续编辑';

  @override
  String get translationDraftNotice => '还有未保存的厂商配置';

  @override
  String get translationReaderNote => '模型仅提供文字翻译；漫画识别与译文覆盖尚未接入，当前继续阅读原图。';

  @override
  String get translationReaderSettings => '服务设置';

  @override
  String translationVendorSummary(int count, String status) {
    return '$count 个模型 · $status';
  }

  @override
  String translationPassedTime(String seconds) {
    return '测试通过 · $seconds 秒';
  }

  @override
  String get feedbackTitle => '反馈问题';

  @override
  String get feedbackSubtitle => '问题与建议，都可以在这里告诉我们';

  @override
  String get feedbackType => '反馈类型';

  @override
  String get feedbackProblem => '功能异常';

  @override
  String get feedbackSuggestion => '体验建议';

  @override
  String get feedbackOther => '其他';

  @override
  String get feedbackDescription => '问题描述';

  @override
  String get feedbackDescriptionHint => '请描述操作步骤、预期结果与实际结果';

  @override
  String feedbackCounter(String count) {
    return '$count / 1000';
  }

  @override
  String get feedbackAttachments => '添加截图';

  @override
  String get feedbackAttachmentsHint => '选填，最多 3 张';

  @override
  String feedbackAttachmentsCount(String count) {
    return '$count / 3';
  }

  @override
  String feedbackAttachmentLabel(String number) {
    return '截图 $number';
  }

  @override
  String feedbackAttachmentRemove(String number) {
    return '移除截图 $number';
  }

  @override
  String get feedbackContact => '联系方式 · 选填';

  @override
  String get feedbackContactHint => '填写邮箱，便于回复';

  @override
  String get feedbackEnvironment => '附带运行环境';

  @override
  String get feedbackEnvironmentHint => '应用版本与系统版本';

  @override
  String get feedbackSubmit => '提交反馈';

  @override
  String get feedbackRetry => '重新提交';

  @override
  String get feedbackSending => '正在提交…';

  @override
  String get feedbackPicking => '正在选择截图…';

  @override
  String get feedbackCancel => '取消等待';

  @override
  String get feedbackSuccess => '反馈已提交';

  @override
  String get feedbackThanks => '感谢你的反馈。我们会查看问题描述，\n并在需要时通过你留下的方式联系。';

  @override
  String feedbackReceiptType(String type) {
    return '反馈类型  ·  $type';
  }

  @override
  String get feedbackDone => '返回设置';

  @override
  String get feedbackUnavailable => '反馈服务尚未开放，填写内容已保留。';

  @override
  String get feedbackInvalid => '请填写 1–1000 字的问题描述，联系方式最多 254 字。';

  @override
  String get feedbackAttachmentUnavailable => '当前无法选择截图，已有内容已保留。';

  @override
  String get feedbackAttachmentInvalid =>
      '最多添加 3 张 PNG、JPEG 或 WebP 图片，每张不超过 5 MiB。';

  @override
  String get feedbackEnvironmentUnavailable => '未能读取运行环境，请重试或关闭附带运行环境。';

  @override
  String get feedbackRejected => '提交失败，填写内容已保留，请重试。';

  @override
  String get feedbackCanceled => '已取消，填写内容已保留。';

  @override
  String get feedbackUnknown => '尚未确认提交结果，请勿重复提交。填写内容已保留。';

  @override
  String get feedbackDiscardTitle => '放弃这次反馈？';

  @override
  String get feedbackDiscardBody => '离开后将清除本次填写内容和附件。';

  @override
  String get feedbackDiscardUnknown => '提交结果尚未确认。离开不会撤回已发出的请求，也不会重新发送。';

  @override
  String get feedbackKeep => '继续编辑';

  @override
  String get feedbackDiscard => '放弃并离开';

  @override
  String get feedbackManual => '前往 GitHub 手动反馈';

  @override
  String get feedbackManualHint =>
      '将打开公开的 GitHub Issues 页面。请自行检查并填写内容；本页草稿与附件不会自动带入。';

  @override
  String get aboutSubtitle => '版本、许可与项目信息';

  @override
  String get aboutIdentity => '第三方 Pixiv 客户端 · 非官方';

  @override
  String get aboutVersion => '版本';

  @override
  String get aboutCurrentVersion => '当前版本';

  @override
  String get aboutInstalledVersion => '来自当前安装包';

  @override
  String get aboutUpdateHint => '获取最新功能与修复';

  @override
  String get aboutLegalGroup => '法律与项目';

  @override
  String get aboutLicenseHint => '查看使用的开源项目';

  @override
  String get aboutPrivacyHint => '数据使用与隐私管理';

  @override
  String get aboutTermsHint => '使用规则与服务说明';

  @override
  String get aboutProjectHint => '在浏览器中打开项目仓库';

  @override
  String get licensesSubtitle => '当前版本使用的开源项目';

  @override
  String get licensesIntro => '开源项目';

  @override
  String get licensesIntroHint => 'Pixivo 基于 Flutter 与以下开源包构建。';

  @override
  String get licensesFramework => '框架与状态';

  @override
  String get licensesData => '网络与数据';

  @override
  String get licensesInterface => '界面与本地化';

  @override
  String get licensesOther => '其他依赖与字体';

  @override
  String get licensesLoading => '正在读取许可…';

  @override
  String get licensesFailed => '许可读取失败，请重试。';

  @override
  String get licensesEmpty => '当前安装包没有可用的许可条目。';

  @override
  String get licensesNotices => '许可声明';

  @override
  String get licensesUnavailable => '当前安装包未提供此项目的许可正文。';

  @override
  String get informationPrivacySubtitle => '了解数据的使用与管理方式';

  @override
  String get termsSubtitle => '使用 Pixivo 前，请了解以下约定';

  @override
  String get privacySummaryTitle => '账号、本机数据与网络连接';

  @override
  String get privacySummary => '开发版隐私说明；正式政策将于发布前确认。';

  @override
  String get privacyAccountTitle => '账号与授权';

  @override
  String get privacyAccountBody =>
      '登录通过 Pixiv 官方页面授权。凭据由平台安全存储保管，可在“账号与安全”中退出或清除本机登录信息。';

  @override
  String get privacyLocalTitle => '本机记录与文件';

  @override
  String get privacyLocalBody =>
      '浏览和搜索记录、阅读进度、下载任务与缓存按账号在本机管理。清理缓存不会删除主动下载的作品文件。';

  @override
  String get privacyMirrorTitle => '图片镜像服务';

  @override
  String get privacyMirrorBody =>
      '启用自定义来源后，预览图片请求发往你选择的服务。登录授权与内容接口不使用图片镜像，下载仍走官方通道。';

  @override
  String get privacyFeedbackTitle => '数据管理与反馈';

  @override
  String get privacyFeedbackBody =>
      '反馈服务尚未开放，不自动上传日志或账号信息。你可主动打开 GitHub 手动反馈；检查更新只访问公开 Releases。';

  @override
  String get termsSummaryTitle => '关于 Pixivo';

  @override
  String get termsSummary => 'Pixivo 是非官方 Pixiv 客户端。此页为开发版使用说明，正式条款尚待发布确认。';

  @override
  String get termsAccountTitle => '账号与平台规则';

  @override
  String get termsAccountBody => '账号授权和资料修改通过官方页面完成。使用账号相关功能时，请遵守来源平台的规则。';

  @override
  String get termsCreatorsTitle => '作品与创作者';

  @override
  String get termsCreatorsBody => '作品及文章归各自权利人所有。保存、分享和使用内容前，请了解作者许可与来源平台规则。';

  @override
  String get termsServicesTitle => '第三方图片服务';

  @override
  String get termsServicesBody =>
      '自定义镜像仅用于图片连接。选择服务前，请了解其使用条件和隐私说明；服务可用性由提供方决定。';

  @override
  String get termsFeedbackTitle => '功能与问题反馈';

  @override
  String get termsFeedbackBody =>
      '功能可能受平台、网络与账号权限影响。本机数据不是云端备份；反馈服务开放前可前往 GitHub 手动反馈。';

  @override
  String mirrorTestAuthCode(int code) {
    return '认证未通过（$code）';
  }

  @override
  String get mirrorStorageUncertain => '暂时无法确认保存结果，图片请求已暂停。请重新载入配置后继续。';

  @override
  String get mirrorAuthNone => '无认证';

  @override
  String get mirrorAuthMethod => '认证方式';

  @override
  String get mirrorBearer => '镜像专用令牌';

  @override
  String get mirrorBasicUser => '镜像专用用户名';

  @override
  String get mirrorBasicPassword => '镜像专用密码';

  @override
  String get mirrorApiHeader => '请求头';

  @override
  String get mirrorApiQuery => '查询参数';

  @override
  String get mirrorApiName => '参数名';

  @override
  String get mirrorApiValue => '参数值';

  @override
  String get mirrorAuthScope => '认证信息仅用于此镜像，安全保存在本机。';

  @override
  String get mirrorHeaders => '自定义请求头';

  @override
  String get mirrorHeaderAdd => '＋ 添加请求头';

  @override
  String get mirrorHeaderRemove => '移除';

  @override
  String get mirrorHeadersHint => '仅按服务方文档填写；通常可以留空。';

  @override
  String get mirrorCompatibility => '动态签名、网页登录型服务需专门适配。';

  @override
  String get mirrorCollapse => '收起';

  @override
  String get mirrorExpand => '展开';

  @override
  String get mirrorShowValue => '显示此值';

  @override
  String get mirrorHideValue => '隐藏此值';

  @override
  String get mirrorRequestRequired => '请填写此字段。';

  @override
  String get mirrorRequestInvalid => '格式不正确或包含不允许的字符。';

  @override
  String get mirrorRequestForbidden => '此请求头由应用管理，不能自定义。';

  @override
  String get mirrorRequestDuplicate => '此名称与已有请求头或参数冲突。';

  @override
  String get mirrorRequestLimit => '最多添加 8 项请求头。';

  @override
  String get mirrorRequestBinding => '目标地址已变化，旧认证和请求头已停用。请确认目标后重新绑定，或重新填写。';

  @override
  String get mirrorRebind => '将当前配置绑定到此地址';

  @override
  String get mirrorRequestLoad => '正在读取此镜像的专用配置；读取失败时可重试。';

  @override
  String mirrorRequestSummary(String method, int count) {
    return '$method · $count 项请求头';
  }

  @override
  String get mirrorTemplateLabel => '请求地址模板';

  @override
  String get mirrorTemplateVariables =>
      '{path} 原路径 · {url} 完整原地址\n{url_encoded} 编码后的原地址\n{url_base64} Base64URL 编码地址';

  @override
  String get mirrorPreviewEmpty => '填写有效模板并配置公开示例后显示。';

  @override
  String get mirrorAddTitle => '添加自定义镜像';

  @override
  String get mirrorEditTitle => '编辑自定义镜像';

  @override
  String mirrorAddSubtitle(int count) {
    return '已添加 $count/5 · 测试通过后可保存';
  }

  @override
  String mirrorEditSubtitle(int count, String state) {
    return '已添加 $count/5 · $state';
  }

  @override
  String get mirrorInUse => '当前正在使用';

  @override
  String get mirrorNotInUse => '已保存的图片源';

  @override
  String get mirrorName => '名称（选填）';

  @override
  String get mirrorNamePlaceholder => '如：我的图片源';

  @override
  String get mirrorNameHint => '留空时以镜像主机名显示';

  @override
  String get mirrorMapping => '接入方式';

  @override
  String get mirrorBase => '基础地址';

  @override
  String get mirrorTemplate => 'URL 模板';

  @override
  String get mirrorBaseLabel => 'HTTPS 基础地址';

  @override
  String get mirrorBasePlaceholder => 'https://images.example.com';

  @override
  String get mirrorTemplatePlaceholder =>
      'https://images.example.com/?url={url_encoded}';

  @override
  String get mirrorBaseHint => '保留原图片路径，可填写服务要求的路径前缀。';

  @override
  String get mirrorTemplateHint => '按服务文档填写，原图地址将自动替换变量。';

  @override
  String get mirrorInvalid => '请输入有效的 HTTPS 地址或受支持的模板。';

  @override
  String get mirrorPreview => '请求预览 · 示例';

  @override
  String get mirrorAdvanced => '认证与请求头（选填）';

  @override
  String get mirrorPublic => '无需认证 · 未设置请求头';

  @override
  String get mirrorAdvancedPending => '专用认证与额外请求头尚未接入。';

  @override
  String get mirrorTest => '测试连接';

  @override
  String get mirrorTestCancel => '取消测试';

  @override
  String get mirrorTestEmpty => '填写地址后可测试';

  @override
  String get mirrorTestIdle => '尚未测试';

  @override
  String get mirrorTestRunning => '正在验证图片加载';

  @override
  String get mirrorTestPassed => '测试通过';

  @override
  String get mirrorTestSaved => '当前配置已验证';

  @override
  String get mirrorTestTimeout => '连接超时';

  @override
  String get mirrorTestAuth => '认证或权限验证失败';

  @override
  String get mirrorTestImage => '响应不是有效图片';

  @override
  String get mirrorTestRedirect => '重定向目标不符';

  @override
  String get mirrorTestUnavailable => '暂时无法连接';

  @override
  String get mirrorTestCancelled => '测试已取消';

  @override
  String get mirrorTestStale => '验证结果已过期';

  @override
  String get mirrorUnconfigured => '公开测试样图尚未配置';

  @override
  String get mirrorUnconfiguredHint => '登记公开缩略图和原图后才可测试并添加。';

  @override
  String get mirrorTestEmptyHint => '支持直连图片服务；复杂规则可用 URL 模板。';

  @override
  String get mirrorTestIdleHint => '验证公开示例图片能否正常加载。';

  @override
  String get mirrorTestRunningHint => '正在检查公开示例图片，可随时取消。';

  @override
  String get mirrorTestPassedHint => '缩略图与原图均可加载；改动连接配置需重测。';

  @override
  String get mirrorTestTimeoutHint => '地址未响应，请检查地址或网络后重试。';

  @override
  String get mirrorTestAgain => '重新测试';

  @override
  String get mirrorTestAuthHint => '检查镜像专用令牌或服务端权限，然后重试。';

  @override
  String get mirrorTestImageHint => '请检查地址映射或服务是否提供图片。';

  @override
  String get mirrorTestRedirectHint => '请填写最终服务的 HTTPS 地址后重试。';

  @override
  String get mirrorTestRetryHint => '输入已保留，请重新测试当前连接配置。';

  @override
  String get mirrorBackup => '允许作为备用来源';

  @override
  String get mirrorBackupHint => '其他来源不可用时可使用此镜像';

  @override
  String get mirrorSaveUse => '保存并使用';

  @override
  String get mirrorSaveChanges => '保存修改';

  @override
  String get mirrorRemove => '移除此镜像';

  @override
  String get mirrorRemoveTitle => '移除此镜像？';

  @override
  String mirrorRemoveUsing(String name, String target) {
    return '“$name”正在使用。\n移除后将改用$target。\n已下载的文件不受影响。';
  }

  @override
  String mirrorRemoveUnused(String name) {
    return '将移除“$name”。\n已下载的文件不受影响。';
  }

  @override
  String get mirrorRemoveSwitch => '移除并切换';

  @override
  String get mirrorCapacity => '最多保存 5 个镜像，请先编辑或移除已有项。';

  @override
  String get mirrorDuplicate => '此镜像已存在，请编辑已有项。';

  @override
  String get mirrorConflict => '来源配置已变化，请重新载入配置后重试。';

  @override
  String get mirrorReload => '重新载入配置';

  @override
  String get mirrorStorageError => '保存失败，旧来源和配置已保留，请重试。';

  @override
  String get mirrorUnavailable => '来源配置尚未就绪，暂时不能保存。';

  @override
  String get mirrorAddHint => '填写 HTTPS 地址，测试通过后保存使用。';

  @override
  String get appearanceGroupTitle => '外观';

  @override
  String get appearanceLanguageUnavailable => '尚未提供';

  @override
  String get appearanceOriginalLanguage => '原始语言';

  @override
  String get appearanceContentChinese => '简体中文优先';

  @override
  String get appearanceContentEnglish => 'English 优先';

  @override
  String get appearanceContentJapanese => '日本語优先';

  @override
  String get appearanceTraditionalChinese => '繁體中文';

  @override
  String get appearanceContentLanguage => '内容语言';

  @override
  String get appearanceInterfaceLanguageSubtitle => '菜单与按钮的显示语言';

  @override
  String get appearanceContentLanguageSubtitle => '优先显示的作品信息语言';

  @override
  String get appearanceInterfaceLanguageNote => '仅更改菜单、按钮和提示文字的语言。';

  @override
  String get appearanceContentLanguageNote => '优先显示作品提供的对应语言文本，\n没有对应文本时保留原文。';

  @override
  String get appearanceLanguageSaveFailed => '语言设置未保存，已保留本次选择';

  @override
  String get appearanceReadingSaveFailed => '阅读设置未保存，请重试';

  @override
  String get appearanceReadingAccountChanged => '账号已切换，请关闭后重新调整阅读字号。';

  @override
  String get appearancePreferenceSaveFailed => '设置未保存，已恢复原值';

  @override
  String get appearanceFontSize => '字体大小';

  @override
  String get appearanceReadingFont => '阅读字号';

  @override
  String get appearanceReadingPaper => '阅读器纸张';

  @override
  String get appearanceFontSmall => '小';

  @override
  String get appearanceFontStandard => '标准';

  @override
  String get appearanceFontLarge => '大';

  @override
  String get appearanceFontPreview => '在故事里，遇见新的世界。';

  @override
  String get appearanceDisplayMode => '显示模式';

  @override
  String get appearanceReduceMotionNote => '减少页面切换与装饰动画';

  @override
  String get appearanceImmersive => '详情状态栏穿透';

  @override
  String get appearanceImmersiveNote => '仅影响作品详情页';

  @override
  String get storageDesignTitle => '下载与存储';

  @override
  String get storageDesignSubtitle => '下载规格、离线文件与缓存';

  @override
  String get storageUsageTitle => 'Pixivo 占用';

  @override
  String storageAvailable(String size) {
    return '本机可用 $size';
  }

  @override
  String storageDownloadLegend(String size) {
    return '离线下载 $size';
  }

  @override
  String storageCacheLegend(String size) {
    return '图片缓存 $size';
  }

  @override
  String get storageUsageScope =>
      '统计当前账号的下载文件（含未完成文件）与当前图片缓存，不含安装包、数据库、其他账号及相册副本。数据为最近一次测量。';

  @override
  String get storageUsageUnavailable => '存储统计暂不可用';

  @override
  String get storageRefresh => '刷新存储统计';

  @override
  String get storageQuality => '下载清晰度';

  @override
  String get storageQualityNew => '仅影响新建的下载任务';

  @override
  String get storageQualityHelp => '仅影响新任务，单次下载仍可调整；缺少规格时提示选择，不自动降级。';

  @override
  String get storageWifiHelp => '移动数据下暂停新任务';

  @override
  String get storageConcurrentHelp => '超出的任务会排队';

  @override
  String get storageGroup => '存储';

  @override
  String get storageLocation => '应用专用目录 · pixivo_downloads';

  @override
  String get storageManage => '下载管理';

  @override
  String get storageManageHelp => '查看任务与离线文件';

  @override
  String get storageCacheManage => '缓存管理';

  @override
  String get storageCacheHelp => '图片与临时文件';

  @override
  String get storageClean => '清理下载';

  @override
  String get storageCleanHelp => '删除离线文件与下载记录';

  @override
  String storageCleanConfirm(int count) {
    return '清理当前账号的 $count 个下载任务？';
  }

  @override
  String get storageCleanMessage => '将停止所选任务并删除其离线文件和下载记录；相册副本与图片缓存保留。';

  @override
  String get storageCleanDone => '下载已清理';

  @override
  String get storageCleanFailed => '部分下载未清理，请到下载管理重试';

  @override
  String get storageUnavailable => '下载服务暂不可用';

  @override
  String storageMissingQuality(String quality) {
    return '所选规格“$quality”不可用，请明确选择一种可用规格。';
  }

  @override
  String get interactionTitle => '启动与交互';

  @override
  String get interactionSubtitle => '启动首屏、收藏方式与操作反馈';

  @override
  String get interactionStartup => '启动';

  @override
  String get interactionOpen => '打开应用时';

  @override
  String get interactionResume => '从后台返回时保留当前页面';

  @override
  String get interactionBookmarkGroup => '收藏行为';

  @override
  String get interactionBookmarkRange => '默认收藏范围';

  @override
  String get interactionLocal => '仅保存在本机';

  @override
  String get interactionLastRange => '上次使用';

  @override
  String get interactionDirect => '点击心形直接收藏';

  @override
  String get interactionDirectHelp => '关闭后点击打开收藏面板';

  @override
  String get interactionNotice => '收藏成功提示';

  @override
  String get interactionNoticeHelp => '显示收藏成功的轻提示';

  @override
  String get interactionHaptics => '震动反馈';

  @override
  String get interactionLikeHaptics => '点赞时震动';

  @override
  String get interactionLikeHelp => '操作成功后轻触反馈';

  @override
  String get interactionBookmarkHaptics => '收藏时震动';

  @override
  String get interactionBookmarkHelp => '添加收藏成功后轻触反馈';

  @override
  String get interactionExplanation => '长按心形始终可编辑收藏范围与标签。震动遵循系统设置，仅在操作成功后触发。';

  @override
  String get interactionSaveFailed => '设置未保存，已恢复原值';

  @override
  String get interactionSaved => '收藏成功';

  @override
  String get startupTitle => '启动首屏';

  @override
  String get startupRecommended => '推荐';

  @override
  String get startupIllustration => '插画';

  @override
  String get startupManga => '漫画';

  @override
  String get startupAnimation => '动图';

  @override
  String get startupNovel => '小说';

  @override
  String get startupDiscover => '发现';

  @override
  String get startupProfile => '我的';

  @override
  String get startupLast => '上次使用的主页';

  @override
  String get startupRecommendedHelp => '为你推荐的综合作品流';

  @override
  String get startupIllustrationHelp => '推荐中的插画分类';

  @override
  String get startupMangaHelp => '推荐中的漫画分类';

  @override
  String get startupAnimationHelp => '推荐中的动图分类';

  @override
  String get startupNovelHelp => '小说推荐与阅读入口';

  @override
  String get startupDiscoverHelp => '探索标签、特辑与作者';

  @override
  String get startupProfileHelp => '个人内容与本机入口';

  @override
  String get startupLastHelp => '记住推荐、发现或我的及所选分类';

  @override
  String get startupExplanation => '从后台返回继续当前页；外部作品链接优先打开。';

  @override
  String get profileCollectionSection => '收藏与关注';

  @override
  String get profileReadingSection => '阅读与下载';

  @override
  String get profileFollowedArtists => '关注画师';

  @override
  String get profilePrivateFollowing => '悄悄关注';

  @override
  String get profileReadingShelf => '追更列表';

  @override
  String get profileLocalContent => '本机内容';

  @override
  String get profileLocalHistoryDescription => '查看本机记录';

  @override
  String get profileLocalDownloadsDescription => '查看已保存的文件';

  @override
  String get profileSignInDescription => '登录后查看收藏与关注';

  @override
  String get profileEnterGuest => '以游客身份体验';

  @override
  String get profileGuestTitle => '游客';

  @override
  String get profileGuestBadge => '游客模式';

  @override
  String get profileGuestDescription => '正在使用本机体验';

  @override
  String get profileGuestSignInReason => '登录后同步收藏与关注';

  @override
  String get profileGuestSignIn => '去登录';

  @override
  String get profileAccountFeatures => '账号功能';

  @override
  String get profileAccountFeaturesDescription => '登录 Pixiv 后使用';

  @override
  String get profileWorkStat => '作品';

  @override
  String get profileBookmarkStat => '收藏';

  @override
  String get profileFollowingStat => '关注';

  @override
  String get profileFollowerStat => '粉丝';

  @override
  String get profileUnknownStat => '暂不可用';

  @override
  String get profileIntroduction => '个人简介';

  @override
  String get profileOfficialEditorTitle => '在 Pixiv 修改资料';

  @override
  String get profileOfficialEditorDescription =>
      '头像、昵称和个人简介在 Pixiv 官方页面修改，返回后更新资料。';

  @override
  String get profileGuestFailed => '暂时无法进入游客模式，请重试';

  @override
  String get settingsOverviewDescription => '账号、内容与使用体验';

  @override
  String get appearanceOverviewDescription => '主题、阅读体验与显示语言';

  @override
  String get networkOverviewDescription => '图片连接方式与浏览流量偏好';

  @override
  String get themePreviewLabel => '主题预览';

  @override
  String get themeSettingLabel => '主题';

  @override
  String get systemAppearanceShort => '系统';

  @override
  String get novelFontSizeLabel => '小说字号';

  @override
  String get novelBackgroundLabel => '阅读背景';

  @override
  String get english => 'English';

  @override
  String artworkCardDescription(String title, String artist) {
    return '$title，$artist';
  }

  @override
  String get artistLoadFailed => '作者资料加载失败';

  @override
  String get noArtworks => '没有找到作品';

  @override
  String get artworkLoadFailed => '作品加载失败';

  @override
  String get signedIn => '已登录';

  @override
  String get imageUnavailable => '图片不可用';

  @override
  String get bookmarkSaving => '正在保存收藏';

  @override
  String get bookmarkChecking => '正在确认收藏状态';

  @override
  String get bookmarkUnknown => '收藏状态未知';

  @override
  String get notBookmarked => '未收藏';

  @override
  String get settingsReadFailed => '设置读取失败，请重新读取';

  @override
  String get settingsWriteFailed => '设置保存失败，已保留原设置，请重试';

  @override
  String get releaseCheckCanceled => '已取消检查';

  @override
  String get releaseCheckFailed => '更新检查失败，请稍后重试';

  @override
  String get recommendedArtists => '推荐作者';

  @override
  String get privateFollowing => '私密关注';

  @override
  String get followedArtists => '关注作者';

  @override
  String get followers => '粉丝';

  @override
  String get friends => '好 P 友';

  @override
  String get routerTitle => '页面不存在';

  @override
  String get routerChild => '返回推荐';

  @override
  String get navigationHome => '推荐';

  @override
  String get navigationDiscover => '发现';

  @override
  String get navigationProfile => '我的';

  @override
  String get artistFailureMessageTitle => '登录后查看作者与关系';

  @override
  String get artistFailureMessageChild => '登录 Pixiv';

  @override
  String get artistFailureMessageBuild => '作者不存在或资料已不可见';

  @override
  String get artistFailureMessageBuild2 => '暂时无法查看这部分资料';

  @override
  String get artistFailureMessageBuild3 => '请求较频繁，请稍后再试';

  @override
  String get retry => '重试';

  @override
  String get artistFollowButtonChild => '管理关注';

  @override
  String get artistFollowButtonTitle => '公开关注';

  @override
  String get artistFollowButtonSubtitle => '其他人可以在你的关注列表中看到这位作者';

  @override
  String get artistFollowButtonSubtitle2 => '仅自己可见';

  @override
  String get artistFollowButtonTitle2 => '取消关注';

  @override
  String get artistFollowButtonChild2 => '登录后关注';

  @override
  String get artistFollowButtonBuild => '正在保存';

  @override
  String get artistFollowButtonBuild2 => '正在确认';

  @override
  String get artistFollowButtonBuild3 => '确认关注状态';

  @override
  String get artistFollowButtonBuild4 => '已私密关注';

  @override
  String get artistFollowButtonBuild5 => '已关注';

  @override
  String get artistFollowButtonBuild6 => '关注';

  @override
  String get artistFollowButtonChild3 => '同步失败，重试确认';

  @override
  String get artistListPageTitle => '仅可查看自己的私密关注';

  @override
  String get artistListPageSemanticsLabel => '正在加载作者';

  @override
  String get artistListPageTitle2 => '作者列表加载失败';

  @override
  String get artistListPageSemanticsLabel2 => '正在刷新作者';

  @override
  String get artistListPageChildren => '刷新失败，已保留当前列表';

  @override
  String get retryRefresh => '重试刷新';

  @override
  String get artistListPageTitle3 => '没有找到作者';

  @override
  String get artistListPageTitle4 => '暂无作者';

  @override
  String get artistListPageTitle5 => '分页数据暂时无法继续';

  @override
  String get refreshAgain => '重新刷新';

  @override
  String get artistListPageTitle6 => '更多作者加载失败';

  @override
  String get continueLoading => '继续加载';

  @override
  String get loadMore => '加载更多';

  @override
  String get artistPageTitle => '作者主页';

  @override
  String get artistPageTooltip => '作者漫画系列';

  @override
  String get artistPageTitle2 => '缺少作者信息';

  @override
  String get artistPageSemanticsLabel => '正在加载作者资料';

  @override
  String get artistPageEmptyTitle => '暂无可展示的插画';

  @override
  String get artistPageEmptyTitle2 => '暂无可展示的漫画';

  @override
  String get illustrations => '插画';

  @override
  String get manga => '漫画';

  @override
  String get unknownArtist => '未知作者';

  @override
  String get artistPageChildren => '此作者已被官方屏蔽，作品显示为占位。';

  @override
  String get artistPageChild => '解除官方屏蔽';

  @override
  String artistPageChild2(String value1) {
    return '关注 $value1';
  }

  @override
  String artistPageChild3(String value1) {
    return '好 P 友 $value1';
  }

  @override
  String get artistRowLabel => '查看作品';

  @override
  String artistRowLabel2(String value1) {
    return '查看作品 $value1';
  }

  @override
  String get followingPageTitle => '关注动态';

  @override
  String get followingPageEmptyTitle => '暂无关注动态';

  @override
  String get followingPageEmptyMessage => '关注画师后，在这里浏览他们的新作。';

  @override
  String get artworkDetailPageTitle => '作品详情';

  @override
  String get artworkDetailPageTitle2 => '找不到这件作品';

  @override
  String get artworkDetailPageTitle3 => '作品加载失败';

  @override
  String get untitledArtwork => '未命名作品';

  @override
  String get artworkDetailPageLabel => '评论';

  @override
  String artworkDetailPageLabel2(String value1) {
    return '评论 $value1';
  }

  @override
  String get artworkDetailPageLabel3 => '播放动图';

  @override
  String get artworkDetailPageLabel4 => '阅读漫画';

  @override
  String get artworkDetailPageLabel5 => '查看系列';

  @override
  String get artworkDetailPageChild => '推荐作品';

  @override
  String get artworkDetailPageRetryLabel => '重新加载推荐作品';

  @override
  String get artworkDetailPageInitialErrorTitle => '推荐作品加载失败';

  @override
  String get artworkDetailPageEmptyTitle => '暂时没有推荐作品';

  @override
  String get back => '返回';

  @override
  String get artworkDetailPageLabel6 => '看图设置';

  @override
  String get artworkViewerPageMessage => '页码无效';

  @override
  String get artworkViewerPageTitle => '图片查看';

  @override
  String artworkViewerPagePageOptions(String value1) {
    return '第 $value1 页暂无图片资源';
  }

  @override
  String get artworkViewerPagePageOptions2 => '预览图暂不可用';

  @override
  String artworkViewerPageSemanticLabel(String value1, String value2) {
    return '$value1，第 $value2 页';
  }

  @override
  String get artworkViewerPageChildren => '图片加载失败';

  @override
  String get retryImage => '重试图片';

  @override
  String get artworkViewerPageChild => ' · 本地快照';

  @override
  String get artworkViewerPageTooltip => '刷新作品';

  @override
  String get artworkViewerPageLabel => '查看原图';

  @override
  String get originalImage => '原图';

  @override
  String get artworkViewerPageChild2 => '预览图';

  @override
  String get bookmarkTagCreatePageSave => '请输入标签名称';

  @override
  String get bookmarkTagCreatePageSave2 => '至少选择一件已收藏作品';

  @override
  String get bookmarkTagCreatePageSave3 => '当前收藏接口不能保留标签内空格';

  @override
  String get bookmarkTagCreatePageTitle => '已存在同名标签';

  @override
  String get bookmarkTagCreatePageTitle2 => '添加收藏标签？';

  @override
  String bookmarkTagCreatePageContent(String value1, String value2) {
    return '将“$value1”加入所选 $value2 件作品，同名标签会合并。每件作品最多 10 个收藏标签。';
  }

  @override
  String get bookmarkTagCreatePageChild => '返回修改';

  @override
  String get bookmarkTagCreatePageChild2 => '确认添加';

  @override
  String get bookmarkTagCreatePageSave4 => '账号状态已变化，请重新选择作品';

  @override
  String get bookmarkTagCreatePageSave5 => '标签已满 10/10';

  @override
  String bookmarkTagCreatePageSave6(String value1) {
    return '$value1 件作品未添加，已保留选择。请检查标签数量或重试。';
  }

  @override
  String get bookmarkTagCreatePageContent2 => '收藏标签已保存';

  @override
  String get bookmarkTagCreatePageTitle3 => '新增收藏标签';

  @override
  String bookmarkTagCreatePageChild3(String value1) {
    return '保存标签 · 已选 $value1 项';
  }

  @override
  String get bookmarkTagCreatePageLabelText => '标签名称';

  @override
  String get bookmarkTagCreatePageHelperText => '选择已收藏作品，每件作品最多 10 个标签';

  @override
  String get bookmarkTagCreatePageLabel => '公开收藏';

  @override
  String get bookmarkTagCreatePageLabel2 => '私密收藏';

  @override
  String get bookmarkTagCreatePageChild4 => '全选已加载作品';

  @override
  String get bookmarkTagCreatePageChild5 => '作品';

  @override
  String get bookmarkTagCreatePageEmptyTitle => '暂无可选择的收藏作品';

  @override
  String get bookmarkTagsPageTitle => '收藏标签';

  @override
  String get bookmarkTagsPageChild => '新增';

  @override
  String get bookmarkTagsPageChild2 => '打开作品的收藏设置可调整标签';

  @override
  String get bookmarksPageTitle => '取消选中的收藏？';

  @override
  String bookmarksPageContent(String value1) {
    return '将取消 $value1 件作品的 Pixiv 收藏。';
  }

  @override
  String get bookmarksPageChild => '确认取消';

  @override
  String bookmarksPageContent2(String value1) {
    return '$value1 件作品未取消，已保留选择，可重试';
  }

  @override
  String get myBookmarks => '我的收藏';

  @override
  String get bookmarksPageTooltip => '取消选择';

  @override
  String bookmarksPageTitle2(String value1) {
    return '已选 $value1 项';
  }

  @override
  String get bookmarksPageChild2 => '全选';

  @override
  String get bookmarksPageChild3 => '选择';

  @override
  String get bookmarksPageChild4 => '正在取消收藏';

  @override
  String bookmarksPageChild5(String value1) {
    return '取消收藏 $value1 项';
  }

  @override
  String get publicVisibility => '公开';

  @override
  String get privateVisibility => '私密';

  @override
  String get bookmarksPageChildren => '按收藏时间';

  @override
  String get bookmarksPageChild6 => '管理收藏标签';

  @override
  String get bookmarksPageEmptyTitle => '暂无收藏作品';

  @override
  String get bookmarksPageEmptyTitle2 => '这个标签下暂无收藏作品';

  @override
  String get bookmarksPageEmptyMessage => '在作品旁点击爱心添加收藏。';

  @override
  String artworkBookmarkControlBuild(String value1) {
    return '登录后收藏 $value1';
  }

  @override
  String artworkBookmarkControlBuild2(String value1) {
    return '确认收藏状态 $value1';
  }

  @override
  String artworkBookmarkControlBuild3(String value1) {
    return '取消收藏 $value1';
  }

  @override
  String artworkBookmarkControlBuild4(String value1) {
    return '收藏 $value1';
  }

  @override
  String get signInToBookmark => '登录后收藏';

  @override
  String get confirmBookmark => '确认收藏状态';

  @override
  String get bookmarked => '已收藏';

  @override
  String get bookmarkArtwork => '收藏作品';

  @override
  String get editBookmark => '编辑收藏';

  @override
  String get artworkBookmarkControlChild => '重试确认';

  @override
  String get artworkFeedViewSemanticsLabel => '正在刷新作品';

  @override
  String get artworkFeedViewChild => '刷新失败，已保留当前作品';

  @override
  String get artworkFeedViewTitle => '更多作品加载失败';

  @override
  String get retryLoadMore => '重试加载更多';

  @override
  String get artworkLoginMessageChildren => '登录已失效';

  @override
  String get artworkLoginMessageChildren2 => '登录后查看作品';

  @override
  String get artworkLoginMessageChild => '重新登录';

  @override
  String get artworkSnapshotNoticeChildren => '正在显示本地快照';

  @override
  String artworkSnapshotNoticeChildren2(String value1, String value2) {
    return '保存于 $value1 $value2 · 图片按本地缓存显示';
  }

  @override
  String get refresh => '刷新';

  @override
  String get bookmarkEditSheetTitle => '账号已变化，请重新打开收藏设置';

  @override
  String get close => '关闭';

  @override
  String get bookmarkEditSheetSemanticsLabel => '正在读取收藏设置';

  @override
  String get bookmarkEditSheetTitle2 => '收藏设置读取失败';

  @override
  String get retryRead => '重试读取';

  @override
  String get bookmarkEditSheetAddTag => '当前收藏接口不能保留标签内空格，请逐个添加';

  @override
  String get bookmarkEditSheetAddTag2 => '每件作品最多添加 10 个收藏标签';

  @override
  String get bookmarkEditSheetSave => '请选择公开或私密收藏';

  @override
  String get bookmarkEditSheetSave2 => '现有标签包含空格，请先调整标签再保存';

  @override
  String get bookmarkEditSheetContent => '收藏已保存，默认公开范围保存失败';

  @override
  String get bookmarkEditSheetChildren => '收藏设置';

  @override
  String bookmarkEditSheetChildren2(String value1) {
    return '收藏标签 $value1/10';
  }

  @override
  String get bookmarkEditSheetHintText => '逐个添加，最多 10 个';

  @override
  String get bookmarkEditSheetLabel => '添加标签';

  @override
  String get cancel => '取消';

  @override
  String get bookmarkEditSheetChild => '保存收藏';

  @override
  String get bookmarkEditSheetBookmarkFailureText => '登录已失效，请重新登录';

  @override
  String get bookmarkEditSheetBookmarkFailureText2 => '暂时无法修改这件作品的收藏';

  @override
  String get bookmarkEditSheetBookmarkFailureText3 => '这件作品已不可用';

  @override
  String get bookmarkEditSheetBookmarkFailureText4 => '请求较频繁，请稍后重试';

  @override
  String get bookmarkEditSheetBookmarkFailureText5 => '网络连接失败，请重试确认';

  @override
  String get bookmarkEditSheetBookmarkFailureText6 => '连接超时，请重试确认';

  @override
  String get bookmarkEditSheetBookmarkFailureText7 => '收藏状态同步失败，请重试确认';

  @override
  String get bookmarkTagsSheetTitle => '账号已变化，请重新打开收藏标签';

  @override
  String get bookmarkTagsSheetTitle2 => '全部标签';

  @override
  String get bookmarkTagsSheetTitle3 => '收藏标签加载失败';

  @override
  String get bookmarkTagsSheetChild => '重试标签';

  @override
  String get bookmarkTagsSheetTitle4 => '标签刷新失败';

  @override
  String get bookmarkTagsSheetTitle5 => '暂无收藏标签';

  @override
  String get bookmarkTagsSheetChild2 => '重新刷新标签';

  @override
  String get bookmarkTagsSheetChild3 => '重试更多标签';

  @override
  String get bookmarkTagsSheetChild4 => '继续加载标签';

  @override
  String get bookmarkTagsSheetChild5 => '加载更多标签';

  @override
  String bookmarkTagsSheetChild6(String value1) {
    return '$value1 个标签';
  }

  @override
  String bookmarkTagsSheetChild7(String value1) {
    return '已加载 $value1 个标签';
  }

  @override
  String get accountPageChildren => '账号与安全';

  @override
  String get accountPageChild => '取消授权';

  @override
  String accountPageLabel(String value1) {
    return '切换账号 · $value1';
  }

  @override
  String get accountPageChild2 => '重新授权当前账号';

  @override
  String get accountPageChild3 => '退出登录';

  @override
  String get accountPageChild4 => '清除本机登录信息';

  @override
  String get accountPageChild5 => '清除全部本机登录信息';

  @override
  String get accountPageContent => '将清除全部本机登录信息。历史与已保存文件仍单独管理。';

  @override
  String get accountPageContent2 =>
      '将移除当前账号的本机登录信息、结束请求并暂停下载。其他账号、历史、阅读进度与已保存文件会保留。';

  @override
  String get accountPageChild6 => '确认退出';

  @override
  String get accountPageStatusTitle => '正在恢复登录状态';

  @override
  String get accountPageStatusTitle2 => '登录功能准备中';

  @override
  String get accountPageStatusTitle3 => '尚未登录';

  @override
  String get accountPageStatusTitle4 => '正在等待授权';

  @override
  String get accountPageStatusTitle5 => '已登录';

  @override
  String get accountPageStatusTitle6 => '正在更新登录状态';

  @override
  String get accountPageStatusTitle7 => '正在清除登录信息';

  @override
  String get accountPageStatusTitle8 => '正在切换账号';

  @override
  String get accountPageStatusTitle9 => '请重新登录';

  @override
  String get accountPageStatusDescription => '正在读取本机保存的登录信息。';

  @override
  String get accountPageStatusDescription2 => '登录暂时不可用，请检查应用配置。';

  @override
  String get accountPageStatusDescription3 => 'Pixiv 登录正在准备中，当前可继续浏览本地示例作品。';

  @override
  String get accountPageStatusDescription4 => '登录后可使用账号相关功能。';

  @override
  String get accountPageStatusDescription5 => '请在授权页面完成登录，也可以取消本次操作。';

  @override
  String get accountPageStatusDescription6 => '账号已连接，应用会在需要时更新登录状态。';

  @override
  String get accountPageStatusDescription7 => '登录状态更新后，将继续加载作品。';

  @override
  String get accountPageStatusDescription8 => '正在结束当前账号的会话。';

  @override
  String get accountPageStatusDescription9 => '正在保存选择，并暂停原账号的任务。';

  @override
  String get accountPageStatusDescription10 => '当前登录状态已失效，重新登录后继续使用账号功能。';

  @override
  String get accountPageFailureMessage => '登录信息读取失败，请重试或清除本机登录信息。';

  @override
  String get accountPageFailureMessage2 => '登录信息保存失败，请重试保存。';

  @override
  String get accountPageFailureMessage3 => '本机登录信息清除失败，请重新清除。';

  @override
  String get accountPageFailureMessage4 => '账号选择保存失败，已恢复原来的账号，请重试。';

  @override
  String get accountPageFailureMessage5 => '授权返回了不同的账号，请在浏览器中选择需要重新授权的原账号。';

  @override
  String get accountPageFailureMessage6 => '网络连接失败，请检查网络后重试。';

  @override
  String get accountPageFailureMessage7 => '连接超时，请重试。';

  @override
  String get accountPageFailureMessage8 => '登录已失效，请重新登录。';

  @override
  String get accountPageFailureMessage9 => '当前授权未能完成，请重新尝试。';

  @override
  String get accountPageFailureMessage10 => '请求过于频繁，请稍后重试。';

  @override
  String get accountPageFailureMessage11 => '服务暂时不可用，请稍后重试。';

  @override
  String get accountPageFailureMessage12 => '登录状态更新失败，请重试。';

  @override
  String get reload => '重新读取';

  @override
  String get accountPageRetryLabel => '重试保存';

  @override
  String get accountPageRetryLabel2 => '重新清除';

  @override
  String get accountPageRetryLabel3 => '重试切换';

  @override
  String get accountPageRetryLabel4 => '重新授权';

  @override
  String get accountSwitcherChild => '切换账号';

  @override
  String get accountSwitcherChild2 => '还没有保存的账号';

  @override
  String get accountSwitcherSubtitle => '需要重新授权';

  @override
  String get accountSwitcherSubtitle2 => '当前账号';

  @override
  String get accountSwitcherSubtitle3 => '已保存登录信息';

  @override
  String get accountSwitcherTooltip => '管理此账号';

  @override
  String get accountSwitcherChild3 => '移除账号';

  @override
  String get accountSwitcherChild4 => '保存操作失败，点击重试';

  @override
  String get accountSwitcherTitle => '添加账号';

  @override
  String get accountSwitcherTitle2 => '以游客身份使用';

  @override
  String get accountSwitcherSubtitle4 => '保留已添加的账号，暂停当前账号下载';

  @override
  String accountSwitcherContent(String value1) {
    return '将移除 Pixiv ID $value1 的本机登录信息。历史、阅读进度与下载文件会保留，重新添加同一账号后可继续使用。';
  }

  @override
  String get accountSwitcherChild5 => '确认移除';

  @override
  String get accountSwitcherContent2 =>
      '将移除本机保存的所有账号并进入未登录状态。历史、阅读进度与下载文件仍由各自的管理页面清理。';

  @override
  String get accountSwitcherChild6 => '清除全部';

  @override
  String get commentLabelsCommentFailureLabel => '登录后才能操作评论';

  @override
  String get commentLabelsCommentFailureLabel2 => '当前账号无权进行这项评论操作';

  @override
  String get commentLabelsCommentFailureLabel3 => '作品或评论已不可用，请返回重新加载';

  @override
  String get commentLabelsCommentFailureLabel4 => '操作过于频繁，请稍后重试';

  @override
  String get commentLabelsCommentFailureLabel5 => '连接失败，请检查网络后重试';

  @override
  String get commentLabelsCommentFailureLabel6 => '评论数据不完整，请重新加载';

  @override
  String get commentLabelsCommentFailureLabel7 => '服务暂时不可用，请稍后重试';

  @override
  String get commentLabelsCommentFailureLabel8 => '操作失败，请重试';

  @override
  String get commentsPageTitle => '评论';

  @override
  String get commentsPageTitle2 => '评论回复';

  @override
  String get commentsPageSemanticsLabel => '正在加载评论';

  @override
  String get commentsPageChild => '重新加载';

  @override
  String get commentsPageChild2 => '还没有评论，写下你的想法吧。';

  @override
  String get commentsPageChild3 => '加载更多评论';

  @override
  String get commentsPageChild4 => '分页异常，重新加载';

  @override
  String get commentsPageBuild => '用户不可用';

  @override
  String get commentsPageChildren => '评论已删除或暂时不可用';

  @override
  String commentsPageChild5(String value1) {
    return '表情 $value1';
  }

  @override
  String get commentsPageChild6 => '查看回复 / 回复';

  @override
  String get commentsPageChild7 => '回复';

  @override
  String get commentsPageTitle3 => '结束本次发送核对？';

  @override
  String get commentsPageContent => '评论可能已经发送成功。继续编辑并再次发送可能造成重复评论，请先查看评论列表确认。';

  @override
  String get commentsPageChild8 => '继续核对';

  @override
  String get commentsPageChild9 => '保留草稿，结束核对';

  @override
  String get commentsPageTitle4 => '登录后发表评论';

  @override
  String get commentsPageChild10 => '登录';

  @override
  String get commentsPageChildren2 => '发送结果尚未确认，草稿已保留。核对不会重复发送。';

  @override
  String get commentsPageChild11 => '核对发送结果';

  @override
  String get commentsPageChild12 => '结束核对';

  @override
  String get commentsPageChildren3 => '评论已发送';

  @override
  String get commentsPageChildren4 => '正在处理评论，请稍候…';

  @override
  String commentsPageTitle5(String value1) {
    return '已选择表情 $value1';
  }

  @override
  String get commentsPageChild13 => '改为文字';

  @override
  String get commentsPageHintText => '写下你的评论…';

  @override
  String get commentsPageHintText2 => '写下你的回复…';

  @override
  String get commentsPageTooltip => '选择表情';

  @override
  String get commentsPageChild14 => '发送评论';

  @override
  String get commentsPageChild15 => '发送回复';

  @override
  String get commentsPageChild16 => '表情加载失败，重试';

  @override
  String get commentsPageChild17 => '暂无可用表情';

  @override
  String get artworkContentGuardChildren => '正在读取内容偏好';

  @override
  String get artworkContentGuardChildren2 => '内容偏好读取失败';

  @override
  String get artworkContentGuardChildren3 => '已本地屏蔽';

  @override
  String get artworkContentGuardChildren4 => '已隐藏 AI 作品';

  @override
  String get artworkContentGuardChildren5 => '此作品可能含敏感内容';

  @override
  String get artworkContentGuardChildren6 => '限制模式已隐藏此作品';

  @override
  String get artworkContentGuardChildren7 => '已被官方屏蔽';

  @override
  String get artworkContentGuardChild => '显示';

  @override
  String get artworkContentMenuTooltip => '内容操作';

  @override
  String get artworkContentMenuChild => '本地隐藏此作品';

  @override
  String get artworkContentMenuChild2 => '本地屏蔽此作者';

  @override
  String get artworkContentMenuChild3 => '本地屏蔽标签';

  @override
  String get artworkContentMenuChild4 => '在官方页面举报';

  @override
  String get artworkContentMenuTitle => '前往官方页面举报';

  @override
  String get artworkContentMenuContent =>
      '打开此作品的官方页面，在「…」菜单中选择「回报问题」。举报内容和提交由你在官方页面完成。';

  @override
  String get artworkContentMenuChild5 => '打开官方作品页';

  @override
  String get artworkContentMenuSelect => '已打开官方作品页，请在页面中完成举报';

  @override
  String get artworkContentMenuSelect2 => '未能打开官方页面，请重试';

  @override
  String get artworkContentMenuSelect3 => '打开官方页面失败，请重试';

  @override
  String get artworkContentMenuChildren => '选择要本地屏蔽的标签';

  @override
  String get artworkContentMenuContent2 => '已添加本地屏蔽';

  @override
  String get artworkContentMenuContent3 => '保存失败，请重试';

  @override
  String get artworkContentMenuLabel => '撤销';

  @override
  String get blockingManagementPageTitle => '屏蔽管理';

  @override
  String get blockingManagementPageText => '官方屏蔽';

  @override
  String get blockingManagementPageText2 => '官方黑名单';

  @override
  String get blockingManagementPageText3 => '本地屏蔽';

  @override
  String get blockingManagementPageChild =>
      '官方黑名单用于限制对方互动，可能改变双方关系和私信。当前版本尚未接入，添加和解除请在官方 Pixiv 中完成。\n\n本地屏蔽只隐藏本机图片，不会阻止对方互动。';

  @override
  String get blockingManagementPageChild2 => '官方屏蔽仅在线模式可用。本地屏蔽可继续使用。';

  @override
  String get blockingManagementPageChild3 => '登录后查看官方屏蔽';

  @override
  String get blockingManagementPageChildren =>
      '官方屏蔽用于内容过滤，不会阻止互动。用户和标签共同占用账号配额，具体上限以服务端返回为准。';

  @override
  String blockingManagementPageTitle2(String value1, String value2) {
    return '已用 $value1 / $value2';
  }

  @override
  String get blockingManagementPageLabel => '添加';

  @override
  String get blockingManagementPageChild4 => '配额已满，改用本地屏蔽';

  @override
  String get blockingManagementPageTitle3 => '操作结果尚未确认，请重新读取';

  @override
  String get blockingManagementPageTitle4 => '官方屏蔽操作失败';

  @override
  String get blockingManagementPageChild5 => '还没有官方屏蔽项目。';

  @override
  String blockingManagementPageSubtitle(String value1) {
    return '作者 ID：$value1';
  }

  @override
  String get tags => '标签';

  @override
  String get blockingManagementPageChild6 => '解除';

  @override
  String get blockingManagementPageContent => '请先在屏蔽管理中读取官方列表';

  @override
  String get blockingManagementPageTitle5 => '加入官方屏蔽？';

  @override
  String get blockingManagementPageTitle6 => '解除官方屏蔽？';

  @override
  String get blockingManagementPageContent2 => '作者';

  @override
  String get blockingManagementPageContent3 => '将在支持的列表中隐藏对应作品，不阻止互动。';

  @override
  String get blockingManagementPageContent4 => '将在重新加载后恢复显示。';

  @override
  String blockingManagementPageContent5(
    String value1,
    String value2,
    String value3,
    String value4,
    String value5,
  ) {
    return '$value1：$value2\n$value3\n已用 $value4 / $value5';
  }

  @override
  String get blockingManagementPageChild7 => '确认屏蔽';

  @override
  String get blockingManagementPageChild8 => '确认解除';

  @override
  String get blockingManagementPageContent6 => '已确认官方屏蔽';

  @override
  String get blockingManagementPageContent7 => '已确认解除官方屏蔽';

  @override
  String get blockingManagementPageContent8 => '操作未确认成功，请在屏蔽管理中重新读取';

  @override
  String get blockingManagementPageChildren2 => '添加官方屏蔽';

  @override
  String get blockingManagementPageChild9 => '搜索作者';

  @override
  String get blockingManagementPageChild10 => '精确标签';

  @override
  String get blockingManagementPageLabelText => '作者昵称';

  @override
  String get blockingManagementPageLabelText2 => '标签原名';

  @override
  String get blockingManagementPageChild11 => '屏蔽标签';

  @override
  String get blockingManagementPageChildren3 => '作者搜索失败，请重新搜索';

  @override
  String get blockingManagementPageChild12 => '屏蔽';

  @override
  String get blockingManagementPageChild13 => '加载更多作者';

  @override
  String get contentPreferencesPageTitle => '内容偏好';

  @override
  String get contentPreferencesPageChildren => 'Pixiv 账号偏好';

  @override
  String get contentPreferencesPageTitle2 => '本地预览';

  @override
  String get contentPreferencesPageSubtitle => '账号偏好仅在线模式可用。';

  @override
  String get contentPreferencesPageTitle3 => '登录后同步账号偏好';

  @override
  String get contentPreferencesPageSemanticsLabel => '正在同步账号偏好';

  @override
  String get contentPreferencesPageTitle4 => '显示 AI 生成作品';

  @override
  String get contentPreferencesPageSubtitle2 => '等待从 Pixiv 读取';

  @override
  String get contentPreferencesPageSubtitle3 => '同步到当前 Pixiv 账号；搜索筛选仍按当次选择';

  @override
  String get contentPreferencesPageTitle5 => '限制模式';

  @override
  String get contentPreferencesPageSubtitle4 => '同步账号设置；开启后在 Pixivo 隐藏已标记的敏感图片';

  @override
  String get contentPreferencesPageTitle6 => '保存结果尚未确认';

  @override
  String get contentPreferencesPageTitle7 => '账号偏好同步失败';

  @override
  String get contentPreferencesPageSubtitle5 => '已保留上次确认的设置，重新读取后再操作。';

  @override
  String get contentPreferencesPageChildren2 => '本机显示偏好';

  @override
  String get contentPreferencesPageSemanticsLabel2 => '正在保存本机内容偏好';

  @override
  String get contentPreferencesPageTitle8 => '在本机隐藏 AI 作品';

  @override
  String get contentPreferencesPageSubtitle6 => '隐藏明确标记为 AI 生成的作品；不修改账号设置和搜索参数';

  @override
  String get contentPreferencesPageTitle9 => '减少敏感内容';

  @override
  String get contentPreferencesPageSubtitle7 => '由限制模式约束，关闭限制模式后可调整';

  @override
  String get contentPreferencesPageSubtitle8 => '在作品列表中滤除已标记的敏感作品；历史记录保留';

  @override
  String get contentPreferencesPageTitle10 => '敏感内容确认';

  @override
  String get contentPreferencesPageSubtitle9 =>
      '显示已标记的敏感图片前，先确认；本次显示仅对当前账号会话生效';

  @override
  String get contentPreferencesPageTitle11 => '本机内容偏好读取失败';

  @override
  String get contentPreferencesPageTitle12 => '保存失败，已保留原设置';

  @override
  String get contentPreferencesPageSubtitle10 => '请重试，失败时不会清空屏蔽规则。';

  @override
  String contentPreferencesPageSubtitle11(String value1) {
    return '本地规则 $value1 项';
  }

  @override
  String get contentPreferencesPageChild =>
      '本地规则影响作品流、搜索、排行、作者页、收藏和历史的图片显示，使用明确占位。不会删除记录、取消收藏或阻止互动。已下载文件保留。';

  @override
  String get hiddenRulesPageTitle => '本地屏蔽管理';

  @override
  String get hiddenRulesPageTooltip => '屏蔽方式说明';

  @override
  String get hiddenRulesPageTitle2 => '屏蔽方式';

  @override
  String get hiddenRulesPageChild =>
      '本地屏蔽只影响当前账号在本机的图片显示，可随时恢复。\n\n官方屏蔽（Mute）同步账号内容过滤；官方黑名单（Block）限制互动。它们与本地规则分别管理，当前版本尚未接入官方黑名单。';

  @override
  String get hiddenRulesPageChild2 => '知道了';

  @override
  String get hiddenRulesPageTooltip2 => '添加本地规则';

  @override
  String get hiddenRulesPageTitle3 => '规则读取或保存失败，已保留原设置';

  @override
  String get hiddenRulesPageChild3 =>
      '还没有本地屏蔽规则。可以添加作品 ID、作者 ID 或精确标签，也可以从作品详情添加。';

  @override
  String get hiddenRulesPageContent => '已解除本地屏蔽';

  @override
  String get hiddenRulesPageLabelText => '规则类型';

  @override
  String get hiddenRulesPageLabelText2 => '精确标签原名';

  @override
  String get hiddenRulesPageLabelText3 => '数字 ID';

  @override
  String get hiddenRulesPageHelperText => '只清理首尾空白，不合并大小写或同义标签';

  @override
  String get hiddenRulesPageHelperText2 => '可从官方作品或作者链接取得';

  @override
  String get discoverPageTooltip => '搜索作品';

  @override
  String get discoverPageLabel => '特辑';

  @override
  String get novels => '小说';

  @override
  String get discoverPageLabel2 => '新作广场';

  @override
  String get discoverPageTitle => '热门标签';

  @override
  String get discoverPageTitle2 => '暂无热门标签';

  @override
  String get discoverPageLabel3 => '正在加载热门标签';

  @override
  String get discoverPageTitle3 => '热门标签加载失败';

  @override
  String get discoverPageChild => '重试热门标签';

  @override
  String get discoverPageTitle4 => '日榜精选';

  @override
  String get discoverPageChild2 => '全部排行';

  @override
  String get discoverPageLabel4 => '正在加载日榜';

  @override
  String get discoverPageTitle5 => '日榜加载失败';

  @override
  String get discoverPageChild3 => '重试日榜';

  @override
  String get discoverPageSemanticsLabel => '正在刷新日榜';

  @override
  String get discoverPageChildren => '日榜刷新失败';

  @override
  String get discoverPageTitle6 => '日榜暂无作品';

  @override
  String get latestPageEmptyTitle => '暂时没有新作';

  @override
  String get latestPageEmptyMessage => '稍后下拉刷新。';

  @override
  String get rankingPageTitle => '排行榜';

  @override
  String get dailyRanking => '日榜';

  @override
  String get weeklyRanking => '周榜';

  @override
  String get monthlyRanking => '月榜';

  @override
  String get rankingPageLabel => '最新榜单';

  @override
  String get rankingPageChild => '回到最新';

  @override
  String get rankingPageEmptyTitle => '这期榜单暂无作品';

  @override
  String get rankingPageEmptyMessage => '可以切换榜单或选择其他日期。';

  @override
  String get rankingPageTitle2 => '选择日期';

  @override
  String get rankingPageLabelText => '日期';

  @override
  String get rankingPageHelperText => '使用日本时间的日历日期';

  @override
  String get rankingPageValidator => '请输入有效日期，例如 2026-12-01';

  @override
  String get rankingPageValidator2 => '请选择今天或以前的日期';

  @override
  String get confirmAction => '确定';

  @override
  String get artworkDownloadActionsContent => '已加入下载';

  @override
  String get artworkDownloadActionsContent2 => '下载暂不可用';

  @override
  String get artworkDownloadActionsLabel => '查看';

  @override
  String get artworkDownloadActionsTooltip => '保存原图';

  @override
  String get artworkDownloadActionsContent3 => '原图暂不可用，长按可选择其他规格';

  @override
  String get artworkDownloadActionsContent4 => '系统分享暂不可用';

  @override
  String get artworkDownloadActionsLabel2 => '正在打开';

  @override
  String get share => '分享';

  @override
  String get largeImage => '大图';

  @override
  String get mediumImage => '中图';

  @override
  String get originalFile => '原始文件';

  @override
  String get downloadLabelsDownloadStatusLabel => '等待下载';

  @override
  String get downloadLabelsDownloadStatusLabel2 => '等待 Wi-Fi';

  @override
  String get downloadLabelsDownloadStatusLabel3 => '下载中';

  @override
  String get paused => '已暂停';

  @override
  String get downloadLabelsDownloadStatusLabel4 => '转码中';

  @override
  String get completed => '已完成';

  @override
  String get downloadFailed => '下载失败';

  @override
  String get canceled => '已取消';

  @override
  String get downloadLabelsDownloadStatusLabel5 => '文件缺失';

  @override
  String get failureNetwork => '网络连接失败，请检查网络后重试';

  @override
  String get downloadLabelsDownloadFailureLabel => '下载超时，请重试';

  @override
  String get downloadLabelsDownloadFailureLabel2 => '未获得保存权限或图片访问权限';

  @override
  String get downloadLabelsDownloadFailureLabel3 => '图片资源已不可用';

  @override
  String get downloadLabelsDownloadFailureLabel4 => '本地文件操作失败，请检查可用空间后重试';

  @override
  String get downloadLabelsDownloadFailureLabel5 => '图片文件不完整或格式无法识别';

  @override
  String get downloadLabelsDownloadFailureLabel6 => '当前设备暂不支持此操作';

  @override
  String get downloadLabelsDownloadFailureLabel7 => '图片转码失败，可重试或保留原始文件';

  @override
  String get failureOperation => '操作未完成，请重试';

  @override
  String get downloadOptionsSheetChildren => '下载选项';

  @override
  String get downloadOptionsSheetChildren2 => '长按“保存原图”打开';

  @override
  String get downloadOptionsSheetChildren3 => '下载范围';

  @override
  String get downloadOptionsSheetChildren4 => '仅 1 页 · 单页作品，无需选择范围';

  @override
  String get all => '全部';

  @override
  String get downloadOptionsSheetLabel => '当前页';

  @override
  String get downloadOptionsSheetLabel2 => '自定义';

  @override
  String get downloadOptionsSheetLabelText => '起始页';

  @override
  String get downloadOptionsSheetLabelText2 => '结束页';

  @override
  String get downloadOptionsSheetChildren5 => '图片规格';

  @override
  String get downloadOptionsSheetChildren6 => '输出格式 · 本地转码';

  @override
  String get downloadOptionsSheetChildren7 => '透明区域使用白色背景，保留透明可选择 PNG 或 WebP。';

  @override
  String downloadOptionsSheetChildren8(String value1) {
    return '请输入 1–$value1 的有效页码，起始页应不大于结束页。';
  }

  @override
  String get downloadOptionsSheetChildren9 => '所选范围有页面缺少图片资源，请调整范围或刷新作品。';

  @override
  String downloadOptionsSheetChildren10(String value1) {
    return '将下载 $value1 页 · 大小下载后确定';
  }

  @override
  String get downloadOptionsSheetChild => '开始下载';

  @override
  String get downloadOptionsSheetChildren11 => '下载保存在 Pixivo 内，可从下载管理保存到相册。';

  @override
  String get downloadSettingsPageTitle => '下载设置';

  @override
  String get downloadSettingsPageTitle2 => '仅 Wi-Fi 下载';

  @override
  String get downloadSettingsPageSubtitle => '新任务等待 Wi-Fi，正在下载的任务继续';

  @override
  String get downloadSettingsPageChildren => '同时下载';

  @override
  String get downloadSettingsPageChildren2 => '默认图片规格';

  @override
  String get downloadSettingsPageTitle3 => '存储位置';

  @override
  String get downloadSettingsPageSubtitle2 => '应用私有目录';

  @override
  String get downloadViewerPageTitle => '离线图片';

  @override
  String downloadViewerPageTitle2(String value1, String value2, String value3) {
    return '第 $value1 页 · $value2 / $value3';
  }

  @override
  String get downloadViewerPageChildren => '下载文件不可用';

  @override
  String get downloadViewerPageChildren2 => '请返回下载管理重新下载。';

  @override
  String get downloadViewerPageChild => '重新检查';

  @override
  String downloadViewerPageSemanticLabel(String value1) {
    return '已下载图片，第 $value1 页';
  }

  @override
  String get downloadViewerPageChildren3 => '图片文件无法打开';

  @override
  String get downloadsPageTabLabel => '失败';

  @override
  String get downloadsPageTitle => '清理本地数据？';

  @override
  String get downloadsPageTitle2 => '删除下载？';

  @override
  String downloadsPageContent(String value1, String value2) {
    return '删除 $value1 项下载，约释放 $value2。';
  }

  @override
  String get downloadsPageContent2 => '清除浏览图片缓存，下次查看时重新加载。';

  @override
  String downloadsPageContent3(String value1, String value2) {
    return '$value1$value2相册副本不受影响。';
  }

  @override
  String get downloadsPageChild => '确认清理';

  @override
  String get downloadsPageChild2 => '确认删除';

  @override
  String get downloadsPageTitle3 => '保存到相册';

  @override
  String downloadsPageContent4(String value1) {
    return '将所选 $value1 项下载的全部图片复制到系统相册。多页作品会保存为多张图片，系统可能请求添加照片权限。';
  }

  @override
  String get downloadsPageChild3 => '开始保存';

  @override
  String get downloadsPageContent5 => '已保存到相册';

  @override
  String get downloadsPageContent6 => '部分图片未保存，请重试保留的选择';

  @override
  String get downloads => '下载管理';

  @override
  String downloadsPageChildren(String value1) {
    return '下载占用 $value1';
  }

  @override
  String get downloadsPageChildren2 => '本机可用空间暂不可用';

  @override
  String downloadsPageChildren3(String value1) {
    return '本机可用 $value1';
  }

  @override
  String get downloadsPageChild4 => '清理';

  @override
  String get downloadsPageTooltip => '关闭提示';

  @override
  String downloadsPageChild5(String value1, String value2) {
    return '正在保存到相册 $value1 / $value2';
  }

  @override
  String downloadsPageChild6(String value1, String value2) {
    return '$value1 项 · $value2';
  }

  @override
  String get downloadsPageChild7 => '编辑';

  @override
  String get downloadsPageChild8 => '图片缓存清理失败，请重新选择图片缓存重试。';

  @override
  String get downloadsPageTitle4 => '没有进行中的下载';

  @override
  String get downloadsPageTitle5 => '还没有完成的下载';

  @override
  String get downloadsPageTitle6 => '没有失败的下载';

  @override
  String downloadsPageLabel(String value1) {
    return '删除下载 $value1 项';
  }

  @override
  String downloadsPageChildren4(String value1) {
    return '$value1 · 动图 GIF';
  }

  @override
  String downloadsPageChildren5(String value1) {
    return '$value1 · GIF 动画文件';
  }

  @override
  String downloadsPageChildren6(String value1) {
    return ' · 第 $value1 页';
  }

  @override
  String downloadsPageChildren7(
    String value1,
    String value2,
    String value3,
    String value4,
  ) {
    return '$value1 · $value2 / $value3 页$value4';
  }

  @override
  String downloadsPageChildren8(String value1, String value2) {
    return '$value1 / $value2 帧 · 离开播放器会取消';
  }

  @override
  String downloadsPageChildren9(String value1) {
    return ' · 约 $value1 秒';
  }

  @override
  String downloadsPageChildren10(String value1) {
    return '还有 $value1 页';
  }

  @override
  String get downloadsPageChild9 => '查看全部失败页';

  @override
  String get downloadsPageChild10 => '打开';

  @override
  String get downloadsPageChild11 => '暂停';

  @override
  String get downloadsPageChild12 => '继续';

  @override
  String get downloadsPageChild13 => '取消下载';

  @override
  String get downloadsPageChild14 => '重新导出';

  @override
  String get downloadsPageChild15 => '重试失败页';

  @override
  String get delete => '删除';

  @override
  String get downloadsPageChild16 => '失败页面';

  @override
  String downloadsPageTitle7(String value1) {
    return '第 $value1 页';
  }

  @override
  String get downloadsPageChildren11 => '清理下载';

  @override
  String downloadsPageChildren12(String value1) {
    return '约可释放 $value1';
  }

  @override
  String get downloadsPageTitle8 => '已完成作品';

  @override
  String get downloadsPageTitle9 => '失败与中断任务';

  @override
  String get downloadsPageTitle10 => '图片缓存';

  @override
  String get downloadsPageSubtitle => '浏览时缓存的图片，大小待清理';

  @override
  String get downloadsPageChildren13 => '清理应用内下载文件，相册副本不受影响。';

  @override
  String get downloadsPageChild17 => '清理图片缓存';

  @override
  String downloadsPageChild18(String value1) {
    return '清理 $value1 项';
  }

  @override
  String get historyPageTitle => '删除浏览记录？';

  @override
  String historyPageContent(String value1) {
    return '将删除选中的 $value1 条本机浏览记录。';
  }

  @override
  String get historyPageTitle2 => '浏览历史';

  @override
  String get historyPageTooltip => '历史设置';

  @override
  String get historyPageSemanticsLabel => '正在处理浏览记录';

  @override
  String get historyPageTitle3 => '历史记录操作失败';

  @override
  String get historyPageSubtitle => '请重试未完成的操作。';

  @override
  String get historyPageChild => '浏览记录已暂停';

  @override
  String get historyPageTitle4 => '还没有浏览记录';

  @override
  String get historyPageTitle5 => '浏览记录已关闭';

  @override
  String get historyPageMessage => '打开作品详情后，可以在这里找回看过的作品。';

  @override
  String get historyPageMessage2 => '可以在历史设置中开启记录。';

  @override
  String get historyPageLabel => '删除选中的记录';

  @override
  String get historySettingsPageChild => '确认清除';

  @override
  String get historySettingsPageContent => '已清除';

  @override
  String get historySettingsPageTitle => '历史与离线数据';

  @override
  String get historySettingsPageSemanticsLabel => '正在处理历史设置';

  @override
  String get historySettingsPageTitle2 => '本地数据操作失败';

  @override
  String get historySettingsPageTitle3 => '记录浏览历史';

  @override
  String get historySettingsPageSubtitle => '打开作品详情时保存，最多保留 500 件作品';

  @override
  String get historySettingsPageTitle4 => '记录搜索历史';

  @override
  String get historySettingsPageSubtitle2 => '保存已提交的搜索词，最多保留 50 条';

  @override
  String get historySettingsPageChild2 => '关闭记录后，已有历史可以继续查看或手动清除。';

  @override
  String get historySettingsPageTitle5 => '清除浏览历史';

  @override
  String get historySettingsPageTitle6 => '清除浏览历史？';

  @override
  String get historySettingsPageMessage => '将清除当前账号在本机保存的全部浏览记录。';

  @override
  String get historySettingsPageTitle7 => '清除搜索历史';

  @override
  String get historySettingsPageTitle8 => '清除搜索历史？';

  @override
  String get historySettingsPageMessage2 => '将清除当前账号在本机保存的全部搜索记录。';

  @override
  String get historySettingsPageTitle9 => '清除离线快照';

  @override
  String get historySettingsPageSubtitle3 => '移除本机保存的列表与详情数据';

  @override
  String get historySettingsPageTitle10 => '清除离线快照？';

  @override
  String get historySettingsPageMessage3 => '将清除当前账号的列表与详情快照，之后需要联网重新加载。';

  @override
  String get historySettingsPageTitle11 => '本地数据读写失败';

  @override
  String get historySettingsPageSubtitle4 => '请重新执行未完成的操作。';

  @override
  String get historySettingsPageTitle12 => '账号离线数据清理失败';

  @override
  String get historySettingsPageSubtitle5 => '旧账号快照已隐藏，可重试清理本机数据。';

  @override
  String get historySettingsPageChild3 => '正在重试';

  @override
  String get historySettingsPageChild4 => '重试清理';

  @override
  String get mangaLabelsMangaModeLabel => '从右向左';

  @override
  String get mangaLabelsMangaModeLabel2 => '从左向右';

  @override
  String get mangaLabelsMangaModeLabel3 => '连续滚动';

  @override
  String get failureSignIn => '请先登录后重试';

  @override
  String get mangaLabelsMangaFailureLabel => '当前账号无法访问此内容';

  @override
  String get mangaLabelsMangaFailureLabel2 => '内容不存在或已不可用';

  @override
  String get failureRateLimited => '请求过于频繁，请稍后重试';

  @override
  String get mangaLabelsMangaFailureLabel3 => '数据暂时无法读取，请重试';

  @override
  String get mangaLabelsMangaFailureLabel4 => '本机保存失败，仍可继续阅读';

  @override
  String get failureLoading => '加载失败，请检查网络后重试';

  @override
  String get mangaReaderPageData => '作品页数无效';

  @override
  String get mangaReaderPageData2 => '页码无效，请返回后重新选择';

  @override
  String get mangaReaderPageTitle => '漫画阅读';

  @override
  String get mangaReaderPageTitle2 => '跳转页码';

  @override
  String mangaReaderPageOnPressed(String value1) {
    return '请输入 1–$value1 的页码';
  }

  @override
  String get mangaReaderPageChild => '跳转';

  @override
  String get mangaReaderPageChild2 => '缩略目录';

  @override
  String get mangaReaderPageChildren => ' · 当前';

  @override
  String mangaReaderPageChildren2(String value1, String value2) {
    return '第 $value1 页$value2';
  }

  @override
  String get mangaReaderPageChildren3 => '本章已读完';

  @override
  String get mangaReaderPageChildren4 => '已读完当前可用页面';

  @override
  String get mangaReaderPageChild3 => '从头阅读';

  @override
  String get mangaReaderPageTooltip => '系列目录';

  @override
  String get mangaReaderPageChildren5 => '本地快照 · 图片未必已保存';

  @override
  String get mangaReaderPageTooltip2 => '上一页';

  @override
  String mangaReaderPageChild4(String value1) {
    return '$value1（总数未知）';
  }

  @override
  String get mangaReaderPageTooltip3 => '下一页';

  @override
  String get mangaReaderPageChild5 => '读完本章';

  @override
  String get mangaReaderPageLabel => '宽屏双页';

  @override
  String get mangaReaderPageTooltip4 => '显示阅读控制';

  @override
  String get mangaSeriesPageTitle => '漫画系列';

  @override
  String mangaSeriesPageSubtitle(String value1) {
    return '$value1 件作品';
  }

  @override
  String get mangaSeriesPageChild => '作者暂时没有可用漫画系列';

  @override
  String get mangaSeriesPageChild2 => '重新加载系列';

  @override
  String get mangaSeriesPageChild3 => '正在加载';

  @override
  String get mangaSeriesPageChild4 => '加载更多系列';

  @override
  String get mangaSeriesPageChild5 => '分页游标重复，刷新后重试';

  @override
  String get mangaSeriesPageTooltip => '刷新系列';

  @override
  String get mangaSeriesPageTitle2 => '查看作者';

  @override
  String mangaSeriesPageLabel(String value1) {
    return '继续阅读 · 第 $value1 页';
  }

  @override
  String get mangaSeriesPageChild6 => '从第一章阅读';

  @override
  String get mangaSeriesPageChild7 => '章节目录';

  @override
  String get mangaSeriesPageChild8 => '已载入 · 正序';

  @override
  String get mangaSeriesPageChild9 => '已载入 · 倒序';

  @override
  String get mangaSeriesPageChild10 => '暂时没有可用章节';

  @override
  String mangaSeriesPageTitle3(String value1) {
    return '作品 $value1';
  }

  @override
  String get mangaSeriesPageSubtitle2 => '页数未知';

  @override
  String mangaSeriesPageSubtitle3(String value1) {
    return '$value1 页';
  }

  @override
  String get mangaSeriesPageSubtitle4 => '章节不可见或已不可用';

  @override
  String get mangaSeriesPageChild11 => '正在加载章节';

  @override
  String get mangaSeriesPageChild12 => '重试加载';

  @override
  String get mangaSeriesPageChild13 => '加载更多章节';

  @override
  String get mangaSeriesPageChildren => '章节游标重复，请刷新系列后重试';

  @override
  String get mangaSeriesPageChildren2 => '正序仅调整已载入章节；继续加载后可查看更早章节';

  @override
  String get mangaSeriesPageChild14 => '登录后追更';

  @override
  String get mangaSeriesPageTitle4 => '取消追更？';

  @override
  String get mangaSeriesPageContent => '本机阅读进度与作品收藏会保留。';

  @override
  String get mangaSeriesPageChild15 => '保留追更';

  @override
  String get mangaSeriesPageChild16 => '取消追更';

  @override
  String get mangaSeriesPageLabel2 => '正在核对追更';

  @override
  String get mangaSeriesPageLabel3 => '核对追更结果';

  @override
  String get mangaSeriesPageLabel4 => '读取追更状态';

  @override
  String get mangaSeriesPageLabel5 => '已追更';

  @override
  String get mangaSeriesPageLabel6 => '追更系列';

  @override
  String get mangaSeriesPageChildren3 => '结果尚未确认，请先核对再操作';

  @override
  String get mangaSeriesPageChild17 => '上一章';

  @override
  String get mangaSeriesPageChild18 => '下一章';

  @override
  String get mangaSeriesPageChildren4 => '相邻章节不可见或已不可用';

  @override
  String get mangaSeriesPageChildren5 => '已到当前最新章节';

  @override
  String get mangaSeriesPageChildren6 => '已到第一章';

  @override
  String get mangaSeriesPageChild19 => '继续定位相邻章节';

  @override
  String get mangaSeriesPageChildren7 => '当前作品未出现在可用目录中';

  @override
  String mangaSeriesPageChild20(String value1) {
    return '$value1 · 重试';
  }

  @override
  String get mangaSeriesPageChild21 => '返回系列目录';

  @override
  String get mangaShelfPageTitle => '阅读书架';

  @override
  String get mangaShelfPageText => '继续阅读 · 本机';

  @override
  String get mangaShelfPageText2 => '漫画追更';

  @override
  String get mangaShelfPageText3 => '小说 · 本机';

  @override
  String get mangaShelfPageText4 => '小说追更';

  @override
  String get mangaShelfPageChildren => '阅读位置只保存在当前账号的本机；移除记录不会取消追更。';

  @override
  String get mangaShelfPageChild => '打开本地漫画阅读示例';

  @override
  String get mangaShelfPageChild2 => '阅读漫画或多图作品后，可从这里继续';

  @override
  String get mangaShelfPageSubtitle => '已读完 · ';

  @override
  String get mangaShelfPageSubtitle2 => ' · 未保存';

  @override
  String mangaShelfPageSubtitle3(
    String value1,
    String value2,
    String value3,
    String value4,
  ) {
    return '$value1第 $value2 页$value3$value4';
  }

  @override
  String get mangaShelfPageTooltip => '移除阅读记录';

  @override
  String get mangaShelfPageChildren2 => '追更与 Pixiv 同步。更新提示依据已加载系列和本机阅读位置判断。';

  @override
  String get mangaShelfPageChild3 => '登录后查看漫画追更';

  @override
  String get mangaShelfPageLabel => '已知未读更新';

  @override
  String get mangaShelfPageChild4 => '已加载系列中暂无已知未读更新';

  @override
  String get mangaShelfPageChild5 => '尚未追更漫画系列，可从系列详情加入';

  @override
  String get mangaShelfPageSubtitle4 => '章节数未知';

  @override
  String get mangaShelfPageSubtitle5 => '有未读章节';

  @override
  String get mangaShelfPageSubtitle6 => '暂无未读更新';

  @override
  String get mangaShelfPageSubtitle7 => '尚无本机阅读记录';

  @override
  String get mangaShelfPageChild6 => '重新加载追更';

  @override
  String get mangaShelfPageChild7 => '加载更多追更';

  @override
  String novelBookmarksPageTitle(String value1) {
    return '取消 $value1 篇小说的收藏？';
  }

  @override
  String get removeBookmark => '取消收藏';

  @override
  String novelBookmarksPageRemove(String value1) {
    return '，$value1 篇未成功，请逐项核对';
  }

  @override
  String novelBookmarksPageRemove2(String value1, String value2) {
    return '已取消 $value1 篇$value2';
  }

  @override
  String get novelBookmarksPageTitle2 => '小说收藏';

  @override
  String get novelBookmarksPageChild => '登录后查看小说收藏';

  @override
  String get done => '完成';

  @override
  String get novelBookmarksPageChild2 => '正在核对…';

  @override
  String novelBookmarksPageChild3(String value1) {
    return '取消所选收藏（$value1）';
  }

  @override
  String get novelBookmarksPageChildren => '此范围暂无小说收藏';

  @override
  String get novelBookmarksPageChild4 => '加载更多收藏';

  @override
  String get novelBookmarksPageChildren2 => '小说收藏标签';

  @override
  String get novelBookmarksPageChild5 => '更多标签';

  @override
  String get novelBookmarksPageChildren3 =>
      '新标签可在小说详情的「标签与公开范围」中添加。全局重命名与删除暂未接入。';

  @override
  String get novelBrowsePageTooltip => '小说书架';

  @override
  String get novelBrowsePageLabelText => '搜索小说';

  @override
  String get novelBrowsePageTooltip2 => '提交搜索';

  @override
  String get novelBrowsePageChild => '标签包含';

  @override
  String get novelBrowsePageChild2 => '标签完全一致';

  @override
  String get novelBrowsePageChild3 => '正文';

  @override
  String get novelBrowsePageChild4 => '关键词';

  @override
  String get novelBrowsePageLabel => '从旧到新';

  @override
  String get novelBrowsePageChild5 => '新人榜';

  @override
  String get novelBrowsePageChild6 => '最新日期';

  @override
  String get novelBrowsePageTooltip3 => '恢复最新排行';

  @override
  String get novelBrowsePageChild7 => '暂无小说，换个条件试试';

  @override
  String get novelBrowsePageChild8 => '加载更多小说';

  @override
  String get novelDetailPageTitle => '小说详情';

  @override
  String get novelDetailPageChild => '作者未提供';

  @override
  String get novelDetailPageChildren => '字数未知';

  @override
  String novelDetailPageChildren2(String value1) {
    return '$value1 字';
  }

  @override
  String novelDetailPageChildren3(String value1) {
    return ' · $value1 收藏';
  }

  @override
  String get novelDetailPageLabel => '开始阅读';

  @override
  String get novelDetailPageLabel2 => '继续阅读';

  @override
  String get novelDetailPageLabel3 => '核对中…';

  @override
  String get bookmark => '收藏';

  @override
  String get novelDetailPageChild2 => '标签与公开范围';

  @override
  String get novelDetailPageChild3 => '收藏结果待确认，重新读取';

  @override
  String get novelDetailPageChildren4 => '暂无简介';

  @override
  String get novelDetailPageTitle2 => '所属系列';

  @override
  String get novelDetailPageTitle3 => '小说评论';

  @override
  String get novelReaderPageTitle => '小说阅读';

  @override
  String get novelReaderPageChildren => '目录';

  @override
  String get novelReaderPageTitle2 => '正文开始';

  @override
  String get novelReaderPageTitle3 => '未命名章节';

  @override
  String novelReaderPageTitle4(String value1) {
    return '分页 · 第 $value1 段';
  }

  @override
  String get novelReaderPageChildren2 => '阅读设置';

  @override
  String get novelReaderPageChildren3 => '字号';

  @override
  String get paperTheme => '纸白';

  @override
  String get novelReaderPageLabel => '暖色';

  @override
  String get nightTheme => '夜间';

  @override
  String get novelReaderPageChild => '应用设置';

  @override
  String get novelReaderPageTooltip => '小说目录';

  @override
  String get novelReaderPageChild2 => '正文已更新，已回到开头；原进度位置不再直接套用。';

  @override
  String novelReaderPageChild3(String value1) {
    return '$value1 · 重试保存';
  }

  @override
  String get novelReaderPageTooltip2 => '上一阅读段';

  @override
  String novelReaderPageChildren4(String value1, String value2) {
    return '$value1 / $value2 段';
  }

  @override
  String get novelReaderPageTooltip3 => '下一阅读段';

  @override
  String get novelReaderPageChild4 => '上一篇';

  @override
  String get novelReaderPageChild5 => '下一篇';

  @override
  String get novelReaderPageChild6 => '下一篇不可见';

  @override
  String get novelReaderPageChild7 => '已读完';

  @override
  String get novelReaderPageChild8 => '标记读完';

  @override
  String get novelReaderPageTitle5 => '打开正文外部链接？';

  @override
  String get novelReaderPageContent => '无法打开链接';

  @override
  String get novelReaderPageChildren5 => '这篇小说暂无正文';

  @override
  String get novelReaderPageContent2 => '目标页不存在';

  @override
  String get novelReaderPageChildren6 => '插图暂时无法加载';

  @override
  String get novelReaderPageChild9 => '重试插图';

  @override
  String get novelReaderPageData => '插图页不存在或已不可见';

  @override
  String get novelReaderPageChild10 => '查看插图作品';

  @override
  String get novelSeriesPageTitle => '小说系列';

  @override
  String get novelSeriesPageChildren => '章节总数未知';

  @override
  String novelSeriesPageChildren2(String value1) {
    return '共 $value1 篇';
  }

  @override
  String get novelSeriesPageTitle2 => '取消小说系列追更？';

  @override
  String get novelSeriesPageContent => '本机阅读进度与收藏会继续保留。';

  @override
  String get novelSeriesPageChild => '加入追更';

  @override
  String get novelSeriesPageChild2 => '从第一篇阅读';

  @override
  String get novelSeriesPageChild3 => '追更结果待确认，重新读取';

  @override
  String get novelSeriesPageTitle3 => '反转已加载章节顺序';

  @override
  String get novelSeriesPageSubtitle => '仅调整已加载条目的显示顺序';

  @override
  String get novelSeriesPageChildren3 => '暂无可用章节';

  @override
  String get novelShelfSectionChildren => '小说阅读位置仅保存在当前账号本机。移除记录不会取消收藏或追更。';

  @override
  String get novelShelfSectionChild => '发现小说';

  @override
  String get novelShelfSectionChild2 => '尚无小说阅读记录';

  @override
  String get novelShelfSectionTooltip => '移除小说阅读记录';

  @override
  String get novelShelfSectionChild3 => '登录后查看小说追更';

  @override
  String get novelShelfSectionChildren2 => '小说追更与 Pixiv 同步；更新筛选只作用于已加载系列。';

  @override
  String get novelShelfSectionChildren3 => '已加载小说中暂无已知未读更新';

  @override
  String get novelShelfSectionChildren4 => '尚未追更小说系列';

  @override
  String get novelShelfSectionSubtitle => '内容暂不可用';

  @override
  String get novelWidgetsChildren => '此小说当前不可阅读';

  @override
  String get novelWidgetsChildren2 => '此小说已按内容偏好隐藏';

  @override
  String get novelWidgetsChild => '重新读取偏好';

  @override
  String get novelWidgetsChild2 => '本次显示';

  @override
  String get novelWidgetsTitle => '小说内容已隐藏';

  @override
  String get novelWidgetsSubtitle => ' · 已收藏';

  @override
  String get novelWidgetsSubtitle2 => '打开详情查看状态';

  @override
  String get novelWidgetsSave => '每篇小说最多 10 个收藏标签';

  @override
  String get novelWidgetsChild3 => '账号已变化，请关闭后重新打开收藏编辑。';

  @override
  String get novelWidgetsChildren3 => '编辑小说收藏';

  @override
  String get novelWidgetsHelperText => '用空格分隔，最多 10 个；新标签随本次收藏保存';

  @override
  String get novelWidgetsChild4 => '结果待确认，重新读取';

  @override
  String get profileEditPageTitle => '编辑资料';

  @override
  String get profileEditPageChild => '请先登录后查看个人资料';

  @override
  String get profileEditPageChild2 => '资料读取失败，重试';

  @override
  String get profileEditPageChildren => '尚未填写简介';

  @override
  String get profileEditPageChildren2 =>
      '昵称、头像、简介、个人链接和背景图在 Pixiv 官方网页中修改。返回应用后刷新资料。';

  @override
  String get profileEditPageLabel => '前往 Pixiv 编辑';

  @override
  String get profileEditPageChild3 => '刷新资料';

  @override
  String get settings => '设置';

  @override
  String get profilePageSemanticsLabel => '正在加载个人资料';

  @override
  String get profilePageChild => '资料加载失败，重试';

  @override
  String get profilePageChildren => '本地预览模式';

  @override
  String get profilePageTitle => '阅读与追更';

  @override
  String get profilePageTitle2 => '本地动图示例';

  @override
  String profilePageChildren2(String value1) {
    return '公开收藏 $value1';
  }

  @override
  String get searchFiltersSheetSearchTargetLabel => '标签部分匹配';

  @override
  String get searchFiltersSheetSearchTargetLabel2 => '标签精确匹配';

  @override
  String get searchFiltersSheetSearchTargetLabel3 => '标题与说明';

  @override
  String get searchFiltersSheetSearchSortLabel => '最新发布';

  @override
  String get searchFiltersSheetSearchSortLabel2 => '最早发布';

  @override
  String get searchFiltersSheetDateError => '请输入有效的 YYYY-MM-DD 日期';

  @override
  String get searchFiltersSheetEndDateError => '结束日期应晚于或等于开始日期';

  @override
  String get searchFiltersSheetChildren => '筛选作品';

  @override
  String get searchFiltersSheetChildren2 => '搜索范围';

  @override
  String get searchFiltersSheetChildren3 => '排列顺序';

  @override
  String get searchFiltersSheetChild => '投稿日期';

  @override
  String get searchFiltersSheetChild2 => '不限日期';

  @override
  String get searchFiltersSheetLabelText => '开始日期（可选）';

  @override
  String get searchFiltersSheetLabelText2 => '结束日期（可选）';

  @override
  String get searchFiltersSheetChild3 => '应用筛选';

  @override
  String get searchPageContent => '搜索历史保存失败';

  @override
  String get searchPageHintText => '搜索作品或标签';

  @override
  String get searchPageTooltip => '清空搜索';

  @override
  String get searchPageTooltip2 => '筛选搜索';

  @override
  String get searchPageChild => '不限开始';

  @override
  String get searchPageChild2 => '不限结束';

  @override
  String searchPageChild3(String value1, String value2) {
    return '$value1 至 $value2';
  }

  @override
  String get searchPageTitle => '搜索喜欢的作者';

  @override
  String get searchPageTitle2 => '搜索喜欢的作品';

  @override
  String get searchPageMessage => '输入作者名称开始搜索';

  @override
  String get searchPageMessage2 => '输入关键词或标签开始搜索';

  @override
  String get searchPageMessage3 => '搜索历史记录已关闭';

  @override
  String get searchPageChild4 => '搜索历史';

  @override
  String get searchPageSemanticsLabel => '正在处理搜索历史';

  @override
  String get searchPageTitle3 => '搜索历史操作失败';

  @override
  String get searchPageChild5 => '搜索历史记录已暂停';

  @override
  String searchPageTooltip3(String value1) {
    return '删除搜索记录 $value1';
  }

  @override
  String get searchPageEmptyTitle => '没有找到作品';

  @override
  String get searchPageEmptyMessage => '试试其他关键词或调整筛选条件。';

  @override
  String get aboutPageTitle => '关于 Pixivo';

  @override
  String aboutPageData(String value1) {
    return '版本 $value1';
  }

  @override
  String get aboutPageLoading => '正在读取版本';

  @override
  String get aboutPageChild => '版本读取失败，重试';

  @override
  String get aboutPageTitle2 => '应用';

  @override
  String get aboutPageChildren => '检查更新';

  @override
  String get aboutPageTitle3 => '开源许可';

  @override
  String get aboutPageTitle4 => '项目主页';

  @override
  String get aboutPageTitle5 => '说明与反馈';

  @override
  String get aboutPageChildren2 => '隐私说明';

  @override
  String get aboutPageChildren3 => '使用说明';

  @override
  String get aboutPageChildren4 => '反馈问题';

  @override
  String get aboutPageChildren5 => '发布渠道：GitHub Releases';

  @override
  String get aboutPageChildren6 => '未能读取';

  @override
  String aboutPageChildren7(String value1) {
    return '当前版本：$value1';
  }

  @override
  String get aboutPageChild2 => '重新读取版本';

  @override
  String get aboutPageChild3 => '取消检查';

  @override
  String get aboutPageChild4 => '暂无可用发布，或仓库暂不可公开访问。可稍后重试。';

  @override
  String aboutPageChildren8(String value1) {
    return '发现版本 $value1，当前版本未知';
  }

  @override
  String aboutPageChildren9(String value1) {
    return '发现新版本 $value1';
  }

  @override
  String get aboutPageChildren10 => '当前版本无需更新';

  @override
  String get aboutPageLabel => '查看发布页面';

  @override
  String get aboutPageChildren11 =>
      '仅在点击时检查公开正式版本；不发送账号信息，不自动下载或安装。测试版与预发布版不参与比较。';

  @override
  String get aboutPageBuild =>
      'Pixivo 使用你授权的 Pixiv 会话请求内容和执行收藏、关注等操作。登录凭据由平台安全存储保管。\n\n浏览历史、搜索历史、阅读进度、下载任务与图片缓存在当前设备保存，并按账号隔离。你可以在设置中关闭记录或清理相应数据；导出到相册的副本由系统相册管理。\n\n图片请求发往当前登记的官方图片来源。检查更新会访问项目的公开 GitHub Releases，不附带 Pixiv 账号信息。应用未接入遥测或自动反馈上传。\n\n点击官方网页或项目链接后，由外部浏览器及相应网站处理请求。反馈在你主动打开的 GitHub 页面提交，请自行检查内容，避免包含账号、凭据或私人记录。';

  @override
  String get aboutPageBuild2 =>
      'Pixivo 是独立开发的 Pixiv 内容浏览客户端，与 Pixiv 官方无隶属关系。部分功能依赖服务可用性与账号权限。\n\n作品及文章的权利属于各自权利人。保存、分享和再次使用内容前，请遵守作者许可与来源平台规则。\n\n本机缓存和阅读进度不是云端备份。删除应用或设备数据可能移除这些本机记录。\n\n当前仍处于开发验证阶段；发布版的完整条款和支持范围将随正式发布确认。';

  @override
  String get aboutPageBuild3 =>
      '反馈通过项目的 GitHub Issues 提交。请描述操作、预期结果、实际结果和应用版本。\n\n应用不会自动附带日志、账号、截图或设备记录。请在 GitHub 页面自行检查并提交内容。';

  @override
  String get aboutPageLabel2 => '前往 GitHub 反馈';

  @override
  String get appearanceAndLanguage => '外观与语言';

  @override
  String get appearancePageTitle => '界面外观';

  @override
  String get followSystem => '跟随系统';

  @override
  String get lightAppearance => '浅色';

  @override
  String get darkAppearance => '深色';

  @override
  String get appearancePageTitle2 => '动态效果';

  @override
  String get appearancePageTitle3 => '使用系统动画偏好';

  @override
  String get appearancePageTitle4 => '减少动态效果';

  @override
  String get appearancePageTitle5 => '标准动画';

  @override
  String get appearancePageSubtitle => '减少页面转场并关闭动图自动播放';

  @override
  String get appearancePageTitle6 => '语言';

  @override
  String get languageSettings => '语言设置';

  @override
  String get appearancePageSubtitle2 => '跟随系统（当前支持简体中文）';

  @override
  String get simplifiedChinese => '简体中文';

  @override
  String get appearancePageTitle7 => '阅读与看图';

  @override
  String get appearancePageTitle8 => '图片延伸至状态栏';

  @override
  String get appearancePageSubtitle3 => '立即应用到作品详情';

  @override
  String get appearancePageTitle9 => '看图设置未能保存或读取';

  @override
  String get appearancePageChildren => '小说字号与背景';

  @override
  String get appearancePageChildren2 => '与阅读器共享设置，保存到当前账号本机。';

  @override
  String get appearancePageChild => '阅读设置未能保存或读取，重新读取';

  @override
  String get appearancePageTooltip => '减小小说字号';

  @override
  String appearancePageChildren3(String value1) {
    return '字号 $value1';
  }

  @override
  String get appearancePageTooltip2 => '增大小说字号';

  @override
  String get sepiaTheme => '暖纸';

  @override
  String get appearancePageTitle10 => '界面语言';

  @override
  String get appearancePageSubtitle4 =>
      '本版本界面支持简体中文。系统使用其他语言时仍显示简体中文；内容语言可单独选择。';

  @override
  String get appearancePageTitle11 => '内容优先语言';

  @override
  String get japanese => '日本語';

  @override
  String get appearancePageSubtitle5 =>
      '完成后重新获取内容。只影响服务提供的可用文本，不自动翻译作品全文；返回放弃本次选择。';

  @override
  String get networkSettingsPageTitle => '网络与图片';

  @override
  String get networkSettingsPageTitle2 => '图片来源';

  @override
  String get networkSettingsPageTitle3 => 'Pixiv 官方图片源';

  @override
  String get networkSettingsPageSubtitle => '当前使用官方来源。镜像服务确认后再开放其他来源。';

  @override
  String get networkSettingsPageTitle4 => '列表图片质量';

  @override
  String get networkSettingsPageTitle5 => '标准预览';

  @override
  String get networkSettingsPageTitle6 => '清晰预览';

  @override
  String get networkSettingsPageSubtitle2 => '优先中图，缺少时使用可用预览';

  @override
  String get networkSettingsPageSubtitle3 => '优先大图，增加浏览流量';

  @override
  String get networkSettingsPageTitle7 => '浏览流量';

  @override
  String get networkSettingsPageTitle8 => '移动网络预加载';

  @override
  String get networkSettingsPageSubtitle4 => '允许提前加载查看器相邻图片；关闭后仍可主动打开';

  @override
  String get networkSettingsPageSubtitle5 =>
      '网络类型未知时暂停预加载。下载的仅 Wi-Fi 设置在“下载与存储”中管理。';

  @override
  String get networkSettingsPageTitle9 => '动图自动播放';

  @override
  String get networkSettingsPageTitle10 => '仅 Wi-Fi';

  @override
  String get networkSettingsPageTitle11 => '始终';

  @override
  String get networkSettingsPageSubtitle6 => '进入播放器后应用；后台恢复仍保持暂停。减少动态效果时不自动播放。';

  @override
  String get settingsPageTitle => '账号';

  @override
  String get settingsPageTitle2 => '内容';

  @override
  String get settingsPageChildren => '下载与存储';

  @override
  String get settingsSectionsChild => '浏览推荐';

  @override
  String get settingsSectionsContent => '无法打开页面，请重试';

  @override
  String get storageSettingsPageTitle => '清除当前账号的图片缓存？';

  @override
  String get storageSettingsPageContent => '正在查看的图片会重新加载。已下载文件、阅读进度和登录信息保留。';

  @override
  String get clear => '清除';

  @override
  String get storageSettingsPageClear => '图片缓存已清除';

  @override
  String get storageSettingsPageClear2 => '缓存清除失败，请重试';

  @override
  String get storageSettingsPageTitle2 => '下载';

  @override
  String get storageSettingsPageSubtitle => '仅 Wi-Fi、并发与图片规格';

  @override
  String get storageSettingsPageChildren => '管理下载文件';

  @override
  String get storageSettingsPageTitle3 => '本机记录';

  @override
  String get storageSettingsPageSubtitle2 => '记录开关与元数据快照清理';

  @override
  String get storageSettingsPageTitle4 => '缓存';

  @override
  String get storageSettingsPageSubtitle3 => '应用专用目录；本机文件不自动同步';

  @override
  String get storageSettingsPageTitle5 => '清除图片缓存';

  @override
  String get storageSettingsPageSubtitle4 => '只清除当前账号的图片缓存';

  @override
  String get spotlightPageChild => '本地合成特辑，用于预览文章与关联作品流程';

  @override
  String get spotlightPageChild2 => '特辑加载失败，重试';

  @override
  String get spotlightPageChild3 => '暂无特辑';

  @override
  String get spotlightPageChild4 => '刷新失败，重试';

  @override
  String get spotlightPageChild5 => '追加失败，重试';

  @override
  String get spotlightPageChild6 => '加载更多特辑';

  @override
  String get spotlightPageTitle => '特辑文章';

  @override
  String get spotlightPageChildren => '特辑详情';

  @override
  String get spotlightPageChildren2 => '文章正文与关联作品在 Pixivision 官方页面阅读。';

  @override
  String get spotlightPageLabel => '打开官方文章';

  @override
  String get spotlightPageChildren3 => '文章地址无效，请返回特辑列表';

  @override
  String get spotlightPageChild7 => '关联作品加载失败，重试';

  @override
  String get ugoiraFramePlayerChild => '帧显示失败，重试';

  @override
  String ugoiraFramePlayerSemanticFormatterCallback(String value1) {
    return '$value1 秒';
  }

  @override
  String get ugoiraFramePlayerLabel => '播放';

  @override
  String ugoiraFramePlayerChildren(String value1, String value2) {
    return '$value1 / $value2 帧';
  }

  @override
  String ugoiraFramePlayerChildren2(String value1, String value2) {
    return '$value1 / $value2 秒';
  }

  @override
  String get ugoiraLabelsUgoiraFailureLabel => '动图信息无效，暂时无法播放';

  @override
  String get ugoiraLabelsUgoiraFailureLabel2 => '资源包损坏或帧不完整，请重新加载';

  @override
  String get ugoiraLabelsUgoiraFailureLabel3 => '帧图片损坏或尺寸不一致，请重新加载';

  @override
  String get ugoiraLabelsUgoiraFailureLabel4 => '动图超过处理预算，请尝试较小的作品';

  @override
  String get ugoiraLabelsUgoiraFailureLabel5 => '网络暂不可用，请重试';

  @override
  String get ugoiraLabelsUgoiraFailureLabel6 => '保存失败，请检查存储空间后重试';

  @override
  String get ugoiraLabelsUgoiraFailureLabel7 => '当前环境暂不支持导出';

  @override
  String get ugoiraLabelsUgoiraFailureLabel8 => '登录后可加载这件动图';

  @override
  String get ugoiraLabelsUgoiraFailureLabel9 => '当前账号无法访问这件动图';

  @override
  String get ugoiraLabelsUgoiraPhaseLabel => '读取动图信息';

  @override
  String get ugoiraLabelsUgoiraPhaseLabel2 => '下载资源包';

  @override
  String get ugoiraLabelsUgoiraPhaseLabel3 => '校验与解包';

  @override
  String get ugoiraLabelsUgoiraPhaseLabel4 => '可以播放';

  @override
  String get ugoiraLabelsUgoiraPhaseLabel5 => '导出 GIF';

  @override
  String get ugoiraPlayerPageTitle => '动图播放';

  @override
  String get ugoiraPlayerPageChild => '作品加载失败，重试';

  @override
  String get ugoiraPlayerPageChild2 => '这件作品不是动图';

  @override
  String get ugoiraPlayerPageChildren =>
      '循环播放 · 最长边 1024 像素 · 最多 256 色\n按原帧顺序导出，时间按 GIF 的 10 毫秒精度取整。';

  @override
  String get ugoiraPlayerPageChildren2 =>
      '文件保存在应用专用目录，可从下载管理离线打开并保存到相册。离开播放器或进入后台会取消未完成导出。';

  @override
  String get ugoiraPlayerPageChild3 => '开始导出';

  @override
  String ugoiraPlayerPageChildren3(
    String value1,
    String value2,
    String value3,
  ) {
    return '$value1 × $value2 · $value3 秒 · 原帧时序';
  }

  @override
  String get ugoiraPlayerPageChildren4 =>
      '进入后台会暂停播放；返回后由你继续。自动播放偏好在“网络与图片”中调整。';

  @override
  String get ugoiraPlayerPageChild4 => '取消任务';

  @override
  String get ugoiraPlayerPageChild5 => '任务已取消，可重新加载或导出';

  @override
  String get ugoiraPlayerPageChild6 => '前往登录';

  @override
  String get ugoiraPlayerPageChild7 => '重新加载动图';

  @override
  String get ugoiraPlayerPageChildren5 => 'GIF 已保存到应用专用目录，可在下载管理中查看与删除';

  @override
  String get ugoiraPlayerPageChild8 => '打开导出文件';

  @override
  String get accountSecurityDescription => '登录、授权与设备安全';

  @override
  String get accountLoginSection => '登录';

  @override
  String get accountSecuritySection => '安全';

  @override
  String accountSavedCount(int count) {
    return '已保存 $count 个 Pixiv 账号';
  }

  @override
  String accountCount(int count) {
    return '$count 个';
  }

  @override
  String get accountAuthorizeDescription => '在 Pixiv 官方页面登录';

  @override
  String get accountAuthorizationValid => '授权有效';

  @override
  String get accountLogoutHint => '退出当前账号并返回未登录状态';

  @override
  String get accountAppLock => '应用锁';

  @override
  String get accountBiometrics => '生物识别';

  @override
  String get accountDeviceUnlockPending => '当前版本暂不可用';

  @override
  String get accountClearHint => '移除本机保存的登录信息';

  @override
  String get accountLogoutTitle => '退出当前账号？';

  @override
  String get accountLogoutDescription =>
      '退出后将返回未登录状态。\nPixiv 上的收藏与关注不受影响，\n已保存到设备的文件仍可使用。';

  @override
  String get accountClearTitle => '清除本机登录信息？';

  @override
  String get accountClearDescription =>
      '将移除本机保存的全部账号登录信息。\nPixiv 上的收藏与关注、已保存文件不受影响。';

  @override
  String get accountClearImages => '同时清除图片缓存';

  @override
  String get accountClearConfirm => '清除并退出';

  @override
  String get accountSwitcherDescription => '选择本次使用的账号';

  @override
  String get accountCurrentBadge => '当前';

  @override
  String get accountSwitchAction => '切换';

  @override
  String get accountAddPixiv => '添加 Pixiv 账号';

  @override
  String get loginUnofficial => '非官方 Pixiv 客户端';

  @override
  String get loginWelcome => '把喜欢的画，\n留在身边。';

  @override
  String get loginDescription => '发现插画、漫画与小说，收藏每一次心动。';

  @override
  String get loginWithPixiv => '使用 Pixiv 账号登录';

  @override
  String get loginAgreement => '继续即表示你已阅读并同意';

  @override
  String get loginTerms => '用户协议';

  @override
  String get loginPrivacy => '隐私政策';

  @override
  String get imageLoading => '图片加载中';

  @override
  String get privacyTitle => '隐私与记录';

  @override
  String get privacySubtitle => '控制后台可见内容与本机历史';

  @override
  String get privacyActiveSubtitle => '隐私模式已开启，暂停新增历史';

  @override
  String get privacyProtection => '隐私保护';

  @override
  String get privacyBackground => '后台隐私遮罩';

  @override
  String get privacyBackgroundDescription => '在系统最近任务中隐藏页面内容';

  @override
  String get privacyMode => '隐私模式';

  @override
  String get privacyModeDescription => '不新增浏览与搜索历史';

  @override
  String get privacyExplanation => '隐私模式与后台遮罩独立设置；开启隐私模式不会自动删除已有历史。';

  @override
  String get privacyActiveExplanation =>
      '原来的记录偏好已保留，关闭隐私模式后恢复。已有历史不会自动删除，可在下方清除。';

  @override
  String get privacyRecording => '记录偏好';

  @override
  String get privacyManage => '管理已有记录';

  @override
  String get privacyPausedOn => '隐私模式下暂停 · 原设置为开启';

  @override
  String get privacyPausedOff => '隐私模式下暂停 · 原设置为关闭';

  @override
  String get privacyBrowseLimit => '最多保留 500 件作品';

  @override
  String get privacySearchLimit => '最多保留 50 条搜索';

  @override
  String get privacyHistoryDescription => '查看和管理本机已有记录';

  @override
  String get privacyClearBrowsingDescription => '清除当前账号的本机浏览记录';

  @override
  String get privacyClearSearchDescription => '清除当前账号的本机搜索记录';

  @override
  String get privacyClearBrowsingTitle => '清除浏览历史？';

  @override
  String get privacyClearSearchTitle => '清除搜索历史？';

  @override
  String get privacyClearBrowsingBody =>
      '将清除当前账号在本机的浏览历史。\n此操作无法恢复。\n收藏、下载与阅读进度保留。';

  @override
  String get privacyClearSearchBody => '将清除当前账号在本机的搜索历史。\n此操作无法恢复。\n浏览历史与收藏保留。';

  @override
  String get privacyContentHidden => '内容已隐藏';

  @override
  String get privacyPlatformFailure => '后台遮罩未能应用，请重试';

  @override
  String get privacySaveRetry => '重试保存';

  @override
  String get privacyPausedHistory => '隐私模式已开启，浏览记录暂停';

  @override
  String get contentDesignSubtitle => '决定推荐、搜索与详情中看到的内容';

  @override
  String get contentRecommendations => '推荐与搜索';

  @override
  String get contentFiltering => '过滤与屏蔽';

  @override
  String get contentOfficial => '官方';

  @override
  String get contentOfficialSync => '同步 Pixiv 账号设置';

  @override
  String get contentHideBookmarked => '隐藏已收藏作品';

  @override
  String get contentHideBookmarkedDescription => '推荐流中不再显示';

  @override
  String get contentReduceSensitiveDescription => '降低敏感内容出现频率';

  @override
  String get contentConfirmSensitiveDescription => '打开限制内容前先确认';

  @override
  String get contentRestrictedDescription => '只显示适合全年龄的内容';

  @override
  String get contentBlockingDescription => '官方屏蔽、黑名单与本地';

  @override
  String contentRuleCount(int count) {
    return '$count 项';
  }

  @override
  String get displayTitle => '作品展示';

  @override
  String get displaySubtitle => '调整作品流的布局与显示方式';

  @override
  String get displayTabletSubtitle => '平板布局 · 以当前窗口宽度适配';

  @override
  String get displayPureSubtitle => '纯图模式已开启，列表只展示图片';

  @override
  String get displayLayout => '布局';

  @override
  String get displayColumns => '瀑布流列数';

  @override
  String displayColumnCount(int count) {
    return '$count 列';
  }

  @override
  String displayEffectiveColumns(int count) {
    return '当前字号下显示 $count 列';
  }

  @override
  String get displayPhoneColumnsHelp => '当前为手机布局；平板布局的列数单独保存。';

  @override
  String get displayTabletColumnsHelp => '当前为平板布局；手机布局的列数单独保存。';

  @override
  String get displayContent => '显示内容';

  @override
  String get displayPure => '纯图模式';

  @override
  String get displayPureHelp => '隐藏文字、标签与卡片操作';

  @override
  String get displayPureOnHelp => '关闭后恢复原有信息设置';

  @override
  String get displayArtworkTitle => '作品标题';

  @override
  String get displayAuthor => '作者名称';

  @override
  String get displayBookmark => '收藏按钮';

  @override
  String get displayHiddenInPure => '纯图模式下隐藏';

  @override
  String get displayPosition => '信息位置';

  @override
  String get displayInfo => '标题、作者与收藏';

  @override
  String get displayType => '类型标签';

  @override
  String get displayBelow => '图片下方';

  @override
  String get displayInside => '图片内部';

  @override
  String get displayHidden => '隐藏';

  @override
  String get displayInfoHelp => '仅影响已开启显示的信息。图内使用渐变衬底。';

  @override
  String get displayTypeHelp => '图内标签位于左上角，与页数角标错开。';

  @override
  String get displayPurePreserved => '纯图模式下不显示；原设置已保留。';

  @override
  String get displayAnimation => '动图';

  @override
  String displayPageCount(int count) {
    return '$count 页';
  }

  @override
  String get networkBrowsing => '浏览与流量';

  @override
  String get networkQuality => '默认展示画质';

  @override
  String get networkQualityScope => '作品流与详情预览';

  @override
  String get networkAdaptive => '自适应';

  @override
  String get networkStandard => '标准';

  @override
  String get networkHigh => '高清';

  @override
  String get networkAdaptiveNote => '自适应：Wi-Fi 大图／移动网络中图；仅影响新加载图片。';

  @override
  String get networkStandardNote => '标准：使用中图节省流量；仅影响新加载的图片。';

  @override
  String get networkHighNote => '高清：使用大图显示更多细节；仅影响新加载的图片。';

  @override
  String get networkPreloadNote => '提前加载相邻作品的图片';

  @override
  String get networkAutoplayNote => '浏览时自动播放';

  @override
  String get networkReducedMotionNote => '减少动态效果已开启，动图不会自动播放。';

  @override
  String get networkBuiltIns => '内置镜像';

  @override
  String get networkUnconfigured => '内置镜像尚未配置';

  @override
  String get networkOfficialOnly => '当前使用官方图片源，尚无已登记的公开检测样本。';

  @override
  String get networkOfficialActive => '正在使用 · 尚未进行公开样本检测';

  @override
  String networkProbeProgress(int completed, int total) {
    return '正在检测内置源 · 已完成 $completed/$total';
  }

  @override
  String networkProbeFinished(int available, int total) {
    return '刚刚检测 · $available/$total 可用';
  }

  @override
  String get networkOffline => '当前离线 · 检测已暂停';

  @override
  String get networkOfflineStale => '当前离线 · 结果已过期';

  @override
  String get networkProbeStale => '网络或时间已变化 · 结果已过期';

  @override
  String get networkCellularManual => '移动网络 · 等待手动检测';

  @override
  String get networkManual => '等待手动检测';

  @override
  String get networkProbeAdjust => '检测期间可继续调整设置';

  @override
  String get networkReconnect => '保留上次结果 · 联网后可重试';

  @override
  String get networkProbeAuto => 'Wi-Fi 下自动检测，5 分钟内复用结果';

  @override
  String get networkProbeTraffic => '手动检测会使用少量流量';

  @override
  String get networkProbeCancel => '取消检测';

  @override
  String get networkProbeNow => '立即检测';

  @override
  String get networkProbeAgain => '重新检测';

  @override
  String get networkPreviousStale => '上次结果已过期';

  @override
  String get networkUntested => '尚未检测';

  @override
  String get networkChecking => '检测中';

  @override
  String networkAvailable(int milliseconds) {
    return '可用 · $milliseconds ms';
  }

  @override
  String get networkTimedOut => '连接超时';

  @override
  String get networkUnavailable => '样本暂不可用';

  @override
  String get networkIncomplete => '检测未完成';

  @override
  String get networkSelectionPending => '来源切换尚未接入，检测不会切换图片来源';

  @override
  String get networkCustom => '自定义镜像';

  @override
  String get networkAddCustom => '添加自定义镜像';

  @override
  String get networkEditorPending => '编辑与测试接入后开放，最多 5 个';

  @override
  String get networkFallback => '失败时自动换源';

  @override
  String get networkFallbackPending => '备用来源接入后开放';

  @override
  String get networkProbeInterrupted => '检测已取消 · 保留已完成项';

  @override
  String get networkAvailableWithoutTime => '可用';

  @override
  String networkPreviousCheck(int minutes) {
    return '上次检测 $minutes 分钟前 · 联网后可重试';
  }

  @override
  String networkProbeRecent(int minutes, int available, int total) {
    return '$minutes 分钟前检测 · $available/$total 可用';
  }

  @override
  String get networkCustomFull => '已达添加上限';

  @override
  String get networkCustomFullNote => '最多 5 个，可编辑或移除已有来源';

  @override
  String get networkFallbackEnabled => '尝试其他内置或已允许的自定义来源';

  @override
  String get networkFallbackFixed => '已关闭，仅使用选中的来源';

  @override
  String get networkFixedSource => '固定使用';

  @override
  String get networkPreferred => '首选';

  @override
  String get networkActual => '正在使用';

  @override
  String get networkRouteTemporarilyUnavailable => '暂不可用';

  @override
  String get networkBackupAllowed => '已验证 · 允许备用';

  @override
  String get networkBackupExcluded => '已验证 · 未参与备用';

  @override
  String get networkSourceNeedsTest => '配置已变化 · 需重新测试';

  @override
  String get networkEditSource => '编辑';

  @override
  String networkChooseSource(String name) {
    return '选择 $name';
  }

  @override
  String get networkSourceRestoreFailed => '图片来源设置恢复失败，请重试。';

  @override
  String get networkNoSource => '暂时没有可用来源';

  @override
  String get networkNoSourceNote => '请检查网络后重试，或选择其他已登记来源。';

  @override
  String get networkReloadImages => '重新加载';

  @override
  String get networkUnknownSource => '未登记来源';

  @override
  String networkSourceSwitched(String actual, String preferred) {
    return '已切换至$actual，图片继续加载。\n首选来源仍为$preferred。';
  }

  @override
  String get releaseNewVersion => '发现新版本';

  @override
  String get releaseLater => '稍后再说';

  @override
  String get releaseUpdateNow => '立即更新';

  @override
  String get releaseFullNotes => '查看完整更新日志';

  @override
  String get releaseNoNotes => '此版本未提供更新说明';

  @override
  String get releaseOpening => '正在打开发布页面…';

  @override
  String get releaseOpenFailed => '无法打开页面，请重试';

  @override
  String get cacheDialogTitle => '清除缓存？';

  @override
  String get cacheConfirm => '清除缓存';

  @override
  String cacheDialogBody(String size) {
    return '将清除 $size 图片缓存与临时文件，收藏、下载与浏览历史不会受影响。';
  }

  @override
  String cacheBodyWithHistory(String size) {
    return '将清除 $size 图片缓存与临时文件及本机浏览历史，收藏、下载与搜索历史不会受影响。';
  }

  @override
  String get cacheSizeUnknown => '大小尚未获取的';

  @override
  String get cacheIncludeHistory => '同时清除浏览历史';

  @override
  String get cacheHistoryFailed => '图片缓存已清除，浏览历史未完成清除，请重试';

  @override
  String get cacheScopeExpired => '账号或存储已变化，请关闭后重新确认';

  @override
  String get cacheAllDone => '图片缓存与浏览历史已清除';

  @override
  String get cacheWorking => '正在清除，请稍候…';

  @override
  String get browseTagsSource => '数据来自 Pixiv · 下拉刷新';

  @override
  String get browseTagsRefreshFailed => '刷新失败，保留上次的热门标签';

  @override
  String browseTagCount(int count) {
    return '已显示 $count 个热门标签';
  }

  @override
  String get browseRankingCalendar => '排行与日期';

  @override
  String get browseTrends => '趋势';

  @override
  String get browseTagsLoading => '正在加载';

  @override
  String get browseTagsRetry => '趋势加载失败，重试';

  @override
  String get browseDiscoverSubtitle => '找到下一张让你心动的作品';

  @override
  String get browseFollowing => '我关注的';

  @override
  String browseFollowingLoaded(int count) {
    return '已加载 $count 个作品';
  }

  @override
  String get browseRestrictedEmpty => '已加载内容中没有可展示的 R18 作品';

  @override
  String get browseFollowingEmpty => '暂无关注动态';

  @override
  String get browseFollowingFailed => '关注动态加载失败';

  @override
  String get browseFollowingRetry => '重试关注动态';

  @override
  String get browseSpotlightFailed => '特辑加载失败';

  @override
  String get browseSpotlightRetry => '重试特辑';

  @override
  String get browseRankings => '排行榜';

  @override
  String get browseArtistsSource => '发现你可能喜欢的作者';

  @override
  String get browseArtistsEnd => '当前推荐已加载完毕';

  @override
  String get browseRefresh => '刷新';

  @override
  String get latestAiBadge => 'AI生成';

  @override
  String get latestJustNow => '刚刚';

  @override
  String latestDaysAgo(int count) {
    return '$count 天前';
  }

  @override
  String latestHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String latestBookmarkCount(int count) {
    return '$count 次收藏';
  }

  @override
  String latestViewCount(int count) {
    return '$count 次浏览';
  }

  @override
  String get latestFilterTitle => '新作筛选';

  @override
  String get latestReset => '重置';

  @override
  String get latestTimeRange => '时间范围';

  @override
  String get latestDay => '24 小时内';

  @override
  String get latestThreeDays => '近 3 天';

  @override
  String get latestWeek => '近 7 天';

  @override
  String get latestAiWorks => 'AI 作品';

  @override
  String get latestNonAi => '仅非 AI';

  @override
  String get latestOnlyAi => '仅 AI';

  @override
  String get latestContentRating => '内容分级';

  @override
  String get latestHideRestricted => '隐藏 R-18';

  @override
  String get latestShowRestricted => '显示 R-18';

  @override
  String get latestRestrictedHint => '只筛选已允许显示的作品，不改变内容设置';

  @override
  String get latestMultiPage => '只看多图作品';

  @override
  String get latestFilterNote => '时间、AI 与多图筛选仅作用于已加载作品；未知时间或 AI 标记不计入对应条件。';

  @override
  String get latestApply => '应用筛选';

  @override
  String get latestPublicationOrder => '最新发布';

  @override
  String get latestHideAi => '隐藏 AI';

  @override
  String get latestFilteredEmpty => '已加载作品中没有符合条件的内容，可调整筛选或继续加载。';

  @override
  String get latestLoadedNote => '仅合并已加载作品，按已知发布时间排序 · 下拉刷新';

  @override
  String latestSourceFailed(String type) {
    return '$type新作未完整加载，已显示的作品仍可浏览';
  }

  @override
  String get spotlightCategory => '特辑分类';

  @override
  String get spotlightPast => '往期特辑';

  @override
  String get spotlightLatest => '最新';

  @override
  String get spotlightEnd => '已加载全部特辑';

  @override
  String get rankingPreviousMonth => '上个月';

  @override
  String get rankingNextMonth => '下个月';

  @override
  String get rankingChooseWeek => '选择周';

  @override
  String get rankingUseCalendar => '返回日历';

  @override
  String get rankingEnterDate => '输入日期';

  @override
  String get rankingCalendarNote => '仅可选择日本时间今天及之前的日期';

  @override
  String rankingWeekNote(String date) {
    return '按周浏览日历，查询日期：$date。日历周不代表榜单的统计周期。';
  }

  @override
  String rankingWeekQuery(String range, String date) {
    return '$range，查询日期 $date';
  }

  @override
  String get rankingAbout => '榜单说明';

  @override
  String get rankingOrderNote => '按返回顺序展示；数字为当前列表序号，内容过滤后可能与官方名次不同。';

  @override
  String get rankingModeUnavailable => '漫画仅支持综合日榜；男性向／女性向仅支持日榜；原创／新人仅支持周榜。';

  @override
  String get rankingNewcomer => '新人';

  @override
  String get rankingOriginal => '原创';

  @override
  String get latestOnlyAiTab => 'AI生成';

  @override
  String get rankingFirstItem => '首项';

  @override
  String rankingListPosition(int position, String title) {
    return '当前列表第 $position 项：$title';
  }

  @override
  String rankingQueryDate(String date) {
    return '查询 $date';
  }

  @override
  String get rankingChooseMonth => '选择月份';

  @override
  String get rankingPreviousYear => '上一年';

  @override
  String get rankingNextYear => '下一年';

  @override
  String rankingMonthNote(String date) {
    return '仅可选择本月及之前的月份。查询日期 $date；可手动调整，实际榜期以服务返回为准。';
  }

  @override
  String get rankingFilterTitle => '排行榜筛选';

  @override
  String get rankingFilterType => '榜单类型';

  @override
  String get rankingFilterPeriod => '排行周期';

  @override
  String get rankingFilterCategory => '分类';

  @override
  String get rankingGeneral => '综合';

  @override
  String get rankingMale => '男性向';

  @override
  String get rankingFemale => '女性向';

  @override
  String get rankingFilterDate => '日期';

  @override
  String get rankingToday => '今天';

  @override
  String get rankingYesterday => '昨天';

  @override
  String get rankingShowAi => '显示 AI 生成作品';

  @override
  String get rankingFilterApply => '查看榜单';

  @override
  String get rankingFilterUnsupported =>
      '此组合暂不支持。漫画仅支持综合日榜；男性向／女性向仅支持日榜；原创／新人仅支持周榜。';

  @override
  String get rankingFilterNote => 'AI 开关仅筛选已加载作品，仍遵循内容偏好；榜单更新以实际返回为准。';

  @override
  String get rankingNovelSeparate => '小说榜使用独立入口，当前面板暂不支持。';

  @override
  String get rankingAiHidden => '已在本页隐藏 AI 作品，序号为筛选前的本地顺序。';

  @override
  String rankingFilterSummary(String type, String category) {
    return '当前：$type · $category';
  }

  @override
  String get rankingArtworks => '插画';

  @override
  String get searchHint => '搜索作品、标签、用户';

  @override
  String get searchRecent => '最近搜索';

  @override
  String get searchTrending => '热门标签';

  @override
  String get searchPopular => '日榜作品';

  @override
  String searchResultsFor(String word) {
    return '「$word」的相关作品';
  }

  @override
  String get searchResultTags => '结果中的标签';

  @override
  String get searchMatchingArtists => '同词匹配用户';

  @override
  String get searchAllArtists => '查看全部';

  @override
  String get searchLocalNotice => '作品类型、仅 AI 和收藏数仅筛选已加载作品；未加载的匹配项可继续加载。';

  @override
  String get searchBookmarkUnknown => '设置收藏数范围时，不显示收藏数未知的作品。';

  @override
  String get searchUnsupportedSort => '综合与热门排序暂未接入；当前支持最新和最早。';

  @override
  String get searchFilterTitle => '筛选';

  @override
  String get searchFilterTarget => '搜索目标';

  @override
  String get searchFilterSort => '排序';

  @override
  String get searchFilterPeriod => '时间范围';

  @override
  String get searchFilterAi => 'AI 作品';

  @override
  String get searchFilterBookmarks => '收藏数区间';

  @override
  String get searchFilterApply => '应用筛选';

  @override
  String get searchTargetPartial => '标签部分';

  @override
  String get searchTargetExact => '标签完全';

  @override
  String get searchTargetTitle => '标题说明';

  @override
  String get searchSortLatest => '最新';

  @override
  String get searchSortOldest => '最早';

  @override
  String get searchPeriodAll => '全部';

  @override
  String get searchPeriodDay => '近 1 天';

  @override
  String get searchPeriodWeek => '近 1 周';

  @override
  String get searchPeriodMonth => '近 30 天';

  @override
  String get searchPeriodCustom => '自定义';

  @override
  String get searchMinimum => '最少收藏';

  @override
  String get searchMaximum => '最多收藏';

  @override
  String get searchCountError => '请输入非负整数';

  @override
  String get searchCountOrderError => '最多收藏不能少于最少收藏';

  @override
  String get searchNovelsNote => '小说使用独立检索，当前按标签部分匹配。作品筛选不应用于小说。';

  @override
  String get searchHistoryEmpty => '暂无最近搜索';

  @override
  String get searchTrendingEmpty => '暂无热门标签';

  @override
  String get searchPopularEmpty => '暂无日榜作品';

  @override
  String get searchLocalSummary => '本地筛选已开启';

  @override
  String get searchFailedTags => '标签加载失败';

  @override
  String get searchFailedPopular => '日榜作品加载失败';

  @override
  String get searchUsers => '用户';

  @override
  String get searchCountUnit => '件';

  @override
  String get searchSortUnavailable => '暂不可用';

  @override
  String get searchSortCombined => '综合';

  @override
  String get searchSortPopular => '热门';

  @override
  String get searchNoResults => '没有结果';

  @override
  String get searchNoArtworks => '没有找到相关作品';

  @override
  String get searchNoNovels => '没有找到相关小说';

  @override
  String get searchLoadedEmpty => '已加载结果中暂无匹配';

  @override
  String get searchLoadedEmptyHint => '可以手动继续加载，或调整关键词与筛选条件。';

  @override
  String get searchEmptyHint => '试试更换关键词，或调整搜索目标、排序与时间范围。';

  @override
  String get searchTryTags => '试试这些趋势标签';

  @override
  String get searchSuggestionSource => '搜索建议来自 Pixiv 趋势标签';

  @override
  String get searchRetrySuggestions => '重试趋势标签';

  @override
  String get searchClearFilters => '清除筛选';

  @override
  String get searchBackToInput => '返回搜索';

  @override
  String get searchUserOrderHint => '用户检索按最新排序';

  @override
  String searchFilterCount(String count) {
    return '筛选 $count';
  }

  @override
  String searchNovelResultsFor(String word) {
    return '「$word」的相关小说';
  }

  @override
  String searchArtistResultsFor(String word) {
    return '「$word」的相关用户';
  }

  @override
  String get tagInvalid => '标签名称无效';

  @override
  String get tagProtectedArtwork => '受内容偏好保护的作品';

  @override
  String get tagFollow => '关注标签';

  @override
  String get tagFollowUnavailable => '标签关注暂未开放';

  @override
  String get tagStatsUnavailable => '完整统计暂不可用';

  @override
  String get tagArtworkSource => '按标签精确匹配，最新发布优先；插画／漫画仅筛选已加载结果。';

  @override
  String get tagNovelSource => '按小说标签精确匹配，最新发布优先。';

  @override
  String get tagArtistSource => '按此关键词搜索用户；不代表该标签的创作者列表。';

  @override
  String get tagLatest => '最新作品';

  @override
  String get tagMore => '标签更多操作';

  @override
  String get tagShare => '分享标签';

  @override
  String get tagShareHint => '系统分享／复制标签链接';

  @override
  String get tagCopyLink => '复制标签链接';

  @override
  String get tagReport => '举报标签';

  @override
  String get tagReportUnavailable => '标签举报暂未开放';

  @override
  String get tagHide => '隐藏此标签作品';

  @override
  String get tagUnhide => '取消隐藏此标签';

  @override
  String get tagHideHint => '仅在本机隐藏标签完全匹配的作品';

  @override
  String get tagHideConfirm => '隐藏包含此标签的作品，可在此处或屏蔽管理中取消。此操作不会改变远端推荐频率。';

  @override
  String get tagUnhideConfirm => '移除此标签的本机隐藏规则。其他内容偏好仍然生效。';

  @override
  String get tagReloadRules => '重新加载隐藏规则';

  @override
  String get tagRulesFailed => '规则读取失败，点击重试后再操作';

  @override
  String get tagOpen => '在 Pixiv 中打开';

  @override
  String get tagOpenHint => '跳转官网标签页';

  @override
  String get tagShared => '已交给系统分享';

  @override
  String get tagShareUnavailable => '系统分享不可用，可从更多菜单复制标签链接';

  @override
  String get tagCopied => '已复制标签链接';

  @override
  String get tagOpenFailed => '无法打开标签页，可从更多菜单复制链接';

  @override
  String get tagHidden => '已在本机隐藏此标签作品';

  @override
  String get tagUnhidden => '已取消此标签的本机隐藏';

  @override
  String get tagSaveFailed => '隐藏规则保存失败，请重新打开更多菜单重试';

  @override
  String get tagActionFailed => '操作未完成，请重试或复制标签链接';

  @override
  String get tagGridView => '切换为网格视图';

  @override
  String get tagListView => '切换为列表视图';

  @override
  String get tagEmpty => '当前分类暂无结果，可切换分类或下拉刷新。';

  @override
  String get tagLoadedEmpty => '已加载结果中暂无此分类；可继续加载下一页。';

  @override
  String get tagSnapshotEmpty => '当前快照中暂无此分类，可刷新获取新结果。';

  @override
  String get searchSnapshotEmptyHint => '当前快照中暂无匹配。可以刷新获取新结果，或调整关键词与筛选条件。';

  @override
  String get viewerDownload => '下载';

  @override
  String get viewerBookmark => '收藏';

  @override
  String get viewerMore => '查看器选项';

  @override
  String get viewerFullScreen => '全屏显示图片';

  @override
  String get viewerThumbnails => '显示缩略图';

  @override
  String get viewerReader => '漫画阅读';

  @override
  String get viewerNoOriginal => '无原图';

  @override
  String get viewerOriginalSelected => '已选择原图';

  @override
  String get commentDisplayTitle => '评论显示';

  @override
  String get commentDisplayReset => '重置';

  @override
  String get commentDisplayApply => '应用';

  @override
  String get commentOnlyReplies => '只看有回复';

  @override
  String get commentOnlyRepliesHint => '筛选已加载的评论';

  @override
  String get commentExpandReplies => '自动展开回复';

  @override
  String get commentExpandRepliesHint => '预览可见评论的首条回复';

  @override
  String get commentTranslate => '自动翻译外语评论';

  @override
  String get commentTranslateUnavailable => '翻译暂未接入';

  @override
  String get commentAll => '全部';

  @override
  String get commentAuthorFilter => '作者评论';

  @override
  String get commentStampFilter => '带表情';

  @override
  String get commentLocalFilterHint => '筛选仅作用于已加载的评论';

  @override
  String get commentFilterEmpty => '已加载的评论中没有符合条件的内容';

  @override
  String get commentViewWork => '查看';

  @override
  String get commentWorkUnavailable => '作品信息暂不可用';

  @override
  String get commentAuthorBadge => '作者';

  @override
  String get commentMore => '评论操作';

  @override
  String get commentCopy => '复制评论';

  @override
  String get commentCopyDone => '评论已复制';

  @override
  String get commentCopyFailed => '复制失败，请重试';

  @override
  String get commentReport => '举报评论';

  @override
  String get commentReportUnavailable => '评论举报暂未接入';

  @override
  String get commentLocalHide => '本机屏蔽此作者';

  @override
  String get commentLocalUnhide => '解除本机屏蔽';

  @override
  String get commentHideHint => '影响本机作者作品及评论显示';

  @override
  String get commentHidden => '此作者已在本机屏蔽';

  @override
  String get commentReveal => '显示本条评论';

  @override
  String get commentHiddenSaved => '本机屏蔽已更新';

  @override
  String get commentRuleFailed => '本机规则保存失败，请重试';

  @override
  String get commentRulesRetry => '本机规则读取失败，重新读取';

  @override
  String get commentNewTitle => '发表评论';

  @override
  String get commentReplyTitle => '回复评论';

  @override
  String get commentPublicHint => '评论将公开显示在你的 Pixiv 账号下';

  @override
  String get commentInputHint => '支持换行；文字与表情二选一';

  @override
  String get commentStampNote => '可用表情回应；不提供评论点赞';

  @override
  String get commentRemoveReply => '改为发表评论';

  @override
  String get commentDraftSaved => '继续编辑草稿';

  @override
  String get commentReply => '回复';

  @override
  String get commentReadReplies => '查看回复';

  @override
  String get commentPreviewEmpty => '暂无可显示的回复';

  @override
  String get commentPreviewRetry => '回复加载失败，重试';

  @override
  String get commentPreviewCollapse => '收起回复';

  @override
  String get commentShowStamps => '更多表情';

  @override
  String get commentHideStamps => '收起表情';

  @override
  String get commentUndo => '撤销';

  @override
  String commentCharacterCount(int count) {
    return '$count 个字符';
  }

  @override
  String commentReplyTarget(String name) {
    return '回复 @$name';
  }

  @override
  String get contentSensitiveTitle => '此作品包含敏感内容';

  @override
  String get contentSensitiveBody => '作品可能包含 R-18 或限制级内容。是否继续查看？';

  @override
  String get contentSensitiveHint => '可在「设置 > 内容偏好」中开启限制模式';

  @override
  String get contentSensitiveSession => '本次会话不再提示';

  @override
  String get contentSensitiveContinue => '继续查看';

  @override
  String get contentUnavailableTitle => '作品不可见';

  @override
  String get contentUnavailableLearn => '了解原因';

  @override
  String get contentUnavailableExplanation =>
      '作品可能已删除、设为私密，或因地区或账号限制而无法查看。应用无法确定具体原因。可在官方页面检查访问权限；如果是你的作品，请检查公开范围。';

  @override
  String get contentUnavailableBody => '该作品可能已删除、设为私密，或因地区或账号限制无法查看。';

  @override
  String get contentUnavailableForbidden => '403 · 无访问权限';

  @override
  String get contentUnavailableMissing => '404 · 未找到作品';

  @override
  String get contentUnavailableMeta => '作品已删除或不可见';

  @override
  String get contentBackPrevious => '返回上一页';

  @override
  String get contentBrowseRecommended => '浏览推荐';

  @override
  String get contentOfficialOpening => '正在打开';

  @override
  String get contentOfficialOpened => '已打开官方作品页';

  @override
  String get contentOpenBrowser => '在浏览器打开';

  @override
  String get contentUnavailableOwnHint => '如果是你的作品，请检查 Pixiv 的公开范围设置';

  @override
  String get contentReportTitle => '举报或屏蔽';

  @override
  String get contentReportReasonRights => '侵权或冒充他人';

  @override
  String get contentReportReasonSensitive => '色情、暴力或敏感内容';

  @override
  String get contentReportReasonSpam => '垃圾信息或广告';

  @override
  String get contentReportReasonOther => '其他问题';

  @override
  String get contentReportReasonLabel => '举报原因';

  @override
  String get contentReportContinue => '继续举报';

  @override
  String get contentReportLocalBlock => '在本机屏蔽此用户';

  @override
  String get contentReportLocalOnly => '不会同步到 Pixiv 账号';

  @override
  String get contentReportLocalHint => '屏蔽后，该作者的作品和评论在本机显示占位，可临时显示或解除。';

  @override
  String get contentReportSaveLocal => '仅保存本机屏蔽';

  @override
  String get contentReportUnhideArtwork => '解除本机作品屏蔽';

  @override
  String get contentReportUnhideTag => '解除屏蔽';

  @override
  String get contentReportOfficialHint => '举报将打开 Pixiv 网页；请在那里重新选择原因并提交。';

  @override
  String get contentReportOpened => '已打开官方页面，请在页面中选择原因并完成举报';

  @override
  String contentReportArtistSubtitle(String name) {
    return '对 $name 的操作';
  }

  @override
  String contentReportArtworkSubtitle(String name) {
    return '作品：$name';
  }

  @override
  String get artistMessagesUnavailable => '私信接口尚未接入';

  @override
  String get artistHandleUnavailable => '未提供账号名称';

  @override
  String get artistBioUnavailable => '作者尚未提供简介';

  @override
  String get artistOpenExternal => '打开作者外部链接';

  @override
  String get artistLinkOpened => '已打开作者链接';

  @override
  String get artistAbout => '简介';

  @override
  String get artistLinks => '公开链接';

  @override
  String get artistLinksUnavailable => '作者尚未提供公开链接';

  @override
  String get artistPublicDetails => '公开资料';

  @override
  String get artistRegion => '地区';

  @override
  String get artistJob => '职业';

  @override
  String get artistBirthday => '生日';

  @override
  String get artistPublicDetailsHint => '仅展示作者设为公开的资料，未提供的字段显示为 —';

  @override
  String get artistPublicBookmarksEmpty => '暂无公开收藏';

  @override
  String artistPublicBookmarksCount(String count) {
    return '公开收藏 · $count';
  }

  @override
  String artistItemTotal(String count) {
    return '共 $count 件作品';
  }

  @override
  String get artistNoLoadedMatches => '已加载内容中暂无匹配项';

  @override
  String artistLoadedCount(String count) {
    return '已加载 $count 项';
  }

  @override
  String artistNovelMeta(String length, String bookmarks) {
    return '$length 字 · $bookmarks 收藏';
  }

  @override
  String get artistRelations => '作者关系';

  @override
  String get artistSearchRelations => '搜索已加载的作者或账号';

  @override
  String get artistRelationSource => '接口顺序 · 仅搜索已加载项';

  @override
  String get artistFollowingScope => '关注范围';

  @override
  String get artistMutualUnavailable => '接口未提供互相关注状态';

  @override
  String get artistMutual => '互关未提供';

  @override
  String artistRelationsSummary(String loaded, String total) {
    return '已加载 $loaded 位 · 资料总数 $total';
  }

  @override
  String get followingDateUnknown => '发布日期未提供';

  @override
  String get followingTimeUnknown => '时间未知';

  @override
  String get followingToday => '今天';

  @override
  String get followingYesterday => '昨天';

  @override
  String get followingMoreArtists => '更多';

  @override
  String get blockingClearSearch => '清除搜索';

  @override
  String get blockingDifferencesTitle => '三者的区别';

  @override
  String get blockingDifferencesSubtitle => '三种方式的作用范围不同';

  @override
  String blockingSearchHint(String section) {
    return '搜索$section记录';
  }

  @override
  String blockingRuleCount(String section, int count) {
    return '$section · $count 项';
  }

  @override
  String blockingQuota(int count, int limit) {
    return '已用 $count / $limit · 用户与标签共用配额';
  }

  @override
  String get blockingBlockUnavailable => '官方黑名单尚未接入';

  @override
  String get blockingLocalDescription => '仅本机隐藏，不同步，不阻止互动';

  @override
  String get blockingNoMatches => '已加载的记录中没有匹配项';

  @override
  String get blockingMuteEffect => '作品在搜索、排行等列表隐藏';

  @override
  String get blockingLocalEffect => '本机规则 · 不影响对方互动';

  @override
  String get blockingMuteNoteTitle => '关于官方屏蔽';

  @override
  String get blockingMuteNote =>
      '服务端隐藏作品，搜索、排行等列表生效。\n不阻止关注、评论、私信等互动。\n用户与标签共用配额，以当前账号返回值为准。';

  @override
  String get blockingLocalNoteTitle => '仅存于本机';

  @override
  String get blockingLocalNote =>
      '本地规则按当前账号保存在此设备，不同步到其他设备，不影响已保存的下载文件。清除应用数据后规则会丢失。';

  @override
  String get blockingLocalFooter => '本地屏蔽规则 · 仅存于本机';

  @override
  String get blockingMuteFooter => '官方屏蔽由 Pixiv 服务端生效';

  @override
  String get blockingBlockExplanation => '用于限制对方互动；本版本暂不提供添加或解除，请在官方 Pixiv 操作。';

  @override
  String get blockingQuotaExplanation => '官方屏蔽的用户与标签合计计数；实际配额以当前账号返回值为准。';

  @override
  String get blockingPremiumTitle => '了解 Premium';

  @override
  String get blockingPremiumDescription =>
      '将在系统浏览器打开 www.pixiv.net 的 Premium 说明页。不会自动购买或更改账号；实际权益与配额以官方页面和账号结果为准。';

  @override
  String get blockingPremiumFailed => '无法打开说明页，请重试。';

  @override
  String get blockingPremiumOpen => '打开官方说明';

  @override
  String get blockingArtistId => '作者 ID';

  @override
  String get blockingArtworkId => '作品 ID';

  @override
  String get blockingAddLocal => '添加本地屏蔽';

  @override
  String get blockingTargetMenu => '选择添加类型';

  @override
  String blockingAddedCount(int count) {
    return '已添加 $count 项';
  }

  @override
  String blockingLimitTitle(int limit) {
    return '已达账号上限 $limit 项';
  }

  @override
  String get blockingLimitDescription => '解除已有项，或改用本地屏蔽。';

  @override
  String get blockingAlreadyAdded => '已添加';

  @override
  String get blockingAtLimit => '已达上限';

  @override
  String get blockingSearchResults => '搜索结果';

  @override
  String blockingLoadedCount(int count) {
    return '已加载 $count 位用户';
  }

  @override
  String get blockingSearchPrompt => '输入昵称或账号，搜索要屏蔽的作者。也可切换为标签或 ID。';

  @override
  String get blockingSearchRetry => '搜索失败，重试';

  @override
  String get blockingAppendFailed => '后续结果加载失败，已保留当前列表。';

  @override
  String get blockingCursorStopped => '分页游标异常，已停止继续加载。';

  @override
  String get blockingSearchHintFooter => '找不到？试试完整昵称或账号；数量仅指已加载结果。';
}
