// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get homeOfflineTitle => '暂时无法连接网络';

  @override
  String get homeOfflineBody => '检查网络连接后重新加载。\n已下载作品仍可在本机查看。';

  @override
  String get homeOfflineReload => '重新加载';

  @override
  String get homeOfflineDownloads => '查看本机下载';

  @override
  String get homeConnectionRetry => '检测到网络连接，点击刷新重试。';

  @override
  String get downloadOfflineNotice => '正在浏览本机已下载文件，无需网络。';

  @override
  String get downloadOfflineSummary => '已下载文件 · 可离线打开';

  @override
  String get downloadOfflineEmptyTitle => '还没有可离线查看的作品';

  @override
  String get downloadOfflineEmptyBody => '联网后，在作品详情保存图片，即可在这里离线查看。';

  @override
  String get downloadOfflineHome => '返回推荐页重试';

  @override
  String get downloadOfflineBack => '返回上一页';

  @override
  String get downloadOfflineTransfers => '当前仅浏览本机文件。联网后可在下载管理中继续或重试任务。';

  @override
  String get downloadOfflineMissing => '仅打开仍在本机的文件；联网后可在下载管理中重试。';

  @override
  String get shelfTitle => '阅读书架';

  @override
  String get shelfLocal => '本机';

  @override
  String get shelfManga => '漫画追更';

  @override
  String get shelfNovels => '小说追更';

  @override
  String get shelfManage => '管理';

  @override
  String get shelfDone => '完成';

  @override
  String get shelfSelectAll => '全选已加载';

  @override
  String shelfSelected(String count) {
    return '已选 $count 项';
  }

  @override
  String get shelfSource => '接口顺序';

  @override
  String get shelfUpdated => '最近更新';

  @override
  String get shelfRead => '最近阅读';

  @override
  String get shelfFilter => '书架显示';

  @override
  String get shelfFilterHint => '筛选仅作用于已加载的书架内容';

  @override
  String get shelfRange => '显示范围';

  @override
  String get shelfAll => '全部';

  @override
  String get shelfUnread => '有未读更新';

  @override
  String get shelfOrder => '本机排序';

  @override
  String get shelfOrderHint => '本机排序不会改变 Pixiv 上的系列顺序。';

  @override
  String get shelfDateUnavailable => '小说系列更新时间未提供，保留接口顺序。';

  @override
  String get shelfLocalHint => '进度仅保存在本机；移除记录不会取消追更。';

  @override
  String get shelfLocalFooter => '仅显示此设备的阅读记录';

  @override
  String shelfLoaded(String count) {
    return '已加载 $count 项';
  }

  @override
  String get shelfEmptyLocal => '还没有本机阅读记录';

  @override
  String get shelfEmptyLocalHint => '打开漫画或小说后，会在这里保留阅读进度。';

  @override
  String get shelfEmptyNovels => '还没有追更的小说';

  @override
  String get shelfEmptyManga => '还没有追更的漫画';

  @override
  String get shelfEmptyWatchHint => '在系列详情中追更后，会显示在这里。';

  @override
  String get shelfEmptyFiltered => '已加载内容中没有未读更新';

  @override
  String get shelfEmptyFilteredHint => '没有本机阅读记录的系列，未读状态未知。';

  @override
  String get shelfMoreTitle => '本页没有可显示的系列';

  @override
  String get shelfMoreHint => '还有下一页，可以继续查看追更的系列。';

  @override
  String get shelfLoopHint => '没有取得新的一页，请重新读取书架。';

  @override
  String get shelfReset => '重置筛选';

  @override
  String get shelfLoginTitle => '登录后同步追更书架';

  @override
  String get shelfLoginHint => '追更需要登录；本机阅读记录仍可直接查看。';

  @override
  String get shelfShowLocal => '查看本机记录';

  @override
  String get shelfLoadFailed => '书架暂时加载失败';

  @override
  String get shelfLocalFailed => '本机阅读记录读取失败';

  @override
  String get shelfDiscoverNovels => '发现小说';

  @override
  String get shelfDiscoverArtwork => '去发现作品';

  @override
  String get shelfBack => '返回上一页';

  @override
  String get shelfContinue => '继续';

  @override
  String get shelfDirectory => '目录';

  @override
  String get shelfUnknownUpdate => '未读状态未知';

  @override
  String get shelfNoUnread => '暂无已知未读更新';

  @override
  String get shelfDateMissing => '更新时间未提供';

  @override
  String get shelfHidden => '此内容暂不可显示';

  @override
  String get shelfCoverMissing => '暂无封面';

  @override
  String shelfLocalPage(String page, String total) {
    return '第 $page 页$total';
  }

  @override
  String shelfLocalNovel(String state) {
    return '小说 · $state';
  }

  @override
  String get shelfReading => '阅读中';

  @override
  String get shelfCompleted => '已读完';

  @override
  String get shelfUnsaved => '尚未保存';

  @override
  String shelfRemoveLocal(String count) {
    return '移除 $count 条本机记录';
  }

  @override
  String shelfRemoveWatch(String count) {
    return '取消追更 $count 部';
  }

  @override
  String get shelfRemoveLocalTitle => '移除本机阅读记录？';

  @override
  String shelfRemoveLocalBody(String count) {
    return '只清除这 $count 条本机进度。\nPixiv 追更、作品收藏和已下载文件均保留。';
  }

  @override
  String shelfRemoveWatchTitle(String count) {
    return '取消追更 $count 部系列？';
  }

  @override
  String get shelfRemoveWatchBody => '将从书架移除所选系列，作品收藏和本机阅读位置会保留。';

  @override
  String get shelfConfirmLocal => '移除记录';

  @override
  String get shelfConfirmWatch => '取消追更';

  @override
  String get shelfRetryFailed => '重试失败项';

  @override
  String get shelfVerify => '核对未确认项';

  @override
  String shelfResult(String done, String failed) {
    return '已完成 $done 项，$failed 项未完成。';
  }

  @override
  String get shelfPendingHint => '结果仍待确认；远端仅核对状态，本机写入完成前不重复操作。';

  @override
  String get shelfBusy => '正在处理…';

  @override
  String get shelfReloadLocal => '重新读取本机记录';

  @override
  String get shelfSavedRetry => '重试未保存进度';

  @override
  String get novelSeriesHeading => '小说系列';

  @override
  String get novelSeriesWatch => '追更';

  @override
  String get novelSeriesWatching => '已追更';

  @override
  String get novelSeriesVerify => '核对追更状态';

  @override
  String get novelSeriesWatchingBusy => '正在核对…';

  @override
  String get novelSeriesWatchAdded => '已加入追更书架。';

  @override
  String get novelSeriesWatchRemoved => '已取消追更，本机阅读位置和收藏已保留。';

  @override
  String get novelSeriesWatchFailed => '追更未完成，请重试。';

  @override
  String get novelSeriesWatchUnknown => '追更结果待核对，请勿重复提交。';

  @override
  String get novelSeriesLoginTitle => '登录后追更系列';

  @override
  String get novelSeriesLoginBody => '登录 Pixiv 后可将此系列加入追更书架，统一查看更新。';

  @override
  String get novelSeriesUnfollowTitle => '取消追更？';

  @override
  String get novelSeriesUnfollowBody => '取消后不再在追更书架显示。本机阅读位置和作品收藏会保留。';

  @override
  String get novelSeriesUnfollow => '取消追更';

  @override
  String get novelSeriesChapters => '章节';

  @override
  String get novelSeriesTotalText => '总字数';

  @override
  String get novelSeriesLastUpdate => '最近更新';

  @override
  String get novelSeriesMetadataUnavailable => '系列作者、连载状态与更新统计暂不可用';

  @override
  String get novelSeriesSourceCover => '封面取自已加载章节';

  @override
  String get novelSeriesCaptionEmpty => '暂无系列简介';

  @override
  String novelSeriesLoadedDirectory(String count) {
    return '目录 · 已加载 $count 篇';
  }

  @override
  String novelSeriesCount(String count) {
    return '共 $count 篇';
  }

  @override
  String get novelSeriesOrderHint => '排序与序号仅对应已加载列表';

  @override
  String get novelSeriesAscending => '正序';

  @override
  String get novelSeriesDescending => '倒序';

  @override
  String get novelSeriesFirst => '从首篇开始阅读';

  @override
  String get novelSeriesContinue => '继续阅读';

  @override
  String get novelSeriesReading => '在读';

  @override
  String get novelSeriesRead => '已读';

  @override
  String get novelSeriesStartUnknown => '首篇信息暂不可用';

  @override
  String get novelSeriesReturnRecommendations => '返回小说推荐';

  @override
  String get novelSeriesEmpty => '还没有可读章节';

  @override
  String get novelSeriesEmptyHint => '重新加载可检查是否有可用内容。';

  @override
  String get novelSeriesLoadFailed => '小说系列加载失败';

  @override
  String get novelSeriesLoadFailedHint => '已经保存的本机阅读位置不会改变。';

  @override
  String get novelSeriesBlocked => '此系列内容暂不可显示';

  @override
  String get novelSeriesChapterHidden => '此章节暂不可显示';

  @override
  String get novelSeriesChapterFailed => '章节暂时无法打开';

  @override
  String get novelSeriesOpening => '正在打开…';

  @override
  String get novelSeriesShareUnavailable => '系列分享链接暂不可用';

  @override
  String get novelSeriesLibraryFailed => '本机阅读位置读取失败，重试';

  @override
  String get novelSeriesFirstMenu => '从首篇重新开始';

  @override
  String get novelSeriesLoadedEmpty => '本页没有章节，可继续加载';

  @override
  String get novelSeriesNotOfficial => '序号不代表系列总篇序号';

  @override
  String get novelDiscoveryEmptyHint => '尝试减少关键词，或调整匹配方式与排序。';

  @override
  String get novelDiscoverySearchHint => '输入关键词搜索小说，可在结果页调整匹配方式与时间排序。';

  @override
  String get novelDiscoveryFilterTitle => '筛选';

  @override
  String get novelDiscoveryTitle => '小说推荐';

  @override
  String get novelDiscoveryRanking => '小说排行';

  @override
  String get novelDiscoveryShelf => '阅读书架';

  @override
  String get novelDiscoveryForYou => '为你推荐';

  @override
  String get novelDiscoveryMore => '更多推荐';

  @override
  String get novelDiscoveryRefresh => '刷新推荐';

  @override
  String get novelDiscoveryWeekly => '本周热门';

  @override
  String get novelDiscoveryWeekAction => '查看周榜';

  @override
  String get novelDiscoveryFailed => '推荐暂时加载失败';

  @override
  String get novelDiscoveryRetry => '重试推荐';

  @override
  String get novelDiscoveryWeekFailed => '周榜暂时加载失败';

  @override
  String get novelDiscoveryEmpty => '暂无小说';

  @override
  String get novelDiscoveryHidden => '已加载内容暂不可显示';

  @override
  String get novelDiscoveryUpdating => '推荐更新中';

  @override
  String get novelDiscoveryReset => '重置';

  @override
  String get novelDiscoveryMatch => '匹配方式';

  @override
  String get novelDiscoverySort => '排序';

  @override
  String get novelDiscoveryNewest => '最新';

  @override
  String get novelDiscoveryOldest => '最早';

  @override
  String get novelDiscoveryFilterHint => '按关键词、匹配方式与时间排序重新搜索。暂不支持综合排序。';

  @override
  String get novelDiscoveryApply => '应用筛选';

  @override
  String get novelDiscoveryClearWord => '清除关键词';

  @override
  String get novelDiscoveryTagWorks => '小说作品';

  @override
  String get novelRankTitle => '小说排行榜';

  @override
  String get novelRankRecommended => '推荐';

  @override
  String get novelRankRookie => '新人';

  @override
  String get novelRankLatest => '最新榜单';

  @override
  String get novelRankChooseDate => '选择日期';

  @override
  String get novelRankPreviousMonth => '上个月';

  @override
  String get novelRankNextMonth => '下个月';

  @override
  String novelRankMonthHeading(int year, int month) {
    return '$year年$month月';
  }

  @override
  String novelRankDateHeading(int year, int month, int day) {
    return '$year年$month月$day日';
  }

  @override
  String get novelRankWeekdays => '一 二 三 四 五 六 日';

  @override
  String get novelRankDateHint => '按所选日期查询，未发布的榜单可能为空。';

  @override
  String get novelRankView => '查看榜单';

  @override
  String get novelRankSourceOrder => '序号仅表示当前列表顺序';

  @override
  String novelRankOrder(String order) {
    return '序号 $order';
  }

  @override
  String novelRankBookmarks(String count) {
    return '收藏数 $count';
  }

  @override
  String get novelRankUnknownCount => '收藏数未知';

  @override
  String novelRankLength(String count) {
    return '$count 字';
  }

  @override
  String get novelRankMore => '加载更多';

  @override
  String get novelRankMoreFailed => '追加失败 · 点击重试';

  @override
  String get novelRankRestart => '分页已停止 · 重新加载';

  @override
  String get novelRankFailed => '榜单加载失败';

  @override
  String get novelRankHidden => '已加载内容暂不可显示';

  @override
  String get novelRankHiddenBody => '内容设置已隐藏这些小说，可查询其他日期或继续加载。';

  @override
  String get novelRankEmpty => '所选榜单暂无内容';

  @override
  String get novelRankEmptyBody => '可以选择其他日期，或返回最新榜单。';

  @override
  String get novelRankRetained => '当前榜单分类和日期已保留。';

  @override
  String get novelRankChooseOther => '选择其他日期';

  @override
  String get mangaSeriesChapterTab => '章节';

  @override
  String get mangaSeriesSynopsisTab => '简介';

  @override
  String get mangaSeriesUpdatesTab => '更新记录';

  @override
  String get mangaSeriesSynopsisHeading => '作品简介';

  @override
  String get mangaSeriesNoSynopsis => '暂无系列简介';

  @override
  String get mangaSeriesUnknown => '—';

  @override
  String get mangaSeriesReadCount => '已读话数';

  @override
  String get mangaSeriesStatus => '状态';

  @override
  String get mangaSeriesUpdated => '更新';

  @override
  String get mangaSeriesLatestKnown => '已加载章节的发布时间';

  @override
  String get mangaSeriesNoUpdates => '已加载章节暂无发布时间';

  @override
  String get mangaSeriesDirectory => '目录';

  @override
  String get mangaSeriesAllChapters => '查看全部章节';

  @override
  String get mangaSeriesOnlyLoaded => '排序仅作用于已加载章节';

  @override
  String mangaSeriesLoaded(String count) {
    return '已显示 $count 话';
  }

  @override
  String get mangaSeriesMore => '加载更多章节';

  @override
  String mangaSeriesCount(String count) {
    return '共 $count 话';
  }

  @override
  String get mangaSeriesFollowingAdded => '已加入追更书架，可从“我的”继续阅读。';

  @override
  String get mangaSeriesFollowingRemoved => '已取消追更，收藏与阅读位置已保留。';

  @override
  String get mangaSeriesUnfollowTitle => '取消追更此系列？';

  @override
  String mangaSeriesUnfollowBody(String title) {
    return '《$title》将从追更书架移除，已收藏的作品和本机阅读位置会保留。';
  }

  @override
  String get mangaSeriesLoginTitle => '登录后追更漫画';

  @override
  String get mangaSeriesLoginBody => '登录 Pixiv 账号后可追更系列，当前公开章节仍可继续阅读。';

  @override
  String get mangaSeriesUnavailableTitle => '这一话暂时无法打开';

  @override
  String get mangaSeriesUnavailableBody => '你可以返回目录阅读其他可访问的章节。';

  @override
  String get mangaSeriesReturnDirectory => '返回漫画目录';

  @override
  String get mangaSeriesShareUnavailable => '暂时无法分享此系列';

  @override
  String get mangaSeriesHidden => '此系列暂不可见';

  @override
  String get mangaSeriesReading => '在读';

  @override
  String get mangaSeriesCompleted => '已读';

  @override
  String get mangaSeriesStart => '开始阅读';

  @override
  String get mangaSeriesContinue => '继续阅读';

  @override
  String get mangaSeriesFirst => '从第一话阅读';

  @override
  String get mangaSeriesSeriesBadge => '系列';

  @override
  String get mangaSeriesNoCover => '暂无可用封面';

  @override
  String get mangaSeriesNoChapters => '暂无可用章节';

  @override
  String get mangaSeriesLoadFailed => '系列暂时无法加载';

  @override
  String get mangaSeriesLibraryFailed => '阅读记录暂时无法读取';

  @override
  String get mangaSeriesOpenPending => '正在检查章节';

  @override
  String get mangaSeriesPermissionRecovery => '浏览漫画推荐';

  @override
  String get novelDetailHeading => '小说';

  @override
  String get novelCaptionExpand => '展开简介';

  @override
  String get novelCaptionCollapse => '收起简介';

  @override
  String get novelAuthorOthers => '作者其他小说';

  @override
  String get novelDetailCatalog => '目录';

  @override
  String get novelDetailAll => '查看全部';

  @override
  String get novelDetailSeries => '所属系列';

  @override
  String get novelDetailNoSeries => '独立篇章';

  @override
  String get novelDetailReading => '在读';

  @override
  String get novelDetailLoadFailed => '小说详情加载失败';

  @override
  String get novelDetailLoadMessage => '作品内容暂时无法获取，请稍后重试。';

  @override
  String get novelDetailUnavailable => '这篇小说暂时无法查看';

  @override
  String get novelDetailUnavailableMessage => '作品可能已删除、设为非公开，或当前账号没有访问权限。';

  @override
  String get novelBookmarkLoginTitle => '登录后收藏小说';

  @override
  String get novelBookmarkLoginBody => '登录 Pixiv 账号后可收藏小说。当前小说的公开内容仍可继续阅读。';

  @override
  String get novelGoLogin => '去登录';

  @override
  String get novelReload => '重新加载';

  @override
  String get novelBookmarkEdit => '自定义收藏';

  @override
  String get novelBookmarkFailed => '保存失败，范围和标签已保留';

  @override
  String get novelBookmarkUncertain => '保存结果待确认，请重新读取；不会重复提交。';

  @override
  String get novelBookmarkSelected => '已选收藏标签';

  @override
  String get novelBookmarkInput => '添加标签，回车确认';

  @override
  String get novelBookmarkLimit => '最多 10 个';

  @override
  String get novelBookmarkPublicNote => '公开收藏会显示在个人主页，可随时更改';

  @override
  String get novelBookmarkPrivateNote => '私密收藏仅自己可见，可随时更改';

  @override
  String get novelBookmarkSavePublic => '收藏到公开';

  @override
  String get novelBookmarkSavePrivate => '收藏到私密';

  @override
  String get novelBookmarkSavedPublic => '已公开收藏';

  @override
  String get novelBookmarkSavedPrivate => '已私密收藏';

  @override
  String get novelBookmarkSuggestions => '作品标签';

  @override
  String get novelDetailShare => '分享';

  @override
  String get novelDetailCopy => '复制链接';

  @override
  String get novelDetailOfficial => '在浏览器打开';

  @override
  String get novelDetailActionFailed => '操作未完成，请重试';

  @override
  String get novelDetailCopied => '链接已复制';

  @override
  String get novelDetailMore => '更多';

  @override
  String get novelDetailModuleFailed => '部分内容暂时无法获取';

  @override
  String get novelDetailNoOthers => '暂无其他小说';

  @override
  String get novelDetailNoTags => '未选择标签';

  @override
  String get novelBookmarkPreferenceFailed => '收藏已确认，默认范围未保存。可重试保存偏好。';

  @override
  String get novelBookmarkVerify => '重新读取收藏状态';

  @override
  String get novelBookmarkRemove => '取消收藏';

  @override
  String favoritesUnknownResult(String count) {
    return '$count 项取消结果待核对，核对前不会再次发送取消请求。';
  }

  @override
  String get favoritesReconcile => '核对取消结果';

  @override
  String favoritesTagsScope(String visibility, String count) {
    return '$visibility收藏 · 已加载 $count 个标签';
  }

  @override
  String get favoritesSearchLoadedTags => '搜索已加载标签';

  @override
  String get favoritesNoLoadedTagMatch => '已加载标签中没有匹配项，请尝试其他关键词。';

  @override
  String get favoritesTagsSource => '标签来自 Pixiv 收藏数据，与本地合集无关。';

  @override
  String get downloadManageStorage => '存储空间';

  @override
  String get downloadManageToday => '今天';

  @override
  String get downloadManageEarlier => '更早';

  @override
  String get downloadManagePaused => '已暂停';

  @override
  String get downloadManagePauseAll => '全部暂停';

  @override
  String get downloadManageRetryAll => '全部重试';

  @override
  String get downloadManageRetryHint => '重试只补失败页，已完成的图片不会重复下载。';

  @override
  String downloadManageFileMeta(String count, String bytes) {
    return '$count 张 · $bytes';
  }

  @override
  String get downloadManageKnownBytes => '已知可释放体积';

  @override
  String downloadManageKnownOnly(String bytes) {
    return '已知 $bytes';
  }

  @override
  String get downloadManageCleanupNote =>
      '未完成文件的实际体积可能更大。只清理所选本机内容，相册或系统“文件”副本不受影响。';

  @override
  String get downloadManageQueueHint => '超出的任务会排队';

  @override
  String get downloadManageQualityHint => '原图更清晰，占用更多空间';

  @override
  String get downloadManageLocalOnly => '下载内容仅保存在本机，不会同步到 Pixiv 账号。';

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
  String get actionFeedbackBookmarkRestored => '收藏未完成，当前状态已恢复';

  @override
  String get actionFeedbackBookmarkUncertain => '收藏结果待确认，请先核对状态';

  @override
  String get actionFeedbackDownloadQueued => '已加入下载队列';

  @override
  String get actionFeedbackDownloadExisting => '已在下载列表中';

  @override
  String get actionFeedbackLocalSaveFailed => '本机保存失败，可稍后重试';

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
  String get mangaDemoReady => '本地演示 · 预设日语对白';

  @override
  String get mangaDemoDisclosure => '仅用内置样例模拟识别和翻译，不上传图片。';

  @override
  String get mangaDemoHint => '点译文可看原文，也可随时切回原图。';

  @override
  String get mangaDemoUnsupported => '演示仅支持《窗与庭院》中的内置页面。';

  @override
  String get mangaDemoContinue => '继续阅读已译页面';

  @override
  String mangaDemoTarget(String language) {
    return '$language · 演示';
  }

  @override
  String get feedbackDemoIntro => '本地演示 · 仅用示例内容，不会实际发送';

  @override
  String get feedbackDemoContact => '无需填写真实邮箱';

  @override
  String get feedbackDemoEnvironment => '仅附带模拟版本信息';

  @override
  String get feedbackDemoAttachments => '选择内置示例，最多 3 张';

  @override
  String get feedbackDemoChoose => '选择示例截图';

  @override
  String get feedbackDemoSubmit => '模拟提交';

  @override
  String get feedbackDemoSuccess => '演示提交成功';

  @override
  String get feedbackDemoThanks => '这是本地演示回执。\n反馈和附件均未发送。';

  @override
  String get feedbackDemoRejected => '模拟提交失败，填写内容已保留，请重试。';

  @override
  String get feedbackDemoRetry => '重新模拟提交';

  @override
  String get feedbackDemoSending => '正在模拟提交…';

  @override
  String get feedbackDemoCanceled => '已取消模拟提交，填写内容已保留。';

  @override
  String feedbackDemoSample(String number) {
    return '示例截图 $number';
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
  String get profileExpiredTitle => '登录已过期';

  @override
  String get profileExpiredDescription => '重新登录后查看收藏与关注';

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
  String get settingsEnabled => '后台遮罩开';

  @override
  String get settingsDisabled => '后台遮罩关';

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
  String get artworkDetailSaveLabel => '保存';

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
  String get bookmarksPageTagHint => '换个标签查看其他收藏。';

  @override
  String get favoritesMoreHint => '本页没有可显示的收藏，可以继续加载下一页。';

  @override
  String get favoritesMoreTagsHint => '本页没有标签，可以继续加载下一页。';

  @override
  String get favoritesTagsEmptyHint => '为已收藏作品添加标签后，会显示在这里。';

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
  String get authBrowserFailed => '无法完成浏览器授权，请关闭旧登录页后重试。';

  @override
  String get authCallbackInvalid => '浏览器返回的授权信息不完整或无效，请重新登录。';

  @override
  String get authCallbackStale => '授权结果与本次登录不匹配，请关闭旧登录页后重试。';

  @override
  String get authBrowserDenied => 'Pixiv 未完成网页授权，请重新登录。';

  @override
  String get authSecureConnectionFailed => '无法与 Pixiv 建立安全连接，请检查设备时间和代理设置。';

  @override
  String get authProxyFailed => '代理要求身份验证，请检查代理设置。';

  @override
  String get authRedirectBlocked => '认证请求遇到意外跳转，已停止登录。请检查网络或代理。';

  @override
  String get authClientRejected => '客户端授权配置不可用，请检查应用配置。';

  @override
  String get authRequestInvalid => '认证请求参数无效，请重新登录。';

  @override
  String get authRequestRejected => 'Pixiv 未接受本次认证请求，请稍后重新登录。';

  @override
  String get authResponseInvalid => '无法识别认证服务的响应，请检查网络或代理。';

  @override
  String get authResponseIncomplete => '认证服务返回的登录信息不完整或格式异常。';

  @override
  String get authAccountInvalid => '无法确认认证结果中的账号，请重新登录。';

  @override
  String get authResponseConflict => '认证服务返回的登录信息相互矛盾，已停止登录。';

  @override
  String get authConnectTimeout => '连接 Pixiv 认证服务超时，请检查设备网络或代理后重试。';

  @override
  String get authSendTimeout => '发送认证请求超时，请检查设备网络后重试。';

  @override
  String get authReceiveTimeout => '等待 Pixiv 认证服务响应超时，请稍后重试。';

  @override
  String get authServerTimeout => '认证服务返回请求超时（HTTP 408），请稍后重试。';

  @override
  String get authResultExpired => '认证结果已过期，请检查设备时间后重试。';

  @override
  String get connectionDiagnosticsTitle => '检查连接';

  @override
  String get connectionDiagnosticsStandard => '连接方式为应用默认设置。';

  @override
  String get connectionDiagnosticsUsingProxy => '已启用模拟器电脑代理。';

  @override
  String get connectionDiagnosticsInvalidProxy =>
      '模拟器代理端口无效。请填写 1 到 65535 之间的 HTTP 或混合端口，或移除该参数后重新运行。';

  @override
  String get connectionDiagnosticsDescription =>
      '仅匿名检查三个主机。收到 HTTP 响应（包括 4xx）说明有应答，登录和内容访问仍需单独验证。';

  @override
  String get connectionDiagnosticsOAuth => '登录认证';

  @override
  String get connectionDiagnosticsApi => '作品接口';

  @override
  String get connectionDiagnosticsImages => '官方图片';

  @override
  String get connectionDiagnosticsRetry => '重新检查';

  @override
  String connectionDiagnosticsResponded(int status, int elapsed) {
    return '有响应 · HTTP $status · $elapsed 毫秒';
  }

  @override
  String connectionDiagnosticsServerUnavailable(int status) {
    return '服务异常 · HTTP $status';
  }

  @override
  String get connectionDiagnosticsProxyAuthentication => '代理要求身份验证（HTTP 407）';

  @override
  String get connectionDiagnosticsTimeout => '检查超时，请检查网络或代理';

  @override
  String get connectionDiagnosticsNetworkFailure => '连接失败，请检查网络或代理';

  @override
  String get connectionDiagnosticsCertificateFailure => '安全连接失败，请检查证书或设备时间';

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
  String get artworkContentMenuChild4 => '举报作品';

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
  String downloadFailureHeading(String title, int count) {
    return '$title · $count 张失败页面';
  }

  @override
  String downloadFailureMorePages(String count) {
    return '还有 $count 页失败 · 查看全部';
  }

  @override
  String get downloadFailureCollapseMorePages => '收起多余失败页';

  @override
  String get downloadFailurePossibleCauses => '可能的原因';

  @override
  String downloadFailurePossibleCause(String cause) {
    return '可能与“$cause”有关';
  }

  @override
  String get downloadFailureDetailsCollapse => '收起失败详情';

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
  String get settingsGroupAccountPrivacy => '账号与隐私';

  @override
  String get settingsGroupBrowsingContent => '浏览与内容';

  @override
  String get settingsGroupApplication => '应用';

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
  String get browseRestrictedEmptyTitle => '暂无匹配的动态';

  @override
  String get browseRestrictedEmpty => '已加载内容中没有可展示的 R18 作品';

  @override
  String get browseFollowingEmpty => '暂无关注动态';

  @override
  String get browseFollowingEmptyHint => '你关注的作者发布的新作会显示在这里';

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
  String get latestFilterNote => '时间、AI 和多图仅筛选已加载作品，缺失信息不匹配对应条件。';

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
  String get rankingThisWeek => '本周';

  @override
  String get rankingWeekLimit => '仅可选择本周及之前的周';

  @override
  String get rankingMonthLimit => '仅可选择本月及之前的月份';

  @override
  String get rankingChooseWeek => '选择周';

  @override
  String get rankingUseCalendar => '返回日历';

  @override
  String get rankingEnterDate => '输入日期';

  @override
  String get rankingCalendarNote => '仅可选择今天及之前的日期';

  @override
  String rankingWeekNote(String date) {
    return '按周浏览日历，查询日期：$date。日历周不代表榜单的统计周期。';
  }

  @override
  String rankingWeekQuery(String range, String date) {
    return '$range，查询日期 $date';
  }

  @override
  String get rankingDataSource => '数据来自 Pixiv';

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
  String get rankingFilterCategoryHint => '部分组合受限';

  @override
  String get rankingFilterUpdate => '排行榜每天 12:00 更新（JST）';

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
  String get rankingNovels => '小说';

  @override
  String get rankingFilterNovelDateMinimum => '小说榜日期不能早于 2007-01-01';

  @override
  String get rankingFilterUnsupported =>
      '此组合暂不支持。小说仅支持综合日／周／月榜及新人周榜；插画男性向／女性向仅支持日榜，原创／新人仅支持周榜；漫画仅支持综合日榜。';

  @override
  String get rankingFilterNote => 'AI 开关仅筛选已加载作品，仍遵循内容偏好；榜单更新以实际返回为准。';

  @override
  String get rankingNovelSeparate => '小说榜使用独立查询与分页。';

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
  String get searchNextTags => '换一批';

  @override
  String get searchPopular => '热门作品';

  @override
  String searchResultsFor(String word) {
    return '「$word」的相关作品';
  }

  @override
  String get searchResultTags => '结果中的标签';

  @override
  String get searchMatchingArtists => '同词匹配用户';

  @override
  String get searchRelatedArtists => '相关画师';

  @override
  String get searchAllArtists => '查看全部';

  @override
  String get searchLocalNotice => '作品类型、仅 AI 和收藏数仅筛选已加载作品；未加载的匹配项可继续加载。';

  @override
  String get searchBookmarkUnknown => '设置收藏数范围时，不显示收藏数未知的作品。';

  @override
  String get searchPopularMemberHint => '热门为会员功能';

  @override
  String get searchPremiumNote => '热门排序与部分筛选需要 Pixiv Premium';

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
  String get searchPeriodMonth => '近 1 月';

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
  String get searchPopularEmpty => '暂无热门作品';

  @override
  String get searchLocalSummary => '本地筛选已开启';

  @override
  String get searchFailedTags => '标签加载失败';

  @override
  String get searchFailedPopular => '热门作品加载失败';

  @override
  String get searchUsers => '用户';

  @override
  String get searchCountUnit => '件';

  @override
  String get searchSortUnavailable => '暂不可用';

  @override
  String get searchSortCombined => '综合';

  @override
  String get searchAdjustFilters => '调整筛选';

  @override
  String get searchDemoOrderNote => '综合和热门仅对已加载的演示作品排序。';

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
  String get tagShareHint => '系统分享 / 复制标签链接';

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
  String get tagShareUnavailable => '系统分享不可用，可长按更多菜单中的「分享标签」复制链接';

  @override
  String get tagCopied => '已复制标签链接';

  @override
  String get tagOpenFailed => '无法打开标签页，可长按更多菜单中的「分享标签」复制链接';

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
  String get commentOnlyRepliesHint => '隐藏没有回复的评论';

  @override
  String get commentExpandReplies => '自动展开回复';

  @override
  String get commentExpandRepliesHint => '打开评论区时展开嵌套回复';

  @override
  String get commentTranslate => '自动翻译外语评论';

  @override
  String get commentTranslateLocal => '仅影响本机显示';

  @override
  String get commentTranslateUnavailable => '翻译暂未接入';

  @override
  String get commentAll => '全部';

  @override
  String get commentAuthorFilter => '作者评论';

  @override
  String get commentAuthorThreads => '作者回复';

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
  String commentHideAuthor(String name) {
    return '屏蔽 @$name';
  }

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
  String get commentEmptyError => '请输入评论内容或选择贴图';

  @override
  String get commentEmptyReplyError => '请输入回复内容或选择贴图';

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
  String get artworkCommentsUnavailable => '暂无可显示的评论';

  @override
  String get artworkCommentsEmptyHint => '来分享你对这件作品的想法吧。';

  @override
  String get artworkReplyFailure => '回复暂时加载失败';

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
  String get contentLocalBadge => '本地';

  @override
  String get contentMutedBadge => '已屏蔽';

  @override
  String get contentLocalTitle => '已本地屏蔽内容';

  @override
  String get contentMutedTitle => '已屏蔽作品';

  @override
  String get contentLocalNote => '仅存于本机 · 可随时显示';

  @override
  String get contentMutedNote => '官方屏蔽 · 列表不显示';

  @override
  String get contentMuteBannerTitle => '已屏蔽此用户';

  @override
  String get contentMuteBannerNote => '作品会从搜索、排行等列表隐藏';

  @override
  String get contentMuteSaving => '正在核对解除结果';

  @override
  String get contentMuteRemove => '解除';

  @override
  String get blockingSearchHintFooter => '找不到？试试完整昵称或账号；数量仅指已加载结果。';

  @override
  String get downloadEmptyTitle => '还没有下载任务';

  @override
  String get downloadEmptyBody => '在作品详情页选择下载，就能离线查看插画、漫画与动图。';

  @override
  String get downloadEmptyDiscover => '去发现作品';

  @override
  String get downloadExportTitle => '允许保存到相册？';

  @override
  String downloadExportBody(String count) {
    return '将已下载的 $count 项任务复制到系统相册，不会重新下载。Pixivo 内的离线文件仍保留，也不会读取、修改或删除你的其他照片。';
  }

  @override
  String get downloadExportPermissionNote =>
      '继续后系统可能请求“添加照片”权限。下载到 Pixivo 私有目录不需要相册授权。';

  @override
  String get downloadExportPermissionDenied => '未获得相册权限。请在系统设置中允许添加照片后重试。';

  @override
  String downloadSelectionSummary(String count, String size) {
    return '$count 项任务 · 已知 $size';
  }

  @override
  String get downloadDeleteNote =>
      '只移除 Pixivo 私有下载文件与任务记录，不取消 Pixiv 收藏。删除后需重新下载才能离线查看。';

  @override
  String get downloadMissingTitle => '无法打开下载';

  @override
  String downloadMissingBody(String title) {
    return '《$title》的部分或全部离线文件已不在 Pixivo 下载目录，可能被清理或移动。Pixivo 不会寻找外部位置，也不会删除相册副本。';
  }

  @override
  String get downloadMissingNote => '移除记录只清理下载列表，不会删除任何外部文件。';

  @override
  String downloadMissingPartial(String count) {
    return '仍有 $count 页可打开。重新下载只补缺失／失败页，已有文件保留；部分文件仍在时不提供仅移除记录。';
  }

  @override
  String get downloadMissingRemove => '移除记录';

  @override
  String get downloadMissingRetry => '重新下载';

  @override
  String get downloadMissingOpen => '打开已有页';

  @override
  String get downloadOptionsTitle => '下载作品';

  @override
  String downloadOptionsPageCount(String count) {
    return '$count 页';
  }

  @override
  String get historyCountUnavailable => '记录数量暂不可用';

  @override
  String get tagsSync => '标签与 Pixiv 账号同步';

  @override
  String get tagsSave => '保存';

  @override
  String get tagsSeparate => '公开与私密收藏的标签分别统计';

  @override
  String get tagsServerOrder => '按接口顺序';

  @override
  String get tagsAddTooltip => '添加收藏标签';

  @override
  String get tagsCountUnknown => '标签数量暂不可用';

  @override
  String tagsRowCount(int count, String scope) {
    return '$count 件 · $scope';
  }

  @override
  String get tagsMenuHint => '长按查看标签操作';

  @override
  String get tagsGlobalUnavailable => '全局重命名和删除尚未接入。可打开单件作品的收藏设置调整标签；现有收藏会保留。';

  @override
  String get tagsRename => '重命名标签';

  @override
  String get tagsDelete => '删除标签';

  @override
  String get tagsPick => '选择作品';

  @override
  String tagsDuplicateBody(String name, String scope, int count) {
    return '「$name」已在$scope收藏中。继续会把所选 $count 个作品加入该标签，不会创建重复标签。';
  }

  @override
  String get tagsJoinExisting => '加入已有标签';

  @override
  String get tagsLimitTitle => '作品标签已满';

  @override
  String tagsLimitBody(int count) {
    return '所选作品中有 $count 个已有 10 个收藏标签。请先移除一个标签，或取消勾选这些作品。';
  }

  @override
  String get tagsUnselectFull => '取消勾选已满作品';

  @override
  String tagsAfterUnselect(int count) {
    return '取消勾选后，仍可为其余 $count 个作品添加。';
  }

  @override
  String get tagsPreflightFailed => '部分作品详情暂不可读取或收藏范围已变化。已保留选择，请重试检查。';

  @override
  String get tagsUnknown => '写入结果尚未确认，请先核对，避免重复添加。';

  @override
  String get tagsReconcile => '核对未确认结果';

  @override
  String get tagsScopeChanged => '账号或收藏来源已变化，请返回重新打开。';

  @override
  String tagsDetailLoaded(int count, String scope) {
    return '已加载 $count 件 · $scope';
  }

  @override
  String get tagsNameHint => '输入标签名称';

  @override
  String get tagsAdding => '正在检查或保存标签';

  @override
  String get tagsHiddenWork => '已隐藏的作品';

  @override
  String get historyResume => '继续上次浏览';

  @override
  String get historyContinue => '继续';

  @override
  String historyCount(int count) {
    return '共 $count 个作品';
  }

  @override
  String get historyRangeTitle => '浏览时间范围';

  @override
  String get historyRangeToday => '今天';

  @override
  String get historyRangeWeek => '最近7天';

  @override
  String get historyRangeMonth => '最近30天';

  @override
  String get historyRangeAll => '全部时间';

  @override
  String get historyYesterday => '昨天';

  @override
  String get historyEarlier => '更早';

  @override
  String get historyLocalNotice => '历史记录仅保存在本机，可在设置中关闭';

  @override
  String get historyRangeEmpty => '此时间范围内没有浏览记录';

  @override
  String get historyRangeEmptyHint => '可以切换到其他时间范围查看。';

  @override
  String get historyHidden => '内容已隐藏';

  @override
  String get historyClearAll => '清空全部浏览历史';

  @override
  String historyRemoveFailed(int count) {
    return '$count 条记录删除失败，已保留选择，可重试。';
  }

  @override
  String get historySelectHint => '选择记录';

  @override
  String historyTimeLabel(String time) {
    return '浏览于 $time';
  }

  @override
  String get downloadOptionsUnknownSize => '大小下载后确定';

  @override
  String downloadOptionsCountAction(String count) {
    return '下载 $count 页';
  }

  @override
  String downloadOptionsRangeHint(String count) {
    return '页码范围 · 1–$count';
  }

  @override
  String get readerDirectory => '目录';

  @override
  String get readerDocument => '本文目录';

  @override
  String get readerSeries => '系列篇章';

  @override
  String readerSourceItems(int count) {
    return '$count 个本文目录项';
  }

  @override
  String get readerCurrentItem => '定位到当前目录项';

  @override
  String get readerForward => '正序';

  @override
  String get readerReverse => '倒序';

  @override
  String get readerProgress => '阅读进度';

  @override
  String readerDocumentProgress(int percent) {
    return '本文进度 · $percent%';
  }

  @override
  String get readerProgressHint => '按原文位置跳转；关闭面板不会提交未确认的输入。';

  @override
  String get readerJumpLabel => '跳转到本文目录项';

  @override
  String readerJumpHint(int count) {
    return '可输入 1–$count';
  }

  @override
  String readerJumpError(int count) {
    return '请输入 1–$count 范围内的目录序号';
  }

  @override
  String get readerJump => '跳转';

  @override
  String get readerReturn => '返回阅读';

  @override
  String get readerInstant => '设置即时生效';

  @override
  String get readerBackground => '背景';

  @override
  String get readerGray => '浅灰';

  @override
  String get readerDark => '深色';

  @override
  String get readerLineHeight => '行距';

  @override
  String get readerCompact => '紧凑';

  @override
  String get readerStandard => '标准';

  @override
  String get readerLoose => '宽松';

  @override
  String get readerReset => '恢复默认';

  @override
  String readerFontMore(int size) {
    return '更多字号 · $size';
  }

  @override
  String get readerPreferencesUnsaved => '阅读设置尚未保存';

  @override
  String get readerPreferencesRetry => '重试保存设置';

  @override
  String get readerProgressUnsaved => '阅读位置尚未保存';

  @override
  String get readerProgressRetry => '重试保存位置';

  @override
  String get readerSaved => '阅读进度已保存在本机。';

  @override
  String get readerSaving => '正在保存阅读进度…';

  @override
  String get readerEnd => '已到本文末尾';

  @override
  String get readerComplete => '标记本文已读完';

  @override
  String get readerCompleted => '本文已标记读完';

  @override
  String get readerNext => '阅读下一篇';

  @override
  String get readerNoNext => '暂无可访问的下一篇';

  @override
  String get readerLatest => '已读到最新一篇';

  @override
  String readerLatestHint(String title) {
    return '$title\n后续更新可从追更书架继续阅读。';
  }

  @override
  String get readerLatestCheck => '核对系列最新篇章';

  @override
  String get readerWatchSeparate => '收藏当前小说与追更整个系列分别管理。';

  @override
  String get readerWatched => '已加入追更';

  @override
  String get readerBackSeries => '返回系列';

  @override
  String get readerBodyFailed => '正文暂时无法加载';

  @override
  String readerBodyFailureHint(String title) {
    return '$title\n已有阅读位置仍然保留。';
  }

  @override
  String get readerReload => '重新加载本文';

  @override
  String get readerBackDetail => '返回小说详情';

  @override
  String readerSourceLabel(int index) {
    return '目录项 $index';
  }

  @override
  String get readerPreviousPart => '上一段';

  @override
  String get readerNextPart => '下一段';

  @override
  String get readerSettings => '字号';

  @override
  String get readerScopeChanged => '阅读来源已变化，请重新打开。';

  @override
  String readerLoadedSeries(int count) {
    return '已加载 $count 篇；排序仅作用于已加载列表。';
  }

  @override
  String get readerCurrent => '当前阅读';

  @override
  String get readerContinue => '继续阅读';

  @override
  String get readerPreview => '阅读预览';

  @override
  String get readerClose => '关闭面板';

  @override
  String get readerShowControls => '显示阅读工具栏';

  @override
  String get readerHideControls => '收起阅读工具栏';

  @override
  String readerProgressPosition(int index, int count, int percent) {
    return '目录项 $index / $count · $percent%';
  }

  @override
  String get readerUnknownLatest => '未确认最新篇章，可前往系列查看。';

  @override
  String get ugoiraSpeedTitle => '播放速度';

  @override
  String get ugoiraSpeedHint => '仅影响预览，不改变导出文件';

  @override
  String get ugoiraCurrentSpeed => '当前速度';

  @override
  String get ugoiraPreviousFrame => '上一帧';

  @override
  String get ugoiraNextFrame => '下一帧';

  @override
  String get ugoiraLoop => '循环播放';

  @override
  String get ugoiraOnce => '单次播放';

  @override
  String get ugoiraPausedHint => '已暂停 · 点击画面或播放按钮继续。';

  @override
  String get ugoiraExportTitle => '导出动图';

  @override
  String get ugoiraExportDestination => 'GIF · 保存到本机下载';

  @override
  String get ugoiraFormatTitle => '文件格式';

  @override
  String get ugoiraExportFormat => '导出格式';

  @override
  String ugoiraFrameInfo(String current, String total, String delay) {
    return '帧 $current / $total · 延迟 ${delay}ms';
  }

  @override
  String ugoiraFrameCount(String total) {
    return '$total 帧';
  }

  @override
  String get ugoiraDimensionTitle => '画面尺寸';

  @override
  String get ugoiraDimensionHint => '最长边 1024 px · 保持原比例，不放大';

  @override
  String ugoiraExportDuration(String frames, String seconds) {
    return '$frames 帧 · $seconds 秒 · 按原始帧间隔';
  }

  @override
  String get ugoiraDurationTitle => '动画时长';

  @override
  String get ugoiraTimingHint => '256 色 · 原帧时序，按 10 ms 精度编码';

  @override
  String get ugoiraForegroundHint => '保持前台；离开或切至后台会取消本次导出。';

  @override
  String get ugoiraStartExport => '开始导出 GIF';

  @override
  String get ugoiraExportingTitle => '正在导出';

  @override
  String get ugoiraExportSpecification => 'GIF · 最长边 1024 px';

  @override
  String get ugoiraExportPreparing => '正在准备导出';

  @override
  String ugoiraExportFrameProgress(String completed, String total) {
    return '正在处理第 $completed / $total 帧';
  }

  @override
  String ugoiraExportProcessed(String completed) {
    return '已处理 $completed 帧';
  }

  @override
  String ugoiraExportCompletedMetadata(String frames, String size) {
    return 'GIF · $frames 帧 · $size';
  }

  @override
  String get ugoiraCachedFramesPlayable => '已缓存的帧仍可播放。';

  @override
  String get ugoiraKeepOpen => '导出期间请保持应用开启';

  @override
  String get ugoiraAfterExportHint => '完成后进入本机下载，可再保存到相册。';

  @override
  String get ugoiraExportComplete => '导出完成';

  @override
  String get ugoiraExportFailed => '导出未完成';

  @override
  String get ugoiraCacheRetained => 'GIF · 已保留动图缓存';

  @override
  String get ugoiraFileRetained => '已保存到本机下载，离线也可打开。';

  @override
  String get ugoiraAlbumCompatibility => '相册是否支持动画播放，取决于系统和目标应用。';

  @override
  String get ugoiraShareFile => '分享文件';

  @override
  String get ugoiraRetryExport => '重新导出';

  @override
  String get ugoiraBackPlayer => '返回播放器';

  @override
  String get ugoiraCancelTitle => '取消本次导出？';

  @override
  String get ugoiraCancelMessage => '正在生成的文件会被丢弃，已缓存的动图仍可继续播放。';

  @override
  String get ugoiraCancelExport => '取消导出';

  @override
  String get ugoiraContinueExport => '继续导出';

  @override
  String get ugoiraAlbumDenied => '无法添加到相册';

  @override
  String get ugoiraContentStatus => '内容状态';

  @override
  String get ugoiraAlbumDeniedHint => '系统已拒绝所需权限时，可前往设置允许添加照片。已导出的文件仍保存在本机下载。';

  @override
  String get ugoiraOpenSettings => '打开系统设置';

  @override
  String get ugoiraPermissionHint => '文件仍保存在本机，也可以通过系统分享。';

  @override
  String get ugoiraSettingsFailed => '未能打开系统设置，请在设备设置中查找 Pixivo。';

  @override
  String get ugoiraShareFailed => '未能分享文件，请重试或前往下载管理查看文件。';

  @override
  String get ugoiraShareDone => '文件已交给系统分享';

  @override
  String get ugoiraLoadFailed => '动图暂时无法播放';

  @override
  String get ugoiraLoadingHint => '正在准备动图，完成后即可播放。';

  @override
  String get ugoiraCaching => '正在缓存动图';

  @override
  String ugoiraLoadingFrames(int count) {
    return '$count 帧 · 缓存完成后可播放';
  }

  @override
  String get ugoiraLoadingNetworkFailed => '缓存未完成，请检查网络后重试。';

  @override
  String get ugoiraReload => '重新加载';

  @override
  String get ugoiraControlsHint => '预览设置仅保留在本次播放中';

  @override
  String get ugoiraOutputUnknown => '文件大小待确认';

  @override
  String get mangaSettings => '阅读设置';

  @override
  String get mangaWideSettingsImmediate => '宽屏 · 设置即时生效';

  @override
  String get mangaRereadShort => '重新阅读';

  @override
  String get mangaSettingsImmediate => '设置即时生效';

  @override
  String get mangaReadingMode => '阅读方式';

  @override
  String get mangaRightToLeft => '右向左';

  @override
  String get mangaLeftToRight => '左向右';

  @override
  String get mangaContinuous => '连续滚动';

  @override
  String get mangaImageFit => '图片适配';

  @override
  String get mangaFitScreen => '适合屏幕';

  @override
  String get mangaFitWidth => '适合宽度';

  @override
  String get mangaShowPage => '沉浸时显示页码';

  @override
  String get mangaShowPageHint => '显示在屏幕底部，避免遮挡正文';

  @override
  String get mangaRemember => '记住阅读位置';

  @override
  String get mangaRememberHint => '下次打开时继续阅读';

  @override
  String get mangaDoublePage => '双页显示';

  @override
  String get mangaDoubleHint => '宽屏并排显示，保持完整比例';

  @override
  String get mangaFitHint => '横屏或较宽屏幕可使用双页阅读。\n适合屏幕会完整显示图片，长页可切换适合宽度。';

  @override
  String get mangaSettingsFailed => '设置未保存，请重试刚才的选择';

  @override
  String mangaCurrentPage(String counter) {
    return '当前 $counter 页';
  }

  @override
  String get mangaTargetPage => '目标页码';

  @override
  String get mangaClearPage => '清除页码';

  @override
  String mangaPageRange(String count) {
    return '可输入 1–$count，跳转后继续阅读';
  }

  @override
  String mangaAvailablePageRange(String count) {
    return '可输入 1–$count（已知页码），总页数未知';
  }

  @override
  String mangaJumpToPage(String page) {
    return '跳转到第 $page 页';
  }

  @override
  String mangaInvalidPage(String count) {
    return '请输入 1–$count 范围内的页码';
  }

  @override
  String get mangaPageOverview => '页览';

  @override
  String mangaOverviewAllPages(String count) {
    return '上下滑动查看全部 $count 页';
  }

  @override
  String get mangaOverviewAvailablePages => '上下滑动查看已加载页，完整页数未知';

  @override
  String mangaOverviewHint(String counter) {
    return '当前 $counter 页 · 点选后继续阅读';
  }

  @override
  String mangaCurrentThumbnail(String page) {
    return '$page · 当前页';
  }

  @override
  String mangaPageLoading(String page) {
    return '第 $page 页加载中';
  }

  @override
  String mangaPageFailed(String page) {
    return '第 $page 页图片未加载';
  }

  @override
  String get mangaKeepReading => '可继续翻页阅读其他页面';

  @override
  String get mangaRetryPage => '重试本页';

  @override
  String get mangaToggleControls => '显示或隐藏阅读控制栏';

  @override
  String get mangaProgressFailed => '阅读位置未保存 · 点击重试';

  @override
  String get mangaContinuousSingle => '连续滚动时保持单页';

  @override
  String get mangaSpreadFitHint => '双页使用适合屏幕；关闭双页后可选适合宽度。';

  @override
  String get mangaUnknownTotal => '未知';

  @override
  String mangaChapterSummary(String title, String count) {
    return '$title · 共 $count 话';
  }

  @override
  String get mangaChapterOldest => '正序 · 最早在前';

  @override
  String get mangaChapterNewest => '倒序 · 最新在前';

  @override
  String get mangaLocateCurrent => '定位当前话';

  @override
  String get mangaChapterOpenFailed => '章节暂不可用或阅读位置未保存，请重试；当前位置已保留。';

  @override
  String mangaChaptersLoaded(String count, String total) {
    return '已显示 $count / $total 话';
  }

  @override
  String mangaChapterPages(String count) {
    return '$count 页';
  }

  @override
  String mangaChapterProgress(String page, String total) {
    return '阅读至 $page / $total 页';
  }

  @override
  String get mangaChapterRead => '已读完';

  @override
  String get mangaChapterUnread => '未读';

  @override
  String get mangaChapterUnavailable => '章节暂不可用，当前阅读位置已保留';

  @override
  String get mangaChapterComplete => '本话已读完';

  @override
  String mangaChapterCompleteInfo(String count, String status) {
    return '$count / $count 页 · $status';
  }

  @override
  String get mangaChapterLatest => '已读到最新一话';

  @override
  String get mangaNextChapterLabel => '下一话';

  @override
  String get mangaStandalone => '独立作品，没有章节目录';

  @override
  String get mangaChapterLatestHint => '可以回到章节目录，或重新阅读本话。';

  @override
  String get mangaChapterUnconfirmed => '尚未确认后续章节，可查看目录或继续加载。';

  @override
  String get mangaContinueNext => '继续阅读下一话';

  @override
  String get mangaReread => '重新阅读本话';

  @override
  String get mangaReturnChapters => '返回章节目录';

  @override
  String get mangaNextSpread => '下一组';

  @override
  String get mangaPreviousSpread => '上一组';

  @override
  String mangaSpreadSubtitle(String title, String direction) {
    return '$title · 双页 · $direction';
  }

  @override
  String get mangaChapterDirectory => '章节目录';

  @override
  String get mangaKeepScrolling => '可继续滑动阅读其他页面';

  @override
  String get mangaAiConnect => '先连接翻译服务';

  @override
  String get mangaAiConnectNote => '翻译前，需要先在设置中连接你的 AI 翻译服务。';

  @override
  String mangaAiReturn(String position) {
    return '配置完成后回到$position。';
  }

  @override
  String get mangaAiGoSettings => '前往设置';

  @override
  String get mangaAiReadOriginal => '继续阅读原图';

  @override
  String get mangaAiServiceReady => '翻译服务已配置';

  @override
  String get mangaAiServicePending => '翻译服务尚未启用';

  @override
  String get mangaAiConfigFailed => '翻译配置读取失败，请重试。';

  @override
  String get mangaAiReload => '重新读取配置';

  @override
  String get mangaAiSource => '原文语言';

  @override
  String get mangaAiTarget => '译为';

  @override
  String get mangaAiAutomatic => '自动识别';

  @override
  String get mangaAiSimplified => '简体中文';

  @override
  String get mangaAiTraditional => '繁體中文';

  @override
  String get mangaAiKorean => '韩语';

  @override
  String get mangaAiLanguageSubtitle => '选择本次翻译使用的语言';

  @override
  String mangaAiSourceValue(String language) {
    return '原文语言：$language';
  }

  @override
  String get mangaAiRange => '翻译范围';

  @override
  String mangaAiCurrent(String page) {
    return '当前页 · $page';
  }

  @override
  String mangaAiSpread(String first, String last) {
    return '当前双页 · $first–$last';
  }

  @override
  String mangaAiChapter(String count) {
    return '本话 · $count 页';
  }

  @override
  String get mangaAiRangeNote => '仅处理所选页面；翻页后不会自动开始新的翻译。';

  @override
  String get mangaAiStartPage => '开始翻译本页';

  @override
  String get mangaAiStartSpread => '开始翻译当前双页';

  @override
  String get mangaAiStartChapter => '开始翻译本话';

  @override
  String get mangaAiMissingPages => '页数或图片元数据尚不完整，暂不能翻译整话。';

  @override
  String get mangaAiDisclosure => '识别文字将发送给当前翻译服务；原始漫画保持不变。';

  @override
  String get mangaAiRenderingPending => '译图展示尚未接入，当前继续阅读原图。';

  @override
  String mangaAiPosition(String chapter, String page) {
    return '$chapter · 第 $page 页';
  }

  @override
  String mangaAiPagePosition(String page) {
    return '第 $page 页';
  }

  @override
  String mangaAiRunning(String done, String count) {
    return '翻译中 · $done / $count 页';
  }

  @override
  String mangaAiProcessing(String page) {
    return '正在处理第 $page 页，可继续阅读';
  }

  @override
  String get mangaAiCancel => '取消';

  @override
  String get mangaAiResult => '查看翻译结果';

  @override
  String get mangaAiFinished => '翻译任务已结束';

  @override
  String get mangaAiFailedTitle => '本页翻译未完成';

  @override
  String get mangaAiPartialTitle => '本话翻译部分完成';

  @override
  String get mangaAiCompleteTitle => '翻译处理已完成';

  @override
  String get mangaAiCancelledTitle => '剩余翻译已取消';

  @override
  String get mangaAiFailureNote => '翻译请求未完成，请稍后重试。\n原图仍可正常阅读。';

  @override
  String get mangaAiTimeoutNote => '本页处理超时，请稍后重试。\n原图仍可正常阅读。';

  @override
  String get mangaAiInvalidResultNote => '翻译结果与页面不匹配，原图已保留。';

  @override
  String mangaAiRetryNote(String page) {
    return '只重试第 $page 页，已完成的译文会保留。';
  }

  @override
  String get mangaAiRetryPage => '重试本页翻译';

  @override
  String mangaAiRetryFailed(String count) {
    return '重试失败的 $count 页';
  }

  @override
  String mangaAiTranslatedCount(String count) {
    return '$count 页已翻译';
  }

  @override
  String mangaAiOtherCount(String empty, String failed) {
    return '$empty 页未识别到文字 · $failed 页翻译失败';
  }

  @override
  String mangaAiCancelledCount(String count) {
    return '$count 页尚未完成';
  }

  @override
  String get mangaAiViewOriginal => '查看原图';

  @override
  String get mangaAiPreserve => '已完成的译文会保留；未识别到文字的页面继续显示原图。';

  @override
  String get mangaAiNoTextTitle => '未识别到可翻译文字';

  @override
  String mangaAiNoTextPosition(String page) {
    return '第 $page 页 · 原图已保留';
  }

  @override
  String get mangaAiNoTextNote => '可能是无对白画面，也可能文字不够清晰。\n可检查原图后重新识别。';

  @override
  String get mangaAiRecognize => '重新识别本页';

  @override
  String mangaAiResume(String count) {
    return '继续未完成的 $count 页';
  }

  @override
  String get mangaAiNew => '新建翻译';

  @override
  String mangaAiTotal(String count) {
    return '共 $count 页';
  }

  @override
  String get mangaTextCompare => '文字对照';

  @override
  String get mangaTextView => '查看';

  @override
  String get mangaTextOriginalCompare => '原文对照';

  @override
  String get mangaTextLayout => '文字排版';

  @override
  String get mangaTextOriginal => '原图';

  @override
  String get mangaTextTranslated => '译图';

  @override
  String get mangaTextReturn => '返回译图';

  @override
  String get mangaTextRetry => '重译此处';

  @override
  String get mangaTextAdjust => '调整排版';

  @override
  String get mangaTextKeep => '保留原文';

  @override
  String get mangaTextOriginalLabel => '原文';

  @override
  String get mangaTextTranslatedLabel => 'AI 译文';

  @override
  String get mangaTextDetected => '识别原文';

  @override
  String get mangaTextListHint => '点选下方文字查看原文，\n也可以直接点按漫画中的译文或编号。';

  @override
  String get mangaTextRetained => '已保留漫画中的原文';

  @override
  String get mangaTextUnsafe => '此处文字无法安全覆盖背景，已保留原图。译文在对照中完整阅读。';

  @override
  String get mangaTextTooSmall => '译文无法以可读字号放入原区域，请在对照中查看全文。';

  @override
  String get mangaTextCompareOverflowHint => '译文超过原文字区域的容量。\n为保持可读性，请在此查看完整译文。';

  @override
  String get mangaTextOutsideCompareHint => '此处文字与背景相连，已保留原图。\n译文在对照中阅读，不覆盖画面。';

  @override
  String get mangaTextUnsupported => '当前语言或字形尚未验证竖排，保留原文或上次可读排版。';

  @override
  String get mangaTextRetryUnavailable => '当前翻译服务尚不支持单处重译。';

  @override
  String get mangaTextRetryFailed => '此处重译未完成，原译文已保留，可重试。';

  @override
  String get mangaTextRetrying => '正在重译此处，原译文仍可阅读。';

  @override
  String get mangaTextAutomatic => '自动';

  @override
  String get mangaTextHorizontal => '横排';

  @override
  String get mangaTextVertical => '竖排';

  @override
  String get mangaTextRtlColumns => '列从右到左';

  @override
  String get mangaTextLtrColumns => '列从左到右';

  @override
  String get mangaTextHorizontalHint => '字从左到右 · 行从上到下';

  @override
  String get mangaTextDirectionHint => '只调整文字区域，不改变翻页方向。';

  @override
  String get mangaTextPreviewHint => '字号在可读范围内自适应\n放不下时查看完整译文';

  @override
  String get mangaTextScope => '应用范围';

  @override
  String get mangaTextRegionScope => '此处文字';

  @override
  String get mangaTextPageScope => '当前页';

  @override
  String get mangaTextChapterScope => '本话已译';

  @override
  String get mangaTextApplyRegion => '应用到此处';

  @override
  String get mangaTextApplyPage => '应用到当前页';

  @override
  String get mangaTextApplyChapter => '应用到本话已译页面';

  @override
  String get mangaTextReset => '恢复自动';

  @override
  String get mangaTextUndo => '撤销';

  @override
  String get mangaTextNoPage => '本页暂无译文，继续显示原图。';

  @override
  String get mangaTextPrevious => '上一处';

  @override
  String get mangaTextNext => '下一处';

  @override
  String get mangaTextDialogue => '对白';

  @override
  String get mangaTextNarration => '旁白';

  @override
  String get mangaTextOffscreen => '画外音';

  @override
  String get mangaTextSign => '标识';

  @override
  String get mangaTextSoundEffect => '拟声词';

  @override
  String get mangaTextUnknown => '文字';

  @override
  String get mangaTextInBubble => '气泡内';

  @override
  String get mangaTextOutside => '气泡外';

  @override
  String mangaTextPosition(String page, String region, String kind) {
    return '第 $page 页 · 第 $region 处文字 · $kind';
  }

  @override
  String mangaTextListPosition(String page, String count) {
    return '第 $page 页 · $count 处文字';
  }

  @override
  String mangaTextPreviewPosition(String region) {
    return '第 $region 处文字预览';
  }

  @override
  String mangaTextApplied(String applied, String skipped) {
    return '已更新 $applied 处排版，$skipped 处保留原样';
  }

  @override
  String get spotDetailWorks => '本期作品';

  @override
  String get spotDetailWorksAction => '作品';

  @override
  String get spotDetailTitle => '特辑内容';

  @override
  String get spotDetailCategory => '特辑';

  @override
  String get spotDetailBrowser => '浏览器阅读';

  @override
  String get spotDetailOpening => '正在打开';

  @override
  String get spotDetailOpened => '已在浏览器打开，返回后继续浏览';

  @override
  String get spotDetailOpenFailed => '暂时无法打开原文';

  @override
  String get spotDetailOnlineBody => '正文与更多作品将在 Pixivision 网页中打开。';

  @override
  String get spotDetailWorksUnknown => '本期作品清单暂不可用，请在原文中查看。';

  @override
  String spotDetailKnownWorks(String count) {
    return '已提供 $count 件作品';
  }

  @override
  String get spotDetailKnownOnly => '仅显示已提供的作品，正文与更多作品请在 Pixivision 查看。';

  @override
  String get spotDetailAllWorks => '查看全部';

  @override
  String get spotDetailFailed => '特辑暂时无法加载';

  @override
  String get spotDetailFailedBody => '请稍后重试，或返回发现页浏览其他内容。';

  @override
  String get spotDetailDiscover => '返回发现';

  @override
  String get spotDetailWorkRetry => '作品加载失败，点击重试';

  @override
  String get spotDetailWorkHidden => '此作品暂不可显示';

  @override
  String get spotDetailShareTitle => '分享特辑';

  @override
  String get spotDetailShareMeta => 'Pixivision · 原文链接';

  @override
  String get spotDetailShareBrowserBody => '在 Pixivision 查看本期特辑';

  @override
  String get spotDetailActionFailed => '操作未完成，请重试';

  @override
  String mangaSeriesWatchFailed(String reason) {
    return '追更操作未完成：$reason';
  }

  @override
  String mangaTextPending(String count) {
    return '$count 处译文在对照中阅读';
  }

  @override
  String mangaTextRetainedCount(String count) {
    return '$count 处译文较长，已保留原文';
  }

  @override
  String get nfTitle => '小说收藏';

  @override
  String get nfSelect => '选择';

  @override
  String nfSelected(String count) {
    return '已选 $count 项';
  }

  @override
  String get nfAllLoaded => '全选已加载';

  @override
  String get nfOnlyLoaded => '仅选择已加载内容';

  @override
  String get nfSourceOrder => '按收藏顺序';

  @override
  String get nfMissingTime => '收藏时间未提供';

  @override
  String nfRemove(String count) {
    return '取消收藏 $count 项';
  }

  @override
  String nfConfirmTitle(String count) {
    return '取消收藏 $count 篇小说？';
  }

  @override
  String get nfConfirmBody => '此操作会同步到 Pixiv。只处理当前已选作品，不影响系列追更与本机阅读记录。';

  @override
  String nfResult(String done, String failed) {
    return '已取消 $done 篇，另 $failed 篇未完成。';
  }

  @override
  String get nfPending => '结果待确认；先核对状态，不重复提交取消操作。';

  @override
  String get nfVerify => '核对未确认项';

  @override
  String get nfEmptyPublic => '还没有公开收藏';

  @override
  String get nfEmptyPrivate => '还没有私密收藏';

  @override
  String get nfEmptyHint => '喜欢的小说可以收藏在这里。';

  @override
  String get nfPrivateHint => '私密收藏仅你自己可见。';

  @override
  String get nfTagEmpty => '该标签下暂无小说';

  @override
  String get nfTagEmptyHint => '可以更换标签，查看其他已收藏小说。';

  @override
  String get nfOtherTag => '选择其他标签';

  @override
  String get nfFailure => '收藏暂时加载失败';

  @override
  String get nfFailureHint => '当前收藏范围与标签已保留，请稍后重试。';

  @override
  String get nfTagTitle => '收藏标签';

  @override
  String nfTagScope(String scope) {
    return '$scope收藏 · 已加载标签';
  }

  @override
  String get nfTagSearch => '搜索已加载标签';

  @override
  String get nfTagNone => '已加载标签中没有匹配项';

  @override
  String get nfTagNote => '标签来自 Pixiv 收藏数据，与本地合集无关。';

  @override
  String get nfTagManagePending => '标签管理待接入；可在单篇收藏中编辑标签。';

  @override
  String get nfGuest => '登录后查看小说收藏';

  @override
  String get nfGuestHint => '公开和私密收藏分别读取，登录后继续查看。';

  @override
  String get nfRead => '发现小说';

  @override
  String nfLoaded(String count) {
    return '已加载 $count 篇';
  }

  @override
  String get nfEdit => '编辑收藏';

  @override
  String get nfNoAuthor => '作者未提供';

  @override
  String nfLength(String count) {
    return '$count 字';
  }

  @override
  String nfTagCurrent(String tag) {
    return '当前标签：$tag';
  }

  @override
  String get nfLoadMore => '加载更多';

  @override
  String get nfRetryEdit => '收藏详情读取失败，可重试';

  @override
  String get nfHidden => '此内容暂不可显示';

  @override
  String get ntTitle => '小说收藏标签';

  @override
  String get ntCreateTitle => '新增收藏标签';

  @override
  String get ntName => '标签名称';

  @override
  String get ntNameHint => '请输入标签名称';

  @override
  String get ntNameNote => '标签会加到所选小说；每篇最多 10 个收藏标签';

  @override
  String get ntNameRequired => '标签名称不能为空，请输入后保存。';

  @override
  String get ntNameSpace => '单个标签不能包含空白字符。';

  @override
  String get ntSelectRequired => '请至少选择 1 篇已收藏小说。';

  @override
  String get ntPickTitle => '选择已收藏小说';

  @override
  String ntLoadedTags(String count) {
    return '已加载 $count 个标签';
  }

  @override
  String get ntCountUnknown => '标签数量未确认';

  @override
  String get ntOrder => '按接口顺序';

  @override
  String get ntEmpty => '还没有收藏标签';

  @override
  String get ntEmptyHint => '为已收藏小说添加标签后，会显示在这里。';

  @override
  String get ntNoMatch => '没有匹配的标签';

  @override
  String get ntClearSearch => '清空搜索';

  @override
  String get ntSync => '标签与 Pixiv 账号同步';

  @override
  String get ntSeparate => '公开与私密收藏的标签分别统计';

  @override
  String get ntMenuHint => '长按标签查看管理选项';

  @override
  String get ntUnavailable => '当前连接不支持全局重命名或删除；可进入单篇小说编辑收藏标签。';

  @override
  String get ntManage => '管理收藏标签';

  @override
  String get ntAdd => '添加标签';

  @override
  String get ntPreflightFail => '部分小说暂时无法核对，请重试；尚未提交修改。';

  @override
  String get ntFullTitle => '小说标签已满';

  @override
  String ntFullBody(String count) {
    return '$count 篇小说已有 10 个标签，可取消勾选后继续处理其余作品。';
  }

  @override
  String get ntExcludeFull => '取消勾选已满作品';

  @override
  String get ntConfirmNew => '添加收藏标签？';

  @override
  String get ntConfirmExisting => '已存在同名标签';

  @override
  String ntConfirmBody(String count, String tag) {
    return '把所选 $count 篇小说加入“$tag”；保留已有标签，不创建重复标签。';
  }

  @override
  String get ntConfirmAdd => '加入标签';

  @override
  String ntProgress(String tag, String done, String total) {
    return '添加“$tag” · 已处理 $done / $total 篇';
  }

  @override
  String ntResult(String added, String remaining) {
    return '$added 篇已完成，$remaining 篇未完成。';
  }

  @override
  String get ntUncertain => '同步结果尚未确认，请先核对未确认项。';

  @override
  String get ntPending => '查看未完成操作';

  @override
  String get ntStop => '停止后续处理';

  @override
  String get ntStopping => '处理当前作品后停止';

  @override
  String ntSuccess(String count) {
    return '已为 $count 篇小说确认标签。';
  }

  @override
  String ntConfirmedTag(String count, String tag) {
    return '已为 $count 篇小说确认“$tag”';
  }

  @override
  String get ntViewConfirmed => '查看';

  @override
  String ntSelected(int count) {
    return '已选 $count 篇';
  }

  @override
  String ntAfterExclude(int count) {
    return '取消勾选后，仍可为其余 $count 篇小说添加。';
  }

  @override
  String get ntEditing => '正在逐篇更新收藏标签';

  @override
  String get ntVerifying => '正在逐篇核对收藏标签';

  @override
  String get ntResumeHint => '停止后，未完成项会保留在本次会话中，可稍后继续。';

  @override
  String get ntNoChanges => '本次尚未修改任何标签。';

  @override
  String get ntAwaitingLogin => '操作待完成 · 尚未修改标签';

  @override
  String get ntUnconfirmed => '结果待核对';

  @override
  String get ntNotAdded => '未能添加标签';

  @override
  String get ntJobEmpty => '没有待处理的标签操作';

  @override
  String get ntNoCandidates => '当前范围没有已收藏小说';

  @override
  String get ntTagSearch => '搜索已加载标签';

  @override
  String get ntRetryRemaining => '继续未完成项';

  @override
  String get ntFullItem => '标签已满';

  @override
  String get ntNotStarted => '未处理';

  @override
  String get ntDismissKnown => '结束本次操作，保留已完成修改';

  @override
  String get ncEmptyTitle => '还没有评论';

  @override
  String get ncEmptyBody => '来分享你的阅读感受。';

  @override
  String get ncErrorTitle => '评论暂时加载失败';

  @override
  String get ncErrorBody => '当前小说信息已保留，请稍后重试。';

  @override
  String get ncReload => '重新加载';

  @override
  String get ncBack => '返回上一页';

  @override
  String get ncAppendRetry => '加载更多失败 · 点击重试';

  @override
  String get ncSent => '评论已发送';

  @override
  String get ncSending => '发送中…';

  @override
  String get ncFailed => '发送失败，草稿已保留，可编辑后重试。';

  @override
  String get ncRetrySend => '重新发送';

  @override
  String get ncExpressions => '表情';

  @override
  String get ncEmoji => '绘文字';

  @override
  String get ncStamps => '表情贴图';

  @override
  String get ncEmojiUnavailable => '绘文字目录暂不可用，可继续输入文字。';

  @override
  String get ncSavedText => '文字草稿已保留';

  @override
  String get ncSendStamp => '发送贴图';

  @override
  String get ncReturnInput => '返回输入';

  @override
  String get ncDiscardTitle => '放弃未发送的评论？';

  @override
  String get ncDiscardBody => '离开后将丢弃本次输入。选择取消可继续编辑。';

  @override
  String get ncDiscard => '放弃输入';

  @override
  String get ncReplyGroup => '回复';

  @override
  String get ncSelectExpression => '选择表情';

  @override
  String get ncExpressionHint => '绘文字随正文发送，贴图独立发送';

  @override
  String get naDelete => '删除评论';

  @override
  String get naDeleteUnavailable => '删除评论暂未接入';

  @override
  String get naHideAuthor => '在本机隐藏此作者';

  @override
  String get naHideBody => '当前账号在这台设备中将隐藏该用户的内容。可在内容偏好的屏蔽管理中解除。';

  @override
  String get naHideConfirm => '本地屏蔽';

  @override
  String get naSaving => '保存中…';

  @override
  String commentViewAllCount(String count) {
    return '查看全部 $count 条评论';
  }

  @override
  String get naViewAll => '查看全部评论';

  @override
  String get naStampFilterHint => '当前仅筛选已加载的贴图评论。';

  @override
  String get naSelectStamp => '选择一张贴图';

  @override
  String get naStampSeparate => '贴图将单独发送';

  @override
  String get naEditTextHint => '返回输入可继续编辑';

  @override
  String get naSeparate => '单独发送';

  @override
  String get naInline => '插入正文';

  @override
  String naHideTitle(String name) {
    return '本地屏蔽$name？';
  }

  @override
  String get listRefreshing => '正在刷新…';

  @override
  String get listRefreshRetained => '保留当前内容，完成后更新';

  @override
  String get listLoadingMore => '正在加载更多…';

  @override
  String get listReachedEnd => '已经到底了';

  @override
  String get novelListLoading => '正在加载小说列表';

  @override
  String get novelDetailLoading => '正在加载小说详情';

  @override
  String get novelOtherWorksLoading => '正在加载作者其他小说';

  @override
  String get novelChaptersLoading => '正在加载小说目录';

  @override
  String get artworkListLoading => '正在加载推荐作品';

  @override
  String get loginRecoveryTitle => '需要重新登录';

  @override
  String get loginRecoveryBody => '登录已过期，收藏前请重新登录。\n这篇小说仍可继续阅读。';

  @override
  String get loginRecoveryLater => '暂不登录';

  @override
  String get loginRecoveryRetry => '重新登录';

  @override
  String get loginRecoveryWaitingTitle => '正在等待登录完成';

  @override
  String get loginRecoveryWaitingBody => '请在授权页面完成登录。\n完成后会回到这篇小说。';

  @override
  String get loginRecoveryWaitingAction => '等待授权';

  @override
  String get loginRecoveryCancel => '取消登录';

  @override
  String get loginRecoveryFailedTitle => '这次登录未完成';

  @override
  String get loginRecoveryFailedBody => '你可以重新尝试登录，\n或关闭提示继续阅读这篇小说。';

  @override
  String get loginRecoveryRead => '继续阅读';

  @override
  String get loginRecoveryCancelled => '已取消登录，公开内容可继续查看';

  @override
  String get loginRecoveryCompleted => '登录已完成，请再次点击收藏';

  @override
  String get loginRecoveryGuest => '已切换为游客，登录后可恢复收藏操作';

  @override
  String get loginRecoveryUnavailable => '当前未提供授权能力，请稍后重试。';

  @override
  String get rateLimitWaitingTitle => '请求暂时受限';

  @override
  String get rateLimitWaitingBody => '请等待后再试，仍可切换其他栏目。\n等待结束后可手动重新加载。';

  @override
  String get rateLimitUnknownTitle => '请稍后再试';

  @override
  String get rateLimitUnknownBody => '暂时无法获取推荐内容。\n服务未提供具体恢复时间。';

  @override
  String get rateLimitReadyTitle => '可以重新尝试了';

  @override
  String get rateLimitReadyBody => '等待时间已结束。\n重新加载后，才能确认是否恢复。';

  @override
  String get rateLimitRetry => '重新尝试';

  @override
  String get rateLimitReload => '重新加载';

  @override
  String get rateLimitLongWait => '等待后重试';

  @override
  String rateLimitSeconds(int seconds) {
    return '$seconds 秒后可重试';
  }

  @override
  String rateLimitShortSeconds(int seconds) {
    return '$seconds 秒后重试';
  }

  @override
  String get rateLimitRefreshBody => '刷新暂时受限，仍显示上次内容。';

  @override
  String get rateLimitAppendBody => '更多内容暂时无法加载。';

  @override
  String get rateLimitUnknownRankingBody => '暂时无法获取榜单内容。\n服务未提供具体恢复时间。';

  @override
  String get serviceHomeTitle => '暂时无法加载推荐';

  @override
  String get serviceHomeBody => '服务暂时无法响应，请稍后重试。\n已保存的作品仍可在本机查看。';

  @override
  String get serviceHomeUpdated => '推荐已更新';

  @override
  String get serviceNovelRestrictedTitle => '当前账号无法查看此内容';

  @override
  String get serviceNovelRestrictedBody => '作品可能设为非公开，或受访问条件限制。';

  @override
  String get serviceNovelTimeoutTitle => '连接超时了';

  @override
  String get serviceNovelTimeoutBody => '当前请求等待时间较长，请检查网络后重新加载。';

  @override
  String get serviceRankingTitle => '榜单暂时无法显示';

  @override
  String get serviceRankingBody => '本次内容暂时无法使用，请稍后重试。\n榜单分类和日期已保留。';

  @override
  String get serviceBookmarkVerify => '核对收藏状态';

  @override
  String get serviceBookmarkLocked => '核对完成前，暂不可修改收藏设置。';

  @override
  String get serviceBookmarkUnknown => '收藏结果尚未确认，请先核对后再操作。';

  @override
  String get ugoiraLoadingCanceled => '加载已取消，可重新加载。';

  @override
  String get serviceBookmarkLater => '稍后核对';

  @override
  String get downloadBatchDeleteFailed => '部分下载未清理，可重试剩余任务。';

  @override
  String get storageCacheCleanupFailed => '图片缓存未清理，可单独重试。';

  @override
  String get storageCleanupDone => '所选本机内容已清理';

  @override
  String get tagDemoScope => '演示收藏 · 仅本次会话有效';

  @override
  String get tagDemoNewName => '新标签名称';

  @override
  String tagDemoRenameHint(String range, String name) {
    return '将$range收藏中的“$name”改为新名称。同名时需确认合并，仅修改演示数据。';
  }

  @override
  String get tagDemoRenameNovel => '重命名';

  @override
  String get tagDemoSame => '请输入不同的标签名称。';

  @override
  String tagDemoMergeHint(String range, String name) {
    return '$range收藏中已有“$name”。合并后，同一件收藏只保留一个同名标签。';
  }

  @override
  String get tagDemoMerge => '确认合并';

  @override
  String get tagDemoDeleteTitle => '删除标签？';

  @override
  String tagDemoDeleteArt(String range, String name) {
    return '从$range收藏中移除“$name”，作品仍保留在收藏中。仅修改演示数据，删除后无法撤销。';
  }

  @override
  String tagDemoDeleteNovel(String range, String name) {
    return '从$range收藏中移除“$name”，小说仍保留在收藏中。仅修改演示数据，删除后无法撤销。';
  }

  @override
  String get tagDemoLoginTitle => '请先完成网页登录';

  @override
  String get tagDemoLoginDescription => '演示模式会模拟网页登录，返回后继续当前操作。无需填写账号。';

  @override
  String get tagDemoLoginButton => '模拟网页登录';

  @override
  String get tagDemoLater => '暂不处理';

  @override
  String get tagDemoFailed => '暂时无法修改，请完成待处理任务后重试。';

  @override
  String get tagDemoChanged => '标签或收藏范围已变化，请返回列表刷新。';

  @override
  String get tagDemoUnknown => '修改结果尚未确认，请先核对。核对不会重复提交。';

  @override
  String get tagDemoCheck => '核对结果';

  @override
  String get tagDemoSaved => '演示收藏已更新';

  @override
  String get blockDemoHint => '仅演示互动限制，不会修改 Pixiv 账号关系。';

  @override
  String get blockDemoAdd => '添加黑名单用户';

  @override
  String get blockDemoEmpty => '还没有加入黑名单的作者';

  @override
  String get blockDemoConfirm => '加入黑名单';

  @override
  String get blockDemoUndo => '解除黑名单';

  @override
  String blockDemoAddDetail(String name) {
    return '将“$name”加入黑名单？正式操作可能解除双方关注和收藏，并删除私信。演示仅限制互动，不会删除数据。';
  }

  @override
  String blockDemoUndoDetail(String name) {
    return '解除后可再次与“$name”互动。演示不会改变真实账号关系。';
  }

  @override
  String get blockDemoTitle => '已加入黑名单';

  @override
  String get blockDemoArtistHint => '无法关注、评论、私信，作品仍可查看';

  @override
  String get blockDemoWorkHint => '作品仍可查看，点赞、评论、收藏受限';

  @override
  String blockDemoAuthor(String name) {
    return '黑名单作者 · $name';
  }

  @override
  String get blockDemoBadge => '黑名单作者';

  @override
  String get blockDemoReason => '黑名单作者，暂时无法互动';

  @override
  String get blockDemoFollow => '关注受限';

  @override
  String get ncDemo => '演示';

  @override
  String get ncDemoRemoveHint => '仅删除本次演示中的评论';

  @override
  String get ncDemoRemoveTitle => '删除这条评论？';

  @override
  String get ncDemoRemoveBody => '删除后无法恢复，其他评论不会受到影响。';

  @override
  String get ncDemoRemoved => '演示评论已删除';

  @override
  String get ncDemoDeleteFailed => '删除失败，原评论已保留';

  @override
  String get ncDemoPending => '删除结果待确认，请先核对';

  @override
  String get ncDemoCheck => '核对结果';

  @override
  String get ncDemoTranslate => '翻译';

  @override
  String get ncDemoTranslated => '译文';

  @override
  String get ncDemoTranslating => '翻译中…';

  @override
  String get ncDemoSource => '查看原文';

  @override
  String get ncDemoTranslateFailed => '翻译暂不可用 · 重试';

  @override
  String get ncDemoManualOnly => '演示模式仅支持手动切换示例译文';

  @override
  String get demoMirrorNote => '本地模拟检测，不使用网络或流量';

  @override
  String get demoTransferTitle => '换源与下载演示';

  @override
  String get demoChannel => '下载通道 · 与首选镜像同步';

  @override
  String get demoTransferNote => '模拟下载一张示例图片，不联网、不写入文件。';

  @override
  String get demoTransferring => '正在模拟下载…';

  @override
  String get demoTransferFailed => '模拟下载失败，请重试';

  @override
  String get demoTransferComplete => '模拟下载完成，未保存文件';

  @override
  String get demoSimulateFailure => '模拟首选源失败';

  @override
  String get demoDownload => '模拟下载';

  @override
  String get demoFixedUnavailable => '固定源不可用，请在上方重新加载或换源。';

  @override
  String get demoCustomMirror => '本地演示 · 使用预设地址，无需认证';

  @override
  String get demoCustomNote => '仅模拟连接和保存，退出应用后清除。';

  @override
  String get demoProtocolNote => '协议演示 · 仅使用内置模型';

  @override
  String get demoNoKey => '使用示例地址，无需填写 API Key。';

  @override
  String get demoProtocol => '本地模拟';

  @override
  String get demoProtocolSwitch => '切换后载入示例模型，需要重新测试。';

  @override
  String get demoUsage => '仅本地演示，不发送内容、不产生费用。';

  @override
  String get demoTestNote => '模拟短句测试 · 首次超时后可重试';

  @override
  String get demoDiscover => '从内置列表选择示例模型';

  @override
  String get demoExpiryAction => '模拟失效';

  @override
  String get demoDraftCleared => '演示草稿已清除';

  @override
  String get demoLoggingIn => '正在模拟登录';

  @override
  String get demoExpired => '演示账号登录已失效';

  @override
  String get demoOtherCleared => '已模拟其他账号登录，原草稿无法恢复。';

  @override
  String get demoTimeoutCleared => '已超过演示保留时间，请重新编辑。';

  @override
  String get demoCheckingOwner => '正在核对演示账号。取消后可以重新登录。';

  @override
  String get demoDraftNote => '草稿在内存中保留 5 分钟。用原账号登录可继续编辑，内容不会自动提交。';

  @override
  String get demoBackEditor => '返回编辑';

  @override
  String get demoCancelLogin => '取消登录';

  @override
  String get demoSame => '用原账号重新登录';

  @override
  String get demoOther => '换个账号';

  @override
  String get demoTimeout => '模拟过期';

  @override
  String get demoDiscard => '放弃草稿';

  @override
  String get demoLockSection => '账号保护 · 本地演示';

  @override
  String get demoLockSettingHint => '手动体验，无实际保护作用';

  @override
  String get demoBiometricHint => '仅模拟验证，不采集生物信息';

  @override
  String get demoLockFirst => '请先开启应用锁演示';

  @override
  String get demoLockNow => '体验锁定页面';

  @override
  String get demoLockEntryHint => '可取消验证，随时返回设置';

  @override
  String get demoUnlocked => '模拟验证通过，已返回设置';

  @override
  String get demoLockTitle => '应用已锁定 · 演示';

  @override
  String get demoVerifying => '正在模拟验证…';

  @override
  String get demoLockFailed => '模拟识别失败，请重试或退出演示。';

  @override
  String get demoLockNote => '此页面仅供体验，不会锁定设备或调用系统验证。';

  @override
  String get demoCancelVerify => '取消验证';

  @override
  String get demoVerifyBiometric => '模拟生物识别';

  @override
  String get demoVerify => '模拟解锁';

  @override
  String get demoExitLock => '退出演示';

  @override
  String get sampleFollowed => '已关注';

  @override
  String get sampleLike => '点赞 · 演示';

  @override
  String get sampleUnlike => '取消点赞 · 演示';

  @override
  String get sampleTranslate => '查看说明译文';

  @override
  String get sampleOriginal => '恢复原文';

  @override
  String get sampleMessage => '私信 · 演示';

  @override
  String get sampleReportHint => '仅演示，不会向平台提交';

  @override
  String get sampleSent => '已模拟发送';

  @override
  String get sampleReported => '已模拟举报';

  @override
  String get sampleReportAds => '广告或垃圾信息';

  @override
  String get sampleReportAbuse => '骚扰或不当内容';

  @override
  String get sampleReportOther => '其他问题';

  @override
  String get sampleGreetings => '你好，很喜欢你的作品！';

  @override
  String get sampleThanks => '谢谢分享创作过程。';

  @override
  String get sampleArt => '期待你的下一幅画。';

  @override
  String get sampleNoSend => '选择示例消息，仅在本机演示。';

  @override
  String get sampleFailed => '模拟连接超时，选择已保留。';

  @override
  String get sampleSubmit => '模拟提交';

  @override
  String get sampleSend => '模拟发送';

  @override
  String sampleSymbolName(String symbol) {
    String _temp0 = intl.Intl.selectLogic(symbol, {
      's0': '空心爱心',
      's1': '实心五角星',
      's2': '音符',
      's3': '太阳',
      's4': '云朵',
      's5': '花朵',
      's6': '空心五角星',
      's7': '双音符',
      's8': '实心爱心',
      's9': '雨伞',
      's10': '雪人',
      's11': '空心花朵',
      'other': '绘文字',
    });
    return '$_temp0';
  }

  @override
  String get sampleOriginalLoading => '正在加载原图…';

  @override
  String get novelSeriesChapterSum => '章节合计（字）';

  @override
  String get novelSeriesLatestPost => '最近投稿';

  @override
  String get novelSeriesFullDirectory => '完整目录';

  @override
  String get sampleEmojiHint => '点按绘文字插入光标处，随正文一起发送。';

  @override
  String get sampleEmojiFilter => '显示带绘文字或贴图的评论';

  @override
  String get sampleAuthorFilter => '显示作者的评论和作者回复过的讨论';

  @override
  String get sampleMutual => '互关';

  @override
  String get sampleFilterOrderHint => '应用筛选后按所选时间排序。综合和热门可在结果页体验。';

  @override
  String get samplePeriod => '演示';

  @override
  String get sampleRanking => '演示榜单 · 名次和日期均为示例';

  @override
  String get sampleFullDirectory => '完整目录';

  @override
  String get sampleOriginalReady => '原图已就绪';

  @override
  String get samplePrefetch => '已预取相邻原图';

  @override
  String get samplePreview => '预览图';

  @override
  String get samplePage => '上次看到';

  @override
  String get sampleEmptyPreview => '暂无可预览的评论';

  @override
  String get sampleQueue => '下载演示';

  @override
  String get sampleQueueNote => '仅使用内置图片，不写入设备。';

  @override
  String get sampleOffline => '模拟离线';

  @override
  String get sampleOnline => '恢复网络';

  @override
  String get sampleWaiting => '等待网络恢复';

  @override
  String get sampleNetwork => '网络中断';

  @override
  String get sampleDisk => '设备空间不足';

  @override
  String get sampleFree => '模拟清理';

  @override
  String get sampleMissing => '文件缺失';

  @override
  String get sampleMissingHint => '本页文件已丢失。补回这一页即可继续查看，其他页面会保留。';

  @override
  String get sampleRestore => '补回缺页';

  @override
  String get sampleSee => '查看已有页';

  @override
  String get sampleRemove => '模拟缺页';

  @override
  String get sampleDenied => '尚未允许保存到相册';

  @override
  String get sampleSettings => '模拟系统设置';

  @override
  String get sampleAccess => '允许保存到相册';

  @override
  String get sampleAccessNote => '仅更改演示状态，不会打开系统设置或申请相册权限。';

  @override
  String get sampleGrant => '模拟允许';

  @override
  String get sampleSaved => '已模拟保存到相册';

  @override
  String get sampleAlbum => '保存到相册';

  @override
  String get samplePaused => '暂停';

  @override
  String get sampleResume => '继续下载';

  @override
  String get sampleActive => '下载中';

  @override
  String get sampleDone => '已完成';

  @override
  String get sampleError => '失败';

  @override
  String get sampleRestart => '重新演示';

  @override
  String get sampleRemaining => '重试只补未完成的页面';

  @override
  String get sampleExportNote => '演示导出，不会生成文件或访问相册。';

  @override
  String get sampleEncoded => '已完成模拟导出';

  @override
  String get sampleRetryAfterFree => '可用空间不足。清理空间后重试，已缓存的帧仍可播放。';

  @override
  String get sampleQueued => '已加入演示队列';

  @override
  String get sampleEmpty => '这里还没有任务';

  @override
  String get sampleNetworkNote => '当前离线，可查看已有页。恢复网络后继续下载。';

  @override
  String get sampleProgress => '下载进度';

  @override
  String get sampleStorageNote => '模拟腾出空间后，继续下载未完成的页面。';

  @override
  String get sampleFormat => '更换格式';

  @override
  String get sampleSimulate => '模拟导出';
}
