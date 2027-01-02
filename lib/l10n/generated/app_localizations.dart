// ignore_for_file: deprecated_member_use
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
/// import 'generated/app_localizations.dart';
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

  /// Y1 offline browsing homeOfflineTitle
  ///
  /// In zh, this message translates to:
  /// **'暂时无法连接网络'**
  String get homeOfflineTitle;

  /// Y1 offline browsing homeOfflineBody
  ///
  /// In zh, this message translates to:
  /// **'检查网络连接后重新加载。\n已下载作品仍可在本机查看。'**
  String get homeOfflineBody;

  /// Y1 offline browsing homeOfflineReload
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get homeOfflineReload;

  /// Y1 offline browsing homeOfflineDownloads
  ///
  /// In zh, this message translates to:
  /// **'查看本机下载'**
  String get homeOfflineDownloads;

  /// Y1 offline browsing homeConnectionRetry
  ///
  /// In zh, this message translates to:
  /// **'检测到网络连接，点击刷新重试。'**
  String get homeConnectionRetry;

  /// Y1 offline browsing downloadOfflineNotice
  ///
  /// In zh, this message translates to:
  /// **'正在浏览本机已下载文件，无需网络。'**
  String get downloadOfflineNotice;

  /// Y1 offline browsing downloadOfflineSummary
  ///
  /// In zh, this message translates to:
  /// **'已下载文件 · 可离线打开'**
  String get downloadOfflineSummary;

  /// Y1 offline browsing downloadOfflineEmptyTitle
  ///
  /// In zh, this message translates to:
  /// **'还没有可离线查看的作品'**
  String get downloadOfflineEmptyTitle;

  /// Y1 offline browsing downloadOfflineEmptyBody
  ///
  /// In zh, this message translates to:
  /// **'联网后，在作品详情保存图片，即可在这里离线查看。'**
  String get downloadOfflineEmptyBody;

  /// Y1 offline browsing downloadOfflineHome
  ///
  /// In zh, this message translates to:
  /// **'返回推荐页重试'**
  String get downloadOfflineHome;

  /// Y1 offline browsing downloadOfflineBack
  ///
  /// In zh, this message translates to:
  /// **'返回上一页'**
  String get downloadOfflineBack;

  /// Y1 offline browsing downloadOfflineTransfers
  ///
  /// In zh, this message translates to:
  /// **'当前仅浏览本机文件。联网后可在下载管理中继续或重试任务。'**
  String get downloadOfflineTransfers;

  /// Y1 offline browsing downloadOfflineMissing
  ///
  /// In zh, this message translates to:
  /// **'仅打开仍在本机的文件；联网后可在下载管理中重试。'**
  String get downloadOfflineMissing;

  /// S21 V2 阅读书架：阅读书架
  ///
  /// In zh, this message translates to:
  /// **'阅读书架'**
  String get shelfTitle;

  /// S21 V2 阅读书架：本机
  ///
  /// In zh, this message translates to:
  /// **'本机'**
  String get shelfLocal;

  /// S21 V2 阅读书架：漫画追更
  ///
  /// In zh, this message translates to:
  /// **'漫画追更'**
  String get shelfManga;

  /// S21 V2 阅读书架：小说追更
  ///
  /// In zh, this message translates to:
  /// **'小说追更'**
  String get shelfNovels;

  /// S21 V2 阅读书架：管理
  ///
  /// In zh, this message translates to:
  /// **'管理'**
  String get shelfManage;

  /// S21 V2 阅读书架：完成
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get shelfDone;

  /// S21 V2 阅读书架：全选已加载
  ///
  /// In zh, this message translates to:
  /// **'全选已加载'**
  String get shelfSelectAll;

  /// S21 V2 阅读书架：已选 {count} 项
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 项'**
  String shelfSelected(String count);

  /// S21 V2 阅读书架：接口顺序
  ///
  /// In zh, this message translates to:
  /// **'接口顺序'**
  String get shelfSource;

  /// S21 V2 阅读书架：最近更新
  ///
  /// In zh, this message translates to:
  /// **'最近更新'**
  String get shelfUpdated;

  /// S21 V2 阅读书架：最近阅读
  ///
  /// In zh, this message translates to:
  /// **'最近阅读'**
  String get shelfRead;

  /// S21 V2 阅读书架：书架显示
  ///
  /// In zh, this message translates to:
  /// **'书架显示'**
  String get shelfFilter;

  /// S21 V2 阅读书架：筛选仅作用于已加载的书架内容
  ///
  /// In zh, this message translates to:
  /// **'筛选仅作用于已加载的书架内容'**
  String get shelfFilterHint;

  /// S21 V2 阅读书架：显示范围
  ///
  /// In zh, this message translates to:
  /// **'显示范围'**
  String get shelfRange;

  /// S21 V2 阅读书架：全部
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get shelfAll;

  /// S21 V2 阅读书架：有未读更新
  ///
  /// In zh, this message translates to:
  /// **'有未读更新'**
  String get shelfUnread;

  /// S21 V2 阅读书架：本机排序
  ///
  /// In zh, this message translates to:
  /// **'本机排序'**
  String get shelfOrder;

  /// S21 V2 阅读书架：本机排序不会改变 Pixiv 上的系列顺序。
  ///
  /// In zh, this message translates to:
  /// **'本机排序不会改变 Pixiv 上的系列顺序。'**
  String get shelfOrderHint;

  /// S21 V2 阅读书架：小说系列更新时间未提供，保留接口顺序。
  ///
  /// In zh, this message translates to:
  /// **'小说系列更新时间未提供，保留接口顺序。'**
  String get shelfDateUnavailable;

  /// S21 V2 阅读书架：进度仅保存在本机；移除记录不会取消追更。
  ///
  /// In zh, this message translates to:
  /// **'进度仅保存在本机；移除记录不会取消追更。'**
  String get shelfLocalHint;

  /// S21 V2 阅读书架：仅显示此设备的阅读记录
  ///
  /// In zh, this message translates to:
  /// **'仅显示此设备的阅读记录'**
  String get shelfLocalFooter;

  /// S21 V2 阅读书架：已加载 {count} 项
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 项'**
  String shelfLoaded(String count);

  /// S21 V2 阅读书架：还没有本机阅读记录
  ///
  /// In zh, this message translates to:
  /// **'还没有本机阅读记录'**
  String get shelfEmptyLocal;

  /// S21 V2 阅读书架：打开漫画或小说后，会在这里保留阅读进度。
  ///
  /// In zh, this message translates to:
  /// **'打开漫画或小说后，会在这里保留阅读进度。'**
  String get shelfEmptyLocalHint;

  /// S21 V2 阅读书架：还没有追更的小说
  ///
  /// In zh, this message translates to:
  /// **'还没有追更的小说'**
  String get shelfEmptyNovels;

  /// S21 V2 阅读书架：还没有追更的漫画
  ///
  /// In zh, this message translates to:
  /// **'还没有追更的漫画'**
  String get shelfEmptyManga;

  /// S21 V2 阅读书架：在系列详情中追更后，会显示在这里。
  ///
  /// In zh, this message translates to:
  /// **'在系列详情中追更后，会显示在这里。'**
  String get shelfEmptyWatchHint;

  /// S21 V2 阅读书架：已加载内容中没有未读更新
  ///
  /// In zh, this message translates to:
  /// **'已加载内容中没有未读更新'**
  String get shelfEmptyFiltered;

  /// 阅读书架未读筛选的适用范围
  ///
  /// In zh, this message translates to:
  /// **'没有本机阅读记录的系列，未读状态未知。'**
  String get shelfEmptyFilteredHint;

  /// 书架已载入的系列为空，仍有后续页
  ///
  /// In zh, this message translates to:
  /// **'本页没有可显示的系列'**
  String get shelfMoreTitle;

  /// 书架空页后还有内容可请求
  ///
  /// In zh, this message translates to:
  /// **'还有下一页，可以继续查看追更的系列。'**
  String get shelfMoreHint;

  /// 书架分页重复，允许刷新
  ///
  /// In zh, this message translates to:
  /// **'没有取得新的一页，请重新读取书架。'**
  String get shelfLoopHint;

  /// S21 V2 阅读书架：重置筛选
  ///
  /// In zh, this message translates to:
  /// **'重置筛选'**
  String get shelfReset;

  /// S21 V2 阅读书架：登录后同步追更书架
  ///
  /// In zh, this message translates to:
  /// **'登录后同步追更书架'**
  String get shelfLoginTitle;

  /// S21 V2 阅读书架：追更需要登录；本机阅读记录仍可直接查看。
  ///
  /// In zh, this message translates to:
  /// **'追更需要登录；本机阅读记录仍可直接查看。'**
  String get shelfLoginHint;

  /// S21 V2 阅读书架：查看本机记录
  ///
  /// In zh, this message translates to:
  /// **'查看本机记录'**
  String get shelfShowLocal;

  /// S21 V2 阅读书架：书架暂时加载失败
  ///
  /// In zh, this message translates to:
  /// **'书架暂时加载失败'**
  String get shelfLoadFailed;

  /// S21 V2 阅读书架：本机阅读记录读取失败
  ///
  /// In zh, this message translates to:
  /// **'本机阅读记录读取失败'**
  String get shelfLocalFailed;

  /// S21 V2 阅读书架：发现小说
  ///
  /// In zh, this message translates to:
  /// **'发现小说'**
  String get shelfDiscoverNovels;

  /// S21 V2 阅读书架：去发现作品
  ///
  /// In zh, this message translates to:
  /// **'去发现作品'**
  String get shelfDiscoverArtwork;

  /// S21 V2 阅读书架：返回上一页
  ///
  /// In zh, this message translates to:
  /// **'返回上一页'**
  String get shelfBack;

  /// S21 V2 阅读书架：继续
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get shelfContinue;

  /// S21 V2 阅读书架：目录
  ///
  /// In zh, this message translates to:
  /// **'目录'**
  String get shelfDirectory;

  /// S21 V2 阅读书架：未读状态未知
  ///
  /// In zh, this message translates to:
  /// **'未读状态未知'**
  String get shelfUnknownUpdate;

  /// S21 V2 阅读书架：暂无已知未读更新
  ///
  /// In zh, this message translates to:
  /// **'暂无已知未读更新'**
  String get shelfNoUnread;

  /// S21 V2 阅读书架：更新时间未提供
  ///
  /// In zh, this message translates to:
  /// **'更新时间未提供'**
  String get shelfDateMissing;

  /// S21 V2 阅读书架：此内容暂不可显示
  ///
  /// In zh, this message translates to:
  /// **'此内容暂不可显示'**
  String get shelfHidden;

  /// S21 V2 阅读书架：暂无封面
  ///
  /// In zh, this message translates to:
  /// **'暂无封面'**
  String get shelfCoverMissing;

  /// S21 V2 阅读书架：第 {page} 页{total}
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页{total}'**
  String shelfLocalPage(String page, String total);

  /// S21 V2 阅读书架：小说 · {state}
  ///
  /// In zh, this message translates to:
  /// **'小说 · {state}'**
  String shelfLocalNovel(String state);

  /// S21 V2 阅读书架：阅读中
  ///
  /// In zh, this message translates to:
  /// **'阅读中'**
  String get shelfReading;

  /// S21 V2 阅读书架：已读完
  ///
  /// In zh, this message translates to:
  /// **'已读完'**
  String get shelfCompleted;

  /// S21 V2 阅读书架：尚未保存
  ///
  /// In zh, this message translates to:
  /// **'尚未保存'**
  String get shelfUnsaved;

  /// S21 V2 阅读书架：移除 {count} 条本机记录
  ///
  /// In zh, this message translates to:
  /// **'移除 {count} 条本机记录'**
  String shelfRemoveLocal(String count);

  /// S21 V2 阅读书架：取消追更 {count} 部
  ///
  /// In zh, this message translates to:
  /// **'取消追更 {count} 部'**
  String shelfRemoveWatch(String count);

  /// S21 V2 阅读书架：移除本机阅读记录？
  ///
  /// In zh, this message translates to:
  /// **'移除本机阅读记录？'**
  String get shelfRemoveLocalTitle;

  /// S21 V2 阅读书架：只清除这 {count} 条本机进度。\nPixiv 追更、作品收藏和已下载文件均保留。
  ///
  /// In zh, this message translates to:
  /// **'只清除这 {count} 条本机进度。\nPixiv 追更、作品收藏和已下载文件均保留。'**
  String shelfRemoveLocalBody(String count);

  /// S21 V2 阅读书架：取消追更 {count} 部系列？
  ///
  /// In zh, this message translates to:
  /// **'取消追更 {count} 部系列？'**
  String shelfRemoveWatchTitle(String count);

  /// S21 V2 阅读书架：将从书架移除所选系列，作品收藏和本机阅读位置会保留。
  ///
  /// In zh, this message translates to:
  /// **'将从书架移除所选系列，作品收藏和本机阅读位置会保留。'**
  String get shelfRemoveWatchBody;

  /// S21 V2 阅读书架：移除记录
  ///
  /// In zh, this message translates to:
  /// **'移除记录'**
  String get shelfConfirmLocal;

  /// S21 V2 阅读书架：取消追更
  ///
  /// In zh, this message translates to:
  /// **'取消追更'**
  String get shelfConfirmWatch;

  /// S21 V2 阅读书架：重试失败项
  ///
  /// In zh, this message translates to:
  /// **'重试失败项'**
  String get shelfRetryFailed;

  /// S21 V2 阅读书架：核对未确认项
  ///
  /// In zh, this message translates to:
  /// **'核对未确认项'**
  String get shelfVerify;

  /// S21 V2 阅读书架：已完成 {done} 项，{failed} 项未完成。
  ///
  /// In zh, this message translates to:
  /// **'已完成 {done} 项，{failed} 项未完成。'**
  String shelfResult(String done, String failed);

  /// S21 V2 阅读书架：结果仍待确认；远端仅核对状态，本机写入完成前不重复操作。
  ///
  /// In zh, this message translates to:
  /// **'结果仍待确认；远端仅核对状态，本机写入完成前不重复操作。'**
  String get shelfPendingHint;

  /// S21 V2 阅读书架：正在处理…
  ///
  /// In zh, this message translates to:
  /// **'正在处理…'**
  String get shelfBusy;

  /// S21 V2 阅读书架：重新读取本机记录
  ///
  /// In zh, this message translates to:
  /// **'重新读取本机记录'**
  String get shelfReloadLocal;

  /// S21 V2 阅读书架：重试未保存进度
  ///
  /// In zh, this message translates to:
  /// **'重试未保存进度'**
  String get shelfSavedRetry;

  /// S21 V1 小说系列：小说系列
  ///
  /// In zh, this message translates to:
  /// **'小说系列'**
  String get novelSeriesHeading;

  /// S21 V1 小说系列：追更
  ///
  /// In zh, this message translates to:
  /// **'追更'**
  String get novelSeriesWatch;

  /// S21 V1 小说系列：已追更
  ///
  /// In zh, this message translates to:
  /// **'已追更'**
  String get novelSeriesWatching;

  /// S21 V1 小说系列：核对追更状态
  ///
  /// In zh, this message translates to:
  /// **'核对追更状态'**
  String get novelSeriesVerify;

  /// S21 V1 小说系列：正在核对…
  ///
  /// In zh, this message translates to:
  /// **'正在核对…'**
  String get novelSeriesWatchingBusy;

  /// S21 V1 小说系列：已加入追更书架。
  ///
  /// In zh, this message translates to:
  /// **'已加入追更书架。'**
  String get novelSeriesWatchAdded;

  /// S21 V1 小说系列：已取消追更，本机阅读位置和收藏已保留。
  ///
  /// In zh, this message translates to:
  /// **'已取消追更，本机阅读位置和收藏已保留。'**
  String get novelSeriesWatchRemoved;

  /// S21 V1 小说系列：追更未完成，请重试。
  ///
  /// In zh, this message translates to:
  /// **'追更未完成，请重试。'**
  String get novelSeriesWatchFailed;

  /// S21 V1 小说系列：追更结果待核对，请勿重复提交。
  ///
  /// In zh, this message translates to:
  /// **'追更结果待核对，请勿重复提交。'**
  String get novelSeriesWatchUnknown;

  /// S21 V1 小说系列：登录后追更系列
  ///
  /// In zh, this message translates to:
  /// **'登录后追更系列'**
  String get novelSeriesLoginTitle;

  /// S21 V1 小说系列：登录 Pixiv 后可将此系列加入追更书架，统一查看更新。
  ///
  /// In zh, this message translates to:
  /// **'登录 Pixiv 后可将此系列加入追更书架，统一查看更新。'**
  String get novelSeriesLoginBody;

  /// S21 V1 小说系列：取消追更？
  ///
  /// In zh, this message translates to:
  /// **'取消追更？'**
  String get novelSeriesUnfollowTitle;

  /// S21 V1 小说系列：取消后不再在追更书架显示。本机阅读位置和作品收藏会保留。
  ///
  /// In zh, this message translates to:
  /// **'取消后不再在追更书架显示。本机阅读位置和作品收藏会保留。'**
  String get novelSeriesUnfollowBody;

  /// S21 V1 小说系列：取消追更
  ///
  /// In zh, this message translates to:
  /// **'取消追更'**
  String get novelSeriesUnfollow;

  /// S21 V1 小说系列：章节
  ///
  /// In zh, this message translates to:
  /// **'章节'**
  String get novelSeriesChapters;

  /// S21 V1 小说系列：总字数
  ///
  /// In zh, this message translates to:
  /// **'总字数'**
  String get novelSeriesTotalText;

  /// S21 V1 小说系列：最近更新
  ///
  /// In zh, this message translates to:
  /// **'最近更新'**
  String get novelSeriesLastUpdate;

  /// S21 V1 小说系列：系列作者、连载状态与更新统计暂不可用
  ///
  /// In zh, this message translates to:
  /// **'系列作者、连载状态与更新统计暂不可用'**
  String get novelSeriesMetadataUnavailable;

  /// S21 V1 小说系列：封面取自已加载章节
  ///
  /// In zh, this message translates to:
  /// **'封面取自已加载章节'**
  String get novelSeriesSourceCover;

  /// S21 V1 小说系列：暂无系列简介
  ///
  /// In zh, this message translates to:
  /// **'暂无系列简介'**
  String get novelSeriesCaptionEmpty;

  /// S21 V1 小说系列：目录 · 已加载 {count} 篇
  ///
  /// In zh, this message translates to:
  /// **'目录 · 已加载 {count} 篇'**
  String novelSeriesLoadedDirectory(String count);

  /// S21 V1 小说系列：共 {count} 篇
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 篇'**
  String novelSeriesCount(String count);

  /// S21 V1 小说系列：排序与序号仅对应已加载列表
  ///
  /// In zh, this message translates to:
  /// **'排序与序号仅对应已加载列表'**
  String get novelSeriesOrderHint;

  /// S21 V1 小说系列：正序
  ///
  /// In zh, this message translates to:
  /// **'正序'**
  String get novelSeriesAscending;

  /// S21 V1 小说系列：倒序
  ///
  /// In zh, this message translates to:
  /// **'倒序'**
  String get novelSeriesDescending;

  /// S21 V1 小说系列：从首篇开始阅读
  ///
  /// In zh, this message translates to:
  /// **'从首篇开始阅读'**
  String get novelSeriesFirst;

  /// S21 V1 小说系列：继续阅读
  ///
  /// In zh, this message translates to:
  /// **'继续阅读'**
  String get novelSeriesContinue;

  /// S21 V1 小说系列：在读
  ///
  /// In zh, this message translates to:
  /// **'在读'**
  String get novelSeriesReading;

  /// S21 V1 小说系列：已读
  ///
  /// In zh, this message translates to:
  /// **'已读'**
  String get novelSeriesRead;

  /// S21 V1 小说系列：首篇信息暂不可用
  ///
  /// In zh, this message translates to:
  /// **'首篇信息暂不可用'**
  String get novelSeriesStartUnknown;

  /// S21 V1 小说系列：返回小说推荐
  ///
  /// In zh, this message translates to:
  /// **'返回小说推荐'**
  String get novelSeriesReturnRecommendations;

  /// S21 V1 小说系列：还没有可读章节
  ///
  /// In zh, this message translates to:
  /// **'还没有可读章节'**
  String get novelSeriesEmpty;

  /// S21 V1 小说系列：重新加载可检查是否有可用内容。
  ///
  /// In zh, this message translates to:
  /// **'重新加载可检查是否有可用内容。'**
  String get novelSeriesEmptyHint;

  /// S21 V1 小说系列：小说系列加载失败
  ///
  /// In zh, this message translates to:
  /// **'小说系列加载失败'**
  String get novelSeriesLoadFailed;

  /// S21 V1 小说系列：已经保存的本机阅读位置不会改变。
  ///
  /// In zh, this message translates to:
  /// **'已经保存的本机阅读位置不会改变。'**
  String get novelSeriesLoadFailedHint;

  /// S21 V1 小说系列：此系列内容暂不可显示
  ///
  /// In zh, this message translates to:
  /// **'此系列内容暂不可显示'**
  String get novelSeriesBlocked;

  /// S21 V1 小说系列：此章节暂不可显示
  ///
  /// In zh, this message translates to:
  /// **'此章节暂不可显示'**
  String get novelSeriesChapterHidden;

  /// S21 V1 小说系列：章节暂时无法打开
  ///
  /// In zh, this message translates to:
  /// **'章节暂时无法打开'**
  String get novelSeriesChapterFailed;

  /// S21 V1 小说系列：正在打开…
  ///
  /// In zh, this message translates to:
  /// **'正在打开…'**
  String get novelSeriesOpening;

  /// S21 V1 小说系列：系列分享链接暂不可用
  ///
  /// In zh, this message translates to:
  /// **'系列分享链接暂不可用'**
  String get novelSeriesShareUnavailable;

  /// S21 V1 小说系列：本机阅读位置读取失败，重试
  ///
  /// In zh, this message translates to:
  /// **'本机阅读位置读取失败，重试'**
  String get novelSeriesLibraryFailed;

  /// S21 V1 小说系列：从首篇重新开始
  ///
  /// In zh, this message translates to:
  /// **'从首篇重新开始'**
  String get novelSeriesFirstMenu;

  /// S21 V1 小说系列：本页没有章节，可继续加载
  ///
  /// In zh, this message translates to:
  /// **'本页没有章节，可继续加载'**
  String get novelSeriesLoadedEmpty;

  /// S21 V1 小说系列：序号不代表系列总篇序号
  ///
  /// In zh, this message translates to:
  /// **'序号不代表系列总篇序号'**
  String get novelSeriesNotOfficial;

  /// S21 U2 小说空结果提示，不包含未支持的时间范围
  ///
  /// In zh, this message translates to:
  /// **'尝试减少关键词，或调整匹配方式与排序。'**
  String get novelDiscoveryEmptyHint;

  /// S21 U2 小说搜索输入提示
  ///
  /// In zh, this message translates to:
  /// **'输入关键词搜索小说，可在结果页调整匹配方式与时间排序。'**
  String get novelDiscoverySearchHint;

  /// S21 U2 小说筛选面板标题
  ///
  /// In zh, this message translates to:
  /// **'筛选'**
  String get novelDiscoveryFilterTitle;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'小说推荐'**
  String get novelDiscoveryTitle;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'小说排行'**
  String get novelDiscoveryRanking;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'阅读书架'**
  String get novelDiscoveryShelf;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'为你推荐'**
  String get novelDiscoveryForYou;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'更多推荐'**
  String get novelDiscoveryMore;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'刷新推荐'**
  String get novelDiscoveryRefresh;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'本周热门'**
  String get novelDiscoveryWeekly;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'查看周榜'**
  String get novelDiscoveryWeekAction;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'推荐暂时加载失败'**
  String get novelDiscoveryFailed;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'重试推荐'**
  String get novelDiscoveryRetry;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'周榜暂时加载失败'**
  String get novelDiscoveryWeekFailed;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'暂无小说'**
  String get novelDiscoveryEmpty;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'已加载内容暂不可显示'**
  String get novelDiscoveryHidden;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'推荐更新中'**
  String get novelDiscoveryUpdating;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get novelDiscoveryReset;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'匹配方式'**
  String get novelDiscoveryMatch;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'排序'**
  String get novelDiscoverySort;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'最新'**
  String get novelDiscoveryNewest;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'最早'**
  String get novelDiscoveryOldest;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'按关键词、匹配方式与时间排序重新搜索。暂不支持综合排序。'**
  String get novelDiscoveryFilterHint;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'应用筛选'**
  String get novelDiscoveryApply;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'清除关键词'**
  String get novelDiscoveryClearWord;

  /// S21 U2 小说推荐与搜索界面文案
  ///
  /// In zh, this message translates to:
  /// **'小说作品'**
  String get novelDiscoveryTagWorks;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'小说排行榜'**
  String get novelRankTitle;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get novelRankRecommended;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'新人'**
  String get novelRankRookie;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'最新榜单'**
  String get novelRankLatest;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'选择日期'**
  String get novelRankChooseDate;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'上个月'**
  String get novelRankPreviousMonth;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'下个月'**
  String get novelRankNextMonth;

  /// Month shown by the novel ranking date picker
  ///
  /// In zh, this message translates to:
  /// **'{year}年{month}月'**
  String novelRankMonthHeading(int year, int month);

  /// Calendar date selected for the novel ranking query
  ///
  /// In zh, this message translates to:
  /// **'{year}年{month}月{day}日'**
  String novelRankDateHeading(int year, int month, int day);

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'一 二 三 四 五 六 日'**
  String get novelRankWeekdays;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'按所选日期查询，未发布的榜单可能为空。'**
  String get novelRankDateHint;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'查看榜单'**
  String get novelRankView;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'序号仅表示当前列表顺序'**
  String get novelRankSourceOrder;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'序号 {order}'**
  String novelRankOrder(String order);

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'收藏数 {count}'**
  String novelRankBookmarks(String count);

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'收藏数未知'**
  String get novelRankUnknownCount;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'{count} 字'**
  String novelRankLength(String count);

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get novelRankMore;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'追加失败 · 点击重试'**
  String get novelRankMoreFailed;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'分页已停止 · 重新加载'**
  String get novelRankRestart;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'榜单加载失败'**
  String get novelRankFailed;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'已加载内容暂不可显示'**
  String get novelRankHidden;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'内容设置已隐藏这些小说，可查询其他日期或继续加载。'**
  String get novelRankHiddenBody;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'所选榜单暂无内容'**
  String get novelRankEmpty;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'可以选择其他日期，或返回最新榜单。'**
  String get novelRankEmptyBody;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'当前榜单分类和日期已保留。'**
  String get novelRankRetained;

  /// Novel ranking page and calendar interaction.
  ///
  /// In zh, this message translates to:
  /// **'选择其他日期'**
  String get novelRankChooseOther;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'章节'**
  String get mangaSeriesChapterTab;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'简介'**
  String get mangaSeriesSynopsisTab;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'更新记录'**
  String get mangaSeriesUpdatesTab;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'作品简介'**
  String get mangaSeriesSynopsisHeading;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'暂无系列简介'**
  String get mangaSeriesNoSynopsis;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'—'**
  String get mangaSeriesUnknown;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已读话数'**
  String get mangaSeriesReadCount;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'状态'**
  String get mangaSeriesStatus;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'更新'**
  String get mangaSeriesUpdated;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已加载章节的发布时间'**
  String get mangaSeriesLatestKnown;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已加载章节暂无发布时间'**
  String get mangaSeriesNoUpdates;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'目录'**
  String get mangaSeriesDirectory;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'查看全部章节'**
  String get mangaSeriesAllChapters;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'排序仅作用于已加载章节'**
  String get mangaSeriesOnlyLoaded;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已显示 {count} 话'**
  String mangaSeriesLoaded(String count);

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'加载更多章节'**
  String get mangaSeriesMore;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 话'**
  String mangaSeriesCount(String count);

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已加入追更书架，可从“我的”继续阅读。'**
  String get mangaSeriesFollowingAdded;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已取消追更，收藏与阅读位置已保留。'**
  String get mangaSeriesFollowingRemoved;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'取消追更此系列？'**
  String get mangaSeriesUnfollowTitle;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'《{title}》将从追更书架移除，已收藏的作品和本机阅读位置会保留。'**
  String mangaSeriesUnfollowBody(String title);

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'登录后追更漫画'**
  String get mangaSeriesLoginTitle;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'登录 Pixiv 账号后可追更系列，当前公开章节仍可继续阅读。'**
  String get mangaSeriesLoginBody;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'这一话暂时无法打开'**
  String get mangaSeriesUnavailableTitle;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'你可以返回目录阅读其他可访问的章节。'**
  String get mangaSeriesUnavailableBody;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'返回漫画目录'**
  String get mangaSeriesReturnDirectory;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法分享此系列'**
  String get mangaSeriesShareUnavailable;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'此系列暂不可见'**
  String get mangaSeriesHidden;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'在读'**
  String get mangaSeriesReading;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已读'**
  String get mangaSeriesCompleted;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'开始阅读'**
  String get mangaSeriesStart;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'继续阅读'**
  String get mangaSeriesContinue;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'从第一话阅读'**
  String get mangaSeriesFirst;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'系列'**
  String get mangaSeriesSeriesBadge;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'暂无可用封面'**
  String get mangaSeriesNoCover;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'暂无可用章节'**
  String get mangaSeriesNoChapters;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'系列暂时无法加载'**
  String get mangaSeriesLoadFailed;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'阅读记录暂时无法读取'**
  String get mangaSeriesLibraryFailed;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'正在检查章节'**
  String get mangaSeriesOpenPending;

  /// Manga series detail interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'浏览漫画推荐'**
  String get mangaSeriesPermissionRecovery;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'小说'**
  String get novelDetailHeading;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'展开简介'**
  String get novelCaptionExpand;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'收起简介'**
  String get novelCaptionCollapse;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'作者其他小说'**
  String get novelAuthorOthers;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'目录'**
  String get novelDetailCatalog;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'查看全部'**
  String get novelDetailAll;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'所属系列'**
  String get novelDetailSeries;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'独立篇章'**
  String get novelDetailNoSeries;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'在读'**
  String get novelDetailReading;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'小说详情加载失败'**
  String get novelDetailLoadFailed;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'作品内容暂时无法获取，请稍后重试。'**
  String get novelDetailLoadMessage;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'这篇小说暂时无法查看'**
  String get novelDetailUnavailable;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'作品可能已删除、设为非公开，或当前账号没有访问权限。'**
  String get novelDetailUnavailableMessage;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'登录后收藏小说'**
  String get novelBookmarkLoginTitle;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'登录 Pixiv 账号后可收藏小说。当前小说的公开内容仍可继续阅读。'**
  String get novelBookmarkLoginBody;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get novelGoLogin;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get novelReload;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'自定义收藏'**
  String get novelBookmarkEdit;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，范围和标签已保留'**
  String get novelBookmarkFailed;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'保存结果待确认，请重新读取；不会重复提交。'**
  String get novelBookmarkUncertain;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已选收藏标签'**
  String get novelBookmarkSelected;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'添加标签，回车确认'**
  String get novelBookmarkInput;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'最多 10 个'**
  String get novelBookmarkLimit;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'公开收藏会显示在个人主页，可随时更改'**
  String get novelBookmarkPublicNote;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'私密收藏仅自己可见，可随时更改'**
  String get novelBookmarkPrivateNote;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'收藏到公开'**
  String get novelBookmarkSavePublic;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'收藏到私密'**
  String get novelBookmarkSavePrivate;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已公开收藏'**
  String get novelBookmarkSavedPublic;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'已私密收藏'**
  String get novelBookmarkSavedPrivate;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'作品标签'**
  String get novelBookmarkSuggestions;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get novelDetailShare;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get novelDetailCopy;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器打开'**
  String get novelDetailOfficial;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'操作未完成，请重试'**
  String get novelDetailActionFailed;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'链接已复制'**
  String get novelDetailCopied;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get novelDetailMore;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'部分内容暂时无法获取'**
  String get novelDetailModuleFailed;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'暂无其他小说'**
  String get novelDetailNoOthers;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'未选择标签'**
  String get novelDetailNoTags;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'收藏已确认，默认范围未保存。可重试保存偏好。'**
  String get novelBookmarkPreferenceFailed;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'重新读取收藏状态'**
  String get novelBookmarkVerify;

  /// Novel detail and bookmark interaction copy.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get novelBookmarkRemove;

  /// No description provided for @favoritesUnknownResult.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项取消结果待核对，核对前不会再次发送取消请求。'**
  String favoritesUnknownResult(String count);

  /// Read-only reconciliation for uncertain batch removal.
  ///
  /// In zh, this message translates to:
  /// **'核对取消结果'**
  String get favoritesReconcile;

  /// No description provided for @favoritesTagsScope.
  ///
  /// In zh, this message translates to:
  /// **'{visibility}收藏 · 已加载 {count} 个标签'**
  String favoritesTagsScope(String visibility, String count);

  /// Search only bookmark tags already loaded.
  ///
  /// In zh, this message translates to:
  /// **'搜索已加载标签'**
  String get favoritesSearchLoadedTags;

  /// No matches among loaded tags; suggest another search without promising more pages.
  ///
  /// In zh, this message translates to:
  /// **'已加载标签中没有匹配项，请尝试其他关键词。'**
  String get favoritesNoLoadedTagMatch;

  /// Bookmark tag source note.
  ///
  /// In zh, this message translates to:
  /// **'标签来自 Pixiv 收藏数据，与本地合集无关。'**
  String get favoritesTagsSource;

  /// M downloads actual local usage card title
  ///
  /// In zh, this message translates to:
  /// **'存储空间'**
  String get downloadManageStorage;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get downloadManageToday;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'更早'**
  String get downloadManageEarlier;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get downloadManagePaused;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'全部暂停'**
  String get downloadManagePauseAll;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'全部重试'**
  String get downloadManageRetryAll;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'重试只补失败页，已完成的图片不会重复下载。'**
  String get downloadManageRetryHint;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'{count} 张 · {bytes}'**
  String downloadManageFileMeta(String count, String bytes);

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'已知可释放体积'**
  String get downloadManageKnownBytes;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'已知 {bytes}'**
  String downloadManageKnownOnly(String bytes);

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'未完成文件的实际体积可能更大。只清理所选本机内容，相册或系统“文件”副本不受影响。'**
  String get downloadManageCleanupNote;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'超出的任务会排队'**
  String get downloadManageQueueHint;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'原图更清晰，占用更多空间'**
  String get downloadManageQualityHint;

  /// S21 M1/M5–M9 download management design and scoped actions
  ///
  /// In zh, this message translates to:
  /// **'下载内容仅保存在本机，不会同步到 Pixiv 账号。'**
  String get downloadManageLocalOnly;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'自定义收藏'**
  String get detailCustomBookmark;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'收藏到公开'**
  String get detailBookmarkPublic;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'收藏到私密'**
  String get detailBookmarkPrivate;

  /// No description provided for @detailBookmarkCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 收藏'**
  String detailBookmarkCount(int count);

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'最多 10 个'**
  String get detailTagLimit;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'添加标签，回车确认'**
  String get detailTagInput;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏标签'**
  String get detailEmptyTags;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'添加标签后，收藏会出现在对应标签下'**
  String get detailEmptyTagsHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get detailSuggestedTags;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'显示在个人主页，任何人可见'**
  String get detailPublicHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'仅自己可见，可随时更改'**
  String get detailPrivateHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'收藏结果尚未确认，请先核对，避免重复写入。'**
  String get detailBookmarkUncertain;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'分享作品'**
  String get detailShareTitle;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'系统分享'**
  String get detailSystemShare;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get detailCopyLink;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'生成海报'**
  String get detailPoster;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'二维码'**
  String get detailQr;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'海报生成尚未接入'**
  String get detailPosterUnavailable;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'二维码生成尚未接入'**
  String get detailQrUnavailable;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'海报与二维码生成暂不可用'**
  String get detailShareExtrasUnavailable;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'在浏览器打开'**
  String get detailOpenBrowser;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'在 pixiv.net 查看原作品'**
  String get detailOpenBrowserHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'将跳转 Pixiv 网页处理'**
  String get detailReportHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'操作未完成，请重试'**
  String get detailActionFailed;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'已复制作品链接'**
  String get detailLinkCopied;

  /// Y3 explicit bookmark rejection with confirmed rollback
  ///
  /// In zh, this message translates to:
  /// **'收藏未完成，当前状态已恢复'**
  String get actionFeedbackBookmarkRestored;

  /// Y3 uncertain write must be reconciled without replay
  ///
  /// In zh, this message translates to:
  /// **'收藏结果待确认，请先核对状态'**
  String get actionFeedbackBookmarkUncertain;

  /// Y3 download job accepted, not proof of completed file
  ///
  /// In zh, this message translates to:
  /// **'已加入下载队列'**
  String get actionFeedbackDownloadQueued;

  /// Y3 repeated save did not enqueue the same pages again
  ///
  /// In zh, this message translates to:
  /// **'已在下载列表中'**
  String get actionFeedbackDownloadExisting;

  /// Y3 local download persistence failed
  ///
  /// In zh, this message translates to:
  /// **'本机保存失败，可稍后重试'**
  String get actionFeedbackLocalSaveFailed;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'插画'**
  String get detailIllustration;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'漫画'**
  String get detailManga;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'动图'**
  String get detailAnimation;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'作品'**
  String get detailUnknownKind;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'AI生成'**
  String get detailAi;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'投稿'**
  String get detailPublished;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'作品说明翻译尚未接入'**
  String get detailTranslationUnavailable;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'点赞数据与写入尚未接入'**
  String get detailLikeUnavailable;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'浏览次数'**
  String get detailViews;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'已公开收藏'**
  String get detailPublicSaved;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'已私密收藏'**
  String get detailPrivateSaved;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'收藏行为'**
  String get detailBookmarkBehavior;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'默认可见性与点击行为，仅保存在本机。'**
  String get detailBookmarkBehaviorHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'默认可见性'**
  String get detailDefaultVisibility;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'沿用上一次收藏的可见性'**
  String get detailLastVisibilityHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'点击与提示'**
  String get detailClickAndNotice;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'长按打开收藏设置'**
  String get detailLongPress;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'添加标签或修改可见性'**
  String get detailLongPressHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'已启用'**
  String get detailEnabled;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'显示可关闭的收藏成功提示'**
  String get detailNoticeHint;

  /// S21 artwork detail and action UI
  ///
  /// In zh, this message translates to:
  /// **'Pixiv 无账号级默认可见性设置，偏好仅保存在本机；长按收藏可修改可见性和标签。'**
  String get detailBookmarkBehaviorNote;

  /// Unsaved session credential indicator
  ///
  /// In zh, this message translates to:
  /// **'本次会话已填写；输入可更换'**
  String get translationSessionKey;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'AI 翻译'**
  String get translationTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'管理厂商与漫画翻译模型'**
  String get translationSubtitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'添加厂商后，选择一个文字翻译模型'**
  String get translationEmptySubtitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'厂商配置'**
  String get translationVendorTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'独立保存此厂商的地址、凭据与模型'**
  String get translationVendorSubtitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'当前使用'**
  String get translationCurrent;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'待启用'**
  String get translationPending;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'未配置'**
  String get translationUnconfigured;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'最近测试通过'**
  String get translationCurrentPassed;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'模型厂商'**
  String get translationVendors;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get translationAdd;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'添加厂商'**
  String get translationAddVendor;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'切换模型'**
  String get translationSwitch;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'测试模型'**
  String get translationTest;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'切换只影响下一次翻译，已完成的译文会保留。'**
  String get translationChangeNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'翻译时会将识别到的文字发送给当前厂商。'**
  String get translationDataNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get translationDone;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'返回漫画'**
  String get translationReturn;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'从阅读器进入时，完成后回到原阅读位置'**
  String get translationReturnNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'先添加一个模型厂商'**
  String get translationEmptyTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'支持多个厂商，也可以使用自定义兼容服务。'**
  String get translationEmptyNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'填写厂商配置'**
  String get translationStep1;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'服务地址与 API Key 按厂商要求填写'**
  String get translationStep1Note;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'选择或添加模型'**
  String get translationStep2;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'从服务获取列表，或手动输入模型 ID'**
  String get translationStep2Note;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'测试后启用'**
  String get translationStep3;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'用示例短句确认模型可以回复'**
  String get translationStep3Note;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'只有主动开始翻译，才会发送漫画中识别到的文字。'**
  String get translationSendNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'暂不设置'**
  String get translationSkip;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get translationName;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'接口协议'**
  String get translationProtocol;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'服务地址 · Base URL'**
  String get translationBaseUrl;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'API Key'**
  String get translationApiKey;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'已保存；输入新 Key 即可更换'**
  String get translationSavedKey;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'Key 仅保存在本机；不同厂商分别管理。'**
  String get translationKeyNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'已显示当前输入，离开页面后自动隐藏。'**
  String get translationKeyVisible;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'显示当前输入'**
  String get translationShowKey;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'隐藏当前输入'**
  String get translationHideKey;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'保存配置后可稍后测试；测试通过才能启用。'**
  String get translationSaveNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'保存配置'**
  String get translationSave;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'测试仅发送示例短句，可能产生少量用量。'**
  String get translationUsage;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'选择或添加模型'**
  String get translationNoModel;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'添加模型厂商'**
  String get translationAddTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'选择模板，再填写自己的服务配置'**
  String get translationTemplateNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'模板仅预填接口，模型以你的服务为准。'**
  String get translationTemplateFooter;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'自定义兼容服务'**
  String get translationCustom;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'手动填写地址与协议'**
  String get translationCustomNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'通义千问'**
  String get translationQwen;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'OpenAI 兼容'**
  String get translationCompatible;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'尚未接入'**
  String get translationUnavailable;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'切换翻译模型'**
  String get translationSwitchTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'先选择厂商，再选择模型'**
  String get translationSwitchSubtitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'选择测试模型'**
  String get translationChooseTest;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'搜索模型名称或 ID'**
  String get translationSearch;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'获取模型'**
  String get translationDiscover;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'手动添加'**
  String get translationManual;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'已选择 · 尚未测试'**
  String get translationSelected;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'测试通过'**
  String get translationTested;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'尚未测试'**
  String get translationUntested;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'所选模型需要先测试'**
  String get translationNeedTest;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'获取模型只读取列表，不验证翻译能力。'**
  String get translationDiscoverNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'获取模型的用量规则以服务方为准。'**
  String get translationListUsage;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'测试并切换'**
  String get translationTestSwitch;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'使用此模型'**
  String get translationUse;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'选用此模型'**
  String get translationPick;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配模型，可获取列表或手动添加。'**
  String get translationEmptyModels;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'服务返回空列表，已保留现有模型。'**
  String get translationNoResults;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'手动添加模型'**
  String get translationManualTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'模型未列出时，可输入完整模型 ID'**
  String get translationManualSubtitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'模型 ID'**
  String get translationModelId;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'显示名称（可选）'**
  String get translationModelName;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'请按服务方提供的 ID 填写，添加后仍需测试。'**
  String get translationModelNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'添加到此厂商'**
  String get translationAddModel;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'按服务方的接口文档选择'**
  String get translationProtocolNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'更改协议后，需要重新获取模型并测试。'**
  String get translationProtocolChange;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'使用此协议'**
  String get translationUseProtocol;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'服务方明确无需 API Key'**
  String get translationNoAuth;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'测试翻译模型'**
  String get translationTestTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'使用固定短句，不发送当前漫画'**
  String get translationTestSubtitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'示例原文 · 英语 → 简体中文'**
  String get translationSample;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'模型回复'**
  String get translationReply;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'等待模型回复…'**
  String get translationWaiting;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'未收到回复'**
  String get translationNoReply;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'正在测试模型…'**
  String get translationTesting;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'正在验证当前配置的模型响应，可随时取消。'**
  String get translationTestingNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'已收到有效翻译回复，可以保存并启用。'**
  String get translationPassedNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'保存并使用'**
  String get translationSaveUse;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'取消测试'**
  String get translationCancelTest;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'修改配置'**
  String get translationModify;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'重新测试'**
  String get translationRetry;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get translationCancel;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get translationClose;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'请填写有效名称、HTTPS 地址、凭据和模型；模型 ID 不能重复或含空白。'**
  String get translationInvalid;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'此协议尚未接入，请选择已支持的 Chat Completions。'**
  String get translationUnsupported;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'认证失败 · 401'**
  String get translationAuthFailure;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'请检查此厂商的 API Key，修改后重新测试。'**
  String get translationAuthNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'服务拒绝访问，请检查模型权限。'**
  String get translationPermission;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'模型或接口不存在，请核对地址和完整模型 ID。'**
  String get translationMissing;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁，请稍后手动重试。'**
  String get translationRate;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'连接失败，请检查服务地址与网络。'**
  String get translationNetwork;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'请求超时，可稍后重新测试。'**
  String get translationTimeout;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'未取得有效文本回复，请检查模型是否支持文字翻译。'**
  String get translationEmptyReply;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'响应格式不受支持，请核对接口协议。'**
  String get translationMalformed;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'无法保存或读取配置，请重试。'**
  String get translationStorage;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'配置已变更，请重新载入后编辑。'**
  String get translationConflict;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'保存结果未能确认，请重新载入核对，暂不可重复保存。'**
  String get translationUnknown;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get translationCancelled;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'重新载入'**
  String get translationReload;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'放弃未保存配置？'**
  String get translationDiscardTitle;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'当前会话的未保存内容将被清除。'**
  String get translationDiscardNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'放弃并返回'**
  String get translationDiscard;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'继续编辑'**
  String get translationKeep;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'还有未保存的厂商配置'**
  String get translationDraftNotice;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'模型仅提供文字翻译；漫画识别与译文覆盖尚未接入，当前继续阅读原图。'**
  String get translationReaderNote;

  /// AI translation settings O48–O58
  ///
  /// In zh, this message translates to:
  /// **'服务设置'**
  String get translationReaderSettings;

  /// Vendor model count
  ///
  /// In zh, this message translates to:
  /// **'{count} 个模型 · {status}'**
  String translationVendorSummary(int count, String status);

  /// Measured duration
  ///
  /// In zh, this message translates to:
  /// **'测试通过 · {seconds} 秒'**
  String translationPassedTime(String seconds);

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'本地演示 · 预设日语对白'**
  String get mangaDemoReady;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'仅用内置样例模拟识别和翻译，不上传图片。'**
  String get mangaDemoDisclosure;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'点译文可看原文，也可随时切回原图。'**
  String get mangaDemoHint;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'演示仅支持《窗与庭院》中的内置页面。'**
  String get mangaDemoUnsupported;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'继续阅读已译页面'**
  String get mangaDemoContinue;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'{language} · 演示'**
  String mangaDemoTarget(String language);

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'本地演示 · 仅用示例内容，不会实际发送'**
  String get feedbackDemoIntro;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'无需填写真实邮箱'**
  String get feedbackDemoContact;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'仅附带模拟版本信息'**
  String get feedbackDemoEnvironment;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'选择内置示例，最多 3 张'**
  String get feedbackDemoAttachments;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'选择示例截图'**
  String get feedbackDemoChoose;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟提交'**
  String get feedbackDemoSubmit;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'演示提交成功'**
  String get feedbackDemoSuccess;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'这是本地演示回执。\n反馈和附件均未发送。'**
  String get feedbackDemoThanks;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟提交失败，填写内容已保留，请重试。'**
  String get feedbackDemoRejected;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'重新模拟提交'**
  String get feedbackDemoRetry;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'正在模拟提交…'**
  String get feedbackDemoSending;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'已取消模拟提交，填写内容已保留。'**
  String get feedbackDemoCanceled;

  /// S21 local sample interaction
  ///
  /// In zh, this message translates to:
  /// **'示例截图 {number}'**
  String feedbackDemoSample(String number);

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'反馈问题'**
  String get feedbackTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'问题与建议，都可以在这里告诉我们'**
  String get feedbackSubtitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'反馈类型'**
  String get feedbackType;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'功能异常'**
  String get feedbackProblem;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'体验建议'**
  String get feedbackSuggestion;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get feedbackOther;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'问题描述'**
  String get feedbackDescription;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'请描述操作步骤、预期结果与实际结果'**
  String get feedbackDescriptionHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'{count} / 1000'**
  String feedbackCounter(String count);

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'添加截图'**
  String get feedbackAttachments;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'选填，最多 3 张'**
  String get feedbackAttachmentsHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'{count} / 3'**
  String feedbackAttachmentsCount(String count);

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'截图 {number}'**
  String feedbackAttachmentLabel(String number);

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'移除截图 {number}'**
  String feedbackAttachmentRemove(String number);

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'联系方式 · 选填'**
  String get feedbackContact;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'填写邮箱，便于回复'**
  String get feedbackContactHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'附带运行环境'**
  String get feedbackEnvironment;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'应用版本与系统版本'**
  String get feedbackEnvironmentHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'提交反馈'**
  String get feedbackSubmit;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'重新提交'**
  String get feedbackRetry;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'正在提交…'**
  String get feedbackSending;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'正在选择截图…'**
  String get feedbackPicking;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'取消等待'**
  String get feedbackCancel;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'反馈已提交'**
  String get feedbackSuccess;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'感谢你的反馈。我们会查看问题描述，\n并在需要时通过你留下的方式联系。'**
  String get feedbackThanks;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'反馈类型  ·  {type}'**
  String feedbackReceiptType(String type);

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'返回设置'**
  String get feedbackDone;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'反馈服务尚未开放，填写内容已保留。'**
  String get feedbackUnavailable;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'请填写 1–1000 字的问题描述，联系方式最多 254 字。'**
  String get feedbackInvalid;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'当前无法选择截图，已有内容已保留。'**
  String get feedbackAttachmentUnavailable;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'最多添加 3 张 PNG、JPEG 或 WebP 图片，每张不超过 5 MiB。'**
  String get feedbackAttachmentInvalid;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'未能读取运行环境，请重试或关闭附带运行环境。'**
  String get feedbackEnvironmentUnavailable;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'提交失败，填写内容已保留，请重试。'**
  String get feedbackRejected;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'已取消，填写内容已保留。'**
  String get feedbackCanceled;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'尚未确认提交结果，请勿重复提交。填写内容已保留。'**
  String get feedbackUnknown;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'放弃这次反馈？'**
  String get feedbackDiscardTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'离开后将清除本次填写内容和附件。'**
  String get feedbackDiscardBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'提交结果尚未确认。离开不会撤回已发出的请求，也不会重新发送。'**
  String get feedbackDiscardUnknown;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'继续编辑'**
  String get feedbackKeep;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'放弃并离开'**
  String get feedbackDiscard;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'前往 GitHub 手动反馈'**
  String get feedbackManual;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'将打开公开的 GitHub Issues 页面。请自行检查并填写内容；本页草稿与附件不会自动带入。'**
  String get feedbackManualHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'版本、许可与项目信息'**
  String get aboutSubtitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'第三方 Pixiv 客户端 · 非官方'**
  String get aboutIdentity;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get aboutVersion;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'当前版本'**
  String get aboutCurrentVersion;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'来自当前安装包'**
  String get aboutInstalledVersion;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'获取最新功能与修复'**
  String get aboutUpdateHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'法律与项目'**
  String get aboutLegalGroup;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'查看使用的开源项目'**
  String get aboutLicenseHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'数据使用与隐私管理'**
  String get aboutPrivacyHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'使用规则与服务说明'**
  String get aboutTermsHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'在浏览器中打开项目仓库'**
  String get aboutProjectHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'当前版本使用的开源项目'**
  String get licensesSubtitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'开源项目'**
  String get licensesIntro;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'Pixivo 基于 Flutter 与以下开源包构建。'**
  String get licensesIntroHint;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'框架与状态'**
  String get licensesFramework;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'网络与数据'**
  String get licensesData;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'界面与本地化'**
  String get licensesInterface;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'其他依赖与字体'**
  String get licensesOther;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'正在读取许可…'**
  String get licensesLoading;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'许可读取失败，请重试。'**
  String get licensesFailed;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'当前安装包没有可用的许可条目。'**
  String get licensesEmpty;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'许可声明'**
  String get licensesNotices;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'当前安装包未提供此项目的许可正文。'**
  String get licensesUnavailable;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'了解数据的使用与管理方式'**
  String get informationPrivacySubtitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'使用 Pixivo 前，请了解以下约定'**
  String get termsSubtitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'账号、本机数据与网络连接'**
  String get privacySummaryTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'开发版隐私说明；正式政策将于发布前确认。'**
  String get privacySummary;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'账号与授权'**
  String get privacyAccountTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'登录通过 Pixiv 官方页面授权。凭据由平台安全存储保管，可在“账号与安全”中退出或清除本机登录信息。'**
  String get privacyAccountBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'本机记录与文件'**
  String get privacyLocalTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'浏览和搜索记录、阅读进度、下载任务与缓存按账号在本机管理。清理缓存不会删除主动下载的作品文件。'**
  String get privacyLocalBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'图片镜像服务'**
  String get privacyMirrorTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'启用自定义来源后，预览图片请求发往你选择的服务。登录授权与内容接口不使用图片镜像，下载仍走官方通道。'**
  String get privacyMirrorBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'数据管理与反馈'**
  String get privacyFeedbackTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'反馈服务尚未开放，不自动上传日志或账号信息。你可主动打开 GitHub 手动反馈；检查更新只访问公开 Releases。'**
  String get privacyFeedbackBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'关于 Pixivo'**
  String get termsSummaryTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'Pixivo 是非官方 Pixiv 客户端。此页为开发版使用说明，正式条款尚待发布确认。'**
  String get termsSummary;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'账号与平台规则'**
  String get termsAccountTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'账号授权和资料修改通过官方页面完成。使用账号相关功能时，请遵守来源平台的规则。'**
  String get termsAccountBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'作品与创作者'**
  String get termsCreatorsTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'作品及文章归各自权利人所有。保存、分享和使用内容前，请了解作者许可与来源平台规则。'**
  String get termsCreatorsBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'第三方图片服务'**
  String get termsServicesTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'自定义镜像仅用于图片连接。选择服务前，请了解其使用条件和隐私说明；服务可用性由提供方决定。'**
  String get termsServicesBody;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'功能与问题反馈'**
  String get termsFeedbackTitle;

  /// S21 feedback and about UI
  ///
  /// In zh, this message translates to:
  /// **'功能可能受平台、网络与账号权限影响。本机数据不是云端备份；反馈服务开放前可前往 GitHub 手动反馈。'**
  String get termsFeedbackBody;

  /// No description provided for @mirrorTestAuthCode.
  ///
  /// In zh, this message translates to:
  /// **'认证未通过（{code}）'**
  String mirrorTestAuthCode(int code);

  /// Ambiguous native storage write requires reload
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认保存结果，图片请求已暂停。请重新载入配置后继续。'**
  String get mirrorStorageUncertain;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'无认证'**
  String get mirrorAuthNone;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'认证方式'**
  String get mirrorAuthMethod;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'镜像专用令牌'**
  String get mirrorBearer;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'镜像专用用户名'**
  String get mirrorBasicUser;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'镜像专用密码'**
  String get mirrorBasicPassword;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'请求头'**
  String get mirrorApiHeader;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'查询参数'**
  String get mirrorApiQuery;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'参数名'**
  String get mirrorApiName;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'参数值'**
  String get mirrorApiValue;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'认证信息仅用于此镜像，安全保存在本机。'**
  String get mirrorAuthScope;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'自定义请求头'**
  String get mirrorHeaders;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'＋ 添加请求头'**
  String get mirrorHeaderAdd;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get mirrorHeaderRemove;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'仅按服务方文档填写；通常可以留空。'**
  String get mirrorHeadersHint;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'动态签名、网页登录型服务需专门适配。'**
  String get mirrorCompatibility;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get mirrorCollapse;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'展开'**
  String get mirrorExpand;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'显示此值'**
  String get mirrorShowValue;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'隐藏此值'**
  String get mirrorHideValue;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'请填写此字段。'**
  String get mirrorRequestRequired;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'格式不正确或包含不允许的字符。'**
  String get mirrorRequestInvalid;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'此请求头由应用管理，不能自定义。'**
  String get mirrorRequestForbidden;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'此名称与已有请求头或参数冲突。'**
  String get mirrorRequestDuplicate;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'最多添加 8 项请求头。'**
  String get mirrorRequestLimit;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'目标地址已变化，旧认证和请求头已停用。请确认目标后重新绑定，或重新填写。'**
  String get mirrorRequestBinding;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'将当前配置绑定到此地址'**
  String get mirrorRebind;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'正在读取此镜像的专用配置；读取失败时可重试。'**
  String get mirrorRequestLoad;

  /// No description provided for @mirrorRequestSummary.
  ///
  /// In zh, this message translates to:
  /// **'{method} · {count} 项请求头'**
  String mirrorRequestSummary(String method, int count);

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'请求地址模板'**
  String get mirrorTemplateLabel;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'\'{path}\' 原路径 · \'{url}\' 完整原地址\n\'{url_encoded}\' 编码后的原地址\n\'{url_base64}\' Base64URL 编码地址'**
  String get mirrorTemplateVariables;

  /// Dedicated mirror authentication editor
  ///
  /// In zh, this message translates to:
  /// **'填写有效模板并配置公开示例后显示。'**
  String get mirrorPreviewEmpty;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'添加自定义镜像'**
  String get mirrorAddTitle;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'编辑自定义镜像'**
  String get mirrorEditTitle;

  /// No description provided for @mirrorAddSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'已添加 {count}/5 · 测试通过后可保存'**
  String mirrorAddSubtitle(int count);

  /// No description provided for @mirrorEditSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'已添加 {count}/5 · {state}'**
  String mirrorEditSubtitle(int count, String state);

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'当前正在使用'**
  String get mirrorInUse;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'已保存的图片源'**
  String get mirrorNotInUse;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'名称（选填）'**
  String get mirrorName;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'如：我的图片源'**
  String get mirrorNamePlaceholder;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'留空时以镜像主机名显示'**
  String get mirrorNameHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'接入方式'**
  String get mirrorMapping;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'基础地址'**
  String get mirrorBase;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'URL 模板'**
  String get mirrorTemplate;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'HTTPS 基础地址'**
  String get mirrorBaseLabel;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'https://images.example.com'**
  String get mirrorBasePlaceholder;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'https://images.example.com/?url=\'{url_encoded}\''**
  String get mirrorTemplatePlaceholder;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'保留原图片路径，可填写服务要求的路径前缀。'**
  String get mirrorBaseHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'按服务文档填写，原图地址将自动替换变量。'**
  String get mirrorTemplateHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的 HTTPS 地址或受支持的模板。'**
  String get mirrorInvalid;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'请求预览 · 示例'**
  String get mirrorPreview;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'认证与请求头（选填）'**
  String get mirrorAdvanced;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'无需认证 · 未设置请求头'**
  String get mirrorPublic;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'专用认证与额外请求头尚未接入。'**
  String get mirrorAdvancedPending;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'测试连接'**
  String get mirrorTest;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'取消测试'**
  String get mirrorTestCancel;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'填写地址后可测试'**
  String get mirrorTestEmpty;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'尚未测试'**
  String get mirrorTestIdle;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'正在验证图片加载'**
  String get mirrorTestRunning;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'测试通过'**
  String get mirrorTestPassed;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'当前配置已验证'**
  String get mirrorTestSaved;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'连接超时'**
  String get mirrorTestTimeout;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'认证或权限验证失败'**
  String get mirrorTestAuth;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'响应不是有效图片'**
  String get mirrorTestImage;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'重定向目标不符'**
  String get mirrorTestRedirect;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'暂时无法连接'**
  String get mirrorTestUnavailable;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'测试已取消'**
  String get mirrorTestCancelled;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'验证结果已过期'**
  String get mirrorTestStale;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'公开测试样图尚未配置'**
  String get mirrorUnconfigured;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'登记公开缩略图和原图后才可测试并添加。'**
  String get mirrorUnconfiguredHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'支持直连图片服务；复杂规则可用 URL 模板。'**
  String get mirrorTestEmptyHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'验证公开示例图片能否正常加载。'**
  String get mirrorTestIdleHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'正在检查公开示例图片，可随时取消。'**
  String get mirrorTestRunningHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'缩略图与原图均可加载；改动连接配置需重测。'**
  String get mirrorTestPassedHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'地址未响应，请检查地址或网络后重试。'**
  String get mirrorTestTimeoutHint;

  /// Retry a custom image connection
  ///
  /// In zh, this message translates to:
  /// **'重新测试'**
  String get mirrorTestAgain;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'检查镜像专用令牌或服务端权限，然后重试。'**
  String get mirrorTestAuthHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'请检查地址映射或服务是否提供图片。'**
  String get mirrorTestImageHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'请填写最终服务的 HTTPS 地址后重试。'**
  String get mirrorTestRedirectHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'输入已保留，请重新测试当前连接配置。'**
  String get mirrorTestRetryHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'允许作为备用来源'**
  String get mirrorBackup;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'其他来源不可用时可使用此镜像'**
  String get mirrorBackupHint;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'保存并使用'**
  String get mirrorSaveUse;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'保存修改'**
  String get mirrorSaveChanges;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'移除此镜像'**
  String get mirrorRemove;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'移除此镜像？'**
  String get mirrorRemoveTitle;

  /// No description provided for @mirrorRemoveUsing.
  ///
  /// In zh, this message translates to:
  /// **'“{name}”正在使用。\n移除后将改用{target}。\n已下载的文件不受影响。'**
  String mirrorRemoveUsing(String name, String target);

  /// No description provided for @mirrorRemoveUnused.
  ///
  /// In zh, this message translates to:
  /// **'将移除“{name}”。\n已下载的文件不受影响。'**
  String mirrorRemoveUnused(String name);

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'移除并切换'**
  String get mirrorRemoveSwitch;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'最多保存 5 个镜像，请先编辑或移除已有项。'**
  String get mirrorCapacity;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'此镜像已存在，请编辑已有项。'**
  String get mirrorDuplicate;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'来源配置已变化，请重新载入配置后重试。'**
  String get mirrorConflict;

  /// Reload source configuration after a conflict
  ///
  /// In zh, this message translates to:
  /// **'重新载入配置'**
  String get mirrorReload;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'保存失败，旧来源和配置已保留，请重试。'**
  String get mirrorStorageError;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'来源配置尚未就绪，暂时不能保存。'**
  String get mirrorUnavailable;

  /// Public image source editor
  ///
  /// In zh, this message translates to:
  /// **'填写 HTTPS 地址，测试通过后保存使用。'**
  String get mirrorAddHint;

  /// O18 appearance group heading
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get appearanceGroupTitle;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'尚未提供'**
  String get appearanceLanguageUnavailable;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'原始语言'**
  String get appearanceOriginalLanguage;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'简体中文优先'**
  String get appearanceContentChinese;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'English 优先'**
  String get appearanceContentEnglish;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'日本語优先'**
  String get appearanceContentJapanese;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'繁體中文'**
  String get appearanceTraditionalChinese;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'内容语言'**
  String get appearanceContentLanguage;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'菜单与按钮的显示语言'**
  String get appearanceInterfaceLanguageSubtitle;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'优先显示的作品信息语言'**
  String get appearanceContentLanguageSubtitle;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'仅更改菜单、按钮和提示文字的语言。'**
  String get appearanceInterfaceLanguageNote;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'优先显示作品提供的对应语言文本，\n没有对应文本时保留原文。'**
  String get appearanceContentLanguageNote;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'语言设置未保存，已保留本次选择'**
  String get appearanceLanguageSaveFailed;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'阅读设置未保存，请重试'**
  String get appearanceReadingSaveFailed;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'账号已切换，请关闭后重新调整阅读字号。'**
  String get appearanceReadingAccountChanged;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'设置未保存，已恢复原值'**
  String get appearancePreferenceSaveFailed;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'字体大小'**
  String get appearanceFontSize;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'阅读字号'**
  String get appearanceReadingFont;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'阅读器纸张'**
  String get appearanceReadingPaper;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'小'**
  String get appearanceFontSmall;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get appearanceFontStandard;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'大'**
  String get appearanceFontLarge;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'在故事里，遇见新的世界。'**
  String get appearanceFontPreview;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'显示模式'**
  String get appearanceDisplayMode;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'减少页面切换与装饰动画'**
  String get appearanceReduceMotionNote;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'详情状态栏穿透'**
  String get appearanceImmersive;

  /// O18–O20 appearance and language settings
  ///
  /// In zh, this message translates to:
  /// **'仅影响作品详情页'**
  String get appearanceImmersiveNote;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'下载与存储'**
  String get storageDesignTitle;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'下载规格、离线文件与缓存'**
  String get storageDesignSubtitle;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'Pixivo 占用'**
  String get storageUsageTitle;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'本机可用 {size}'**
  String storageAvailable(String size);

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'离线下载 {size}'**
  String storageDownloadLegend(String size);

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'图片缓存 {size}'**
  String storageCacheLegend(String size);

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'统计当前账号的下载文件（含未完成文件）与当前图片缓存，不含安装包、数据库、其他账号及相册副本。数据为最近一次测量。'**
  String get storageUsageScope;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'存储统计暂不可用'**
  String get storageUsageUnavailable;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'刷新存储统计'**
  String get storageRefresh;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'下载清晰度'**
  String get storageQuality;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'仅影响新建的下载任务'**
  String get storageQualityNew;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'仅影响新任务，单次下载仍可调整；缺少规格时提示选择，不自动降级。'**
  String get storageQualityHelp;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'移动数据下暂停新任务'**
  String get storageWifiHelp;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'超出的任务会排队'**
  String get storageConcurrentHelp;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'存储'**
  String get storageGroup;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'应用专用目录 · pixivo_downloads'**
  String get storageLocation;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'下载管理'**
  String get storageManage;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'查看任务与离线文件'**
  String get storageManageHelp;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'缓存管理'**
  String get storageCacheManage;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'图片与临时文件'**
  String get storageCacheHelp;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'清理下载'**
  String get storageClean;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'删除离线文件与下载记录'**
  String get storageCleanHelp;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'清理当前账号的 {count} 个下载任务？'**
  String storageCleanConfirm(int count);

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'将停止所选任务并删除其离线文件和下载记录；相册副本与图片缓存保留。'**
  String get storageCleanMessage;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'下载已清理'**
  String get storageCleanDone;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'部分下载未清理，请到下载管理重试'**
  String get storageCleanFailed;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'下载服务暂不可用'**
  String get storageUnavailable;

  /// O16–O17 download and storage settings
  ///
  /// In zh, this message translates to:
  /// **'所选规格“{quality}”不可用，请明确选择一种可用规格。'**
  String storageMissingQuality(String quality);

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'启动与交互'**
  String get interactionTitle;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'启动首屏、收藏方式与操作反馈'**
  String get interactionSubtitle;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'启动'**
  String get interactionStartup;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'打开应用时'**
  String get interactionOpen;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'从后台返回时保留当前页面'**
  String get interactionResume;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'收藏行为'**
  String get interactionBookmarkGroup;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'默认收藏范围'**
  String get interactionBookmarkRange;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'仅保存在本机'**
  String get interactionLocal;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'上次使用'**
  String get interactionLastRange;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'点击心形直接收藏'**
  String get interactionDirect;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'关闭后点击打开收藏面板'**
  String get interactionDirectHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'收藏成功提示'**
  String get interactionNotice;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'显示收藏成功的轻提示'**
  String get interactionNoticeHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'震动反馈'**
  String get interactionHaptics;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'点赞时震动'**
  String get interactionLikeHaptics;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'操作成功后轻触反馈'**
  String get interactionLikeHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'收藏时震动'**
  String get interactionBookmarkHaptics;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'添加收藏成功后轻触反馈'**
  String get interactionBookmarkHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'长按心形始终可编辑收藏范围与标签。震动遵循系统设置，仅在操作成功后触发。'**
  String get interactionExplanation;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'设置未保存，已恢复原值'**
  String get interactionSaveFailed;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'收藏成功'**
  String get interactionSaved;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'启动首屏'**
  String get startupTitle;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get startupRecommended;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'插画'**
  String get startupIllustration;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'漫画'**
  String get startupManga;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'动图'**
  String get startupAnimation;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'小说'**
  String get startupNovel;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'发现'**
  String get startupDiscover;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get startupProfile;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'上次使用的主页'**
  String get startupLast;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'为你推荐的综合作品流'**
  String get startupRecommendedHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'推荐中的插画分类'**
  String get startupIllustrationHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'推荐中的漫画分类'**
  String get startupMangaHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'推荐中的动图分类'**
  String get startupAnimationHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'小说推荐与阅读入口'**
  String get startupNovelHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'探索标签、特辑与作者'**
  String get startupDiscoverHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'个人内容与本机入口'**
  String get startupProfileHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'记住推荐、发现或我的及所选分类'**
  String get startupLastHelp;

  /// O13–O15 startup and interaction copy
  ///
  /// In zh, this message translates to:
  /// **'从后台返回继续当前页；外部作品链接优先打开。'**
  String get startupExplanation;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'收藏与关注'**
  String get profileCollectionSection;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'阅读与下载'**
  String get profileReadingSection;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'关注画师'**
  String get profileFollowedArtists;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'悄悄关注'**
  String get profilePrivateFollowing;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'追更列表'**
  String get profileReadingShelf;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'本机内容'**
  String get profileLocalContent;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'查看本机记录'**
  String get profileLocalHistoryDescription;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'查看已保存的文件'**
  String get profileLocalDownloadsDescription;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'登录后查看收藏与关注'**
  String get profileSignInDescription;

  /// Z1.5 profile confirmed expired account title
  ///
  /// In zh, this message translates to:
  /// **'登录已过期'**
  String get profileExpiredTitle;

  /// Z1.5 profile expired account explanation
  ///
  /// In zh, this message translates to:
  /// **'重新登录后查看收藏与关注'**
  String get profileExpiredDescription;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'以游客身份体验'**
  String get profileEnterGuest;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'游客'**
  String get profileGuestTitle;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'游客模式'**
  String get profileGuestBadge;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'正在使用本机体验'**
  String get profileGuestDescription;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'登录后同步收藏与关注'**
  String get profileGuestSignInReason;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get profileGuestSignIn;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'账号功能'**
  String get profileAccountFeatures;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'登录 Pixiv 后使用'**
  String get profileAccountFeaturesDescription;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'作品'**
  String get profileWorkStat;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get profileBookmarkStat;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'关注'**
  String get profileFollowingStat;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'粉丝'**
  String get profileFollowerStat;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'暂不可用'**
  String get profileUnknownStat;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'个人简介'**
  String get profileIntroduction;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'在 Pixiv 修改资料'**
  String get profileOfficialEditorTitle;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'头像、昵称和个人简介在 Pixiv 官方页面修改，返回后更新资料。'**
  String get profileOfficialEditorDescription;

  /// Q1–Q4 profile design copy
  ///
  /// In zh, this message translates to:
  /// **'暂时无法进入游客模式，请重试'**
  String get profileGuestFailed;

  /// Settings overview introduction
  ///
  /// In zh, this message translates to:
  /// **'账号、内容与使用体验'**
  String get settingsOverviewDescription;

  /// Confirmed enabled preference summary on settings overview
  ///
  /// In zh, this message translates to:
  /// **'后台遮罩开'**
  String get settingsEnabled;

  /// Confirmed disabled preference summary on settings overview
  ///
  /// In zh, this message translates to:
  /// **'后台遮罩关'**
  String get settingsDisabled;

  /// Appearance settings introduction
  ///
  /// In zh, this message translates to:
  /// **'主题、阅读体验与显示语言'**
  String get appearanceOverviewDescription;

  /// Network settings introduction
  ///
  /// In zh, this message translates to:
  /// **'图片连接方式与浏览流量偏好'**
  String get networkOverviewDescription;

  /// Decorative light and dark theme preview
  ///
  /// In zh, this message translates to:
  /// **'主题预览'**
  String get themePreviewLabel;

  /// Appearance theme selector
  ///
  /// In zh, this message translates to:
  /// **'主题'**
  String get themeSettingLabel;

  /// Compact system theme option
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get systemAppearanceShort;

  /// Novel reading font size setting
  ///
  /// In zh, this message translates to:
  /// **'小说字号'**
  String get novelFontSizeLabel;

  /// Novel reading background setting
  ///
  /// In zh, this message translates to:
  /// **'阅读背景'**
  String get novelBackgroundLabel;

  /// English content language, written in its own language
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get english;

  /// Artwork card screen reader label
  ///
  /// In zh, this message translates to:
  /// **'{title}，{artist}'**
  String artworkCardDescription(String title, String artist);

  /// Default artist page failure
  ///
  /// In zh, this message translates to:
  /// **'作者资料加载失败'**
  String get artistLoadFailed;

  /// Empty artwork results
  ///
  /// In zh, this message translates to:
  /// **'没有找到作品'**
  String get noArtworks;

  /// Initial artwork loading failure
  ///
  /// In zh, this message translates to:
  /// **'作品加载失败'**
  String get artworkLoadFailed;

  /// Profile identity fallback
  ///
  /// In zh, this message translates to:
  /// **'已登录'**
  String get signedIn;

  /// Screen reader label for a missing image
  ///
  /// In zh, this message translates to:
  /// **'图片不可用'**
  String get imageUnavailable;

  /// Bookmark operation in progress
  ///
  /// In zh, this message translates to:
  /// **'正在保存收藏'**
  String get bookmarkSaving;

  /// Bookmark read in progress
  ///
  /// In zh, this message translates to:
  /// **'正在确认收藏状态'**
  String get bookmarkChecking;

  /// Unknown bookmark state
  ///
  /// In zh, this message translates to:
  /// **'收藏状态未知'**
  String get bookmarkUnknown;

  /// Known unbookmarked state
  ///
  /// In zh, this message translates to:
  /// **'未收藏'**
  String get notBookmarked;

  /// Failed to restore application preferences
  ///
  /// In zh, this message translates to:
  /// **'设置读取失败，请重新读取'**
  String get settingsReadFailed;

  /// Failed to persist application preferences
  ///
  /// In zh, this message translates to:
  /// **'设置保存失败，已保留原设置，请重试'**
  String get settingsWriteFailed;

  /// User canceled release check
  ///
  /// In zh, this message translates to:
  /// **'已取消检查'**
  String get releaseCheckCanceled;

  /// Release check failed
  ///
  /// In zh, this message translates to:
  /// **'更新检查失败，请稍后重试'**
  String get releaseCheckFailed;

  /// UI copy from lib/app/router.dart
  ///
  /// In zh, this message translates to:
  /// **'推荐作者'**
  String get recommendedArtists;

  /// UI copy from lib/app/router.dart
  ///
  /// In zh, this message translates to:
  /// **'私密关注'**
  String get privateFollowing;

  /// UI copy from lib/app/router.dart
  ///
  /// In zh, this message translates to:
  /// **'关注作者'**
  String get followedArtists;

  /// UI copy from lib/app/router.dart
  ///
  /// In zh, this message translates to:
  /// **'粉丝'**
  String get followers;

  /// UI copy from lib/app/router.dart
  ///
  /// In zh, this message translates to:
  /// **'好 P 友'**
  String get friends;

  /// UI copy from lib/app/router.dart
  ///
  /// In zh, this message translates to:
  /// **'页面不存在'**
  String get routerTitle;

  /// UI copy from lib/app/router.dart
  ///
  /// In zh, this message translates to:
  /// **'返回推荐'**
  String get routerChild;

  /// UI copy from lib/app/widgets/app_shell.dart
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get navigationHome;

  /// UI copy from lib/app/widgets/app_shell.dart
  ///
  /// In zh, this message translates to:
  /// **'发现'**
  String get navigationDiscover;

  /// UI copy from lib/app/widgets/app_shell.dart
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get navigationProfile;

  /// UI copy from lib/features/artists/presentation/artist_failure_message.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后查看作者与关系'**
  String get artistFailureMessageTitle;

  /// UI copy from lib/features/artists/presentation/artist_failure_message.dart
  ///
  /// In zh, this message translates to:
  /// **'登录 Pixiv'**
  String get artistFailureMessageChild;

  /// UI copy from lib/features/artists/presentation/artist_failure_message.dart
  ///
  /// In zh, this message translates to:
  /// **'作者不存在或资料已不可见'**
  String get artistFailureMessageBuild;

  /// UI copy from lib/features/artists/presentation/artist_failure_message.dart
  ///
  /// In zh, this message translates to:
  /// **'暂时无法查看这部分资料'**
  String get artistFailureMessageBuild2;

  /// UI copy from lib/features/artists/presentation/artist_failure_message.dart
  ///
  /// In zh, this message translates to:
  /// **'请求较频繁，请稍后再试'**
  String get artistFailureMessageBuild3;

  /// UI copy from lib/features/artists/presentation/artist_failure_message.dart
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'管理关注'**
  String get artistFollowButtonChild;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'公开关注'**
  String get artistFollowButtonTitle;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'其他人可以在你的关注列表中看到这位作者'**
  String get artistFollowButtonSubtitle;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'仅自己可见'**
  String get artistFollowButtonSubtitle2;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'取消关注'**
  String get artistFollowButtonTitle2;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后关注'**
  String get artistFollowButtonChild2;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'正在保存'**
  String get artistFollowButtonBuild;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'正在确认'**
  String get artistFollowButtonBuild2;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'确认关注状态'**
  String get artistFollowButtonBuild3;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'已私密关注'**
  String get artistFollowButtonBuild4;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'已关注'**
  String get artistFollowButtonBuild5;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'关注'**
  String get artistFollowButtonBuild6;

  /// UI copy from lib/features/artists/presentation/artist_follow_button.dart
  ///
  /// In zh, this message translates to:
  /// **'同步失败，重试确认'**
  String get artistFollowButtonChild3;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'仅可查看自己的私密关注'**
  String get artistListPageTitle;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载作者'**
  String get artistListPageSemanticsLabel;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者列表加载失败'**
  String get artistListPageTitle2;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在刷新作者'**
  String get artistListPageSemanticsLabel2;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，已保留当前列表'**
  String get artistListPageChildren;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试刷新'**
  String get retryRefresh;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'没有找到作者'**
  String get artistListPageTitle3;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无作者'**
  String get artistListPageTitle4;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'分页数据暂时无法继续'**
  String get artistListPageTitle5;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新刷新'**
  String get refreshAgain;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'更多作者加载失败'**
  String get artistListPageTitle6;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'继续加载'**
  String get continueLoading;

  /// UI copy from lib/features/artists/presentation/artist_list_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get loadMore;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者主页'**
  String get artistPageTitle;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者漫画系列'**
  String get artistPageTooltip;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'缺少作者信息'**
  String get artistPageTitle2;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载作者资料'**
  String get artistPageSemanticsLabel;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无可展示的插画'**
  String get artistPageEmptyTitle;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无可展示的漫画'**
  String get artistPageEmptyTitle2;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'插画'**
  String get illustrations;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'漫画'**
  String get manga;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'未知作者'**
  String get unknownArtist;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'此作者已被官方屏蔽，作品显示为占位。'**
  String get artistPageChildren;

  /// UI copy from lib/features/artists/presentation/artist_page.dart
  ///
  /// In zh, this message translates to:
  /// **'解除官方屏蔽'**
  String get artistPageChild;

  /// UI copy from lib/features/artists/presentation/artist_page.dart; placeholders: detail.followingCount
  ///
  /// In zh, this message translates to:
  /// **'关注 {value1}'**
  String artistPageChild2(String value1);

  /// UI copy from lib/features/artists/presentation/artist_page.dart; placeholders: detail.myPixivCount
  ///
  /// In zh, this message translates to:
  /// **'好 P 友 {value1}'**
  String artistPageChild3(String value1);

  /// UI copy from lib/features/artists/presentation/artist_row.dart
  ///
  /// In zh, this message translates to:
  /// **'查看作品'**
  String get artistRowLabel;

  /// UI copy from lib/features/artists/presentation/artist_row.dart; placeholders: works[index].title
  ///
  /// In zh, this message translates to:
  /// **'查看作品 {value1}'**
  String artistRowLabel2(String value1);

  /// UI copy from lib/features/artists/presentation/following_page.dart
  ///
  /// In zh, this message translates to:
  /// **'关注动态'**
  String get followingPageTitle;

  /// UI copy from lib/features/artists/presentation/following_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无关注动态'**
  String get followingPageEmptyTitle;

  /// UI copy from lib/features/artists/presentation/following_page.dart
  ///
  /// In zh, this message translates to:
  /// **'关注画师后，在这里浏览他们的新作。'**
  String get followingPageEmptyMessage;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作品详情'**
  String get artworkDetailPageTitle;

  /// Compact visual label from lib/features/downloads/presentation/artwork_download_actions.dart; accessibility retains the original-image save description
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get artworkDetailSaveLabel;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'找不到这件作品'**
  String get artworkDetailPageTitle2;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作品加载失败'**
  String get artworkDetailPageTitle3;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'未命名作品'**
  String get untitledArtwork;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'评论'**
  String get artworkDetailPageLabel;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart; placeholders: artwork.commentCount
  ///
  /// In zh, this message translates to:
  /// **'评论 {value1}'**
  String artworkDetailPageLabel2(String value1);

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'播放动图'**
  String get artworkDetailPageLabel3;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读漫画'**
  String get artworkDetailPageLabel4;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'查看系列'**
  String get artworkDetailPageLabel5;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'推荐作品'**
  String get artworkDetailPageChild;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新加载推荐作品'**
  String get artworkDetailPageRetryLabel;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'推荐作品加载失败'**
  String get artworkDetailPageInitialErrorTitle;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂时没有推荐作品'**
  String get artworkDetailPageEmptyTitle;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get back;

  /// UI copy from lib/features/artworks/presentation/artwork_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'看图设置'**
  String get artworkDetailPageLabel6;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'页码无效'**
  String get artworkViewerPageMessage;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片查看'**
  String get artworkViewerPageTitle;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart; placeholders: index + 1
  ///
  /// In zh, this message translates to:
  /// **'第 {value1} 页暂无图片资源'**
  String artworkViewerPagePageOptions(String value1);

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'预览图暂不可用'**
  String get artworkViewerPagePageOptions2;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart; placeholders: widget.detail.artwork.title, index + 1
  ///
  /// In zh, this message translates to:
  /// **'{value1}，第 {value2} 页'**
  String artworkViewerPageSemanticLabel(String value1, String value2);

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片加载失败'**
  String get artworkViewerPageChildren;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试图片'**
  String get retryImage;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **' · 本地快照'**
  String get artworkViewerPageChild;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新作品'**
  String get artworkViewerPageTooltip;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'查看原图'**
  String get artworkViewerPageLabel;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'原图'**
  String get originalImage;

  /// UI copy from lib/features/artworks/presentation/artwork_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'预览图'**
  String get artworkViewerPageChild2;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请输入标签名称'**
  String get bookmarkTagCreatePageSave;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'至少选择一件已收藏作品'**
  String get bookmarkTagCreatePageSave2;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'当前收藏接口不能保留标签内空格'**
  String get bookmarkTagCreatePageSave3;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已存在同名标签'**
  String get bookmarkTagCreatePageTitle;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'添加收藏标签？'**
  String get bookmarkTagCreatePageTitle2;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart; placeholders: name, _selected.length
  ///
  /// In zh, this message translates to:
  /// **'将“{value1}”加入所选 {value2} 件作品，同名标签会合并。每件作品最多 10 个收藏标签。'**
  String bookmarkTagCreatePageContent(String value1, String value2);

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'返回修改'**
  String get bookmarkTagCreatePageChild;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认添加'**
  String get bookmarkTagCreatePageChild2;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号状态已变化，请重新选择作品'**
  String get bookmarkTagCreatePageSave4;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标签已满 10/10'**
  String get bookmarkTagCreatePageSave5;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart; placeholders: _failures.length
  ///
  /// In zh, this message translates to:
  /// **'{value1} 件作品未添加，已保留选择。请检查标签数量或重试。'**
  String bookmarkTagCreatePageSave6(String value1);

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏标签已保存'**
  String get bookmarkTagCreatePageContent2;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'新增收藏标签'**
  String get bookmarkTagCreatePageTitle3;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'保存标签 · 已选 {value1} 项'**
  String bookmarkTagCreatePageChild3(String value1);

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标签名称'**
  String get bookmarkTagCreatePageLabelText;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'选择已收藏作品，每件作品最多 10 个标签'**
  String get bookmarkTagCreatePageHelperText;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'公开收藏'**
  String get bookmarkTagCreatePageLabel;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'私密收藏'**
  String get bookmarkTagCreatePageLabel2;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'全选已加载作品'**
  String get bookmarkTagCreatePageChild4;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作品'**
  String get bookmarkTagCreatePageChild5;

  /// UI copy from lib/features/artworks/presentation/bookmark_tag_create_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无可选择的收藏作品'**
  String get bookmarkTagCreatePageEmptyTitle;

  /// UI copy from lib/features/artworks/presentation/bookmark_tags_page.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏标签'**
  String get bookmarkTagsPageTitle;

  /// UI copy from lib/features/artworks/presentation/bookmark_tags_page.dart
  ///
  /// In zh, this message translates to:
  /// **'新增'**
  String get bookmarkTagsPageChild;

  /// UI copy from lib/features/artworks/presentation/bookmark_tags_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开作品的收藏设置可调整标签'**
  String get bookmarkTagsPageChild2;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消选中的收藏？'**
  String get bookmarksPageTitle;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'将取消 {value1} 件作品的 Pixiv 收藏。'**
  String bookmarksPageContent(String value1);

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认取消'**
  String get bookmarksPageChild;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'{value1} 件作品未取消，已保留选择，可重试'**
  String bookmarksPageContent2(String value1);

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'我的收藏'**
  String get myBookmarks;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消选择'**
  String get bookmarksPageTooltip;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'已选 {value1} 项'**
  String bookmarksPageTitle2(String value1);

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'全选'**
  String get bookmarksPageChild2;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get bookmarksPageChild3;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在取消收藏'**
  String get bookmarksPageChild4;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'取消收藏 {value1} 项'**
  String bookmarksPageChild5(String value1);

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'公开'**
  String get publicVisibility;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'私密'**
  String get privateVisibility;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'按收藏时间'**
  String get bookmarksPageChildren;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'管理收藏标签'**
  String get bookmarksPageChild6;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无收藏作品'**
  String get bookmarksPageEmptyTitle;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'这个标签下暂无收藏作品'**
  String get bookmarksPageEmptyTitle2;

  /// UI copy from lib/features/artworks/presentation/bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'在作品旁点击爱心添加收藏。'**
  String get bookmarksPageEmptyMessage;

  /// 作品收藏按标签筛选后没有结果
  ///
  /// In zh, this message translates to:
  /// **'换个标签查看其他收藏。'**
  String get bookmarksPageTagHint;

  /// 作品或小说收藏当前页没有可见项，仍有下一页
  ///
  /// In zh, this message translates to:
  /// **'本页没有可显示的收藏，可以继续加载下一页。'**
  String get favoritesMoreHint;

  /// 收藏标签当前页为空，仍有下一页
  ///
  /// In zh, this message translates to:
  /// **'本页没有标签，可以继续加载下一页。'**
  String get favoritesMoreTagsHint;

  /// 作品收藏标签管理页没有标签
  ///
  /// In zh, this message translates to:
  /// **'为已收藏作品添加标签后，会显示在这里。'**
  String get favoritesTagsEmptyHint;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart; placeholders: title
  ///
  /// In zh, this message translates to:
  /// **'登录后收藏 {value1}'**
  String artworkBookmarkControlBuild(String value1);

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart; placeholders: title
  ///
  /// In zh, this message translates to:
  /// **'确认收藏状态 {value1}'**
  String artworkBookmarkControlBuild2(String value1);

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart; placeholders: title
  ///
  /// In zh, this message translates to:
  /// **'取消收藏 {value1}'**
  String artworkBookmarkControlBuild3(String value1);

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart; placeholders: title
  ///
  /// In zh, this message translates to:
  /// **'收藏 {value1}'**
  String artworkBookmarkControlBuild4(String value1);

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后收藏'**
  String get signInToBookmark;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart
  ///
  /// In zh, this message translates to:
  /// **'确认收藏状态'**
  String get confirmBookmark;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart
  ///
  /// In zh, this message translates to:
  /// **'已收藏'**
  String get bookmarked;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏作品'**
  String get bookmarkArtwork;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart
  ///
  /// In zh, this message translates to:
  /// **'编辑收藏'**
  String get editBookmark;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_bookmark_control.dart
  ///
  /// In zh, this message translates to:
  /// **'重试确认'**
  String get artworkBookmarkControlChild;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_feed_view.dart
  ///
  /// In zh, this message translates to:
  /// **'正在刷新作品'**
  String get artworkFeedViewSemanticsLabel;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_feed_view.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，已保留当前作品'**
  String get artworkFeedViewChild;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_feed_view.dart
  ///
  /// In zh, this message translates to:
  /// **'更多作品加载失败'**
  String get artworkFeedViewTitle;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_feed_view.dart
  ///
  /// In zh, this message translates to:
  /// **'重试加载更多'**
  String get retryLoadMore;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_login_message.dart
  ///
  /// In zh, this message translates to:
  /// **'登录已失效'**
  String get artworkLoginMessageChildren;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_login_message.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后查看作品'**
  String get artworkLoginMessageChildren2;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_login_message.dart
  ///
  /// In zh, this message translates to:
  /// **'重新登录'**
  String get artworkLoginMessageChild;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_snapshot_notice.dart
  ///
  /// In zh, this message translates to:
  /// **'正在显示本地快照'**
  String get artworkSnapshotNoticeChildren;

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_snapshot_notice.dart; placeholders: dateText, timeText
  ///
  /// In zh, this message translates to:
  /// **'保存于 {value1} {value2} · 图片按本地缓存显示'**
  String artworkSnapshotNoticeChildren2(String value1, String value2);

  /// UI copy from lib/features/artworks/presentation/widgets/artwork_snapshot_notice.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get refresh;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'账号已变化，请重新打开收藏设置'**
  String get bookmarkEditSheetTitle;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get close;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'正在读取收藏设置'**
  String get bookmarkEditSheetSemanticsLabel;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏设置读取失败'**
  String get bookmarkEditSheetTitle2;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'重试读取'**
  String get retryRead;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'当前收藏接口不能保留标签内空格，请逐个添加'**
  String get bookmarkEditSheetAddTag;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'每件作品最多添加 10 个收藏标签'**
  String get bookmarkEditSheetAddTag2;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'请选择公开或私密收藏'**
  String get bookmarkEditSheetSave;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'现有标签包含空格，请先调整标签再保存'**
  String get bookmarkEditSheetSave2;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏已保存，默认公开范围保存失败'**
  String get bookmarkEditSheetContent;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏设置'**
  String get bookmarkEditSheetChildren;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart; placeholders: _tags.length
  ///
  /// In zh, this message translates to:
  /// **'收藏标签 {value1}/10'**
  String bookmarkEditSheetChildren2(String value1);

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'逐个添加，最多 10 个'**
  String get bookmarkEditSheetHintText;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'添加标签'**
  String get bookmarkEditSheetLabel;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'保存收藏'**
  String get bookmarkEditSheetChild;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'登录已失效，请重新登录'**
  String get bookmarkEditSheetBookmarkFailureText;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'暂时无法修改这件作品的收藏'**
  String get bookmarkEditSheetBookmarkFailureText2;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'这件作品已不可用'**
  String get bookmarkEditSheetBookmarkFailureText3;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'请求较频繁，请稍后重试'**
  String get bookmarkEditSheetBookmarkFailureText4;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'网络连接失败，请重试确认'**
  String get bookmarkEditSheetBookmarkFailureText5;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'连接超时，请重试确认'**
  String get bookmarkEditSheetBookmarkFailureText6;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_edit_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏状态同步失败，请重试确认'**
  String get bookmarkEditSheetBookmarkFailureText7;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'账号已变化，请重新打开收藏标签'**
  String get bookmarkTagsSheetTitle;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'全部标签'**
  String get bookmarkTagsSheetTitle2;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏标签加载失败'**
  String get bookmarkTagsSheetTitle3;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'重试标签'**
  String get bookmarkTagsSheetChild;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'标签刷新失败'**
  String get bookmarkTagsSheetTitle4;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无收藏标签'**
  String get bookmarkTagsSheetTitle5;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'重新刷新标签'**
  String get bookmarkTagsSheetChild2;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'重试更多标签'**
  String get bookmarkTagsSheetChild3;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'继续加载标签'**
  String get bookmarkTagsSheetChild4;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多标签'**
  String get bookmarkTagsSheetChild5;

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart; placeholders: state.items.length
  ///
  /// In zh, this message translates to:
  /// **'{value1} 个标签'**
  String bookmarkTagsSheetChild6(String value1);

  /// UI copy from lib/features/artworks/presentation/widgets/bookmark_tags_sheet.dart; placeholders: state.items.length
  ///
  /// In zh, this message translates to:
  /// **'已加载 {value1} 个标签'**
  String bookmarkTagsSheetChild7(String value1);

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号与安全'**
  String get accountPageChildren;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消授权'**
  String get accountPageChild;

  /// UI copy from lib/features/auth/presentation/account_page.dart; placeholders: account.accounts.length
  ///
  /// In zh, this message translates to:
  /// **'切换账号 · {value1}'**
  String accountPageLabel(String value1);

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新授权当前账号'**
  String get accountPageChild2;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'退出登录'**
  String get accountPageChild3;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除本机登录信息'**
  String get accountPageChild4;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除全部本机登录信息'**
  String get accountPageChild5;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'将清除全部本机登录信息。历史与已保存文件仍单独管理。'**
  String get accountPageContent;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'将移除当前账号的本机登录信息、结束请求并暂停下载。其他账号、历史、阅读进度与已保存文件会保留。'**
  String get accountPageContent2;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认退出'**
  String get accountPageChild6;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在恢复登录状态'**
  String get accountPageStatusTitle;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录功能准备中'**
  String get accountPageStatusTitle2;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'尚未登录'**
  String get accountPageStatusTitle3;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在等待授权'**
  String get accountPageStatusTitle4;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已登录'**
  String get accountPageStatusTitle5;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在更新登录状态'**
  String get accountPageStatusTitle6;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在清除登录信息'**
  String get accountPageStatusTitle7;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在切换账号'**
  String get accountPageStatusTitle8;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请重新登录'**
  String get accountPageStatusTitle9;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在读取本机保存的登录信息。'**
  String get accountPageStatusDescription;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录暂时不可用，请检查应用配置。'**
  String get accountPageStatusDescription2;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'Pixiv 登录正在准备中，当前可继续浏览本地示例作品。'**
  String get accountPageStatusDescription3;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后可使用账号相关功能。'**
  String get accountPageStatusDescription4;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请在授权页面完成登录，也可以取消本次操作。'**
  String get accountPageStatusDescription5;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号已连接，应用会在需要时更新登录状态。'**
  String get accountPageStatusDescription6;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录状态更新后，将继续加载作品。'**
  String get accountPageStatusDescription7;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在结束当前账号的会话。'**
  String get accountPageStatusDescription8;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在保存选择，并暂停原账号的任务。'**
  String get accountPageStatusDescription9;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'当前登录状态已失效，重新登录后继续使用账号功能。'**
  String get accountPageStatusDescription10;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录信息读取失败，请重试或清除本机登录信息。'**
  String get accountPageFailureMessage;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录信息保存失败，请重试保存。'**
  String get accountPageFailureMessage2;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本机登录信息清除失败，请重新清除。'**
  String get accountPageFailureMessage3;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号选择保存失败，已恢复原来的账号，请重试。'**
  String get accountPageFailureMessage4;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'授权返回了不同的账号，请在浏览器中选择需要重新授权的原账号。'**
  String get accountPageFailureMessage5;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'网络连接失败，请检查网络后重试。'**
  String get accountPageFailureMessage6;

  /// 系统浏览器未能完成授权交接
  ///
  /// In zh, this message translates to:
  /// **'无法完成浏览器授权，请关闭旧登录页后重试。'**
  String get authBrowserFailed;

  /// 授权回调参数或地址未通过校验
  ///
  /// In zh, this message translates to:
  /// **'浏览器返回的授权信息不完整或无效，请重新登录。'**
  String get authCallbackInvalid;

  /// 返回的授权状态与当前尝试不符
  ///
  /// In zh, this message translates to:
  /// **'授权结果与本次登录不匹配，请关闭旧登录页后重试。'**
  String get authCallbackStale;

  /// 授权回调明确返回错误
  ///
  /// In zh, this message translates to:
  /// **'Pixiv 未完成网页授权，请重新登录。'**
  String get authBrowserDenied;

  /// 认证服务的证书或安全握手失败
  ///
  /// In zh, this message translates to:
  /// **'无法与 Pixiv 建立安全连接，请检查设备时间和代理设置。'**
  String get authSecureConnectionFailed;

  /// 代理要求身份验证
  ///
  /// In zh, this message translates to:
  /// **'代理要求身份验证，请检查代理设置。'**
  String get authProxyFailed;

  /// 认证请求收到重定向
  ///
  /// In zh, this message translates to:
  /// **'认证请求遇到意外跳转，已停止登录。请检查网络或代理。'**
  String get authRedirectBlocked;

  /// 客户端配置或授权范围无效
  ///
  /// In zh, this message translates to:
  /// **'客户端授权配置不可用，请检查应用配置。'**
  String get authClientRejected;

  /// 认证请求不符合接口要求
  ///
  /// In zh, this message translates to:
  /// **'认证请求参数无效，请重新登录。'**
  String get authRequestInvalid;

  /// 认证服务返回业务错误或未识别的 HTTP 错误
  ///
  /// In zh, this message translates to:
  /// **'Pixiv 未接受本次认证请求，请稍后重新登录。'**
  String get authRequestRejected;

  /// 认证服务未返回可识别的 JSON 对象
  ///
  /// In zh, this message translates to:
  /// **'无法识别认证服务的响应，请检查网络或代理。'**
  String get authResponseInvalid;

  /// 认证结果中的必要字段或有效期无效
  ///
  /// In zh, this message translates to:
  /// **'认证服务返回的登录信息不完整或格式异常。'**
  String get authResponseIncomplete;

  /// 认证结果缺少账号或刷新时账号不一致
  ///
  /// In zh, this message translates to:
  /// **'无法确认认证结果中的账号，请重新登录。'**
  String get authAccountInvalid;

  /// 顶层和包装中的关键认证字段冲突
  ///
  /// In zh, this message translates to:
  /// **'认证服务返回的登录信息相互矛盾，已停止登录。'**
  String get authResponseConflict;

  /// 连接认证服务时超时
  ///
  /// In zh, this message translates to:
  /// **'连接 Pixiv 认证服务超时，请检查设备网络或代理后重试。'**
  String get authConnectTimeout;

  /// 发送认证请求时超时
  ///
  /// In zh, this message translates to:
  /// **'发送认证请求超时，请检查设备网络后重试。'**
  String get authSendTimeout;

  /// 等待认证响应时超时
  ///
  /// In zh, this message translates to:
  /// **'等待 Pixiv 认证服务响应超时，请稍后重试。'**
  String get authReceiveTimeout;

  /// 收到认证服务的 HTTP 408 响应
  ///
  /// In zh, this message translates to:
  /// **'认证服务返回请求超时（HTTP 408），请稍后重试。'**
  String get authServerTimeout;

  /// 认证结果到达或保存时已过期
  ///
  /// In zh, this message translates to:
  /// **'认证结果已过期，请检查设备时间后重试。'**
  String get authResultExpired;

  /// 登录页和网络设置中的连接检查入口
  ///
  /// In zh, this message translates to:
  /// **'检查连接'**
  String get connectionDiagnosticsTitle;

  /// 未指定模拟器代理
  ///
  /// In zh, this message translates to:
  /// **'连接方式为应用默认设置。'**
  String get connectionDiagnosticsStandard;

  /// 只显示连接模式，不显示代理参数
  ///
  /// In zh, this message translates to:
  /// **'已启用模拟器电脑代理。'**
  String get connectionDiagnosticsUsingProxy;

  /// 调试构建端口无效时不发起检测或网页授权
  ///
  /// In zh, this message translates to:
  /// **'模拟器代理端口无效。请填写 1 到 65535 之间的 HTTP 或混合端口，或移除该参数后重新运行。'**
  String get connectionDiagnosticsInvalidProxy;

  /// 说明匿名请求可以验证的范围
  ///
  /// In zh, this message translates to:
  /// **'仅匿名检查三个主机。收到 HTTP 响应（包括 4xx）说明有应答，登录和内容访问仍需单独验证。'**
  String get connectionDiagnosticsDescription;

  /// Pixiv OAuth 主机
  ///
  /// In zh, this message translates to:
  /// **'登录认证'**
  String get connectionDiagnosticsOAuth;

  /// Pixiv App API 主机
  ///
  /// In zh, this message translates to:
  /// **'作品接口'**
  String get connectionDiagnosticsApi;

  /// Pixiv 作品图片主机
  ///
  /// In zh, this message translates to:
  /// **'官方图片'**
  String get connectionDiagnosticsImages;

  /// 再次发起匿名连接检查
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get connectionDiagnosticsRetry;

  /// 主机的 HTTP 状态码及耗时
  ///
  /// In zh, this message translates to:
  /// **'有响应 · HTTP {status} · {elapsed} 毫秒'**
  String connectionDiagnosticsResponded(int status, int elapsed);

  /// 匿名检查收到 5xx 响应
  ///
  /// In zh, this message translates to:
  /// **'服务异常 · HTTP {status}'**
  String connectionDiagnosticsServerUnavailable(int status);

  /// 检查连接时收到 407 响应
  ///
  /// In zh, this message translates to:
  /// **'代理要求身份验证（HTTP 407）'**
  String get connectionDiagnosticsProxyAuthentication;

  /// 连接检查超时
  ///
  /// In zh, this message translates to:
  /// **'检查超时，请检查网络或代理'**
  String get connectionDiagnosticsTimeout;

  /// 无法建立连接
  ///
  /// In zh, this message translates to:
  /// **'连接失败，请检查网络或代理'**
  String get connectionDiagnosticsNetworkFailure;

  /// TLS 握手或证书校验失败
  ///
  /// In zh, this message translates to:
  /// **'安全连接失败，请检查证书或设备时间'**
  String get connectionDiagnosticsCertificateFailure;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'连接超时，请重试。'**
  String get accountPageFailureMessage7;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录已失效，请重新登录。'**
  String get accountPageFailureMessage8;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'当前授权未能完成，请重新尝试。'**
  String get accountPageFailureMessage9;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁，请稍后重试。'**
  String get accountPageFailureMessage10;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'服务暂时不可用，请稍后重试。'**
  String get accountPageFailureMessage11;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录状态更新失败，请重试。'**
  String get accountPageFailureMessage12;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新读取'**
  String get reload;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试保存'**
  String get accountPageRetryLabel;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新清除'**
  String get accountPageRetryLabel2;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试切换'**
  String get accountPageRetryLabel3;

  /// UI copy from lib/features/auth/presentation/account_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新授权'**
  String get accountPageRetryLabel4;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'切换账号'**
  String get accountSwitcherChild;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'还没有保存的账号'**
  String get accountSwitcherChild2;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'需要重新授权'**
  String get accountSwitcherSubtitle;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'当前账号'**
  String get accountSwitcherSubtitle2;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'已保存登录信息'**
  String get accountSwitcherSubtitle3;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'管理此账号'**
  String get accountSwitcherTooltip;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'移除账号'**
  String get accountSwitcherChild3;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'保存操作失败，点击重试'**
  String get accountSwitcherChild4;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'添加账号'**
  String get accountSwitcherTitle;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'以游客身份使用'**
  String get accountSwitcherTitle2;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'保留已添加的账号，暂停当前账号下载'**
  String get accountSwitcherSubtitle4;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart; placeholders: account.id
  ///
  /// In zh, this message translates to:
  /// **'将移除 Pixiv ID {value1} 的本机登录信息。历史、阅读进度与下载文件会保留，重新添加同一账号后可继续使用。'**
  String accountSwitcherContent(String value1);

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'确认移除'**
  String get accountSwitcherChild5;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'将移除本机保存的所有账号并进入未登录状态。历史、阅读进度与下载文件仍由各自的管理页面清理。'**
  String get accountSwitcherContent2;

  /// UI copy from lib/features/auth/presentation/account_switcher.dart
  ///
  /// In zh, this message translates to:
  /// **'清除全部'**
  String get accountSwitcherChild6;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后才能操作评论'**
  String get commentLabelsCommentFailureLabel;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'当前账号无权进行这项评论操作'**
  String get commentLabelsCommentFailureLabel2;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'作品或评论已不可用，请返回重新加载'**
  String get commentLabelsCommentFailureLabel3;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'操作过于频繁，请稍后重试'**
  String get commentLabelsCommentFailureLabel4;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'连接失败，请检查网络后重试'**
  String get commentLabelsCommentFailureLabel5;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'评论数据不完整，请重新加载'**
  String get commentLabelsCommentFailureLabel6;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'服务暂时不可用，请稍后重试'**
  String get commentLabelsCommentFailureLabel7;

  /// UI copy from lib/features/comments/presentation/comment_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请重试'**
  String get commentLabelsCommentFailureLabel8;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'评论'**
  String get commentsPageTitle;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'评论回复'**
  String get commentsPageTitle2;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载评论'**
  String get commentsPageSemanticsLabel;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get commentsPageChild;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'还没有评论，写下你的想法吧。'**
  String get commentsPageChild2;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多评论'**
  String get commentsPageChild3;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'分页异常，重新加载'**
  String get commentsPageChild4;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'用户不可用'**
  String get commentsPageBuild;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'评论已删除或暂时不可用'**
  String get commentsPageChildren;

  /// UI copy from lib/features/comments/presentation/comments_page.dart; placeholders: stamp.id
  ///
  /// In zh, this message translates to:
  /// **'表情 {value1}'**
  String commentsPageChild5(String value1);

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'查看回复 / 回复'**
  String get commentsPageChild6;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'回复'**
  String get commentsPageChild7;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'结束本次发送核对？'**
  String get commentsPageTitle3;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'评论可能已经发送成功。继续编辑并再次发送可能造成重复评论，请先查看评论列表确认。'**
  String get commentsPageContent;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'继续核对'**
  String get commentsPageChild8;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'保留草稿，结束核对'**
  String get commentsPageChild9;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后发表评论'**
  String get commentsPageTitle4;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get commentsPageChild10;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'发送结果尚未确认，草稿已保留。核对不会重复发送。'**
  String get commentsPageChildren2;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'核对发送结果'**
  String get commentsPageChild11;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'结束核对'**
  String get commentsPageChild12;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'评论已发送'**
  String get commentsPageChildren3;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在处理评论，请稍候…'**
  String get commentsPageChildren4;

  /// UI copy from lib/features/comments/presentation/comments_page.dart; placeholders: stampId
  ///
  /// In zh, this message translates to:
  /// **'已选择表情 {value1}'**
  String commentsPageTitle5(String value1);

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'改为文字'**
  String get commentsPageChild13;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'写下你的评论…'**
  String get commentsPageHintText;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'写下你的回复…'**
  String get commentsPageHintText2;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'选择表情'**
  String get commentsPageTooltip;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'发送评论'**
  String get commentsPageChild14;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'发送回复'**
  String get commentsPageChild15;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'表情加载失败，重试'**
  String get commentsPageChild16;

  /// UI copy from lib/features/comments/presentation/comments_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无可用表情'**
  String get commentsPageChild17;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'正在读取内容偏好'**
  String get artworkContentGuardChildren;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'内容偏好读取失败'**
  String get artworkContentGuardChildren2;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'已本地屏蔽'**
  String get artworkContentGuardChildren3;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'已隐藏 AI 作品'**
  String get artworkContentGuardChildren4;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'此作品可能含敏感内容'**
  String get artworkContentGuardChildren5;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'限制模式已隐藏此作品'**
  String get artworkContentGuardChildren6;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'已被官方屏蔽'**
  String get artworkContentGuardChildren7;

  /// UI copy from lib/features/content_control/presentation/artwork_content_guard.dart
  ///
  /// In zh, this message translates to:
  /// **'显示'**
  String get artworkContentGuardChild;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'内容操作'**
  String get artworkContentMenuTooltip;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'本地隐藏此作品'**
  String get artworkContentMenuChild;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽此作者'**
  String get artworkContentMenuChild2;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽标签'**
  String get artworkContentMenuChild3;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'举报作品'**
  String get artworkContentMenuChild4;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'前往官方页面举报'**
  String get artworkContentMenuTitle;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'打开此作品的官方页面，在「…」菜单中选择「回报问题」。举报内容和提交由你在官方页面完成。'**
  String get artworkContentMenuContent;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'打开官方作品页'**
  String get artworkContentMenuChild5;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'已打开官方作品页，请在页面中完成举报'**
  String get artworkContentMenuSelect;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'未能打开官方页面，请重试'**
  String get artworkContentMenuSelect2;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'打开官方页面失败，请重试'**
  String get artworkContentMenuSelect3;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'选择要本地屏蔽的标签'**
  String get artworkContentMenuChildren;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'已添加本地屏蔽'**
  String get artworkContentMenuContent2;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请重试'**
  String get artworkContentMenuContent3;

  /// UI copy from lib/features/content_control/presentation/artwork_content_menu.dart
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get artworkContentMenuLabel;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'屏蔽管理'**
  String get blockingManagementPageTitle;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽'**
  String get blockingManagementPageText;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'官方黑名单'**
  String get blockingManagementPageText2;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽'**
  String get blockingManagementPageText3;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'官方黑名单用于限制对方互动，可能改变双方关系和私信。当前版本尚未接入，添加和解除请在官方 Pixiv 中完成。\n\n本地屏蔽只隐藏本机图片，不会阻止对方互动。'**
  String get blockingManagementPageChild;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽仅在线模式可用。本地屏蔽可继续使用。'**
  String get blockingManagementPageChild2;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后查看官方屏蔽'**
  String get blockingManagementPageChild3;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽用于内容过滤，不会阻止互动。用户和标签共同占用账号配额，具体上限以服务端返回为准。'**
  String get blockingManagementPageChildren;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart; placeholders: value.count, value.limit
  ///
  /// In zh, this message translates to:
  /// **'已用 {value1} / {value2}'**
  String blockingManagementPageTitle2(String value1, String value2);

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get blockingManagementPageLabel;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'配额已满，改用本地屏蔽'**
  String get blockingManagementPageChild4;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'操作结果尚未确认，请重新读取'**
  String get blockingManagementPageTitle3;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽操作失败'**
  String get blockingManagementPageTitle4;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'还没有官方屏蔽项目。'**
  String get blockingManagementPageChild5;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart; placeholders: entry.value
  ///
  /// In zh, this message translates to:
  /// **'作者 ID：{value1}'**
  String blockingManagementPageSubtitle(String value1);

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get tags;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'解除'**
  String get blockingManagementPageChild6;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请先在屏蔽管理中读取官方列表'**
  String get blockingManagementPageContent;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加入官方屏蔽？'**
  String get blockingManagementPageTitle5;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'解除官方屏蔽？'**
  String get blockingManagementPageTitle6;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者'**
  String get blockingManagementPageContent2;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'将在支持的列表中隐藏对应作品，不阻止互动。'**
  String get blockingManagementPageContent3;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'将在重新加载后恢复显示。'**
  String get blockingManagementPageContent4;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart; placeholders: entry.kind == OfficialMuteKind.artist ? context.l10n.blockingManagementPageContent2 : context.l10n.tags, entry.label, muted ? context.l10n.blockingManagementPageContent3 : context.l10n.blockingManagementPageContent4, snapshot.count, snapshot.limit
  ///
  /// In zh, this message translates to:
  /// **'{value1}：{value2}\n{value3}\n已用 {value4} / {value5}'**
  String blockingManagementPageContent5(
    String value1,
    String value2,
    String value3,
    String value4,
    String value5,
  );

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认屏蔽'**
  String get blockingManagementPageChild7;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认解除'**
  String get blockingManagementPageChild8;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已确认官方屏蔽'**
  String get blockingManagementPageContent6;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已确认解除官方屏蔽'**
  String get blockingManagementPageContent7;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'操作未确认成功，请在屏蔽管理中重新读取'**
  String get blockingManagementPageContent8;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'添加官方屏蔽'**
  String get blockingManagementPageChildren2;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索作者'**
  String get blockingManagementPageChild9;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'精确标签'**
  String get blockingManagementPageChild10;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者昵称'**
  String get blockingManagementPageLabelText;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标签原名'**
  String get blockingManagementPageLabelText2;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'屏蔽标签'**
  String get blockingManagementPageChild11;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者搜索失败，请重新搜索'**
  String get blockingManagementPageChildren3;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'屏蔽'**
  String get blockingManagementPageChild12;

  /// UI copy from lib/features/content_control/presentation/blocking_management_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多作者'**
  String get blockingManagementPageChild13;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'内容偏好'**
  String get contentPreferencesPageTitle;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'Pixiv 账号偏好'**
  String get contentPreferencesPageChildren;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地预览'**
  String get contentPreferencesPageTitle2;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号偏好仅在线模式可用。'**
  String get contentPreferencesPageSubtitle;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后同步账号偏好'**
  String get contentPreferencesPageTitle3;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在同步账号偏好'**
  String get contentPreferencesPageSemanticsLabel;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'显示 AI 生成作品'**
  String get contentPreferencesPageTitle4;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'等待从 Pixiv 读取'**
  String get contentPreferencesPageSubtitle2;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'同步到当前 Pixiv 账号；搜索筛选仍按当次选择'**
  String get contentPreferencesPageSubtitle3;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'限制模式'**
  String get contentPreferencesPageTitle5;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'同步账号设置；开启后在 Pixivo 隐藏已标记的敏感图片'**
  String get contentPreferencesPageSubtitle4;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'保存结果尚未确认'**
  String get contentPreferencesPageTitle6;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号偏好同步失败'**
  String get contentPreferencesPageTitle7;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已保留上次确认的设置，重新读取后再操作。'**
  String get contentPreferencesPageSubtitle5;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本机显示偏好'**
  String get contentPreferencesPageChildren2;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在保存本机内容偏好'**
  String get contentPreferencesPageSemanticsLabel2;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'在本机隐藏 AI 作品'**
  String get contentPreferencesPageTitle8;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'隐藏明确标记为 AI 生成的作品；不修改账号设置和搜索参数'**
  String get contentPreferencesPageSubtitle6;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'减少敏感内容'**
  String get contentPreferencesPageTitle9;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'由限制模式约束，关闭限制模式后可调整'**
  String get contentPreferencesPageSubtitle7;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'在作品列表中滤除已标记的敏感作品；历史记录保留'**
  String get contentPreferencesPageSubtitle8;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'敏感内容确认'**
  String get contentPreferencesPageTitle10;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'显示已标记的敏感图片前，先确认；本次显示仅对当前账号会话生效'**
  String get contentPreferencesPageSubtitle9;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本机内容偏好读取失败'**
  String get contentPreferencesPageTitle11;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'保存失败，已保留原设置'**
  String get contentPreferencesPageTitle12;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请重试，失败时不会清空屏蔽规则。'**
  String get contentPreferencesPageSubtitle10;

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart; placeholders: local.value.rules.length
  ///
  /// In zh, this message translates to:
  /// **'本地规则 {value1} 项'**
  String contentPreferencesPageSubtitle11(String value1);

  /// UI copy from lib/features/content_control/presentation/content_preferences_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地规则影响作品流、搜索、排行、作者页、收藏和历史的图片显示，使用明确占位。不会删除记录、取消收藏或阻止互动。已下载文件保留。'**
  String get contentPreferencesPageChild;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽管理'**
  String get hiddenRulesPageTitle;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'屏蔽方式说明'**
  String get hiddenRulesPageTooltip;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'屏蔽方式'**
  String get hiddenRulesPageTitle2;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽只影响当前账号在本机的图片显示，可随时恢复。\n\n官方屏蔽（Mute）同步账号内容过滤；官方黑名单（Block）限制互动。它们与本地规则分别管理，当前版本尚未接入官方黑名单。'**
  String get hiddenRulesPageChild;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get hiddenRulesPageChild2;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'添加本地规则'**
  String get hiddenRulesPageTooltip2;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'规则读取或保存失败，已保留原设置'**
  String get hiddenRulesPageTitle3;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'还没有本地屏蔽规则。可以添加作品 ID、作者 ID 或精确标签，也可以从作品详情添加。'**
  String get hiddenRulesPageChild3;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已解除本地屏蔽'**
  String get hiddenRulesPageContent;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'规则类型'**
  String get hiddenRulesPageLabelText;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'精确标签原名'**
  String get hiddenRulesPageLabelText2;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'数字 ID'**
  String get hiddenRulesPageLabelText3;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'只清理首尾空白，不合并大小写或同义标签'**
  String get hiddenRulesPageHelperText;

  /// UI copy from lib/features/content_control/presentation/hidden_rules_page.dart
  ///
  /// In zh, this message translates to:
  /// **'可从官方作品或作者链接取得'**
  String get hiddenRulesPageHelperText2;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索作品'**
  String get discoverPageTooltip;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'特辑'**
  String get discoverPageLabel;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说'**
  String get novels;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'新作广场'**
  String get discoverPageLabel2;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'热门标签'**
  String get discoverPageTitle;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无热门标签'**
  String get discoverPageTitle2;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载热门标签'**
  String get discoverPageLabel3;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'热门标签加载失败'**
  String get discoverPageTitle3;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试热门标签'**
  String get discoverPageChild;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'日榜精选'**
  String get discoverPageTitle4;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'全部排行'**
  String get discoverPageChild2;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载日榜'**
  String get discoverPageLabel4;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'日榜加载失败'**
  String get discoverPageTitle5;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试日榜'**
  String get discoverPageChild3;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在刷新日榜'**
  String get discoverPageSemanticsLabel;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'日榜刷新失败'**
  String get discoverPageChildren;

  /// UI copy from lib/features/discover/presentation/discover_page.dart
  ///
  /// In zh, this message translates to:
  /// **'日榜暂无作品'**
  String get discoverPageTitle6;

  /// UI copy from lib/features/discover/presentation/latest_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂时没有新作'**
  String get latestPageEmptyTitle;

  /// UI copy from lib/features/discover/presentation/latest_page.dart
  ///
  /// In zh, this message translates to:
  /// **'稍后下拉刷新。'**
  String get latestPageEmptyMessage;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'排行榜'**
  String get rankingPageTitle;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'日榜'**
  String get dailyRanking;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'周榜'**
  String get weeklyRanking;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'月榜'**
  String get monthlyRanking;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'最新榜单'**
  String get rankingPageLabel;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'回到最新'**
  String get rankingPageChild;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'这期榜单暂无作品'**
  String get rankingPageEmptyTitle;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'可以切换榜单或选择其他日期。'**
  String get rankingPageEmptyMessage;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'选择日期'**
  String get rankingPageTitle2;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get rankingPageLabelText;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'使用日本时间的日历日期'**
  String get rankingPageHelperText;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请输入有效日期，例如 2026-12-01'**
  String get rankingPageValidator;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请选择今天或以前的日期'**
  String get rankingPageValidator2;

  /// UI copy from lib/features/discover/presentation/ranking_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get confirmAction;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'已加入下载'**
  String get artworkDownloadActionsContent;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'下载暂不可用'**
  String get artworkDownloadActionsContent2;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get artworkDownloadActionsLabel;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'保存原图'**
  String get artworkDownloadActionsTooltip;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'原图暂不可用，长按可选择其他规格'**
  String get artworkDownloadActionsContent3;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'系统分享暂不可用'**
  String get artworkDownloadActionsContent4;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'正在打开'**
  String get artworkDownloadActionsLabel2;

  /// UI copy from lib/features/downloads/presentation/artwork_download_actions.dart
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get share;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'大图'**
  String get largeImage;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'中图'**
  String get mediumImage;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'原始文件'**
  String get originalFile;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'等待下载'**
  String get downloadLabelsDownloadStatusLabel;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'等待 Wi-Fi'**
  String get downloadLabelsDownloadStatusLabel2;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'下载中'**
  String get downloadLabelsDownloadStatusLabel3;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get paused;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'转码中'**
  String get downloadLabelsDownloadStatusLabel4;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get completed;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'下载失败'**
  String get downloadFailed;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get canceled;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'文件缺失'**
  String get downloadLabelsDownloadStatusLabel5;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'网络连接失败，请检查网络后重试'**
  String get failureNetwork;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'下载超时，请重试'**
  String get downloadLabelsDownloadFailureLabel;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'未获得保存权限或图片访问权限'**
  String get downloadLabelsDownloadFailureLabel2;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'图片资源已不可用'**
  String get downloadLabelsDownloadFailureLabel3;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'本地文件操作失败，请检查可用空间后重试'**
  String get downloadLabelsDownloadFailureLabel4;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'图片文件不完整或格式无法识别'**
  String get downloadLabelsDownloadFailureLabel5;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'当前设备暂不支持此操作'**
  String get downloadLabelsDownloadFailureLabel6;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'图片转码失败，可重试或保留原始文件'**
  String get downloadLabelsDownloadFailureLabel7;

  /// UI copy from lib/features/downloads/presentation/download_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'操作未完成，请重试'**
  String get failureOperation;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'下载选项'**
  String get downloadOptionsSheetChildren;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'长按“保存原图”打开'**
  String get downloadOptionsSheetChildren2;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'下载范围'**
  String get downloadOptionsSheetChildren3;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'仅 1 页 · 单页作品，无需选择范围'**
  String get downloadOptionsSheetChildren4;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get all;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'当前页'**
  String get downloadOptionsSheetLabel;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get downloadOptionsSheetLabel2;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'起始页'**
  String get downloadOptionsSheetLabelText;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'结束页'**
  String get downloadOptionsSheetLabelText2;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'图片规格'**
  String get downloadOptionsSheetChildren5;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'输出格式 · 本地转码'**
  String get downloadOptionsSheetChildren6;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'透明区域使用白色背景，保留透明可选择 PNG 或 WebP。'**
  String get downloadOptionsSheetChildren7;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart; placeholders: _count
  ///
  /// In zh, this message translates to:
  /// **'请输入 1–{value1} 的有效页码，起始页应不大于结束页。'**
  String downloadOptionsSheetChildren8(String value1);

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'所选范围有页面缺少图片资源，请调整范围或刷新作品。'**
  String get downloadOptionsSheetChildren9;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart; placeholders: _last! - _first! + 1
  ///
  /// In zh, this message translates to:
  /// **'将下载 {value1} 页 · 大小下载后确定'**
  String downloadOptionsSheetChildren10(String value1);

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'开始下载'**
  String get downloadOptionsSheetChild;

  /// UI copy from lib/features/downloads/presentation/download_options_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'下载保存在 Pixivo 内，可从下载管理保存到相册。'**
  String get downloadOptionsSheetChildren11;

  /// UI copy from lib/features/downloads/presentation/download_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下载设置'**
  String get downloadSettingsPageTitle;

  /// UI copy from lib/features/downloads/presentation/download_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'仅 Wi-Fi 下载'**
  String get downloadSettingsPageTitle2;

  /// UI copy from lib/features/downloads/presentation/download_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'新任务等待 Wi-Fi，正在下载的任务继续'**
  String get downloadSettingsPageSubtitle;

  /// UI copy from lib/features/downloads/presentation/download_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'同时下载'**
  String get downloadSettingsPageChildren;

  /// UI copy from lib/features/downloads/presentation/download_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'默认图片规格'**
  String get downloadSettingsPageChildren2;

  /// UI copy from lib/features/downloads/presentation/download_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'存储位置'**
  String get downloadSettingsPageTitle3;

  /// UI copy from lib/features/downloads/presentation/download_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'应用私有目录'**
  String get downloadSettingsPageSubtitle2;

  /// UI copy from lib/features/downloads/presentation/download_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'离线图片'**
  String get downloadViewerPageTitle;

  /// UI copy from lib/features/downloads/presentation/download_viewer_page.dart; placeholders: _pages[_index].index + 1, _index + 1, _pages.length
  ///
  /// In zh, this message translates to:
  /// **'第 {value1} 页 · {value2} / {value3}'**
  String downloadViewerPageTitle2(String value1, String value2, String value3);

  /// UI copy from lib/features/downloads/presentation/download_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下载文件不可用'**
  String get downloadViewerPageChildren;

  /// UI copy from lib/features/downloads/presentation/download_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请返回下载管理重新下载。'**
  String get downloadViewerPageChildren2;

  /// UI copy from lib/features/downloads/presentation/download_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get downloadViewerPageChild;

  /// UI copy from lib/features/downloads/presentation/download_viewer_page.dart; placeholders: _pages[index].index + 1
  ///
  /// In zh, this message translates to:
  /// **'已下载图片，第 {value1} 页'**
  String downloadViewerPageSemanticLabel(String value1);

  /// UI copy from lib/features/downloads/presentation/download_viewer_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片文件无法打开'**
  String get downloadViewerPageChildren3;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'失败'**
  String get downloadsPageTabLabel;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清理本地数据？'**
  String get downloadsPageTitle;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'删除下载？'**
  String get downloadsPageTitle2;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: jobs.length, downloadBytes(bytes)
  ///
  /// In zh, this message translates to:
  /// **'删除 {value1} 项下载，约释放 {value2}。'**
  String downloadsPageContent(String value1, String value2);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除浏览图片缓存，下次查看时重新加载。'**
  String get downloadsPageContent2;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: jobs.isEmpty ? '' : context.l10n.downloadsPageContent((jobs.length).toString(), (downloadBytes(bytes)).toString()), clearImages ? context.l10n.downloadsPageContent2 : ''
  ///
  /// In zh, this message translates to:
  /// **'{value1}{value2}相册副本不受影响。'**
  String downloadsPageContent3(String value1, String value2);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认清理'**
  String get downloadsPageChild;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认删除'**
  String get downloadsPageChild2;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'保存到相册'**
  String get downloadsPageTitle3;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: ids.length
  ///
  /// In zh, this message translates to:
  /// **'将所选 {value1} 项下载的全部图片复制到系统相册。多页作品会保存为多张图片，系统可能请求添加照片权限。'**
  String downloadsPageContent4(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'开始保存'**
  String get downloadsPageChild3;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已保存到相册'**
  String get downloadsPageContent5;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'部分图片未保存，请重试保留的选择'**
  String get downloadsPageContent6;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下载管理'**
  String get downloads;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: downloadBytes(state.usage.usedBytes)
  ///
  /// In zh, this message translates to:
  /// **'下载占用 {value1}'**
  String downloadsPageChildren(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本机可用空间暂不可用'**
  String get downloadsPageChildren2;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: downloadBytes(state.usage.availableBytes!)
  ///
  /// In zh, this message translates to:
  /// **'本机可用 {value1}'**
  String downloadsPageChildren3(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清理'**
  String get downloadsPageChild4;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'关闭提示'**
  String get downloadsPageTooltip;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: state.exportCompleted, state.exportTotal
  ///
  /// In zh, this message translates to:
  /// **'正在保存到相册 {value1} / {value2}'**
  String downloadsPageChild5(String value1, String value2);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: visible.length, downloadBytes(visible.fold(0, (sum, job) => sum + job.byteCount))
  ///
  /// In zh, this message translates to:
  /// **'{value1} 项 · {value2}'**
  String downloadsPageChild6(String value1, String value2);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get downloadsPageChild7;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片缓存清理失败，请重新选择图片缓存重试。'**
  String get downloadsPageChild8;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'没有进行中的下载'**
  String get downloadsPageTitle4;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'还没有完成的下载'**
  String get downloadsPageTitle5;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'没有失败的下载'**
  String get downloadsPageTitle6;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'删除下载 {value1} 项'**
  String downloadsPageLabel(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: job.artistName
  ///
  /// In zh, this message translates to:
  /// **'{value1} · 动图 GIF'**
  String downloadsPageChildren4(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: downloadStatusLabel(status)
  ///
  /// In zh, this message translates to:
  /// **'{value1} · GIF 动画文件'**
  String downloadsPageChildren5(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: active.index + 1
  ///
  /// In zh, this message translates to:
  /// **' · 第 {value1} 页'**
  String downloadsPageChildren6(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: downloadStatusLabel(status), job.completedPages, job.pages.length, active == null ? '' : context.l10n.downloadsPageChildren6((active.index + 1).toString())
  ///
  /// In zh, this message translates to:
  /// **'{value1} · {value2} / {value3} 页{value4}'**
  String downloadsPageChildren7(
    String value1,
    String value2,
    String value3,
    String value4,
  );

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: job.receivedBytes, total ?? '—'
  ///
  /// In zh, this message translates to:
  /// **'{value1} / {value2} 帧 · 离开播放器会取消'**
  String downloadsPageChildren8(String value1, String value2);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: active!.remainingSeconds
  ///
  /// In zh, this message translates to:
  /// **' · 约 {value1} 秒'**
  String downloadsPageChildren9(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: failures.length - 5
  ///
  /// In zh, this message translates to:
  /// **'还有 {value1} 页'**
  String downloadsPageChildren10(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'查看全部失败页'**
  String get downloadsPageChild9;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get downloadsPageChild10;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂停'**
  String get downloadsPageChild11;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get downloadsPageChild12;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消下载'**
  String get downloadsPageChild13;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新导出'**
  String get downloadsPageChild14;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试失败页'**
  String get downloadsPageChild15;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get delete;

  /// Selected download and its retryable page count
  ///
  /// In zh, this message translates to:
  /// **'{title} · {count} 张失败页面'**
  String downloadFailureHeading(String title, int count);

  /// Expand inline failed-page details; placeholders: hidden failed page count
  ///
  /// In zh, this message translates to:
  /// **'还有 {count} 页失败 · 查看全部'**
  String downloadFailureMorePages(String count);

  /// Collapse the expanded inline failed-page list
  ///
  /// In zh, this message translates to:
  /// **'收起多余失败页'**
  String get downloadFailureCollapseMorePages;

  /// Heading for qualified failure-kind hints
  ///
  /// In zh, this message translates to:
  /// **'可能的原因'**
  String get downloadFailurePossibleCauses;

  /// Qualified explanation derived only from a recorded failure kind; placeholders: existing failure label
  ///
  /// In zh, this message translates to:
  /// **'可能与“{cause}”有关'**
  String downloadFailurePossibleCause(String cause);

  /// Collapse inline failed-page details
  ///
  /// In zh, this message translates to:
  /// **'收起失败详情'**
  String get downloadFailureDetailsCollapse;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: page.index + 1
  ///
  /// In zh, this message translates to:
  /// **'第 {value1} 页'**
  String downloadsPageTitle7(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清理下载'**
  String get downloadsPageChildren11;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: downloadBytes(bytes)
  ///
  /// In zh, this message translates to:
  /// **'约可释放 {value1}'**
  String downloadsPageChildren12(String value1);

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已完成作品'**
  String get downloadsPageTitle8;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'失败与中断任务'**
  String get downloadsPageTitle9;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片缓存'**
  String get downloadsPageTitle10;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'浏览时缓存的图片，大小待清理'**
  String get downloadsPageSubtitle;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清理应用内下载文件，相册副本不受影响。'**
  String get downloadsPageChildren13;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清理图片缓存'**
  String get downloadsPageChild17;

  /// UI copy from lib/features/downloads/presentation/downloads_page.dart; placeholders: jobs.length
  ///
  /// In zh, this message translates to:
  /// **'清理 {value1} 项'**
  String downloadsPageChild18(String value1);

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'删除浏览记录？'**
  String get historyPageTitle;

  /// UI copy from lib/features/history/presentation/history_page.dart; placeholders: ids.length
  ///
  /// In zh, this message translates to:
  /// **'将删除选中的 {value1} 条本机浏览记录。'**
  String historyPageContent(String value1);

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'浏览历史'**
  String get historyPageTitle2;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'历史设置'**
  String get historyPageTooltip;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在处理浏览记录'**
  String get historyPageSemanticsLabel;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'历史记录操作失败'**
  String get historyPageTitle3;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请重试未完成的操作。'**
  String get historyPageSubtitle;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'浏览记录已暂停'**
  String get historyPageChild;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'还没有浏览记录'**
  String get historyPageTitle4;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'浏览记录已关闭'**
  String get historyPageTitle5;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开作品详情后，可以在这里找回看过的作品。'**
  String get historyPageMessage;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'可以在历史设置中开启记录。'**
  String get historyPageMessage2;

  /// UI copy from lib/features/history/presentation/history_page.dart
  ///
  /// In zh, this message translates to:
  /// **'删除选中的记录'**
  String get historyPageLabel;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'确认清除'**
  String get historySettingsPageChild;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已清除'**
  String get historySettingsPageContent;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'历史与离线数据'**
  String get historySettingsPageTitle;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在处理历史设置'**
  String get historySettingsPageSemanticsLabel;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地数据操作失败'**
  String get historySettingsPageTitle2;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'记录浏览历史'**
  String get historySettingsPageTitle3;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开作品详情时保存，最多保留 500 件作品'**
  String get historySettingsPageSubtitle;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'记录搜索历史'**
  String get historySettingsPageTitle4;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'保存已提交的搜索词，最多保留 50 条'**
  String get historySettingsPageSubtitle2;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'关闭记录后，已有历史可以继续查看或手动清除。'**
  String get historySettingsPageChild2;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除浏览历史'**
  String get historySettingsPageTitle5;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除浏览历史？'**
  String get historySettingsPageTitle6;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'将清除当前账号在本机保存的全部浏览记录。'**
  String get historySettingsPageMessage;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除搜索历史'**
  String get historySettingsPageTitle7;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除搜索历史？'**
  String get historySettingsPageTitle8;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'将清除当前账号在本机保存的全部搜索记录。'**
  String get historySettingsPageMessage2;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除离线快照'**
  String get historySettingsPageTitle9;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'移除本机保存的列表与详情数据'**
  String get historySettingsPageSubtitle3;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除离线快照？'**
  String get historySettingsPageTitle10;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'将清除当前账号的列表与详情快照，之后需要联网重新加载。'**
  String get historySettingsPageMessage3;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地数据读写失败'**
  String get historySettingsPageTitle11;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请重新执行未完成的操作。'**
  String get historySettingsPageSubtitle4;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号离线数据清理失败'**
  String get historySettingsPageTitle12;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'旧账号快照已隐藏，可重试清理本机数据。'**
  String get historySettingsPageSubtitle5;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在重试'**
  String get historySettingsPageChild3;

  /// UI copy from lib/features/history/presentation/history_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试清理'**
  String get historySettingsPageChild4;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'从右向左'**
  String get mangaLabelsMangaModeLabel;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'从左向右'**
  String get mangaLabelsMangaModeLabel2;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'连续滚动'**
  String get mangaLabelsMangaModeLabel3;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'请先登录后重试'**
  String get failureSignIn;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'当前账号无法访问此内容'**
  String get mangaLabelsMangaFailureLabel;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'内容不存在或已不可用'**
  String get mangaLabelsMangaFailureLabel2;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁，请稍后重试'**
  String get failureRateLimited;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'数据暂时无法读取，请重试'**
  String get mangaLabelsMangaFailureLabel3;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'本机保存失败，仍可继续阅读'**
  String get mangaLabelsMangaFailureLabel4;

  /// UI copy from lib/features/manga/presentation/manga_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'加载失败，请检查网络后重试'**
  String get failureLoading;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作品页数无效'**
  String get mangaReaderPageData;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'页码无效，请返回后重新选择'**
  String get mangaReaderPageData2;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'漫画阅读'**
  String get mangaReaderPageTitle;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'跳转页码'**
  String get mangaReaderPageTitle2;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart; placeholders: widget.pages.length
  ///
  /// In zh, this message translates to:
  /// **'请输入 1–{value1} 的页码'**
  String mangaReaderPageOnPressed(String value1);

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'跳转'**
  String get mangaReaderPageChild;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'缩略目录'**
  String get mangaReaderPageChild2;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **' · 当前'**
  String get mangaReaderPageChildren;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart; placeholders: index + 1, index == _page ? context.l10n.mangaReaderPageChildren : ''
  ///
  /// In zh, this message translates to:
  /// **'第 {value1} 页{value2}'**
  String mangaReaderPageChildren2(String value1, String value2);

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本章已读完'**
  String get mangaReaderPageChildren3;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已读完当前可用页面'**
  String get mangaReaderPageChildren4;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'从头阅读'**
  String get mangaReaderPageChild3;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'系列目录'**
  String get mangaReaderPageTooltip;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地快照 · 图片未必已保存'**
  String get mangaReaderPageChildren5;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'上一页'**
  String get mangaReaderPageTooltip2;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart; placeholders: widget.pages.length
  ///
  /// In zh, this message translates to:
  /// **'{value1}（总数未知）'**
  String mangaReaderPageChild4(String value1);

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下一页'**
  String get mangaReaderPageTooltip3;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'读完本章'**
  String get mangaReaderPageChild5;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'宽屏双页'**
  String get mangaReaderPageLabel;

  /// UI copy from lib/features/manga/presentation/manga_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'显示阅读控制'**
  String get mangaReaderPageTooltip4;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'漫画系列'**
  String get mangaSeriesPageTitle;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart; placeholders: series.workCount
  ///
  /// In zh, this message translates to:
  /// **'{value1} 件作品'**
  String mangaSeriesPageSubtitle(String value1);

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者暂时没有可用漫画系列'**
  String get mangaSeriesPageChild;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新加载系列'**
  String get mangaSeriesPageChild2;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载'**
  String get mangaSeriesPageChild3;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多系列'**
  String get mangaSeriesPageChild4;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'分页游标重复，刷新后重试'**
  String get mangaSeriesPageChild5;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新系列'**
  String get mangaSeriesPageTooltip;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'查看作者'**
  String get mangaSeriesPageTitle2;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart; placeholders: progress.pageIndex + 1
  ///
  /// In zh, this message translates to:
  /// **'继续阅读 · 第 {value1} 页'**
  String mangaSeriesPageLabel(String value1);

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'从第一章阅读'**
  String get mangaSeriesPageChild6;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'章节目录'**
  String get mangaSeriesPageChild7;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已载入 · 正序'**
  String get mangaSeriesPageChild8;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已载入 · 倒序'**
  String get mangaSeriesPageChild9;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂时没有可用章节'**
  String get mangaSeriesPageChild10;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart; placeholders: chapter.id
  ///
  /// In zh, this message translates to:
  /// **'作品 {value1}'**
  String mangaSeriesPageTitle3(String value1);

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'页数未知'**
  String get mangaSeriesPageSubtitle2;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart; placeholders: chapter.artwork!.pageCount
  ///
  /// In zh, this message translates to:
  /// **'{value1} 页'**
  String mangaSeriesPageSubtitle3(String value1);

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'章节不可见或已不可用'**
  String get mangaSeriesPageSubtitle4;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载章节'**
  String get mangaSeriesPageChild11;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试加载'**
  String get mangaSeriesPageChild12;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多章节'**
  String get mangaSeriesPageChild13;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'章节游标重复，请刷新系列后重试'**
  String get mangaSeriesPageChildren;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正序仅调整已载入章节；继续加载后可查看更早章节'**
  String get mangaSeriesPageChildren2;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后追更'**
  String get mangaSeriesPageChild14;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消追更？'**
  String get mangaSeriesPageTitle4;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本机阅读进度与作品收藏会保留。'**
  String get mangaSeriesPageContent;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'保留追更'**
  String get mangaSeriesPageChild15;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消追更'**
  String get mangaSeriesPageChild16;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在核对追更'**
  String get mangaSeriesPageLabel2;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'核对追更结果'**
  String get mangaSeriesPageLabel3;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'读取追更状态'**
  String get mangaSeriesPageLabel4;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已追更'**
  String get mangaSeriesPageLabel5;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'追更系列'**
  String get mangaSeriesPageLabel6;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'结果尚未确认，请先核对再操作'**
  String get mangaSeriesPageChildren3;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'上一章'**
  String get mangaSeriesPageChild17;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下一章'**
  String get mangaSeriesPageChild18;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'相邻章节不可见或已不可用'**
  String get mangaSeriesPageChildren4;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已到当前最新章节'**
  String get mangaSeriesPageChildren5;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已到第一章'**
  String get mangaSeriesPageChildren6;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'继续定位相邻章节'**
  String get mangaSeriesPageChild19;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'当前作品未出现在可用目录中'**
  String get mangaSeriesPageChildren7;

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart; placeholders: mangaFailureLabel(state.failure)
  ///
  /// In zh, this message translates to:
  /// **'{value1} · 重试'**
  String mangaSeriesPageChild20(String value1);

  /// UI copy from lib/features/manga/presentation/manga_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'返回系列目录'**
  String get mangaSeriesPageChild21;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读书架'**
  String get mangaShelfPageTitle;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'继续阅读 · 本机'**
  String get mangaShelfPageText;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'漫画追更'**
  String get mangaShelfPageText2;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说 · 本机'**
  String get mangaShelfPageText3;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说追更'**
  String get mangaShelfPageText4;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读位置只保存在当前账号的本机；移除记录不会取消追更。'**
  String get mangaShelfPageChildren;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开本地漫画阅读示例'**
  String get mangaShelfPageChild;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读漫画或多图作品后，可从这里继续'**
  String get mangaShelfPageChild2;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已读完 · '**
  String get mangaShelfPageSubtitle;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **' · 未保存'**
  String get mangaShelfPageSubtitle2;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart; placeholders: entry.completed ? context.l10n.mangaShelfPageSubtitle : '', entry.pageIndex + 1, entry.pageCount == null ? '' : ' / ${entry.pageCount}', reading.unsavedIds.contains(entry.artwork.id) ? context.l10n.mangaShelfPageSubtitle2 : ''
  ///
  /// In zh, this message translates to:
  /// **'{value1}第 {value2} 页{value3}{value4}'**
  String mangaShelfPageSubtitle3(
    String value1,
    String value2,
    String value3,
    String value4,
  );

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'移除阅读记录'**
  String get mangaShelfPageTooltip;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'追更与 Pixiv 同步。更新提示依据已加载系列和本机阅读位置判断。'**
  String get mangaShelfPageChildren2;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后查看漫画追更'**
  String get mangaShelfPageChild3;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已知未读更新'**
  String get mangaShelfPageLabel;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已加载系列中暂无已知未读更新'**
  String get mangaShelfPageChild4;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'尚未追更漫画系列，可从系列详情加入'**
  String get mangaShelfPageChild5;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'章节数未知'**
  String get mangaShelfPageSubtitle4;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'有未读章节'**
  String get mangaShelfPageSubtitle5;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无未读更新'**
  String get mangaShelfPageSubtitle6;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'尚无本机阅读记录'**
  String get mangaShelfPageSubtitle7;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新加载追更'**
  String get mangaShelfPageChild6;

  /// UI copy from lib/features/manga/presentation/manga_shelf_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多追更'**
  String get mangaShelfPageChild7;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'取消 {value1} 篇小说的收藏？'**
  String novelBookmarksPageTitle(String value1);

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get removeBookmark;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart; placeholders: failed.length
  ///
  /// In zh, this message translates to:
  /// **'，{value1} 篇未成功，请逐项核对'**
  String novelBookmarksPageRemove(String value1);

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart; placeholders: success, failed.isEmpty ? '' : context.l10n.novelBookmarksPageRemove((failed.length).toString())
  ///
  /// In zh, this message translates to:
  /// **'已取消 {value1} 篇{value2}'**
  String novelBookmarksPageRemove2(String value1, String value2);

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说收藏'**
  String get novelBookmarksPageTitle2;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后查看小说收藏'**
  String get novelBookmarksPageChild;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get done;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在核对…'**
  String get novelBookmarksPageChild2;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart; placeholders: _selected.length
  ///
  /// In zh, this message translates to:
  /// **'取消所选收藏（{value1}）'**
  String novelBookmarksPageChild3(String value1);

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'此范围暂无小说收藏'**
  String get novelBookmarksPageChildren;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多收藏'**
  String get novelBookmarksPageChild4;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说收藏标签'**
  String get novelBookmarksPageChildren2;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'更多标签'**
  String get novelBookmarksPageChild5;

  /// UI copy from lib/features/novels/presentation/novel_bookmarks_page.dart
  ///
  /// In zh, this message translates to:
  /// **'新标签可在小说详情的「标签与公开范围」中添加。全局重命名与删除暂未接入。'**
  String get novelBookmarksPageChildren3;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说书架'**
  String get novelBrowsePageTooltip;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索小说'**
  String get novelBrowsePageLabelText;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'提交搜索'**
  String get novelBrowsePageTooltip2;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标签包含'**
  String get novelBrowsePageChild;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标签完全一致'**
  String get novelBrowsePageChild2;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正文'**
  String get novelBrowsePageChild3;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'关键词'**
  String get novelBrowsePageChild4;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'从旧到新'**
  String get novelBrowsePageLabel;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'新人榜'**
  String get novelBrowsePageChild5;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'最新日期'**
  String get novelBrowsePageChild6;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'恢复最新排行'**
  String get novelBrowsePageTooltip3;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无小说，换个条件试试'**
  String get novelBrowsePageChild7;

  /// UI copy from lib/features/novels/presentation/novel_browse_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多小说'**
  String get novelBrowsePageChild8;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说详情'**
  String get novelDetailPageTitle;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作者未提供'**
  String get novelDetailPageChild;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'字数未知'**
  String get novelDetailPageChildren;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart; placeholders: novel.textLength
  ///
  /// In zh, this message translates to:
  /// **'{value1} 字'**
  String novelDetailPageChildren2(String value1);

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart; placeholders: novel.bookmarkCount
  ///
  /// In zh, this message translates to:
  /// **' · {value1} 收藏'**
  String novelDetailPageChildren3(String value1);

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'开始阅读'**
  String get novelDetailPageLabel;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'继续阅读'**
  String get novelDetailPageLabel2;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'核对中…'**
  String get novelDetailPageLabel3;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get bookmark;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标签与公开范围'**
  String get novelDetailPageChild2;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'收藏结果待确认，重新读取'**
  String get novelDetailPageChild3;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无简介'**
  String get novelDetailPageChildren4;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'所属系列'**
  String get novelDetailPageTitle2;

  /// UI copy from lib/features/novels/presentation/novel_detail_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说评论'**
  String get novelDetailPageTitle3;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说阅读'**
  String get novelReaderPageTitle;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'目录'**
  String get novelReaderPageChildren;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正文开始'**
  String get novelReaderPageTitle2;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'未命名章节'**
  String get novelReaderPageTitle3;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart; placeholders: _sections.indexWhere((s) => s.contains(i)) + 1
  ///
  /// In zh, this message translates to:
  /// **'分页 · 第 {value1} 段'**
  String novelReaderPageTitle4(String value1);

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读设置'**
  String get novelReaderPageChildren2;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'字号'**
  String get novelReaderPageChildren3;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'纸白'**
  String get paperTheme;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暖色'**
  String get novelReaderPageLabel;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'夜间'**
  String get nightTheme;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'应用设置'**
  String get novelReaderPageChild;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说目录'**
  String get novelReaderPageTooltip;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正文已更新，已回到开头；原进度位置不再直接套用。'**
  String get novelReaderPageChild2;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart; placeholders: novelFailureLabel(reading.failure)
  ///
  /// In zh, this message translates to:
  /// **'{value1} · 重试保存'**
  String novelReaderPageChild3(String value1);

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'上一阅读段'**
  String get novelReaderPageTooltip2;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart; placeholders: _section + 1, _sections.length
  ///
  /// In zh, this message translates to:
  /// **'{value1} / {value2} 段'**
  String novelReaderPageChildren4(String value1, String value2);

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下一阅读段'**
  String get novelReaderPageTooltip3;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'上一篇'**
  String get novelReaderPageChild4;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下一篇'**
  String get novelReaderPageChild5;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下一篇不可见'**
  String get novelReaderPageChild6;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'已读完'**
  String get novelReaderPageChild7;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标记读完'**
  String get novelReaderPageChild8;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开正文外部链接？'**
  String get novelReaderPageTitle5;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接'**
  String get novelReaderPageContent;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'这篇小说暂无正文'**
  String get novelReaderPageChildren5;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'目标页不存在'**
  String get novelReaderPageContent2;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'插图暂时无法加载'**
  String get novelReaderPageChildren6;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重试插图'**
  String get novelReaderPageChild9;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'插图页不存在或已不可见'**
  String get novelReaderPageData;

  /// UI copy from lib/features/novels/presentation/novel_reader_page.dart
  ///
  /// In zh, this message translates to:
  /// **'查看插图作品'**
  String get novelReaderPageChild10;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说系列'**
  String get novelSeriesPageTitle;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'章节总数未知'**
  String get novelSeriesPageChildren;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart; placeholders: series.count
  ///
  /// In zh, this message translates to:
  /// **'共 {value1} 篇'**
  String novelSeriesPageChildren2(String value1);

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消小说系列追更？'**
  String get novelSeriesPageTitle2;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本机阅读进度与收藏会继续保留。'**
  String get novelSeriesPageContent;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加入追更'**
  String get novelSeriesPageChild;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'从第一篇阅读'**
  String get novelSeriesPageChild2;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'追更结果待确认，重新读取'**
  String get novelSeriesPageChild3;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'反转已加载章节顺序'**
  String get novelSeriesPageTitle3;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'仅调整已加载条目的显示顺序'**
  String get novelSeriesPageSubtitle;

  /// UI copy from lib/features/novels/presentation/novel_series_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无可用章节'**
  String get novelSeriesPageChildren3;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'小说阅读位置仅保存在当前账号本机。移除记录不会取消收藏或追更。'**
  String get novelShelfSectionChildren;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'发现小说'**
  String get novelShelfSectionChild;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'尚无小说阅读记录'**
  String get novelShelfSectionChild2;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'移除小说阅读记录'**
  String get novelShelfSectionTooltip;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后查看小说追更'**
  String get novelShelfSectionChild3;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'小说追更与 Pixiv 同步；更新筛选只作用于已加载系列。'**
  String get novelShelfSectionChildren2;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'已加载小说中暂无已知未读更新'**
  String get novelShelfSectionChildren3;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'尚未追更小说系列'**
  String get novelShelfSectionChildren4;

  /// UI copy from lib/features/novels/presentation/novel_shelf_section.dart
  ///
  /// In zh, this message translates to:
  /// **'内容暂不可用'**
  String get novelShelfSectionSubtitle;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'此小说当前不可阅读'**
  String get novelWidgetsChildren;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'此小说已按内容偏好隐藏'**
  String get novelWidgetsChildren2;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'重新读取偏好'**
  String get novelWidgetsChild;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'本次显示'**
  String get novelWidgetsChild2;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'小说内容已隐藏'**
  String get novelWidgetsTitle;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **' · 已收藏'**
  String get novelWidgetsSubtitle;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'打开详情查看状态'**
  String get novelWidgetsSubtitle2;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'每篇小说最多 10 个收藏标签'**
  String get novelWidgetsSave;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'账号已变化，请关闭后重新打开收藏编辑。'**
  String get novelWidgetsChild3;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'编辑小说收藏'**
  String get novelWidgetsChildren3;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'用空格分隔，最多 10 个；新标签随本次收藏保存'**
  String get novelWidgetsHelperText;

  /// UI copy from lib/features/novels/presentation/novel_widgets.dart
  ///
  /// In zh, this message translates to:
  /// **'结果待确认，重新读取'**
  String get novelWidgetsChild4;

  /// UI copy from lib/features/profile/presentation/profile_edit_page.dart
  ///
  /// In zh, this message translates to:
  /// **'编辑资料'**
  String get profileEditPageTitle;

  /// UI copy from lib/features/profile/presentation/profile_edit_page.dart
  ///
  /// In zh, this message translates to:
  /// **'请先登录后查看个人资料'**
  String get profileEditPageChild;

  /// UI copy from lib/features/profile/presentation/profile_edit_page.dart
  ///
  /// In zh, this message translates to:
  /// **'资料读取失败，重试'**
  String get profileEditPageChild2;

  /// UI copy from lib/features/profile/presentation/profile_edit_page.dart
  ///
  /// In zh, this message translates to:
  /// **'尚未填写简介'**
  String get profileEditPageChildren;

  /// UI copy from lib/features/profile/presentation/profile_edit_page.dart
  ///
  /// In zh, this message translates to:
  /// **'昵称、头像、简介、个人链接和背景图在 Pixiv 官方网页中修改。返回应用后刷新资料。'**
  String get profileEditPageChildren2;

  /// UI copy from lib/features/profile/presentation/profile_edit_page.dart
  ///
  /// In zh, this message translates to:
  /// **'前往 Pixiv 编辑'**
  String get profileEditPageLabel;

  /// UI copy from lib/features/profile/presentation/profile_edit_page.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新资料'**
  String get profileEditPageChild3;

  /// UI copy from lib/features/profile/presentation/profile_page.dart
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settings;

  /// UI copy from lib/features/profile/presentation/profile_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在加载个人资料'**
  String get profilePageSemanticsLabel;

  /// UI copy from lib/features/profile/presentation/profile_page.dart
  ///
  /// In zh, this message translates to:
  /// **'资料加载失败，重试'**
  String get profilePageChild;

  /// UI copy from lib/features/profile/presentation/profile_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地预览模式'**
  String get profilePageChildren;

  /// UI copy from lib/features/profile/presentation/profile_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读与追更'**
  String get profilePageTitle;

  /// UI copy from lib/features/profile/presentation/profile_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地动图示例'**
  String get profilePageTitle2;

  /// UI copy from lib/features/profile/presentation/profile_page.dart; placeholders: detail!.publicBookmarkCount
  ///
  /// In zh, this message translates to:
  /// **'公开收藏 {value1}'**
  String profilePageChildren2(String value1);

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'标签部分匹配'**
  String get searchFiltersSheetSearchTargetLabel;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'标签精确匹配'**
  String get searchFiltersSheetSearchTargetLabel2;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'标题与说明'**
  String get searchFiltersSheetSearchTargetLabel3;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'最新发布'**
  String get searchFiltersSheetSearchSortLabel;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'最早发布'**
  String get searchFiltersSheetSearchSortLabel2;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的 YYYY-MM-DD 日期'**
  String get searchFiltersSheetDateError;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'结束日期应晚于或等于开始日期'**
  String get searchFiltersSheetEndDateError;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'筛选作品'**
  String get searchFiltersSheetChildren;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索范围'**
  String get searchFiltersSheetChildren2;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'排列顺序'**
  String get searchFiltersSheetChildren3;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'投稿日期'**
  String get searchFiltersSheetChild;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'不限日期'**
  String get searchFiltersSheetChild2;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'开始日期（可选）'**
  String get searchFiltersSheetLabelText;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'结束日期（可选）'**
  String get searchFiltersSheetLabelText2;

  /// UI copy from lib/features/search/presentation/search_filters_sheet.dart
  ///
  /// In zh, this message translates to:
  /// **'应用筛选'**
  String get searchFiltersSheetChild3;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索历史保存失败'**
  String get searchPageContent;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索作品或标签'**
  String get searchPageHintText;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清空搜索'**
  String get searchPageTooltip;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'筛选搜索'**
  String get searchPageTooltip2;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'不限开始'**
  String get searchPageChild;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'不限结束'**
  String get searchPageChild2;

  /// UI copy from lib/features/search/presentation/search_page.dart; placeholders: _filters.startDate ?? context.l10n.searchPageChild, _filters.endDate ?? context.l10n.searchPageChild2
  ///
  /// In zh, this message translates to:
  /// **'{value1} 至 {value2}'**
  String searchPageChild3(String value1, String value2);

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索喜欢的作者'**
  String get searchPageTitle;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索喜欢的作品'**
  String get searchPageTitle2;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'输入作者名称开始搜索'**
  String get searchPageMessage;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'输入关键词或标签开始搜索'**
  String get searchPageMessage2;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索历史记录已关闭'**
  String get searchPageMessage3;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索历史'**
  String get searchPageChild4;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在处理搜索历史'**
  String get searchPageSemanticsLabel;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索历史操作失败'**
  String get searchPageTitle3;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'搜索历史记录已暂停'**
  String get searchPageChild5;

  /// UI copy from lib/features/search/presentation/search_page.dart; placeholders: entry.word
  ///
  /// In zh, this message translates to:
  /// **'删除搜索记录 {value1}'**
  String searchPageTooltip3(String value1);

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'没有找到作品'**
  String get searchPageEmptyTitle;

  /// UI copy from lib/features/search/presentation/search_page.dart
  ///
  /// In zh, this message translates to:
  /// **'试试其他关键词或调整筛选条件。'**
  String get searchPageEmptyMessage;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'关于 Pixivo'**
  String get aboutPageTitle;

  /// UI copy from lib/features/settings/presentation/about_page.dart; placeholders: v.label
  ///
  /// In zh, this message translates to:
  /// **'版本 {value1}'**
  String aboutPageData(String value1);

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在读取版本'**
  String get aboutPageLoading;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'版本读取失败，重试'**
  String get aboutPageChild;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get aboutPageTitle2;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get aboutPageChildren;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'开源许可'**
  String get aboutPageTitle3;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'项目主页'**
  String get aboutPageTitle4;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'说明与反馈'**
  String get aboutPageTitle5;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'隐私说明'**
  String get aboutPageChildren2;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'使用说明'**
  String get aboutPageChildren3;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'反馈问题'**
  String get aboutPageChildren4;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'发布渠道：GitHub Releases'**
  String get aboutPageChildren5;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'未能读取'**
  String get aboutPageChildren6;

  /// UI copy from lib/features/settings/presentation/about_page.dart; placeholders: build.asData?.value.label ?? context.l10n.aboutPageChildren6
  ///
  /// In zh, this message translates to:
  /// **'当前版本：{value1}'**
  String aboutPageChildren7(String value1);

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新读取版本'**
  String get aboutPageChild2;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消检查'**
  String get aboutPageChild3;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无可用发布，或仓库暂不可公开访问。可稍后重试。'**
  String get aboutPageChild4;

  /// UI copy from lib/features/settings/presentation/about_page.dart; placeholders: release.tag
  ///
  /// In zh, this message translates to:
  /// **'发现版本 {value1}，当前版本未知'**
  String aboutPageChildren8(String value1);

  /// UI copy from lib/features/settings/presentation/about_page.dart; placeholders: release.tag
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 {value1}'**
  String aboutPageChildren9(String value1);

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'当前版本无需更新'**
  String get aboutPageChildren10;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'查看发布页面'**
  String get aboutPageLabel;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'仅在点击时检查公开正式版本；不发送账号信息，不自动下载或安装。测试版与预发布版不参与比较。'**
  String get aboutPageChildren11;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'Pixivo 使用你授权的 Pixiv 会话请求内容和执行收藏、关注等操作。登录凭据由平台安全存储保管。\n\n浏览历史、搜索历史、阅读进度、下载任务与图片缓存在当前设备保存，并按账号隔离。你可以在设置中关闭记录或清理相应数据；导出到相册的副本由系统相册管理。\n\n图片请求发往当前登记的官方图片来源。检查更新会访问项目的公开 GitHub Releases，不附带 Pixiv 账号信息。应用未接入遥测或自动反馈上传。\n\n点击官方网页或项目链接后，由外部浏览器及相应网站处理请求。反馈在你主动打开的 GitHub 页面提交，请自行检查内容，避免包含账号、凭据或私人记录。'**
  String get aboutPageBuild;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'Pixivo 是独立开发的 Pixiv 内容浏览客户端，与 Pixiv 官方无隶属关系。部分功能依赖服务可用性与账号权限。\n\n作品及文章的权利属于各自权利人。保存、分享和再次使用内容前，请遵守作者许可与来源平台规则。\n\n本机缓存和阅读进度不是云端备份。删除应用或设备数据可能移除这些本机记录。\n\n当前仍处于开发验证阶段；发布版的完整条款和支持范围将随正式发布确认。'**
  String get aboutPageBuild2;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'反馈通过项目的 GitHub Issues 提交。请描述操作、预期结果、实际结果和应用版本。\n\n应用不会自动附带日志、账号、截图或设备记录。请在 GitHub 页面自行检查并提交内容。'**
  String get aboutPageBuild3;

  /// UI copy from lib/features/settings/presentation/about_page.dart
  ///
  /// In zh, this message translates to:
  /// **'前往 GitHub 反馈'**
  String get aboutPageLabel2;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'外观与语言'**
  String get appearanceAndLanguage;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'界面外观'**
  String get appearancePageTitle;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get followSystem;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get lightAppearance;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get darkAppearance;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'动态效果'**
  String get appearancePageTitle2;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'使用系统动画偏好'**
  String get appearancePageTitle3;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'减少动态效果'**
  String get appearancePageTitle4;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标准动画'**
  String get appearancePageTitle5;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'减少页面转场并关闭动图自动播放'**
  String get appearancePageSubtitle;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get appearancePageTitle6;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'语言设置'**
  String get languageSettings;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'跟随系统（当前支持简体中文）'**
  String get appearancePageSubtitle2;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get simplifiedChinese;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读与看图'**
  String get appearancePageTitle7;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片延伸至状态栏'**
  String get appearancePageTitle8;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'立即应用到作品详情'**
  String get appearancePageSubtitle3;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'看图设置未能保存或读取'**
  String get appearancePageTitle9;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'小说字号与背景'**
  String get appearancePageChildren;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'与阅读器共享设置，保存到当前账号本机。'**
  String get appearancePageChildren2;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'阅读设置未能保存或读取，重新读取'**
  String get appearancePageChild;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'减小小说字号'**
  String get appearancePageTooltip;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart; placeholders: p.fontSize.round()
  ///
  /// In zh, this message translates to:
  /// **'字号 {value1}'**
  String appearancePageChildren3(String value1);

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'增大小说字号'**
  String get appearancePageTooltip2;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暖纸'**
  String get sepiaTheme;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'界面语言'**
  String get appearancePageTitle10;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本版本界面支持简体中文。系统使用其他语言时仍显示简体中文；内容语言可单独选择。'**
  String get appearancePageSubtitle4;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'内容优先语言'**
  String get appearancePageTitle11;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'日本語'**
  String get japanese;

  /// UI copy from lib/features/settings/presentation/appearance_page.dart
  ///
  /// In zh, this message translates to:
  /// **'完成后重新获取内容。只影响服务提供的可用文本，不自动翻译作品全文；返回放弃本次选择。'**
  String get appearancePageSubtitle5;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'网络与图片'**
  String get networkSettingsPageTitle;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片来源'**
  String get networkSettingsPageTitle2;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'Pixiv 官方图片源'**
  String get networkSettingsPageTitle3;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'当前使用官方来源。镜像服务确认后再开放其他来源。'**
  String get networkSettingsPageSubtitle;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'列表图片质量'**
  String get networkSettingsPageTitle4;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'标准预览'**
  String get networkSettingsPageTitle5;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清晰预览'**
  String get networkSettingsPageTitle6;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'优先中图，缺少时使用可用预览'**
  String get networkSettingsPageSubtitle2;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'优先大图，增加浏览流量'**
  String get networkSettingsPageSubtitle3;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'浏览流量'**
  String get networkSettingsPageTitle7;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'移动网络预加载'**
  String get networkSettingsPageTitle8;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'允许提前加载查看器相邻图片；关闭后仍可主动打开'**
  String get networkSettingsPageSubtitle4;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'网络类型未知时暂停预加载。下载的仅 Wi-Fi 设置在“下载与存储”中管理。'**
  String get networkSettingsPageSubtitle5;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'动图自动播放'**
  String get networkSettingsPageTitle9;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'仅 Wi-Fi'**
  String get networkSettingsPageTitle10;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'始终'**
  String get networkSettingsPageTitle11;

  /// UI copy from lib/features/settings/presentation/network_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'进入播放器后应用；后台恢复仍保持暂停。减少动态效果时不自动播放。'**
  String get networkSettingsPageSubtitle6;

  /// UI copy from lib/features/settings/presentation/settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'账号'**
  String get settingsPageTitle;

  /// UI copy from lib/features/settings/presentation/settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'内容'**
  String get settingsPageTitle2;

  /// O1 settings overview section heading
  ///
  /// In zh, this message translates to:
  /// **'账号与隐私'**
  String get settingsGroupAccountPrivacy;

  /// O1 settings overview section heading
  ///
  /// In zh, this message translates to:
  /// **'浏览与内容'**
  String get settingsGroupBrowsingContent;

  /// O1 settings overview section heading
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get settingsGroupApplication;

  /// UI copy from lib/features/settings/presentation/settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下载与存储'**
  String get settingsPageChildren;

  /// UI copy from lib/features/settings/presentation/settings_sections.dart
  ///
  /// In zh, this message translates to:
  /// **'浏览推荐'**
  String get settingsSectionsChild;

  /// UI copy from lib/features/settings/presentation/settings_sections.dart
  ///
  /// In zh, this message translates to:
  /// **'无法打开页面，请重试'**
  String get settingsSectionsContent;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除当前账号的图片缓存？'**
  String get storageSettingsPageTitle;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'正在查看的图片会重新加载。已下载文件、阅读进度和登录信息保留。'**
  String get storageSettingsPageContent;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get clear;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'图片缓存已清除'**
  String get storageSettingsPageClear;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'缓存清除失败，请重试'**
  String get storageSettingsPageClear2;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get storageSettingsPageTitle2;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'仅 Wi-Fi、并发与图片规格'**
  String get storageSettingsPageSubtitle;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'管理下载文件'**
  String get storageSettingsPageChildren;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本机记录'**
  String get storageSettingsPageTitle3;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'记录开关与元数据快照清理'**
  String get storageSettingsPageSubtitle2;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'缓存'**
  String get storageSettingsPageTitle4;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'应用专用目录；本机文件不自动同步'**
  String get storageSettingsPageSubtitle3;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'清除图片缓存'**
  String get storageSettingsPageTitle5;

  /// UI copy from lib/features/settings/presentation/storage_settings_page.dart
  ///
  /// In zh, this message translates to:
  /// **'只清除当前账号的图片缓存'**
  String get storageSettingsPageSubtitle4;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'本地合成特辑，用于预览文章与关联作品流程'**
  String get spotlightPageChild;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'特辑加载失败，重试'**
  String get spotlightPageChild2;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'暂无特辑'**
  String get spotlightPageChild3;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，重试'**
  String get spotlightPageChild4;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'追加失败，重试'**
  String get spotlightPageChild5;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'加载更多特辑'**
  String get spotlightPageChild6;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'特辑文章'**
  String get spotlightPageTitle;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'特辑详情'**
  String get spotlightPageChildren;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'文章正文与关联作品在 Pixivision 官方页面阅读。'**
  String get spotlightPageChildren2;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开官方文章'**
  String get spotlightPageLabel;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'文章地址无效，请返回特辑列表'**
  String get spotlightPageChildren3;

  /// UI copy from lib/features/spotlights/presentation/spotlight_page.dart
  ///
  /// In zh, this message translates to:
  /// **'关联作品加载失败，重试'**
  String get spotlightPageChild7;

  /// UI copy from lib/features/ugoira/presentation/ugoira_frame_player.dart
  ///
  /// In zh, this message translates to:
  /// **'帧显示失败，重试'**
  String get ugoiraFramePlayerChild;

  /// UI copy from lib/features/ugoira/presentation/ugoira_frame_player.dart; placeholders: (value / 1000).toStringAsFixed(1)
  ///
  /// In zh, this message translates to:
  /// **'{value1} 秒'**
  String ugoiraFramePlayerSemanticFormatterCallback(String value1);

  /// UI copy from lib/features/ugoira/presentation/ugoira_frame_player.dart
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get ugoiraFramePlayerLabel;

  /// UI copy from lib/features/ugoira/presentation/ugoira_frame_player.dart; placeholders: index + 1, metadata.frames.length
  ///
  /// In zh, this message translates to:
  /// **'{value1} / {value2} 帧'**
  String ugoiraFramePlayerChildren(String value1, String value2);

  /// UI copy from lib/features/ugoira/presentation/ugoira_frame_player.dart; placeholders: (_position / 1000).toStringAsFixed(1), (metadata.durationMs / 1000).toStringAsFixed(1)
  ///
  /// In zh, this message translates to:
  /// **'{value1} / {value2} 秒'**
  String ugoiraFramePlayerChildren2(String value1, String value2);

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'动图信息无效，暂时无法播放'**
  String get ugoiraLabelsUgoiraFailureLabel;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'资源包损坏或帧不完整，请重新加载'**
  String get ugoiraLabelsUgoiraFailureLabel2;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'帧图片损坏或尺寸不一致，请重新加载'**
  String get ugoiraLabelsUgoiraFailureLabel3;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'动图超过处理预算，请尝试较小的作品'**
  String get ugoiraLabelsUgoiraFailureLabel4;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'网络暂不可用，请重试'**
  String get ugoiraLabelsUgoiraFailureLabel5;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请检查存储空间后重试'**
  String get ugoiraLabelsUgoiraFailureLabel6;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'当前环境暂不支持导出'**
  String get ugoiraLabelsUgoiraFailureLabel7;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'登录后可加载这件动图'**
  String get ugoiraLabelsUgoiraFailureLabel8;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'当前账号无法访问这件动图'**
  String get ugoiraLabelsUgoiraFailureLabel9;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'读取动图信息'**
  String get ugoiraLabelsUgoiraPhaseLabel;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'下载资源包'**
  String get ugoiraLabelsUgoiraPhaseLabel2;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'校验与解包'**
  String get ugoiraLabelsUgoiraPhaseLabel3;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'可以播放'**
  String get ugoiraLabelsUgoiraPhaseLabel4;

  /// UI copy from lib/features/ugoira/presentation/ugoira_labels.dart
  ///
  /// In zh, this message translates to:
  /// **'导出 GIF'**
  String get ugoiraLabelsUgoiraPhaseLabel5;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'动图播放'**
  String get ugoiraPlayerPageTitle;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'作品加载失败，重试'**
  String get ugoiraPlayerPageChild;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'这件作品不是动图'**
  String get ugoiraPlayerPageChild2;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'循环播放 · 最长边 1024 像素 · 最多 256 色\n按原帧顺序导出，时间按 GIF 的 10 毫秒精度取整。'**
  String get ugoiraPlayerPageChildren;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'文件保存在应用专用目录，可从下载管理离线打开并保存到相册。离开播放器或进入后台会取消未完成导出。'**
  String get ugoiraPlayerPageChildren2;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'开始导出'**
  String get ugoiraPlayerPageChild3;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart; placeholders: clip.width, clip.height, (clip.metadata.durationMs / 1000).toStringAsFixed(2)
  ///
  /// In zh, this message translates to:
  /// **'{value1} × {value2} · {value3} 秒 · 原帧时序'**
  String ugoiraPlayerPageChildren3(String value1, String value2, String value3);

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'进入后台会暂停播放；返回后由你继续。自动播放偏好在“网络与图片”中调整。'**
  String get ugoiraPlayerPageChildren4;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'取消任务'**
  String get ugoiraPlayerPageChild4;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'任务已取消，可重新加载或导出'**
  String get ugoiraPlayerPageChild5;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'前往登录'**
  String get ugoiraPlayerPageChild6;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'重新加载动图'**
  String get ugoiraPlayerPageChild7;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'GIF 已保存到应用专用目录，可在下载管理中查看与删除'**
  String get ugoiraPlayerPageChildren5;

  /// UI copy from lib/features/ugoira/presentation/ugoira_player_page.dart
  ///
  /// In zh, this message translates to:
  /// **'打开导出文件'**
  String get ugoiraPlayerPageChild8;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'登录、授权与设备安全'**
  String get accountSecurityDescription;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get accountLoginSection;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'安全'**
  String get accountSecuritySection;

  /// No description provided for @accountSavedCount.
  ///
  /// In zh, this message translates to:
  /// **'已保存 {count} 个 Pixiv 账号'**
  String accountSavedCount(int count);

  /// No description provided for @accountCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个'**
  String accountCount(int count);

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'在 Pixiv 官方页面登录'**
  String get accountAuthorizeDescription;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'授权有效'**
  String get accountAuthorizationValid;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'退出当前账号并返回未登录状态'**
  String get accountLogoutHint;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'应用锁'**
  String get accountAppLock;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'生物识别'**
  String get accountBiometrics;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'当前版本暂不可用'**
  String get accountDeviceUnlockPending;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'移除本机保存的登录信息'**
  String get accountClearHint;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'退出当前账号？'**
  String get accountLogoutTitle;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'退出后将返回未登录状态。\nPixiv 上的收藏与关注不受影响，\n已保存到设备的文件仍可使用。'**
  String get accountLogoutDescription;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'清除本机登录信息？'**
  String get accountClearTitle;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'将移除本机保存的全部账号登录信息。\nPixiv 上的收藏与关注、已保存文件不受影响。'**
  String get accountClearDescription;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'同时清除图片缓存'**
  String get accountClearImages;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'清除并退出'**
  String get accountClearConfirm;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'选择本次使用的账号'**
  String get accountSwitcherDescription;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get accountCurrentBadge;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'切换'**
  String get accountSwitchAction;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'添加 Pixiv 账号'**
  String get accountAddPixiv;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'非官方 Pixiv 客户端'**
  String get loginUnofficial;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'把喜欢的画，\n留在身边。'**
  String get loginWelcome;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'发现插画、漫画与小说，收藏每一次心动。'**
  String get loginDescription;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'使用 Pixiv 账号登录'**
  String get loginWithPixiv;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'继续即表示你已阅读并同意'**
  String get loginAgreement;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'用户协议'**
  String get loginTerms;

  /// Account and login design copy
  ///
  /// In zh, this message translates to:
  /// **'隐私政策'**
  String get loginPrivacy;

  /// UI copy from lib/shared/widgets/app_image.dart
  ///
  /// In zh, this message translates to:
  /// **'图片加载中'**
  String get imageLoading;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私与记录'**
  String get privacyTitle;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'控制后台可见内容与本机历史'**
  String get privacySubtitle;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私模式已开启，暂停新增历史'**
  String get privacyActiveSubtitle;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私保护'**
  String get privacyProtection;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'后台隐私遮罩'**
  String get privacyBackground;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'在系统最近任务中隐藏页面内容'**
  String get privacyBackgroundDescription;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私模式'**
  String get privacyMode;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'不新增浏览与搜索历史'**
  String get privacyModeDescription;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私模式与后台遮罩独立设置；开启隐私模式不会自动删除已有历史。'**
  String get privacyExplanation;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'原来的记录偏好已保留，关闭隐私模式后恢复。已有历史不会自动删除，可在下方清除。'**
  String get privacyActiveExplanation;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'记录偏好'**
  String get privacyRecording;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'管理已有记录'**
  String get privacyManage;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私模式下暂停 · 原设置为开启'**
  String get privacyPausedOn;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私模式下暂停 · 原设置为关闭'**
  String get privacyPausedOff;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'最多保留 500 件作品'**
  String get privacyBrowseLimit;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'最多保留 50 条搜索'**
  String get privacySearchLimit;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'查看和管理本机已有记录'**
  String get privacyHistoryDescription;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'清除当前账号的本机浏览记录'**
  String get privacyClearBrowsingDescription;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'清除当前账号的本机搜索记录'**
  String get privacyClearSearchDescription;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'清除浏览历史？'**
  String get privacyClearBrowsingTitle;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'清除搜索历史？'**
  String get privacyClearSearchTitle;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'将清除当前账号在本机的浏览历史。\n此操作无法恢复。\n收藏、下载与阅读进度保留。'**
  String get privacyClearBrowsingBody;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'将清除当前账号在本机的搜索历史。\n此操作无法恢复。\n浏览历史与收藏保留。'**
  String get privacyClearSearchBody;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'内容已隐藏'**
  String get privacyContentHidden;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'后台遮罩未能应用，请重试'**
  String get privacyPlatformFailure;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'重试保存'**
  String get privacySaveRetry;

  /// Privacy and local history UI
  ///
  /// In zh, this message translates to:
  /// **'隐私模式已开启，浏览记录暂停'**
  String get privacyPausedHistory;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'决定推荐、搜索与详情中看到的内容'**
  String get contentDesignSubtitle;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'推荐与搜索'**
  String get contentRecommendations;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'过滤与屏蔽'**
  String get contentFiltering;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'官方'**
  String get contentOfficial;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'同步 Pixiv 账号设置'**
  String get contentOfficialSync;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'隐藏已收藏作品'**
  String get contentHideBookmarked;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'推荐流中不再显示'**
  String get contentHideBookmarkedDescription;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'降低敏感内容出现频率'**
  String get contentReduceSensitiveDescription;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'打开限制内容前先确认'**
  String get contentConfirmSensitiveDescription;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'只显示适合全年龄的内容'**
  String get contentRestrictedDescription;

  /// O9 content preferences design
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽、黑名单与本地'**
  String get contentBlockingDescription;

  /// Known local rules only, not a total official blacklist count
  ///
  /// In zh, this message translates to:
  /// **'{count} 项'**
  String contentRuleCount(int count);

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'作品展示'**
  String get displayTitle;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'调整作品流的布局与显示方式'**
  String get displaySubtitle;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'平板布局 · 以当前窗口宽度适配'**
  String get displayTabletSubtitle;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'纯图模式已开启，列表只展示图片'**
  String get displayPureSubtitle;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'布局'**
  String get displayLayout;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'瀑布流列数'**
  String get displayColumns;

  /// Artwork feed display columns
  ///
  /// In zh, this message translates to:
  /// **'{count} 列'**
  String displayColumnCount(int count);

  /// Artwork feed display columns
  ///
  /// In zh, this message translates to:
  /// **'当前字号下显示 {count} 列'**
  String displayEffectiveColumns(int count);

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'当前为手机布局；平板布局的列数单独保存。'**
  String get displayPhoneColumnsHelp;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'当前为平板布局；手机布局的列数单独保存。'**
  String get displayTabletColumnsHelp;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'显示内容'**
  String get displayContent;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'纯图模式'**
  String get displayPure;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'隐藏文字、标签与卡片操作'**
  String get displayPureHelp;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'关闭后恢复原有信息设置'**
  String get displayPureOnHelp;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'作品标题'**
  String get displayArtworkTitle;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'作者名称'**
  String get displayAuthor;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'收藏按钮'**
  String get displayBookmark;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'纯图模式下隐藏'**
  String get displayHiddenInPure;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'信息位置'**
  String get displayPosition;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'标题、作者与收藏'**
  String get displayInfo;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'类型标签'**
  String get displayType;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'图片下方'**
  String get displayBelow;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'图片内部'**
  String get displayInside;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'隐藏'**
  String get displayHidden;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'仅影响已开启显示的信息。图内使用渐变衬底。'**
  String get displayInfoHelp;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'图内标签位于左上角，与页数角标错开。'**
  String get displayTypeHelp;

  /// Artwork display settings O10–O12
  ///
  /// In zh, this message translates to:
  /// **'纯图模式下不显示；原设置已保留。'**
  String get displayPurePreserved;

  /// Artwork type label
  ///
  /// In zh, this message translates to:
  /// **'动图'**
  String get displayAnimation;

  /// Artwork page count badge
  ///
  /// In zh, this message translates to:
  /// **'{count} 页'**
  String displayPageCount(int count);

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'浏览与流量'**
  String get networkBrowsing;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'默认展示画质'**
  String get networkQuality;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'作品流与详情预览'**
  String get networkQualityScope;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'自适应'**
  String get networkAdaptive;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get networkStandard;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'高清'**
  String get networkHigh;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'自适应：Wi-Fi 大图／移动网络中图；仅影响新加载图片。'**
  String get networkAdaptiveNote;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'标准：使用中图节省流量；仅影响新加载的图片。'**
  String get networkStandardNote;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'高清：使用大图显示更多细节；仅影响新加载的图片。'**
  String get networkHighNote;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'提前加载相邻作品的图片'**
  String get networkPreloadNote;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'浏览时自动播放'**
  String get networkAutoplayNote;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'减少动态效果已开启，动图不会自动播放。'**
  String get networkReducedMotionNote;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'内置镜像'**
  String get networkBuiltIns;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'内置镜像尚未配置'**
  String get networkUnconfigured;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'当前使用官方图片源，尚无已登记的公开检测样本。'**
  String get networkOfficialOnly;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'正在使用 · 尚未进行公开样本检测'**
  String get networkOfficialActive;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'正在检测内置源 · 已完成 {completed}/{total}'**
  String networkProbeProgress(int completed, int total);

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'刚刚检测 · {available}/{total} 可用'**
  String networkProbeFinished(int available, int total);

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'当前离线 · 检测已暂停'**
  String get networkOffline;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'当前离线 · 结果已过期'**
  String get networkOfflineStale;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'网络或时间已变化 · 结果已过期'**
  String get networkProbeStale;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'移动网络 · 等待手动检测'**
  String get networkCellularManual;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'等待手动检测'**
  String get networkManual;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'检测期间可继续调整设置'**
  String get networkProbeAdjust;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'保留上次结果 · 联网后可重试'**
  String get networkReconnect;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'Wi-Fi 下自动检测，5 分钟内复用结果'**
  String get networkProbeAuto;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'手动检测会使用少量流量'**
  String get networkProbeTraffic;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'取消检测'**
  String get networkProbeCancel;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'立即检测'**
  String get networkProbeNow;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'重新检测'**
  String get networkProbeAgain;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'上次结果已过期'**
  String get networkPreviousStale;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'尚未检测'**
  String get networkUntested;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'检测中'**
  String get networkChecking;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'可用 · {milliseconds} ms'**
  String networkAvailable(int milliseconds);

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'连接超时'**
  String get networkTimedOut;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'样本暂不可用'**
  String get networkUnavailable;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'检测未完成'**
  String get networkIncomplete;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'来源切换尚未接入，检测不会切换图片来源'**
  String get networkSelectionPending;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'自定义镜像'**
  String get networkCustom;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'添加自定义镜像'**
  String get networkAddCustom;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'编辑与测试接入后开放，最多 5 个'**
  String get networkEditorPending;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'失败时自动换源'**
  String get networkFallback;

  /// Network and image settings O21–O24
  ///
  /// In zh, this message translates to:
  /// **'备用来源接入后开放'**
  String get networkFallbackPending;

  /// Interrupted public sample probe
  ///
  /// In zh, this message translates to:
  /// **'检测已取消 · 保留已完成项'**
  String get networkProbeInterrupted;

  /// Available sample with no measured duration
  ///
  /// In zh, this message translates to:
  /// **'可用'**
  String get networkAvailableWithoutTime;

  /// Actual age of last probe
  ///
  /// In zh, this message translates to:
  /// **'上次检测 {minutes} 分钟前 · 联网后可重试'**
  String networkPreviousCheck(int minutes);

  /// Actual age and result count
  ///
  /// In zh, this message translates to:
  /// **'{minutes} 分钟前检测 · {available}/{total} 可用'**
  String networkProbeRecent(int minutes, int available, int total);

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'已达添加上限'**
  String get networkCustomFull;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'最多 5 个，可编辑或移除已有来源'**
  String get networkCustomFullNote;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'尝试其他内置或已允许的自定义来源'**
  String get networkFallbackEnabled;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'已关闭，仅使用选中的来源'**
  String get networkFallbackFixed;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'固定使用'**
  String get networkFixedSource;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'首选'**
  String get networkPreferred;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'正在使用'**
  String get networkActual;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'暂不可用'**
  String get networkRouteTemporarilyUnavailable;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'已验证 · 允许备用'**
  String get networkBackupAllowed;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'已验证 · 未参与备用'**
  String get networkBackupExcluded;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'配置已变化 · 需重新测试'**
  String get networkSourceNeedsTest;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get networkEditSource;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'选择 {name}'**
  String networkChooseSource(String name);

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'图片来源设置恢复失败，请重试。'**
  String get networkSourceRestoreFailed;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'暂时没有可用来源'**
  String get networkNoSource;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'请检查网络后重试，或选择其他已登记来源。'**
  String get networkNoSourceNote;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get networkReloadImages;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'未登记来源'**
  String get networkUnknownSource;

  /// Image source routing O25–O29
  ///
  /// In zh, this message translates to:
  /// **'已切换至{actual}，图片继续加载。\n首选来源仍为{preferred}。'**
  String networkSourceSwitched(String actual, String preferred);

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get releaseNewVersion;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'稍后再说'**
  String get releaseLater;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'立即更新'**
  String get releaseUpdateNow;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'查看完整更新日志'**
  String get releaseFullNotes;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'此版本未提供更新说明'**
  String get releaseNoNotes;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'正在打开发布页面…'**
  String get releaseOpening;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'无法打开页面，请重试'**
  String get releaseOpenFailed;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'清除缓存？'**
  String get cacheDialogTitle;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'清除缓存'**
  String get cacheConfirm;

  /// No description provided for @cacheDialogBody.
  ///
  /// In zh, this message translates to:
  /// **'将清除 {size} 图片缓存与临时文件，收藏、下载与浏览历史不会受影响。'**
  String cacheDialogBody(String size);

  /// No description provided for @cacheBodyWithHistory.
  ///
  /// In zh, this message translates to:
  /// **'将清除 {size} 图片缓存与临时文件及本机浏览历史，收藏、下载与搜索历史不会受影响。'**
  String cacheBodyWithHistory(String size);

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'大小尚未获取的'**
  String get cacheSizeUnknown;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'同时清除浏览历史'**
  String get cacheIncludeHistory;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'图片缓存已清除，浏览历史未完成清除，请重试'**
  String get cacheHistoryFailed;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'账号或存储已变化，请关闭后重新确认'**
  String get cacheScopeExpired;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'图片缓存与浏览历史已清除'**
  String get cacheAllDone;

  /// S21 R1/R2 system dialog
  ///
  /// In zh, this message translates to:
  /// **'正在清除，请稍候…'**
  String get cacheWorking;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'数据来自 Pixiv · 下拉刷新'**
  String get browseTagsSource;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，保留上次的热门标签'**
  String get browseTagsRefreshFailed;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'已显示 {count} 个热门标签'**
  String browseTagCount(int count);

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'排行与日期'**
  String get browseRankingCalendar;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'趋势'**
  String get browseTrends;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'正在加载'**
  String get browseTagsLoading;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'趋势加载失败，重试'**
  String get browseTagsRetry;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'找到下一张让你心动的作品'**
  String get browseDiscoverSubtitle;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'我关注的'**
  String get browseFollowing;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 个作品'**
  String browseFollowingLoaded(int count);

  /// 发现页的关注动态经本地筛选后为空时显示的标题
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配的动态'**
  String get browseRestrictedEmptyTitle;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'已加载内容中没有可展示的 R18 作品'**
  String get browseRestrictedEmpty;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'暂无关注动态'**
  String get browseFollowingEmpty;

  /// 发现页暂无关注动态时说明此处会展示什么，不推断用户是否已关注作者
  ///
  /// In zh, this message translates to:
  /// **'你关注的作者发布的新作会显示在这里'**
  String get browseFollowingEmptyHint;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'关注动态加载失败'**
  String get browseFollowingFailed;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'重试关注动态'**
  String get browseFollowingRetry;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'特辑加载失败'**
  String get browseSpotlightFailed;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'重试特辑'**
  String get browseSpotlightRetry;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'排行榜'**
  String get browseRankings;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'发现你可能喜欢的作者'**
  String get browseArtistsSource;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'当前推荐已加载完毕'**
  String get browseArtistsEnd;

  /// S21 A1-A4 main discovery
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get browseRefresh;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'AI生成'**
  String get latestAiBadge;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'刚刚'**
  String get latestJustNow;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'{count} 天前'**
  String latestDaysAgo(int count);

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'{count} 小时前'**
  String latestHoursAgo(int count);

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'{count} 次收藏'**
  String latestBookmarkCount(int count);

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'{count} 次浏览'**
  String latestViewCount(int count);

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'新作筛选'**
  String get latestFilterTitle;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get latestReset;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'时间范围'**
  String get latestTimeRange;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'24 小时内'**
  String get latestDay;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'近 3 天'**
  String get latestThreeDays;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'近 7 天'**
  String get latestWeek;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'AI 作品'**
  String get latestAiWorks;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'仅非 AI'**
  String get latestNonAi;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'仅 AI'**
  String get latestOnlyAi;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'内容分级'**
  String get latestContentRating;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'隐藏 R-18'**
  String get latestHideRestricted;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'显示 R-18'**
  String get latestShowRestricted;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'只筛选已允许显示的作品，不改变内容设置'**
  String get latestRestrictedHint;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'只看多图作品'**
  String get latestMultiPage;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'时间、AI 和多图仅筛选已加载作品，缺失信息不匹配对应条件。'**
  String get latestFilterNote;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'应用筛选'**
  String get latestApply;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'最新发布'**
  String get latestPublicationOrder;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'隐藏 AI'**
  String get latestHideAi;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'已加载作品中没有符合条件的内容，可调整筛选或继续加载。'**
  String get latestFilteredEmpty;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'仅合并已加载作品，按已知发布时间排序 · 下拉刷新'**
  String get latestLoadedNote;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'{type}新作未完整加载，已显示的作品仍可浏览'**
  String latestSourceFailed(String type);

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'特辑分类'**
  String get spotlightCategory;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'往期特辑'**
  String get spotlightPast;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'最新'**
  String get spotlightLatest;

  /// S21 B1-B3 latest artworks and spotlight browsing
  ///
  /// In zh, this message translates to:
  /// **'已加载全部特辑'**
  String get spotlightEnd;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'上个月'**
  String get rankingPreviousMonth;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'下个月'**
  String get rankingNextMonth;

  /// Current calendar week badge
  ///
  /// In zh, this message translates to:
  /// **'本周'**
  String get rankingThisWeek;

  /// Calendar week selection limit
  ///
  /// In zh, this message translates to:
  /// **'仅可选择本周及之前的周'**
  String get rankingWeekLimit;

  /// Month selection limit
  ///
  /// In zh, this message translates to:
  /// **'仅可选择本月及之前的月份'**
  String get rankingMonthLimit;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'选择周'**
  String get rankingChooseWeek;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'返回日历'**
  String get rankingUseCalendar;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'输入日期'**
  String get rankingEnterDate;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'仅可选择今天及之前的日期'**
  String get rankingCalendarNote;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'按周浏览日历，查询日期：{date}。日历周不代表榜单的统计周期。'**
  String rankingWeekNote(String date);

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'{range}，查询日期 {date}'**
  String rankingWeekQuery(String range, String date);

  /// Source of the artwork ranking. Tap to read how list positions work.
  ///
  /// In zh, this message translates to:
  /// **'数据来自 Pixiv'**
  String get rankingDataSource;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'榜单说明'**
  String get rankingAbout;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'按返回顺序展示；数字为当前列表序号，内容过滤后可能与官方名次不同。'**
  String get rankingOrderNote;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'漫画仅支持综合日榜；男性向／女性向仅支持日榜；原创／新人仅支持周榜。'**
  String get rankingModeUnavailable;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'新人'**
  String get rankingNewcomer;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'原创'**
  String get rankingOriginal;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'AI生成'**
  String get latestOnlyAiTab;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'首项'**
  String get rankingFirstItem;

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'当前列表第 {position} 项：{title}'**
  String rankingListPosition(int position, String title);

  /// S21 C1–C4 ranking navigation and date selection
  ///
  /// In zh, this message translates to:
  /// **'查询 {date}'**
  String rankingQueryDate(String date);

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'选择月份'**
  String get rankingChooseMonth;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'上一年'**
  String get rankingPreviousYear;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'下一年'**
  String get rankingNextYear;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'仅可选择本月及之前的月份。查询日期 {date}；可手动调整，实际榜期以服务返回为准。'**
  String rankingMonthNote(String date);

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'排行榜筛选'**
  String get rankingFilterTitle;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'榜单类型'**
  String get rankingFilterType;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'排行周期'**
  String get rankingFilterPeriod;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get rankingFilterCategory;

  /// D4 ranking filter category hint
  ///
  /// In zh, this message translates to:
  /// **'部分组合受限'**
  String get rankingFilterCategoryHint;

  /// D4 ranking update time shown in Japan Standard Time
  ///
  /// In zh, this message translates to:
  /// **'排行榜每天 12:00 更新（JST）'**
  String get rankingFilterUpdate;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'综合'**
  String get rankingGeneral;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'男性向'**
  String get rankingMale;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'女性向'**
  String get rankingFemale;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get rankingFilterDate;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get rankingToday;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'昨天'**
  String get rankingYesterday;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'显示 AI 生成作品'**
  String get rankingShowAi;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'查看榜单'**
  String get rankingFilterApply;

  /// S21 D4 novel ranking type
  ///
  /// In zh, this message translates to:
  /// **'小说'**
  String get rankingNovels;

  /// Minimum date accepted by the existing novel ranking UI.
  ///
  /// In zh, this message translates to:
  /// **'小说榜日期不能早于 2007-01-01'**
  String get rankingFilterNovelDateMinimum;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'此组合暂不支持。小说仅支持综合日／周／月榜及新人周榜；插画男性向／女性向仅支持日榜，原创／新人仅支持周榜；漫画仅支持综合日榜。'**
  String get rankingFilterUnsupported;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'AI 开关仅筛选已加载作品，仍遵循内容偏好；榜单更新以实际返回为准。'**
  String get rankingFilterNote;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'小说榜使用独立查询与分页。'**
  String get rankingNovelSeparate;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'已在本页隐藏 AI 作品，序号为筛选前的本地顺序。'**
  String get rankingAiHidden;

  /// S21 D1–D4 ranking extensions
  ///
  /// In zh, this message translates to:
  /// **'当前：{type} · {category}'**
  String rankingFilterSummary(String type, String category);

  /// S21 ranking artwork type
  ///
  /// In zh, this message translates to:
  /// **'插画'**
  String get rankingArtworks;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'搜索作品、标签、用户'**
  String get searchHint;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'最近搜索'**
  String get searchRecent;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'热门标签'**
  String get searchTrending;

  /// 搜索首页切换热门标签
  ///
  /// In zh, this message translates to:
  /// **'换一批'**
  String get searchNextTags;

  /// 搜索首页的热门作品，使用日榜数据
  ///
  /// In zh, this message translates to:
  /// **'热门作品'**
  String get searchPopular;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'「{word}」的相关作品'**
  String searchResultsFor(String word);

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'结果中的标签'**
  String get searchResultTags;

  /// 标签详情页的用户检索结果
  ///
  /// In zh, this message translates to:
  /// **'同词匹配用户'**
  String get searchMatchingArtists;

  /// 作品搜索结果页的画师栏标题
  ///
  /// In zh, this message translates to:
  /// **'相关画师'**
  String get searchRelatedArtists;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'查看全部'**
  String get searchAllArtists;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'作品类型、仅 AI 和收藏数仅筛选已加载作品；未加载的匹配项可继续加载。'**
  String get searchLocalNotice;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'设置收藏数范围时，不显示收藏数未知的作品。'**
  String get searchBookmarkUnknown;

  /// 搜索筛选排序标题旁的会员提示
  ///
  /// In zh, this message translates to:
  /// **'热门为会员功能'**
  String get searchPopularMemberHint;

  /// 搜索筛选底部的会员说明
  ///
  /// In zh, this message translates to:
  /// **'热门排序与部分筛选需要 Pixiv Premium'**
  String get searchPremiumNote;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'筛选'**
  String get searchFilterTitle;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'搜索目标'**
  String get searchFilterTarget;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'排序'**
  String get searchFilterSort;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'时间范围'**
  String get searchFilterPeriod;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'AI 作品'**
  String get searchFilterAi;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'收藏数区间'**
  String get searchFilterBookmarks;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'应用筛选'**
  String get searchFilterApply;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'标签部分'**
  String get searchTargetPartial;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'标签完全'**
  String get searchTargetExact;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'标题说明'**
  String get searchTargetTitle;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'最新'**
  String get searchSortLatest;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'最早'**
  String get searchSortOldest;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get searchPeriodAll;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'近 1 天'**
  String get searchPeriodDay;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'近 1 周'**
  String get searchPeriodWeek;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'近 1 月'**
  String get searchPeriodMonth;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get searchPeriodCustom;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'最少收藏'**
  String get searchMinimum;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'最多收藏'**
  String get searchMaximum;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'请输入非负整数'**
  String get searchCountError;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'最多收藏不能少于最少收藏'**
  String get searchCountOrderError;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'小说使用独立检索，当前按标签部分匹配。作品筛选不应用于小说。'**
  String get searchNovelsNote;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'暂无最近搜索'**
  String get searchHistoryEmpty;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'暂无热门标签'**
  String get searchTrendingEmpty;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'暂无热门作品'**
  String get searchPopularEmpty;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'本地筛选已开启'**
  String get searchLocalSummary;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'标签加载失败'**
  String get searchFailedTags;

  /// S21 E1–E3 search UI
  ///
  /// In zh, this message translates to:
  /// **'热门作品加载失败'**
  String get searchFailedPopular;

  /// Search resource tab, includes user accounts
  ///
  /// In zh, this message translates to:
  /// **'用户'**
  String get searchUsers;

  /// Bookmark count range unit
  ///
  /// In zh, this message translates to:
  /// **'件'**
  String get searchCountUnit;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'暂不可用'**
  String get searchSortUnavailable;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'综合'**
  String get searchSortCombined;

  /// 小说搜索无结果时打开筛选弹层
  ///
  /// In zh, this message translates to:
  /// **'调整筛选'**
  String get searchAdjustFilters;

  /// 搜索筛选中本地演示排序的作用范围
  ///
  /// In zh, this message translates to:
  /// **'综合和热门仅对已加载的演示作品排序。'**
  String get searchDemoOrderNote;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'热门'**
  String get searchSortPopular;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'没有结果'**
  String get searchNoResults;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'没有找到相关作品'**
  String get searchNoArtworks;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'没有找到相关小说'**
  String get searchNoNovels;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'已加载结果中暂无匹配'**
  String get searchLoadedEmpty;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'可以手动继续加载，或调整关键词与筛选条件。'**
  String get searchLoadedEmptyHint;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'试试更换关键词，或调整搜索目标、排序与时间范围。'**
  String get searchEmptyHint;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'试试这些趋势标签'**
  String get searchTryTags;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'搜索建议来自 Pixiv 趋势标签'**
  String get searchSuggestionSource;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'重试趋势标签'**
  String get searchRetrySuggestions;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'清除筛选'**
  String get searchClearFilters;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'返回搜索'**
  String get searchBackToInput;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'用户检索按最新排序'**
  String get searchUserOrderHint;

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'筛选 {count}'**
  String searchFilterCount(String count);

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'「{word}」的相关小说'**
  String searchNovelResultsFor(String word);

  /// S21 F1–F4 search resource results
  ///
  /// In zh, this message translates to:
  /// **'「{word}」的相关用户'**
  String searchArtistResultsFor(String word);

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'标签名称无效'**
  String get tagInvalid;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'受内容偏好保护的作品'**
  String get tagProtectedArtwork;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'关注标签'**
  String get tagFollow;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'标签关注暂未开放'**
  String get tagFollowUnavailable;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'完整统计暂不可用'**
  String get tagStatsUnavailable;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'按标签精确匹配，最新发布优先；插画／漫画仅筛选已加载结果。'**
  String get tagArtworkSource;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'按小说标签精确匹配，最新发布优先。'**
  String get tagNovelSource;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'按此关键词搜索用户；不代表该标签的创作者列表。'**
  String get tagArtistSource;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'最新作品'**
  String get tagLatest;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'标签更多操作'**
  String get tagMore;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'分享标签'**
  String get tagShare;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'系统分享 / 复制标签链接'**
  String get tagShareHint;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'复制标签链接'**
  String get tagCopyLink;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'举报标签'**
  String get tagReport;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'标签举报暂未开放'**
  String get tagReportUnavailable;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'隐藏此标签作品'**
  String get tagHide;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'取消隐藏此标签'**
  String get tagUnhide;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'仅在本机隐藏标签完全匹配的作品'**
  String get tagHideHint;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'隐藏包含此标签的作品，可在此处或屏蔽管理中取消。此操作不会改变远端推荐频率。'**
  String get tagHideConfirm;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'移除此标签的本机隐藏规则。其他内容偏好仍然生效。'**
  String get tagUnhideConfirm;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'重新加载隐藏规则'**
  String get tagReloadRules;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'规则读取失败，点击重试后再操作'**
  String get tagRulesFailed;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'在 Pixiv 中打开'**
  String get tagOpen;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'跳转官网标签页'**
  String get tagOpenHint;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'已交给系统分享'**
  String get tagShared;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'系统分享不可用，可长按更多菜单中的「分享标签」复制链接'**
  String get tagShareUnavailable;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'已复制标签链接'**
  String get tagCopied;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'无法打开标签页，可长按更多菜单中的「分享标签」复制链接'**
  String get tagOpenFailed;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'已在本机隐藏此标签作品'**
  String get tagHidden;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'已取消此标签的本机隐藏'**
  String get tagUnhidden;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'隐藏规则保存失败，请重新打开更多菜单重试'**
  String get tagSaveFailed;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'操作未完成，请重试或复制标签链接'**
  String get tagActionFailed;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'切换为网格视图'**
  String get tagGridView;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'切换为列表视图'**
  String get tagListView;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'当前分类暂无结果，可切换分类或下拉刷新。'**
  String get tagEmpty;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'已加载结果中暂无此分类；可继续加载下一页。'**
  String get tagLoadedEmpty;

  /// S21 G1-G3 tag detail and local actions
  ///
  /// In zh, this message translates to:
  /// **'当前快照中暂无此分类，可刷新获取新结果。'**
  String get tagSnapshotEmpty;

  /// A snapshot cannot continue its old cursor.
  ///
  /// In zh, this message translates to:
  /// **'当前快照中暂无匹配。可以刷新获取新结果，或调整关键词与筛选条件。'**
  String get searchSnapshotEmptyHint;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get viewerDownload;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get viewerBookmark;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'查看器选项'**
  String get viewerMore;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'全屏显示图片'**
  String get viewerFullScreen;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'显示缩略图'**
  String get viewerThumbnails;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'漫画阅读'**
  String get viewerReader;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'无原图'**
  String get viewerNoOriginal;

  /// S21 H1–H3 image viewer controls
  ///
  /// In zh, this message translates to:
  /// **'已选择原图'**
  String get viewerOriginalSelected;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'评论显示'**
  String get commentDisplayTitle;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get commentDisplayReset;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get commentDisplayApply;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'只看有回复'**
  String get commentOnlyReplies;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'隐藏没有回复的评论'**
  String get commentOnlyRepliesHint;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'自动展开回复'**
  String get commentExpandReplies;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'打开评论区时展开嵌套回复'**
  String get commentExpandRepliesHint;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'自动翻译外语评论'**
  String get commentTranslate;

  /// H5 local display of bundled comment translations
  ///
  /// In zh, this message translates to:
  /// **'仅影响本机显示'**
  String get commentTranslateLocal;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'翻译暂未接入'**
  String get commentTranslateUnavailable;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get commentAll;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'作者评论'**
  String get commentAuthorFilter;

  /// Filter for threads with author participation
  ///
  /// In zh, this message translates to:
  /// **'作者回复'**
  String get commentAuthorThreads;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'带表情'**
  String get commentStampFilter;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'筛选仅作用于已加载的评论'**
  String get commentLocalFilterHint;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'已加载的评论中没有符合条件的内容'**
  String get commentFilterEmpty;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get commentViewWork;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'作品信息暂不可用'**
  String get commentWorkUnavailable;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'作者'**
  String get commentAuthorBadge;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'评论操作'**
  String get commentMore;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'复制评论'**
  String get commentCopy;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'评论已复制'**
  String get commentCopyDone;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'复制失败，请重试'**
  String get commentCopyFailed;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'举报评论'**
  String get commentReport;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'评论举报暂未接入'**
  String get commentReportUnavailable;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'本机屏蔽此作者'**
  String get commentLocalHide;

  /// Hide the selected artwork comment author on this device
  ///
  /// In zh, this message translates to:
  /// **'屏蔽 @{name}'**
  String commentHideAuthor(String name);

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'解除本机屏蔽'**
  String get commentLocalUnhide;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'影响本机作者作品及评论显示'**
  String get commentHideHint;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'此作者已在本机屏蔽'**
  String get commentHidden;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'显示本条评论'**
  String get commentReveal;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'本机屏蔽已更新'**
  String get commentHiddenSaved;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'本机规则保存失败，请重试'**
  String get commentRuleFailed;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'本机规则读取失败，重新读取'**
  String get commentRulesRetry;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'发表评论'**
  String get commentNewTitle;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'回复评论'**
  String get commentReplyTitle;

  /// Feedback when trying to send an empty artwork comment
  ///
  /// In zh, this message translates to:
  /// **'请输入评论内容或选择贴图'**
  String get commentEmptyError;

  /// Feedback when trying to send an empty artwork reply
  ///
  /// In zh, this message translates to:
  /// **'请输入回复内容或选择贴图'**
  String get commentEmptyReplyError;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'评论将公开显示在你的 Pixiv 账号下'**
  String get commentPublicHint;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'支持换行；文字与表情二选一'**
  String get commentInputHint;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'可用表情回应；不提供评论点赞'**
  String get commentStampNote;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'改为发表评论'**
  String get commentRemoveReply;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'继续编辑草稿'**
  String get commentDraftSaved;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'回复'**
  String get commentReply;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'查看回复'**
  String get commentReadReplies;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'暂无可显示的回复'**
  String get commentPreviewEmpty;

  /// No visible comments despite a positive count on the artwork
  ///
  /// In zh, this message translates to:
  /// **'暂无可显示的评论'**
  String get artworkCommentsUnavailable;

  /// Invitation when an artwork has no comments
  ///
  /// In zh, this message translates to:
  /// **'来分享你对这件作品的想法吧。'**
  String get artworkCommentsEmptyHint;

  /// Initial failure in the independent artwork reply list
  ///
  /// In zh, this message translates to:
  /// **'回复暂时加载失败'**
  String get artworkReplyFailure;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'回复加载失败，重试'**
  String get commentPreviewRetry;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'收起回复'**
  String get commentPreviewCollapse;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'更多表情'**
  String get commentShowStamps;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'收起表情'**
  String get commentHideStamps;

  /// S21 H4–H9 comment presentation
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get commentUndo;

  /// Draft grapheme count without an unverified remote limit
  ///
  /// In zh, this message translates to:
  /// **'{count} 个字符'**
  String commentCharacterCount(int count);

  /// Comment reply target
  ///
  /// In zh, this message translates to:
  /// **'回复 @{name}'**
  String commentReplyTarget(String name);

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'此作品包含敏感内容'**
  String get contentSensitiveTitle;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'作品可能包含 R-18 或限制级内容。是否继续查看？'**
  String get contentSensitiveBody;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'可在「设置 > 内容偏好」中开启限制模式'**
  String get contentSensitiveHint;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'本次会话不再提示'**
  String get contentSensitiveSession;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'继续查看'**
  String get contentSensitiveContinue;

  /// Unavailable artwork with classified403/404 failure
  ///
  /// In zh, this message translates to:
  /// **'作品不可见'**
  String get contentUnavailableTitle;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'了解原因'**
  String get contentUnavailableLearn;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'作品可能已删除、设为私密，或因地区或账号限制而无法查看。应用无法确定具体原因。可在官方页面检查访问权限；如果是你的作品，请检查公开范围。'**
  String get contentUnavailableExplanation;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'该作品可能已删除、设为私密，或因地区或账号限制无法查看。'**
  String get contentUnavailableBody;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'403 · 无访问权限'**
  String get contentUnavailableForbidden;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'404 · 未找到作品'**
  String get contentUnavailableMissing;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'作品已删除或不可见'**
  String get contentUnavailableMeta;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'返回上一页'**
  String get contentBackPrevious;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'浏览推荐'**
  String get contentBrowseRecommended;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'正在打开'**
  String get contentOfficialOpening;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'已打开官方作品页'**
  String get contentOfficialOpened;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'在浏览器打开'**
  String get contentOpenBrowser;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'如果是你的作品，请检查 Pixiv 的公开范围设置'**
  String get contentUnavailableOwnHint;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'举报或屏蔽'**
  String get contentReportTitle;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'侵权或冒充他人'**
  String get contentReportReasonRights;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'色情、暴力或敏感内容'**
  String get contentReportReasonSensitive;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'垃圾信息或广告'**
  String get contentReportReasonSpam;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'其他问题'**
  String get contentReportReasonOther;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'举报原因'**
  String get contentReportReasonLabel;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'继续举报'**
  String get contentReportContinue;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'在本机屏蔽此用户'**
  String get contentReportLocalBlock;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'不会同步到 Pixiv 账号'**
  String get contentReportLocalOnly;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'屏蔽后，该作者的作品和评论在本机显示占位，可临时显示或解除。'**
  String get contentReportLocalHint;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'仅保存本机屏蔽'**
  String get contentReportSaveLocal;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'解除本机作品屏蔽'**
  String get contentReportUnhideArtwork;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'解除屏蔽'**
  String get contentReportUnhideTag;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'举报将打开 Pixiv 网页；请在那里重新选择原因并提交。'**
  String get contentReportOfficialHint;

  /// S21 J1–J3 content actions
  ///
  /// In zh, this message translates to:
  /// **'已打开官方页面，请在页面中选择原因并完成举报'**
  String get contentReportOpened;

  /// S21 report target
  ///
  /// In zh, this message translates to:
  /// **'对 {name} 的操作'**
  String contentReportArtistSubtitle(String name);

  /// S21 report target
  ///
  /// In zh, this message translates to:
  /// **'作品：{name}'**
  String contentReportArtworkSubtitle(String name);

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'私信接口尚未接入'**
  String get artistMessagesUnavailable;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'未提供账号名称'**
  String get artistHandleUnavailable;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'作者尚未提供简介'**
  String get artistBioUnavailable;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'打开作者外部链接'**
  String get artistOpenExternal;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'已打开作者链接'**
  String get artistLinkOpened;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'简介'**
  String get artistAbout;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'公开链接'**
  String get artistLinks;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'作者尚未提供公开链接'**
  String get artistLinksUnavailable;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'公开资料'**
  String get artistPublicDetails;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'地区'**
  String get artistRegion;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'职业'**
  String get artistJob;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'生日'**
  String get artistBirthday;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'仅展示作者设为公开的资料，未提供的字段显示为 —'**
  String get artistPublicDetailsHint;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'暂无公开收藏'**
  String get artistPublicBookmarksEmpty;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'公开收藏 · {count}'**
  String artistPublicBookmarksCount(String count);

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 件作品'**
  String artistItemTotal(String count);

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'已加载内容中暂无匹配项'**
  String get artistNoLoadedMatches;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 项'**
  String artistLoadedCount(String count);

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'{length} 字 · {bookmarks} 收藏'**
  String artistNovelMeta(String length, String bookmarks);

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'作者关系'**
  String get artistRelations;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'搜索已加载的作者或账号'**
  String get artistSearchRelations;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'接口顺序 · 仅搜索已加载项'**
  String get artistRelationSource;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'关注范围'**
  String get artistFollowingScope;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'接口未提供互相关注状态'**
  String get artistMutualUnavailable;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'互关未提供'**
  String get artistMutual;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'已加载 {loaded} 位 · 资料总数 {total}'**
  String artistRelationsSummary(String loaded, String total);

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'发布日期未提供'**
  String get followingDateUnknown;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'时间未知'**
  String get followingTimeUnknown;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get followingToday;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'昨天'**
  String get followingYesterday;

  /// S21 K artist and following interface
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get followingMoreArtists;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get blockingClearSearch;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'三者的区别'**
  String get blockingDifferencesTitle;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'三种方式的作用范围不同'**
  String get blockingDifferencesSubtitle;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'搜索{section}记录'**
  String blockingSearchHint(String section);

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'{section} · {count} 项'**
  String blockingRuleCount(String section, int count);

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'已用 {count} / {limit} · 用户与标签共用配额'**
  String blockingQuota(int count, int limit);

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'官方黑名单尚未接入'**
  String get blockingBlockUnavailable;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'仅本机隐藏，不同步，不阻止互动'**
  String get blockingLocalDescription;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'已加载的记录中没有匹配项'**
  String get blockingNoMatches;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'作品在搜索、排行等列表隐藏'**
  String get blockingMuteEffect;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'本机规则 · 不影响对方互动'**
  String get blockingLocalEffect;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'关于官方屏蔽'**
  String get blockingMuteNoteTitle;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'服务端隐藏作品，搜索、排行等列表生效。\n不阻止关注、评论、私信等互动。\n用户与标签共用配额，以当前账号返回值为准。'**
  String get blockingMuteNote;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'仅存于本机'**
  String get blockingLocalNoteTitle;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'本地规则按当前账号保存在此设备，不同步到其他设备，不影响已保存的下载文件。清除应用数据后规则会丢失。'**
  String get blockingLocalNote;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽规则 · 仅存于本机'**
  String get blockingLocalFooter;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽由 Pixiv 服务端生效'**
  String get blockingMuteFooter;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'用于限制对方互动；本版本暂不提供添加或解除，请在官方 Pixiv 操作。'**
  String get blockingBlockExplanation;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽的用户与标签合计计数；实际配额以当前账号返回值为准。'**
  String get blockingQuotaExplanation;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'了解 Premium'**
  String get blockingPremiumTitle;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'将在系统浏览器打开 www.pixiv.net 的 Premium 说明页。不会自动购买或更改账号；实际权益与配额以官方页面和账号结果为准。'**
  String get blockingPremiumDescription;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'无法打开说明页，请重试。'**
  String get blockingPremiumFailed;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'打开官方说明'**
  String get blockingPremiumOpen;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'作者 ID'**
  String get blockingArtistId;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'作品 ID'**
  String get blockingArtworkId;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'添加本地屏蔽'**
  String get blockingAddLocal;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'选择添加类型'**
  String get blockingTargetMenu;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'已添加 {count} 项'**
  String blockingAddedCount(int count);

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'已达账号上限 {limit} 项'**
  String blockingLimitTitle(int limit);

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'解除已有项，或改用本地屏蔽。'**
  String get blockingLimitDescription;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'已添加'**
  String get blockingAlreadyAdded;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'已达上限'**
  String get blockingAtLimit;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'搜索结果'**
  String get blockingSearchResults;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 位用户'**
  String blockingLoadedCount(int count);

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'输入昵称或账号，搜索要屏蔽的作者。也可切换为标签或 ID。'**
  String get blockingSearchPrompt;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'搜索失败，重试'**
  String get blockingSearchRetry;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'后续结果加载失败，已保留当前列表。'**
  String get blockingAppendFailed;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'分页游标异常，已停止继续加载。'**
  String get blockingCursorStopped;

  /// Local rule placeholder badge
  ///
  /// In zh, this message translates to:
  /// **'本地'**
  String get contentLocalBadge;

  /// Official mute placeholder badge
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽'**
  String get contentMutedBadge;

  /// Redacted local rule card title
  ///
  /// In zh, this message translates to:
  /// **'已本地屏蔽内容'**
  String get contentLocalTitle;

  /// Redacted official mute card title
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽作品'**
  String get contentMutedTitle;

  /// Local rule card explanation
  ///
  /// In zh, this message translates to:
  /// **'仅存于本机 · 可随时显示'**
  String get contentLocalNote;

  /// Official mute card explanation
  ///
  /// In zh, this message translates to:
  /// **'官方屏蔽 · 列表不显示'**
  String get contentMutedNote;

  /// Author mute status banner
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽此用户'**
  String get contentMuteBannerTitle;

  /// Author mute effect
  ///
  /// In zh, this message translates to:
  /// **'作品会从搜索、排行等列表隐藏'**
  String get contentMuteBannerNote;

  /// Author mute progress semantics
  ///
  /// In zh, this message translates to:
  /// **'正在核对解除结果'**
  String get contentMuteSaving;

  /// Compact author mute removal action
  ///
  /// In zh, this message translates to:
  /// **'解除'**
  String get contentMuteRemove;

  /// S21 L1-L7 blocking management
  ///
  /// In zh, this message translates to:
  /// **'找不到？试试完整昵称或账号；数量仅指已加载结果。'**
  String get blockingSearchHintFooter;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'还没有下载任务'**
  String get downloadEmptyTitle;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'在作品详情页选择下载，就能离线查看插画、漫画与动图。'**
  String get downloadEmptyBody;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'去发现作品'**
  String get downloadEmptyDiscover;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'允许保存到相册？'**
  String get downloadExportTitle;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'将已下载的 {count} 项任务复制到系统相册，不会重新下载。Pixivo 内的离线文件仍保留，也不会读取、修改或删除你的其他照片。'**
  String downloadExportBody(String count);

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'继续后系统可能请求“添加照片”权限。下载到 Pixivo 私有目录不需要相册授权。'**
  String get downloadExportPermissionNote;

  /// Album export failed because the system denied permission to add photos
  ///
  /// In zh, this message translates to:
  /// **'未获得相册权限。请在系统设置中允许添加照片后重试。'**
  String get downloadExportPermissionDenied;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'{count} 项任务 · 已知 {size}'**
  String downloadSelectionSummary(String count, String size);

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'只移除 Pixivo 私有下载文件与任务记录，不取消 Pixiv 收藏。删除后需重新下载才能离线查看。'**
  String get downloadDeleteNote;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'无法打开下载'**
  String get downloadMissingTitle;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'《{title}》的部分或全部离线文件已不在 Pixivo 下载目录，可能被清理或移动。Pixivo 不会寻找外部位置，也不会删除相册副本。'**
  String downloadMissingBody(String title);

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'移除记录只清理下载列表，不会删除任何外部文件。'**
  String get downloadMissingNote;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'仍有 {count} 页可打开。重新下载只补缺失／失败页，已有文件保留；部分文件仍在时不提供仅移除记录。'**
  String downloadMissingPartial(String count);

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'移除记录'**
  String get downloadMissingRemove;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'重新下载'**
  String get downloadMissingRetry;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'打开已有页'**
  String get downloadMissingOpen;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'下载作品'**
  String get downloadOptionsTitle;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'{count} 页'**
  String downloadOptionsPageCount(String count);

  /// History count unknown while loading or after initial read failure
  ///
  /// In zh, this message translates to:
  /// **'记录数量暂不可用'**
  String get historyCountUnavailable;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'标签与 Pixiv 账号同步'**
  String get tagsSync;

  /// Save bookmark tag action
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get tagsSave;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'公开与私密收藏的标签分别统计'**
  String get tagsSeparate;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'按接口顺序'**
  String get tagsServerOrder;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'添加收藏标签'**
  String get tagsAddTooltip;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'标签数量暂不可用'**
  String get tagsCountUnknown;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'{count} 件 · {scope}'**
  String tagsRowCount(int count, String scope);

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'长按查看标签操作'**
  String get tagsMenuHint;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'全局重命名和删除尚未接入。可打开单件作品的收藏设置调整标签；现有收藏会保留。'**
  String get tagsGlobalUnavailable;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'重命名标签'**
  String get tagsRename;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'删除标签'**
  String get tagsDelete;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'选择作品'**
  String get tagsPick;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'「{name}」已在{scope}收藏中。继续会把所选 {count} 个作品加入该标签，不会创建重复标签。'**
  String tagsDuplicateBody(String name, String scope, int count);

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'加入已有标签'**
  String get tagsJoinExisting;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'作品标签已满'**
  String get tagsLimitTitle;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'所选作品中有 {count} 个已有 10 个收藏标签。请先移除一个标签，或取消勾选这些作品。'**
  String tagsLimitBody(int count);

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'取消勾选已满作品'**
  String get tagsUnselectFull;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'取消勾选后，仍可为其余 {count} 个作品添加。'**
  String tagsAfterUnselect(int count);

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'部分作品详情暂不可读取或收藏范围已变化。已保留选择，请重试检查。'**
  String get tagsPreflightFailed;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'写入结果尚未确认，请先核对，避免重复添加。'**
  String get tagsUnknown;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'核对未确认结果'**
  String get tagsReconcile;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'账号或收藏来源已变化，请返回重新打开。'**
  String get tagsScopeChanged;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 件 · {scope}'**
  String tagsDetailLoaded(int count, String scope);

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'输入标签名称'**
  String get tagsNameHint;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'正在检查或保存标签'**
  String get tagsAdding;

  /// S21 bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'已隐藏的作品'**
  String get tagsHiddenWork;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'继续上次浏览'**
  String get historyResume;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get historyContinue;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 个作品'**
  String historyCount(int count);

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'浏览时间范围'**
  String get historyRangeTitle;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get historyRangeToday;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'最近7天'**
  String get historyRangeWeek;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'最近30天'**
  String get historyRangeMonth;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'全部时间'**
  String get historyRangeAll;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'昨天'**
  String get historyYesterday;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'更早'**
  String get historyEarlier;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'历史记录仅保存在本机，可在设置中关闭'**
  String get historyLocalNotice;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'此时间范围内没有浏览记录'**
  String get historyRangeEmpty;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'可以切换到其他时间范围查看。'**
  String get historyRangeEmptyHint;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'内容已隐藏'**
  String get historyHidden;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'清空全部浏览历史'**
  String get historyClearAll;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'{count} 条记录删除失败，已保留选择，可重试。'**
  String historyRemoveFailed(int count);

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'选择记录'**
  String get historySelectHint;

  /// S21 M3 browsing history
  ///
  /// In zh, this message translates to:
  /// **'浏览于 {time}'**
  String historyTimeLabel(String time);

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'大小下载后确定'**
  String get downloadOptionsUnknownSize;

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'下载 {count} 页'**
  String downloadOptionsCountAction(String count);

  /// S21 download options and recovery UI
  ///
  /// In zh, this message translates to:
  /// **'页码范围 · 1–{count}'**
  String downloadOptionsRangeHint(String count);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'目录'**
  String get readerDirectory;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'本文目录'**
  String get readerDocument;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'系列篇章'**
  String get readerSeries;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'{count} 个本文目录项'**
  String readerSourceItems(int count);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'定位到当前目录项'**
  String get readerCurrentItem;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'正序'**
  String get readerForward;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'倒序'**
  String get readerReverse;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'阅读进度'**
  String get readerProgress;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'本文进度 · {percent}%'**
  String readerDocumentProgress(int percent);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'按原文位置跳转；关闭面板不会提交未确认的输入。'**
  String get readerProgressHint;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'跳转到本文目录项'**
  String get readerJumpLabel;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'可输入 1–{count}'**
  String readerJumpHint(int count);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'请输入 1–{count} 范围内的目录序号'**
  String readerJumpError(int count);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'跳转'**
  String get readerJump;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'返回阅读'**
  String get readerReturn;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'设置即时生效'**
  String get readerInstant;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'背景'**
  String get readerBackground;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'浅灰'**
  String get readerGray;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get readerDark;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'行距'**
  String get readerLineHeight;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'紧凑'**
  String get readerCompact;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get readerStandard;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'宽松'**
  String get readerLoose;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'恢复默认'**
  String get readerReset;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'更多字号 · {size}'**
  String readerFontMore(int size);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'阅读设置尚未保存'**
  String get readerPreferencesUnsaved;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'重试保存设置'**
  String get readerPreferencesRetry;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'阅读位置尚未保存'**
  String get readerProgressUnsaved;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'重试保存位置'**
  String get readerProgressRetry;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'阅读进度已保存在本机。'**
  String get readerSaved;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'正在保存阅读进度…'**
  String get readerSaving;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'已到本文末尾'**
  String get readerEnd;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'标记本文已读完'**
  String get readerComplete;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'本文已标记读完'**
  String get readerCompleted;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'阅读下一篇'**
  String get readerNext;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'暂无可访问的下一篇'**
  String get readerNoNext;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'已读到最新一篇'**
  String get readerLatest;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'{title}\n后续更新可从追更书架继续阅读。'**
  String readerLatestHint(String title);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'核对系列最新篇章'**
  String get readerLatestCheck;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'收藏当前小说与追更整个系列分别管理。'**
  String get readerWatchSeparate;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'已加入追更'**
  String get readerWatched;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'返回系列'**
  String get readerBackSeries;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'正文暂时无法加载'**
  String get readerBodyFailed;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'{title}\n已有阅读位置仍然保留。'**
  String readerBodyFailureHint(String title);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'重新加载本文'**
  String get readerReload;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'返回小说详情'**
  String get readerBackDetail;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'目录项 {index}'**
  String readerSourceLabel(int index);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'上一段'**
  String get readerPreviousPart;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'下一段'**
  String get readerNextPart;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'字号'**
  String get readerSettings;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'阅读来源已变化，请重新打开。'**
  String get readerScopeChanged;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 篇；排序仅作用于已加载列表。'**
  String readerLoadedSeries(int count);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'当前阅读'**
  String get readerCurrent;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'继续阅读'**
  String get readerContinue;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'阅读预览'**
  String get readerPreview;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'关闭面板'**
  String get readerClose;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'显示阅读工具栏'**
  String get readerShowControls;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'收起阅读工具栏'**
  String get readerHideControls;

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'目录项 {index} / {count} · {percent}%'**
  String readerProgressPosition(int index, int count, int percent);

  /// S21 novel reader
  ///
  /// In zh, this message translates to:
  /// **'未确认最新篇章，可前往系列查看。'**
  String get readerUnknownLatest;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'播放速度'**
  String get ugoiraSpeedTitle;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'仅影响预览，不改变导出文件'**
  String get ugoiraSpeedHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'当前速度'**
  String get ugoiraCurrentSpeed;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'上一帧'**
  String get ugoiraPreviousFrame;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'下一帧'**
  String get ugoiraNextFrame;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'循环播放'**
  String get ugoiraLoop;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'单次播放'**
  String get ugoiraOnce;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'已暂停 · 点击画面或播放按钮继续。'**
  String get ugoiraPausedHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'导出动图'**
  String get ugoiraExportTitle;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'GIF · 保存到本机下载'**
  String get ugoiraExportDestination;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'文件格式'**
  String get ugoiraFormatTitle;

  /// Label for supported animation export formats.
  ///
  /// In zh, this message translates to:
  /// **'导出格式'**
  String get ugoiraExportFormat;

  /// Current source frame, total frame count and original delay.
  ///
  /// In zh, this message translates to:
  /// **'帧 {current} / {total} · 延迟 {delay}ms'**
  String ugoiraFrameInfo(String current, String total, String delay);

  /// Original animation frame count.
  ///
  /// In zh, this message translates to:
  /// **'{total} 帧'**
  String ugoiraFrameCount(String total);

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'画面尺寸'**
  String get ugoiraDimensionTitle;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'最长边 1024 px · 保持原比例，不放大'**
  String get ugoiraDimensionHint;

  /// Source frame count and duration for GIF export; unaffected by preview speed.
  ///
  /// In zh, this message translates to:
  /// **'{frames} 帧 · {seconds} 秒 · 按原始帧间隔'**
  String ugoiraExportDuration(String frames, String seconds);

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'动画时长'**
  String get ugoiraDurationTitle;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'256 色 · 原帧时序，按 10 ms 精度编码'**
  String get ugoiraTimingHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'保持前台；离开或切至后台会取消本次导出。'**
  String get ugoiraForegroundHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'开始导出 GIF'**
  String get ugoiraStartExport;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'正在导出'**
  String get ugoiraExportingTitle;

  /// The supported GIF size limit while exporting.
  ///
  /// In zh, this message translates to:
  /// **'GIF · 最长边 1024 px'**
  String get ugoiraExportSpecification;

  /// No source frame has completed encoding yet.
  ///
  /// In zh, this message translates to:
  /// **'正在准备导出'**
  String get ugoiraExportPreparing;

  /// Observed encoding frame count and known total.
  ///
  /// In zh, this message translates to:
  /// **'正在处理第 {completed} / {total} 帧'**
  String ugoiraExportFrameProgress(String completed, String total);

  /// Observed encoding frame count when the total is unknown.
  ///
  /// In zh, this message translates to:
  /// **'已处理 {completed} 帧'**
  String ugoiraExportProcessed(String completed);

  /// Source frame count and observed saved file size.
  ///
  /// In zh, this message translates to:
  /// **'GIF · {frames} 帧 · {size}'**
  String ugoiraExportCompletedMetadata(String frames, String size);

  /// Failed or canceled export retains the current decoded clip.
  ///
  /// In zh, this message translates to:
  /// **'已缓存的帧仍可播放。'**
  String get ugoiraCachedFramesPlayable;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'导出期间请保持应用开启'**
  String get ugoiraKeepOpen;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'完成后进入本机下载，可再保存到相册。'**
  String get ugoiraAfterExportHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'导出完成'**
  String get ugoiraExportComplete;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'导出未完成'**
  String get ugoiraExportFailed;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'GIF · 已保留动图缓存'**
  String get ugoiraCacheRetained;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'已保存到本机下载，离线也可打开。'**
  String get ugoiraFileRetained;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'相册是否支持动画播放，取决于系统和目标应用。'**
  String get ugoiraAlbumCompatibility;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'分享文件'**
  String get ugoiraShareFile;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'重新导出'**
  String get ugoiraRetryExport;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'返回播放器'**
  String get ugoiraBackPlayer;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'取消本次导出？'**
  String get ugoiraCancelTitle;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'正在生成的文件会被丢弃，已缓存的动图仍可继续播放。'**
  String get ugoiraCancelMessage;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'取消导出'**
  String get ugoiraCancelExport;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'继续导出'**
  String get ugoiraContinueExport;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'无法添加到相册'**
  String get ugoiraAlbumDenied;

  /// Top bar for the animation export permission status page.
  ///
  /// In zh, this message translates to:
  /// **'内容状态'**
  String get ugoiraContentStatus;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'系统已拒绝所需权限时，可前往设置允许添加照片。已导出的文件仍保存在本机下载。'**
  String get ugoiraAlbumDeniedHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'打开系统设置'**
  String get ugoiraOpenSettings;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'文件仍保存在本机，也可以通过系统分享。'**
  String get ugoiraPermissionHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'未能打开系统设置，请在设备设置中查找 Pixivo。'**
  String get ugoiraSettingsFailed;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'未能分享文件，请重试或前往下载管理查看文件。'**
  String get ugoiraShareFailed;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'文件已交给系统分享'**
  String get ugoiraShareDone;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'动图暂时无法播放'**
  String get ugoiraLoadFailed;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'正在准备动图，完成后即可播放。'**
  String get ugoiraLoadingHint;

  /// Animated player actual archive download phase
  ///
  /// In zh, this message translates to:
  /// **'正在缓存动图'**
  String get ugoiraCaching;

  /// Observed frame count; completion does not promise automatic playback
  ///
  /// In zh, this message translates to:
  /// **'{count} 帧 · 缓存完成后可播放'**
  String ugoiraLoadingFrames(int count);

  /// Animated player network loading failure
  ///
  /// In zh, this message translates to:
  /// **'缓存未完成，请检查网络后重试。'**
  String get ugoiraLoadingNetworkFailed;

  /// Explicit animated player reload action
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get ugoiraReload;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'预览设置仅保留在本次播放中'**
  String get ugoiraControlsHint;

  /// S21 animated player and export
  ///
  /// In zh, this message translates to:
  /// **'文件大小待确认'**
  String get ugoiraOutputUnknown;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'阅读设置'**
  String get mangaSettings;

  /// Wide manga reading settings subtitle
  ///
  /// In zh, this message translates to:
  /// **'宽屏 · 设置即时生效'**
  String get mangaWideSettingsImmediate;

  /// Compact reread action beside directory
  ///
  /// In zh, this message translates to:
  /// **'重新阅读'**
  String get mangaRereadShort;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'设置即时生效'**
  String get mangaSettingsImmediate;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'阅读方式'**
  String get mangaReadingMode;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'右向左'**
  String get mangaRightToLeft;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'左向右'**
  String get mangaLeftToRight;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'连续滚动'**
  String get mangaContinuous;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'图片适配'**
  String get mangaImageFit;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'适合屏幕'**
  String get mangaFitScreen;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'适合宽度'**
  String get mangaFitWidth;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'沉浸时显示页码'**
  String get mangaShowPage;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'显示在屏幕底部，避免遮挡正文'**
  String get mangaShowPageHint;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'记住阅读位置'**
  String get mangaRemember;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'下次打开时继续阅读'**
  String get mangaRememberHint;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'双页显示'**
  String get mangaDoublePage;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'宽屏并排显示，保持完整比例'**
  String get mangaDoubleHint;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'横屏或较宽屏幕可使用双页阅读。\n适合屏幕会完整显示图片，长页可切换适合宽度。'**
  String get mangaFitHint;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'设置未保存，请重试刚才的选择'**
  String get mangaSettingsFailed;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'当前 {counter} 页'**
  String mangaCurrentPage(String counter);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'目标页码'**
  String get mangaTargetPage;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'清除页码'**
  String get mangaClearPage;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'可输入 1–{count}，跳转后继续阅读'**
  String mangaPageRange(String count);

  /// Available manga page indexes when the total is unknown
  ///
  /// In zh, this message translates to:
  /// **'可输入 1–{count}（已知页码），总页数未知'**
  String mangaAvailablePageRange(String count);

  /// Confirm a valid manga page jump
  ///
  /// In zh, this message translates to:
  /// **'跳转到第 {page} 页'**
  String mangaJumpToPage(String page);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'请输入 1–{count} 范围内的页码'**
  String mangaInvalidPage(String count);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'页览'**
  String get mangaPageOverview;

  /// 漫画页览已知总页数的滚动说明
  ///
  /// In zh, this message translates to:
  /// **'上下滑动查看全部 {count} 页'**
  String mangaOverviewAllPages(String count);

  /// 漫画页览总数未知，不推断完整页数
  ///
  /// In zh, this message translates to:
  /// **'上下滑动查看已加载页，完整页数未知'**
  String get mangaOverviewAvailablePages;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'当前 {counter} 页 · 点选后继续阅读'**
  String mangaOverviewHint(String counter);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'{page} · 当前页'**
  String mangaCurrentThumbnail(String page);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页加载中'**
  String mangaPageLoading(String page);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页图片未加载'**
  String mangaPageFailed(String page);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'可继续翻页阅读其他页面'**
  String get mangaKeepReading;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'重试本页'**
  String get mangaRetryPage;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'显示或隐藏阅读控制栏'**
  String get mangaToggleControls;

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'阅读位置未保存 · 点击重试'**
  String get mangaProgressFailed;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'连续滚动时保持单页'**
  String get mangaContinuousSingle;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'双页使用适合屏幕；关闭双页后可选适合宽度。'**
  String get mangaSpreadFitHint;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get mangaUnknownTotal;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'{title} · 共 {count} 话'**
  String mangaChapterSummary(String title, String count);

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'正序 · 最早在前'**
  String get mangaChapterOldest;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'倒序 · 最新在前'**
  String get mangaChapterNewest;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'定位当前话'**
  String get mangaLocateCurrent;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'章节暂不可用或阅读位置未保存，请重试；当前位置已保留。'**
  String get mangaChapterOpenFailed;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'已显示 {count} / {total} 话'**
  String mangaChaptersLoaded(String count, String total);

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'{count} 页'**
  String mangaChapterPages(String count);

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'阅读至 {page} / {total} 页'**
  String mangaChapterProgress(String page, String total);

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'已读完'**
  String get mangaChapterRead;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'未读'**
  String get mangaChapterUnread;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'章节暂不可用，当前阅读位置已保留'**
  String get mangaChapterUnavailable;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'本话已读完'**
  String get mangaChapterComplete;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'{count} / {count} 页 · {status}'**
  String mangaChapterCompleteInfo(String count, String status);

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'已读到最新一话'**
  String get mangaChapterLatest;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'下一话'**
  String get mangaNextChapterLabel;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'独立作品，没有章节目录'**
  String get mangaStandalone;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'可以回到章节目录，或重新阅读本话。'**
  String get mangaChapterLatestHint;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'尚未确认后续章节，可查看目录或继续加载。'**
  String get mangaChapterUnconfirmed;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'继续阅读下一话'**
  String get mangaContinueNext;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'重新阅读本话'**
  String get mangaReread;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'返回章节目录'**
  String get mangaReturnChapters;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'下一组'**
  String get mangaNextSpread;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'上一组'**
  String get mangaPreviousSpread;

  /// S21 manga continuous/spread/chapter states
  ///
  /// In zh, this message translates to:
  /// **'{title} · 双页 · {direction}'**
  String mangaSpreadSubtitle(String title, String direction);

  /// S21 basic manga reader
  ///
  /// In zh, this message translates to:
  /// **'章节目录'**
  String get mangaChapterDirectory;

  /// S21 continuous reader local image status
  ///
  /// In zh, this message translates to:
  /// **'可继续滑动阅读其他页面'**
  String get mangaKeepScrolling;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'先连接翻译服务'**
  String get mangaAiConnect;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译前，需要先在设置中连接你的 AI 翻译服务。'**
  String get mangaAiConnectNote;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'配置完成后回到{position}。'**
  String mangaAiReturn(String position);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'前往设置'**
  String get mangaAiGoSettings;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'继续阅读原图'**
  String get mangaAiReadOriginal;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译服务已配置'**
  String get mangaAiServiceReady;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译服务尚未启用'**
  String get mangaAiServicePending;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译配置读取失败，请重试。'**
  String get mangaAiConfigFailed;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'重新读取配置'**
  String get mangaAiReload;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'原文语言'**
  String get mangaAiSource;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'译为'**
  String get mangaAiTarget;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'自动识别'**
  String get mangaAiAutomatic;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get mangaAiSimplified;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'繁體中文'**
  String get mangaAiTraditional;

  /// Localized language label stays readable with bundled CJK fonts
  ///
  /// In zh, this message translates to:
  /// **'韩语'**
  String get mangaAiKorean;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'选择本次翻译使用的语言'**
  String get mangaAiLanguageSubtitle;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'原文语言：{language}'**
  String mangaAiSourceValue(String language);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译范围'**
  String get mangaAiRange;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'当前页 · {page}'**
  String mangaAiCurrent(String page);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'当前双页 · {first}–{last}'**
  String mangaAiSpread(String first, String last);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'本话 · {count} 页'**
  String mangaAiChapter(String count);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'仅处理所选页面；翻页后不会自动开始新的翻译。'**
  String get mangaAiRangeNote;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'开始翻译本页'**
  String get mangaAiStartPage;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'开始翻译当前双页'**
  String get mangaAiStartSpread;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'开始翻译本话'**
  String get mangaAiStartChapter;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'页数或图片元数据尚不完整，暂不能翻译整话。'**
  String get mangaAiMissingPages;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'识别文字将发送给当前翻译服务；原始漫画保持不变。'**
  String get mangaAiDisclosure;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'译图展示尚未接入，当前继续阅读原图。'**
  String get mangaAiRenderingPending;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'{chapter} · 第 {page} 页'**
  String mangaAiPosition(String chapter, String page);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页'**
  String mangaAiPagePosition(String page);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译中 · {done} / {count} 页'**
  String mangaAiRunning(String done, String count);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'正在处理第 {page} 页，可继续阅读'**
  String mangaAiProcessing(String page);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get mangaAiCancel;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'查看翻译结果'**
  String get mangaAiResult;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译任务已结束'**
  String get mangaAiFinished;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'本页翻译未完成'**
  String get mangaAiFailedTitle;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'本话翻译部分完成'**
  String get mangaAiPartialTitle;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译处理已完成'**
  String get mangaAiCompleteTitle;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'剩余翻译已取消'**
  String get mangaAiCancelledTitle;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译请求未完成，请稍后重试。\n原图仍可正常阅读。'**
  String get mangaAiFailureNote;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'本页处理超时，请稍后重试。\n原图仍可正常阅读。'**
  String get mangaAiTimeoutNote;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'翻译结果与页面不匹配，原图已保留。'**
  String get mangaAiInvalidResultNote;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'只重试第 {page} 页，已完成的译文会保留。'**
  String mangaAiRetryNote(String page);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'重试本页翻译'**
  String get mangaAiRetryPage;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'重试失败的 {count} 页'**
  String mangaAiRetryFailed(String count);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'{count} 页已翻译'**
  String mangaAiTranslatedCount(String count);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'{empty} 页未识别到文字 · {failed} 页翻译失败'**
  String mangaAiOtherCount(String empty, String failed);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'{count} 页尚未完成'**
  String mangaAiCancelledCount(String count);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'查看原图'**
  String get mangaAiViewOriginal;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'已完成的译文会保留；未识别到文字的页面继续显示原图。'**
  String get mangaAiPreserve;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'未识别到可翻译文字'**
  String get mangaAiNoTextTitle;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页 · 原图已保留'**
  String mangaAiNoTextPosition(String page);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'可能是无对白画面，也可能文字不够清晰。\n可检查原图后重新识别。'**
  String get mangaAiNoTextNote;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'重新识别本页'**
  String get mangaAiRecognize;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'继续未完成的 {count} 页'**
  String mangaAiResume(String count);

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'新建翻译'**
  String get mangaAiNew;

  /// S21 manga translation reader states
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 页'**
  String mangaAiTotal(String count);

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'文字对照'**
  String get mangaTextCompare;

  /// S21 manga reader notice action
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get mangaTextView;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'原文对照'**
  String get mangaTextOriginalCompare;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'文字排版'**
  String get mangaTextLayout;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'原图'**
  String get mangaTextOriginal;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'译图'**
  String get mangaTextTranslated;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'返回译图'**
  String get mangaTextReturn;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'重译此处'**
  String get mangaTextRetry;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'调整排版'**
  String get mangaTextAdjust;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'保留原文'**
  String get mangaTextKeep;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'原文'**
  String get mangaTextOriginalLabel;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'AI 译文'**
  String get mangaTextTranslatedLabel;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'识别原文'**
  String get mangaTextDetected;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'点选下方文字查看原文，\n也可以直接点按漫画中的译文或编号。'**
  String get mangaTextListHint;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'已保留漫画中的原文'**
  String get mangaTextRetained;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'此处文字无法安全覆盖背景，已保留原图。译文在对照中完整阅读。'**
  String get mangaTextUnsafe;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'译文无法以可读字号放入原区域，请在对照中查看全文。'**
  String get mangaTextTooSmall;

  /// S21 manga long translation comparison guidance
  ///
  /// In zh, this message translates to:
  /// **'译文超过原文字区域的容量。\n为保持可读性，请在此查看完整译文。'**
  String get mangaTextCompareOverflowHint;

  /// S21 manga outside-bubble comparison guidance
  ///
  /// In zh, this message translates to:
  /// **'此处文字与背景相连，已保留原图。\n译文在对照中阅读，不覆盖画面。'**
  String get mangaTextOutsideCompareHint;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'当前语言或字形尚未验证竖排，保留原文或上次可读排版。'**
  String get mangaTextUnsupported;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'当前翻译服务尚不支持单处重译。'**
  String get mangaTextRetryUnavailable;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'此处重译未完成，原译文已保留，可重试。'**
  String get mangaTextRetryFailed;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'正在重译此处，原译文仍可阅读。'**
  String get mangaTextRetrying;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'自动'**
  String get mangaTextAutomatic;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'横排'**
  String get mangaTextHorizontal;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'竖排'**
  String get mangaTextVertical;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'列从右到左'**
  String get mangaTextRtlColumns;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'列从左到右'**
  String get mangaTextLtrColumns;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'字从左到右 · 行从上到下'**
  String get mangaTextHorizontalHint;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'只调整文字区域，不改变翻页方向。'**
  String get mangaTextDirectionHint;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'字号在可读范围内自适应\n放不下时查看完整译文'**
  String get mangaTextPreviewHint;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'应用范围'**
  String get mangaTextScope;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'此处文字'**
  String get mangaTextRegionScope;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'当前页'**
  String get mangaTextPageScope;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'本话已译'**
  String get mangaTextChapterScope;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'应用到此处'**
  String get mangaTextApplyRegion;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'应用到当前页'**
  String get mangaTextApplyPage;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'应用到本话已译页面'**
  String get mangaTextApplyChapter;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'恢复自动'**
  String get mangaTextReset;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get mangaTextUndo;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'本页暂无译文，继续显示原图。'**
  String get mangaTextNoPage;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'上一处'**
  String get mangaTextPrevious;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'下一处'**
  String get mangaTextNext;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'对白'**
  String get mangaTextDialogue;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'旁白'**
  String get mangaTextNarration;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'画外音'**
  String get mangaTextOffscreen;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'标识'**
  String get mangaTextSign;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'拟声词'**
  String get mangaTextSoundEffect;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'文字'**
  String get mangaTextUnknown;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'气泡内'**
  String get mangaTextInBubble;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'气泡外'**
  String get mangaTextOutside;

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页 · 第 {region} 处文字 · {kind}'**
  String mangaTextPosition(String page, String region, String kind);

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页 · {count} 处文字'**
  String mangaTextListPosition(String page, String count);

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'第 {region} 处文字预览'**
  String mangaTextPreviewPosition(String region);

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'已更新 {applied} 处排版，{skipped} 处保留原样'**
  String mangaTextApplied(String applied, String skipped);

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'本期作品'**
  String get spotDetailWorks;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'作品'**
  String get spotDetailWorksAction;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'特辑内容'**
  String get spotDetailTitle;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'特辑'**
  String get spotDetailCategory;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'浏览器阅读'**
  String get spotDetailBrowser;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'正在打开'**
  String get spotDetailOpening;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'已在浏览器打开，返回后继续浏览'**
  String get spotDetailOpened;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'暂时无法打开原文'**
  String get spotDetailOpenFailed;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'正文与更多作品将在 Pixivision 网页中打开。'**
  String get spotDetailOnlineBody;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'本期作品清单暂不可用，请在原文中查看。'**
  String get spotDetailWorksUnknown;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'已提供 {count} 件作品'**
  String spotDetailKnownWorks(String count);

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'仅显示已提供的作品，正文与更多作品请在 Pixivision 查看。'**
  String get spotDetailKnownOnly;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'查看全部'**
  String get spotDetailAllWorks;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'特辑暂时无法加载'**
  String get spotDetailFailed;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'请稍后重试，或返回发现页浏览其他内容。'**
  String get spotDetailFailedBody;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'返回发现'**
  String get spotDetailDiscover;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'作品加载失败，点击重试'**
  String get spotDetailWorkRetry;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'此作品暂不可显示'**
  String get spotDetailWorkHidden;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'分享特辑'**
  String get spotDetailShareTitle;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'Pixivision · 原文链接'**
  String get spotDetailShareMeta;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'在 Pixivision 查看本期特辑'**
  String get spotDetailShareBrowserBody;

  /// S21 spotlight detail
  ///
  /// In zh, this message translates to:
  /// **'操作未完成，请重试'**
  String get spotDetailActionFailed;

  /// Series watch failure distinct from chapter access
  ///
  /// In zh, this message translates to:
  /// **'追更操作未完成：{reason}'**
  String mangaSeriesWatchFailed(String reason);

  /// S21 manga translated reading and typesetting
  ///
  /// In zh, this message translates to:
  /// **'{count} 处译文在对照中阅读'**
  String mangaTextPending(String count);

  /// S21 manga reader notice for long translations
  ///
  /// In zh, this message translates to:
  /// **'{count} 处译文较长，已保留原文'**
  String mangaTextRetainedCount(String count);

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'小说收藏'**
  String get nfTitle;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get nfSelect;

  /// No description provided for @nfSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 项'**
  String nfSelected(String count);

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'全选已加载'**
  String get nfAllLoaded;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'仅选择已加载内容'**
  String get nfOnlyLoaded;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'按收藏顺序'**
  String get nfSourceOrder;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'收藏时间未提供'**
  String get nfMissingTime;

  /// No description provided for @nfRemove.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏 {count} 项'**
  String nfRemove(String count);

  /// No description provided for @nfConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏 {count} 篇小说？'**
  String nfConfirmTitle(String count);

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'此操作会同步到 Pixiv。只处理当前已选作品，不影响系列追更与本机阅读记录。'**
  String get nfConfirmBody;

  /// No description provided for @nfResult.
  ///
  /// In zh, this message translates to:
  /// **'已取消 {done} 篇，另 {failed} 篇未完成。'**
  String nfResult(String done, String failed);

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'结果待确认；先核对状态，不重复提交取消操作。'**
  String get nfPending;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'核对未确认项'**
  String get nfVerify;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'还没有公开收藏'**
  String get nfEmptyPublic;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'还没有私密收藏'**
  String get nfEmptyPrivate;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'喜欢的小说可以收藏在这里。'**
  String get nfEmptyHint;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'私密收藏仅你自己可见。'**
  String get nfPrivateHint;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'该标签下暂无小说'**
  String get nfTagEmpty;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'可以更换标签，查看其他已收藏小说。'**
  String get nfTagEmptyHint;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'选择其他标签'**
  String get nfOtherTag;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'收藏暂时加载失败'**
  String get nfFailure;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'当前收藏范围与标签已保留，请稍后重试。'**
  String get nfFailureHint;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'收藏标签'**
  String get nfTagTitle;

  /// No description provided for @nfTagScope.
  ///
  /// In zh, this message translates to:
  /// **'{scope}收藏 · 已加载标签'**
  String nfTagScope(String scope);

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'搜索已加载标签'**
  String get nfTagSearch;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'已加载标签中没有匹配项'**
  String get nfTagNone;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'标签来自 Pixiv 收藏数据，与本地合集无关。'**
  String get nfTagNote;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'标签管理待接入；可在单篇收藏中编辑标签。'**
  String get nfTagManagePending;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'登录后查看小说收藏'**
  String get nfGuest;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'公开和私密收藏分别读取，登录后继续查看。'**
  String get nfGuestHint;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'发现小说'**
  String get nfRead;

  /// No description provided for @nfLoaded.
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 篇'**
  String nfLoaded(String count);

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'编辑收藏'**
  String get nfEdit;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'作者未提供'**
  String get nfNoAuthor;

  /// No description provided for @nfLength.
  ///
  /// In zh, this message translates to:
  /// **'{count} 字'**
  String nfLength(String count);

  /// No description provided for @nfTagCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前标签：{tag}'**
  String nfTagCurrent(String tag);

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get nfLoadMore;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'收藏详情读取失败，可重试'**
  String get nfRetryEdit;

  /// 小说收藏界面
  ///
  /// In zh, this message translates to:
  /// **'此内容暂不可显示'**
  String get nfHidden;

  /// W2 novel bookmark tags ntTitle
  ///
  /// In zh, this message translates to:
  /// **'小说收藏标签'**
  String get ntTitle;

  /// W2 novel bookmark tags ntCreateTitle
  ///
  /// In zh, this message translates to:
  /// **'新增收藏标签'**
  String get ntCreateTitle;

  /// W2 novel bookmark tags ntName
  ///
  /// In zh, this message translates to:
  /// **'标签名称'**
  String get ntName;

  /// W2 novel bookmark tags ntNameHint
  ///
  /// In zh, this message translates to:
  /// **'请输入标签名称'**
  String get ntNameHint;

  /// W2 novel bookmark tags ntNameNote
  ///
  /// In zh, this message translates to:
  /// **'标签会加到所选小说；每篇最多 10 个收藏标签'**
  String get ntNameNote;

  /// W2 novel bookmark tags ntNameRequired
  ///
  /// In zh, this message translates to:
  /// **'标签名称不能为空，请输入后保存。'**
  String get ntNameRequired;

  /// W2 novel bookmark tags ntNameSpace
  ///
  /// In zh, this message translates to:
  /// **'单个标签不能包含空白字符。'**
  String get ntNameSpace;

  /// W2 novel bookmark tags ntSelectRequired
  ///
  /// In zh, this message translates to:
  /// **'请至少选择 1 篇已收藏小说。'**
  String get ntSelectRequired;

  /// W2 novel bookmark tags ntPickTitle
  ///
  /// In zh, this message translates to:
  /// **'选择已收藏小说'**
  String get ntPickTitle;

  /// W2 novel bookmark tags ntLoadedTags
  ///
  /// In zh, this message translates to:
  /// **'已加载 {count} 个标签'**
  String ntLoadedTags(String count);

  /// W2 novel bookmark tags ntCountUnknown
  ///
  /// In zh, this message translates to:
  /// **'标签数量未确认'**
  String get ntCountUnknown;

  /// W2 novel bookmark tags ntOrder
  ///
  /// In zh, this message translates to:
  /// **'按接口顺序'**
  String get ntOrder;

  /// W2 novel bookmark tags ntEmpty
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏标签'**
  String get ntEmpty;

  /// W2 novel bookmark tags ntEmptyHint
  ///
  /// In zh, this message translates to:
  /// **'为已收藏小说添加标签后，会显示在这里。'**
  String get ntEmptyHint;

  /// W2 novel bookmark tags ntNoMatch
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的标签'**
  String get ntNoMatch;

  /// W2 novel bookmark tags ntClearSearch
  ///
  /// In zh, this message translates to:
  /// **'清空搜索'**
  String get ntClearSearch;

  /// W2 novel bookmark tags ntSync
  ///
  /// In zh, this message translates to:
  /// **'标签与 Pixiv 账号同步'**
  String get ntSync;

  /// W2 novel bookmark tags ntSeparate
  ///
  /// In zh, this message translates to:
  /// **'公开与私密收藏的标签分别统计'**
  String get ntSeparate;

  /// W2 novel bookmark tags ntMenuHint
  ///
  /// In zh, this message translates to:
  /// **'长按标签查看管理选项'**
  String get ntMenuHint;

  /// W2 novel bookmark tags ntUnavailable
  ///
  /// In zh, this message translates to:
  /// **'当前连接不支持全局重命名或删除；可进入单篇小说编辑收藏标签。'**
  String get ntUnavailable;

  /// W2 novel bookmark tags ntManage
  ///
  /// In zh, this message translates to:
  /// **'管理收藏标签'**
  String get ntManage;

  /// W2 novel bookmark tags ntAdd
  ///
  /// In zh, this message translates to:
  /// **'添加标签'**
  String get ntAdd;

  /// W2 novel bookmark tags ntPreflightFail
  ///
  /// In zh, this message translates to:
  /// **'部分小说暂时无法核对，请重试；尚未提交修改。'**
  String get ntPreflightFail;

  /// W2 novel bookmark tags ntFullTitle
  ///
  /// In zh, this message translates to:
  /// **'小说标签已满'**
  String get ntFullTitle;

  /// W2 novel bookmark tags ntFullBody
  ///
  /// In zh, this message translates to:
  /// **'{count} 篇小说已有 10 个标签，可取消勾选后继续处理其余作品。'**
  String ntFullBody(String count);

  /// W2 novel bookmark tags ntExcludeFull
  ///
  /// In zh, this message translates to:
  /// **'取消勾选已满作品'**
  String get ntExcludeFull;

  /// W2 novel bookmark tags ntConfirmNew
  ///
  /// In zh, this message translates to:
  /// **'添加收藏标签？'**
  String get ntConfirmNew;

  /// W2 novel bookmark tags ntConfirmExisting
  ///
  /// In zh, this message translates to:
  /// **'已存在同名标签'**
  String get ntConfirmExisting;

  /// W2 novel bookmark tags ntConfirmBody
  ///
  /// In zh, this message translates to:
  /// **'把所选 {count} 篇小说加入“{tag}”；保留已有标签，不创建重复标签。'**
  String ntConfirmBody(String count, String tag);

  /// W2 novel bookmark tags ntConfirmAdd
  ///
  /// In zh, this message translates to:
  /// **'加入标签'**
  String get ntConfirmAdd;

  /// W2 novel bookmark tags ntProgress
  ///
  /// In zh, this message translates to:
  /// **'添加“{tag}” · 已处理 {done} / {total} 篇'**
  String ntProgress(String tag, String done, String total);

  /// W2 novel bookmark tags ntResult
  ///
  /// In zh, this message translates to:
  /// **'{added} 篇已完成，{remaining} 篇未完成。'**
  String ntResult(String added, String remaining);

  /// W2 novel bookmark tags ntUncertain
  ///
  /// In zh, this message translates to:
  /// **'同步结果尚未确认，请先核对未确认项。'**
  String get ntUncertain;

  /// W2 novel bookmark tags ntPending
  ///
  /// In zh, this message translates to:
  /// **'查看未完成操作'**
  String get ntPending;

  /// W2 novel bookmark tags ntStop
  ///
  /// In zh, this message translates to:
  /// **'停止后续处理'**
  String get ntStop;

  /// W2 novel bookmark tags ntStopping
  ///
  /// In zh, this message translates to:
  /// **'处理当前作品后停止'**
  String get ntStopping;

  /// W2 novel bookmark tags ntSuccess
  ///
  /// In zh, this message translates to:
  /// **'已为 {count} 篇小说确认标签。'**
  String ntSuccess(String count);

  /// Confirmed novel tag result; includes previously tagged novels and does not claim new writes.
  ///
  /// In zh, this message translates to:
  /// **'已为 {count} 篇小说确认“{tag}”'**
  String ntConfirmedTag(String count, String tag);

  /// Open novels with the confirmed tag in the original visibility range.
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get ntViewConfirmed;

  /// Number of selected bookmarked novels
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 篇'**
  String ntSelected(int count);

  /// Eligible novels after removing full entries
  ///
  /// In zh, this message translates to:
  /// **'取消勾选后，仍可为其余 {count} 篇小说添加。'**
  String ntAfterExclude(int count);

  /// Novel tag write in progress
  ///
  /// In zh, this message translates to:
  /// **'正在逐篇更新收藏标签'**
  String get ntEditing;

  /// Read-only novel tag verification
  ///
  /// In zh, this message translates to:
  /// **'正在逐篇核对收藏标签'**
  String get ntVerifying;

  /// Stop after current novel, keep the rest in memory
  ///
  /// In zh, this message translates to:
  /// **'停止后，未完成项会保留在本次会话中，可稍后继续。'**
  String get ntResumeHint;

  /// Demo web sign-in has not changed tags
  ///
  /// In zh, this message translates to:
  /// **'本次尚未修改任何标签。'**
  String get ntNoChanges;

  /// Pending demo login
  ///
  /// In zh, this message translates to:
  /// **'操作待完成 · 尚未修改标签'**
  String get ntAwaitingLogin;

  /// Unconfirmed tag operation
  ///
  /// In zh, this message translates to:
  /// **'结果待核对'**
  String get ntUnconfirmed;

  /// Failed novel tag action
  ///
  /// In zh, this message translates to:
  /// **'未能添加标签'**
  String get ntNotAdded;

  /// W2 novel bookmark tags ntJobEmpty
  ///
  /// In zh, this message translates to:
  /// **'没有待处理的标签操作'**
  String get ntJobEmpty;

  /// W2 novel bookmark tags ntNoCandidates
  ///
  /// In zh, this message translates to:
  /// **'当前范围没有已收藏小说'**
  String get ntNoCandidates;

  /// W2 novel bookmark tags ntTagSearch
  ///
  /// In zh, this message translates to:
  /// **'搜索已加载标签'**
  String get ntTagSearch;

  /// W2 novel bookmark tags ntRetryRemaining
  ///
  /// In zh, this message translates to:
  /// **'继续未完成项'**
  String get ntRetryRemaining;

  /// W2 novel bookmark tags ntFullItem
  ///
  /// In zh, this message translates to:
  /// **'标签已满'**
  String get ntFullItem;

  /// W2 novel bookmark tags ntNotStarted
  ///
  /// In zh, this message translates to:
  /// **'未处理'**
  String get ntNotStarted;

  /// End a known failed novel tag job without undoing confirmed remote changes
  ///
  /// In zh, this message translates to:
  /// **'结束本次操作，保留已完成修改'**
  String get ntDismissKnown;

  /// X1 novel comments ncEmptyTitle
  ///
  /// In zh, this message translates to:
  /// **'还没有评论'**
  String get ncEmptyTitle;

  /// X1 novel comments ncEmptyBody
  ///
  /// In zh, this message translates to:
  /// **'来分享你的阅读感受。'**
  String get ncEmptyBody;

  /// X1 novel comments ncErrorTitle
  ///
  /// In zh, this message translates to:
  /// **'评论暂时加载失败'**
  String get ncErrorTitle;

  /// X1 novel comments ncErrorBody
  ///
  /// In zh, this message translates to:
  /// **'当前小说信息已保留，请稍后重试。'**
  String get ncErrorBody;

  /// X1 novel comments ncReload
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get ncReload;

  /// X1 novel comments ncBack
  ///
  /// In zh, this message translates to:
  /// **'返回上一页'**
  String get ncBack;

  /// X1 novel comments ncAppendRetry
  ///
  /// In zh, this message translates to:
  /// **'加载更多失败 · 点击重试'**
  String get ncAppendRetry;

  /// X1 novel comments ncSent
  ///
  /// In zh, this message translates to:
  /// **'评论已发送'**
  String get ncSent;

  /// X1 novel comments ncSending
  ///
  /// In zh, this message translates to:
  /// **'发送中…'**
  String get ncSending;

  /// X1 novel comments ncFailed
  ///
  /// In zh, this message translates to:
  /// **'发送失败，草稿已保留，可编辑后重试。'**
  String get ncFailed;

  /// X1 novel comments ncRetrySend
  ///
  /// In zh, this message translates to:
  /// **'重新发送'**
  String get ncRetrySend;

  /// X1 novel comments ncExpressions
  ///
  /// In zh, this message translates to:
  /// **'表情'**
  String get ncExpressions;

  /// X1 novel comments ncEmoji
  ///
  /// In zh, this message translates to:
  /// **'绘文字'**
  String get ncEmoji;

  /// X1 novel comments ncStamps
  ///
  /// In zh, this message translates to:
  /// **'表情贴图'**
  String get ncStamps;

  /// X1 novel comments ncEmojiUnavailable
  ///
  /// In zh, this message translates to:
  /// **'绘文字目录暂不可用，可继续输入文字。'**
  String get ncEmojiUnavailable;

  /// X1 novel comments ncSavedText
  ///
  /// In zh, this message translates to:
  /// **'文字草稿已保留'**
  String get ncSavedText;

  /// X1 novel comments ncSendStamp
  ///
  /// In zh, this message translates to:
  /// **'发送贴图'**
  String get ncSendStamp;

  /// X1 novel comments ncReturnInput
  ///
  /// In zh, this message translates to:
  /// **'返回输入'**
  String get ncReturnInput;

  /// X1 novel comments ncDiscardTitle
  ///
  /// In zh, this message translates to:
  /// **'放弃未发送的评论？'**
  String get ncDiscardTitle;

  /// X1 novel comments ncDiscardBody
  ///
  /// In zh, this message translates to:
  /// **'离开后将丢弃本次输入。选择取消可继续编辑。'**
  String get ncDiscardBody;

  /// X1 novel comments ncDiscard
  ///
  /// In zh, this message translates to:
  /// **'放弃输入'**
  String get ncDiscard;

  /// X1 novel comments ncReplyGroup
  ///
  /// In zh, this message translates to:
  /// **'回复'**
  String get ncReplyGroup;

  /// X1 novel comments ncSelectExpression
  ///
  /// In zh, this message translates to:
  /// **'选择表情'**
  String get ncSelectExpression;

  /// X1 novel comments ncExpressionHint
  ///
  /// In zh, this message translates to:
  /// **'绘文字随正文发送，贴图独立发送'**
  String get ncExpressionHint;

  /// X1 comment actions naDelete
  ///
  /// In zh, this message translates to:
  /// **'删除评论'**
  String get naDelete;

  /// X1 comment actions naDeleteUnavailable
  ///
  /// In zh, this message translates to:
  /// **'删除评论暂未接入'**
  String get naDeleteUnavailable;

  /// X1 comment actions naHideAuthor
  ///
  /// In zh, this message translates to:
  /// **'在本机隐藏此作者'**
  String get naHideAuthor;

  /// X1 comment actions naHideBody
  ///
  /// In zh, this message translates to:
  /// **'当前账号在这台设备中将隐藏该用户的内容。可在内容偏好的屏蔽管理中解除。'**
  String get naHideBody;

  /// X1 comment actions naHideConfirm
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽'**
  String get naHideConfirm;

  /// X1 comment actions naSaving
  ///
  /// In zh, this message translates to:
  /// **'保存中…'**
  String get naSaving;

  /// Return from the sample author-replies filter to all comments
  ///
  /// In zh, this message translates to:
  /// **'查看全部 {count} 条评论'**
  String commentViewAllCount(String count);

  /// X1 comment actions naViewAll
  ///
  /// In zh, this message translates to:
  /// **'查看全部评论'**
  String get naViewAll;

  /// X1 comment actions naStampFilterHint
  ///
  /// In zh, this message translates to:
  /// **'当前仅筛选已加载的贴图评论。'**
  String get naStampFilterHint;

  /// X1 comment actions naSelectStamp
  ///
  /// In zh, this message translates to:
  /// **'选择一张贴图'**
  String get naSelectStamp;

  /// X1 comment actions naStampSeparate
  ///
  /// In zh, this message translates to:
  /// **'贴图将单独发送'**
  String get naStampSeparate;

  /// X1 comment actions naEditTextHint
  ///
  /// In zh, this message translates to:
  /// **'返回输入可继续编辑'**
  String get naEditTextHint;

  /// X1 comment actions naSeparate
  ///
  /// In zh, this message translates to:
  /// **'单独发送'**
  String get naSeparate;

  /// X1 comment actions naInline
  ///
  /// In zh, this message translates to:
  /// **'插入正文'**
  String get naInline;

  /// Confirm hiding a comment author on this device
  ///
  /// In zh, this message translates to:
  /// **'本地屏蔽{name}？'**
  String naHideTitle(String name);

  /// List refresh is pending while retaining loaded content
  ///
  /// In zh, this message translates to:
  /// **'正在刷新…'**
  String get listRefreshing;

  /// Refresh footer explaining retained content
  ///
  /// In zh, this message translates to:
  /// **'保留当前内容，完成后更新'**
  String get listRefreshRetained;

  /// List append request in progress
  ///
  /// In zh, this message translates to:
  /// **'正在加载更多…'**
  String get listLoadingMore;

  /// Successful nonempty list without another cursor
  ///
  /// In zh, this message translates to:
  /// **'已经到底了'**
  String get listReachedEnd;

  /// Single accessible announcement for novel list skeleton
  ///
  /// In zh, this message translates to:
  /// **'正在加载小说列表'**
  String get novelListLoading;

  /// Single accessible announcement for novel detail skeleton
  ///
  /// In zh, this message translates to:
  /// **'正在加载小说详情'**
  String get novelDetailLoading;

  /// Accessible announcement for local author works skeleton
  ///
  /// In zh, this message translates to:
  /// **'正在加载作者其他小说'**
  String get novelOtherWorksLoading;

  /// Accessible announcement for local chapter skeleton
  ///
  /// In zh, this message translates to:
  /// **'正在加载小说目录'**
  String get novelChaptersLoading;

  /// Single accessible announcement for home artwork skeleton
  ///
  /// In zh, this message translates to:
  /// **'正在加载推荐作品'**
  String get artworkListLoading;

  /// Z1 expired login prompt title
  ///
  /// In zh, this message translates to:
  /// **'需要重新登录'**
  String get loginRecoveryTitle;

  /// Z1 expired login public novel explanation
  ///
  /// In zh, this message translates to:
  /// **'登录已过期，收藏前请重新登录。\n这篇小说仍可继续阅读。'**
  String get loginRecoveryBody;

  /// Dismiss expired login prompt
  ///
  /// In zh, this message translates to:
  /// **'暂不登录'**
  String get loginRecoveryLater;

  /// Explicitly start a new authorization
  ///
  /// In zh, this message translates to:
  /// **'重新登录'**
  String get loginRecoveryRetry;

  /// Z1 waiting for platform authorization
  ///
  /// In zh, this message translates to:
  /// **'正在等待登录完成'**
  String get loginRecoveryWaitingTitle;

  /// Authorization keeps the public novel source
  ///
  /// In zh, this message translates to:
  /// **'请在授权页面完成登录。\n完成后会回到这篇小说。'**
  String get loginRecoveryWaitingBody;

  /// Disabled pending authorization action
  ///
  /// In zh, this message translates to:
  /// **'等待授权'**
  String get loginRecoveryWaitingAction;

  /// Cancel the current authorization transaction
  ///
  /// In zh, this message translates to:
  /// **'取消登录'**
  String get loginRecoveryCancel;

  /// Z1 failed authorization title
  ///
  /// In zh, this message translates to:
  /// **'这次登录未完成'**
  String get loginRecoveryFailedTitle;

  /// Failed authorization offers retry or dismissal
  ///
  /// In zh, this message translates to:
  /// **'你可以重新尝试登录，\n或关闭提示继续阅读这篇小说。'**
  String get loginRecoveryFailedBody;

  /// Dismiss failure and retain the public source
  ///
  /// In zh, this message translates to:
  /// **'继续阅读'**
  String get loginRecoveryRead;

  /// Confirmed cancellation feedback on the source
  ///
  /// In zh, this message translates to:
  /// **'已取消登录，公开内容可继续查看'**
  String get loginRecoveryCancelled;

  /// Authorization never automatically replays a bookmark write
  ///
  /// In zh, this message translates to:
  /// **'登录已完成，请再次点击收藏'**
  String get loginRecoveryCompleted;

  /// Persisted guest choice on the recommendation root
  ///
  /// In zh, this message translates to:
  /// **'已切换为游客，登录后可恢复收藏操作'**
  String get loginRecoveryGuest;

  /// Authorization unavailable without a pretend login action
  ///
  /// In zh, this message translates to:
  /// **'当前未提供授权能力，请稍后重试。'**
  String get loginRecoveryUnavailable;

  /// Z2 waiting title
  ///
  /// In zh, this message translates to:
  /// **'请求暂时受限'**
  String get rateLimitWaitingTitle;

  /// Z2 retained manual retry explanation
  ///
  /// In zh, this message translates to:
  /// **'请等待后再试，仍可切换其他栏目。\n等待结束后可手动重新加载。'**
  String get rateLimitWaitingBody;

  /// Z2 limit without a valid server deadline
  ///
  /// In zh, this message translates to:
  /// **'请稍后再试'**
  String get rateLimitUnknownTitle;

  /// Z2 no invented recovery time
  ///
  /// In zh, this message translates to:
  /// **'暂时无法获取推荐内容。\n服务未提供具体恢复时间。'**
  String get rateLimitUnknownBody;

  /// Z2 wait expired without claiming server recovery
  ///
  /// In zh, this message translates to:
  /// **'可以重新尝试了'**
  String get rateLimitReadyTitle;

  /// Z2 explicit retry after the wait
  ///
  /// In zh, this message translates to:
  /// **'等待时间已结束。\n重新加载后，才能确认是否恢复。'**
  String get rateLimitReadyBody;

  /// Z2 manual retry
  ///
  /// In zh, this message translates to:
  /// **'重新尝试'**
  String get rateLimitRetry;

  /// Z2 manual reload
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get rateLimitReload;

  /// Server waits over a day avoid huge countdown strings
  ///
  /// In zh, this message translates to:
  /// **'等待后重试'**
  String get rateLimitLongWait;

  /// Z2 server wait rounded up
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒后可重试'**
  String rateLimitSeconds(int seconds);

  /// Z2 inline server wait rounded up
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒后重试'**
  String rateLimitShortSeconds(int seconds);

  /// Z2 ranking refresh retains content
  ///
  /// In zh, this message translates to:
  /// **'刷新暂时受限，仍显示上次内容。'**
  String get rateLimitRefreshBody;

  /// Z2 append retains the next cursor
  ///
  /// In zh, this message translates to:
  /// **'更多内容暂时无法加载。'**
  String get rateLimitAppendBody;

  /// Unknown wait in a different ranking query
  ///
  /// In zh, this message translates to:
  /// **'暂时无法获取榜单内容。\n服务未提供具体恢复时间。'**
  String get rateLimitUnknownRankingBody;

  /// Z3 initial recommendation service failure
  ///
  /// In zh, this message translates to:
  /// **'暂时无法加载推荐'**
  String get serviceHomeTitle;

  /// Z3 manual retry and local downloads explanation
  ///
  /// In zh, this message translates to:
  /// **'服务暂时无法响应，请稍后重试。\n已保存的作品仍可在本机查看。'**
  String get serviceHomeBody;

  /// Z3 confirmed fresh nonempty recommendation recovery
  ///
  /// In zh, this message translates to:
  /// **'推荐已更新'**
  String get serviceHomeUpdated;

  /// Z3 unavailable novel title
  ///
  /// In zh, this message translates to:
  /// **'当前账号无法查看此内容'**
  String get serviceNovelRestrictedTitle;

  /// Z3 unavailable novel explanation without guessing its cause
  ///
  /// In zh, this message translates to:
  /// **'作品可能设为非公开，或受访问条件限制。'**
  String get serviceNovelRestrictedBody;

  /// Z3 bounded novel detail timeout
  ///
  /// In zh, this message translates to:
  /// **'连接超时了'**
  String get serviceNovelTimeoutTitle;

  /// Z3 novel timeout manual retry explanation
  ///
  /// In zh, this message translates to:
  /// **'当前请求等待时间较长，请检查网络后重新加载。'**
  String get serviceNovelTimeoutBody;

  /// Z3 unavailable ranking data
  ///
  /// In zh, this message translates to:
  /// **'榜单暂时无法显示'**
  String get serviceRankingTitle;

  /// Z3 ranking query retained on failure
  ///
  /// In zh, this message translates to:
  /// **'本次内容暂时无法使用，请稍后重试。\n榜单分类和日期已保留。'**
  String get serviceRankingBody;

  /// Z3 unknown bookmark result read-only verification
  ///
  /// In zh, this message translates to:
  /// **'核对收藏状态'**
  String get serviceBookmarkVerify;

  /// Z3 submitted bookmark intent frozen until confirmed
  ///
  /// In zh, this message translates to:
  /// **'核对完成前，暂不可修改收藏设置。'**
  String get serviceBookmarkLocked;

  /// Z3 unknown bookmark result status
  ///
  /// In zh, this message translates to:
  /// **'收藏结果尚未确认，请先核对后再操作。'**
  String get serviceBookmarkUnknown;

  /// Canceled preparation with no clip to export
  ///
  /// In zh, this message translates to:
  /// **'加载已取消，可重新加载。'**
  String get ugoiraLoadingCanceled;

  /// Z3 close sheet while retaining unknown-write lock
  ///
  /// In zh, this message translates to:
  /// **'稍后核对'**
  String get serviceBookmarkLater;

  /// Download cleanup failure with retry limited to remaining jobs
  ///
  /// In zh, this message translates to:
  /// **'部分下载未清理，可重试剩余任务。'**
  String get downloadBatchDeleteFailed;

  /// Retry only the failed image cache cleanup stage
  ///
  /// In zh, this message translates to:
  /// **'图片缓存未清理，可单独重试。'**
  String get storageCacheCleanupFailed;

  /// Completed cleanup of selected downloads and image cache
  ///
  /// In zh, this message translates to:
  /// **'所选本机内容已清理'**
  String get storageCleanupDone;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'演示收藏 · 仅本次会话有效'**
  String get tagDemoScope;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'新标签名称'**
  String get tagDemoNewName;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'将{range}收藏中的“{name}”改为新名称。同名时需确认合并，仅修改演示数据。'**
  String tagDemoRenameHint(String range, String name);

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get tagDemoRenameNovel;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'请输入不同的标签名称。'**
  String get tagDemoSame;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'{range}收藏中已有“{name}”。合并后，同一件收藏只保留一个同名标签。'**
  String tagDemoMergeHint(String range, String name);

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'确认合并'**
  String get tagDemoMerge;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'删除标签？'**
  String get tagDemoDeleteTitle;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'从{range}收藏中移除“{name}”，作品仍保留在收藏中。仅修改演示数据，删除后无法撤销。'**
  String tagDemoDeleteArt(String range, String name);

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'从{range}收藏中移除“{name}”，小说仍保留在收藏中。仅修改演示数据，删除后无法撤销。'**
  String tagDemoDeleteNovel(String range, String name);

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'请先完成网页登录'**
  String get tagDemoLoginTitle;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'演示模式会模拟网页登录，返回后继续当前操作。无需填写账号。'**
  String get tagDemoLoginDescription;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'模拟网页登录'**
  String get tagDemoLoginButton;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'暂不处理'**
  String get tagDemoLater;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'暂时无法修改，请完成待处理任务后重试。'**
  String get tagDemoFailed;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'标签或收藏范围已变化，请返回列表刷新。'**
  String get tagDemoChanged;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'修改结果尚未确认，请先核对。核对不会重复提交。'**
  String get tagDemoUnknown;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'核对结果'**
  String get tagDemoCheck;

  /// S21 demo-only bookmark tag management
  ///
  /// In zh, this message translates to:
  /// **'演示收藏已更新'**
  String get tagDemoSaved;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'仅演示互动限制，不会修改 Pixiv 账号关系。'**
  String get blockDemoHint;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'添加黑名单用户'**
  String get blockDemoAdd;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'还没有加入黑名单的作者'**
  String get blockDemoEmpty;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'加入黑名单'**
  String get blockDemoConfirm;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'解除黑名单'**
  String get blockDemoUndo;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'将“{name}”加入黑名单？正式操作可能解除双方关注和收藏，并删除私信。演示仅限制互动，不会删除数据。'**
  String blockDemoAddDetail(String name);

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'解除后可再次与“{name}”互动。演示不会改变真实账号关系。'**
  String blockDemoUndoDetail(String name);

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'已加入黑名单'**
  String get blockDemoTitle;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'无法关注、评论、私信，作品仍可查看'**
  String get blockDemoArtistHint;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'作品仍可查看，点赞、评论、收藏受限'**
  String get blockDemoWorkHint;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'黑名单作者 · {name}'**
  String blockDemoAuthor(String name);

  /// 搜索卡片左上角的演示黑名单标识
  ///
  /// In zh, this message translates to:
  /// **'黑名单作者'**
  String get blockDemoBadge;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'黑名单作者，暂时无法互动'**
  String get blockDemoReason;

  /// S21 demo-only artist interaction limits
  ///
  /// In zh, this message translates to:
  /// **'关注受限'**
  String get blockDemoFollow;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'演示'**
  String get ncDemo;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'仅删除本次演示中的评论'**
  String get ncDemoRemoveHint;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'删除这条评论？'**
  String get ncDemoRemoveTitle;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'删除后无法恢复，其他评论不会受到影响。'**
  String get ncDemoRemoveBody;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'演示评论已删除'**
  String get ncDemoRemoved;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'删除失败，原评论已保留'**
  String get ncDemoDeleteFailed;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'删除结果待确认，请先核对'**
  String get ncDemoPending;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'核对结果'**
  String get ncDemoCheck;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'翻译'**
  String get ncDemoTranslate;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'译文'**
  String get ncDemoTranslated;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'翻译中…'**
  String get ncDemoTranslating;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'查看原文'**
  String get ncDemoSource;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'翻译暂不可用 · 重试'**
  String get ncDemoTranslateFailed;

  /// Novel comment preview actions
  ///
  /// In zh, this message translates to:
  /// **'演示模式仅支持手动切换示例译文'**
  String get ncDemoManualOnly;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'本地模拟检测，不使用网络或流量'**
  String get demoMirrorNote;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'换源与下载演示'**
  String get demoTransferTitle;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'下载通道 · 与首选镜像同步'**
  String get demoChannel;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟下载一张示例图片，不联网、不写入文件。'**
  String get demoTransferNote;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'正在模拟下载…'**
  String get demoTransferring;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟下载失败，请重试'**
  String get demoTransferFailed;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟下载完成，未保存文件'**
  String get demoTransferComplete;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟首选源失败'**
  String get demoSimulateFailure;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟下载'**
  String get demoDownload;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'固定源不可用，请在上方重新加载或换源。'**
  String get demoFixedUnavailable;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'本地演示 · 使用预设地址，无需认证'**
  String get demoCustomMirror;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'仅模拟连接和保存，退出应用后清除。'**
  String get demoCustomNote;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'协议演示 · 仅使用内置模型'**
  String get demoProtocolNote;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'使用示例地址，无需填写 API Key。'**
  String get demoNoKey;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'本地模拟'**
  String get demoProtocol;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'切换后载入示例模型，需要重新测试。'**
  String get demoProtocolSwitch;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'仅本地演示，不发送内容、不产生费用。'**
  String get demoUsage;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟短句测试 · 首次超时后可重试'**
  String get demoTestNote;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'从内置列表选择示例模型'**
  String get demoDiscover;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟失效'**
  String get demoExpiryAction;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'演示草稿已清除'**
  String get demoDraftCleared;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'正在模拟登录'**
  String get demoLoggingIn;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'演示账号登录已失效'**
  String get demoExpired;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'已模拟其他账号登录，原草稿无法恢复。'**
  String get demoOtherCleared;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'已超过演示保留时间，请重新编辑。'**
  String get demoTimeoutCleared;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'正在核对演示账号。取消后可以重新登录。'**
  String get demoCheckingOwner;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'草稿在内存中保留 5 分钟。用原账号登录可继续编辑，内容不会自动提交。'**
  String get demoDraftNote;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'返回编辑'**
  String get demoBackEditor;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'取消登录'**
  String get demoCancelLogin;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'用原账号重新登录'**
  String get demoSame;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'换个账号'**
  String get demoOther;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟过期'**
  String get demoTimeout;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'放弃草稿'**
  String get demoDiscard;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'账号保护 · 本地演示'**
  String get demoLockSection;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'手动体验，无实际保护作用'**
  String get demoLockSettingHint;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'仅模拟验证，不采集生物信息'**
  String get demoBiometricHint;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'请先开启应用锁演示'**
  String get demoLockFirst;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'体验锁定页面'**
  String get demoLockNow;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'可取消验证，随时返回设置'**
  String get demoLockEntryHint;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟验证通过，已返回设置'**
  String get demoUnlocked;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'应用已锁定 · 演示'**
  String get demoLockTitle;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'正在模拟验证…'**
  String get demoVerifying;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟识别失败，请重试或退出演示。'**
  String get demoLockFailed;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'此页面仅供体验，不会锁定设备或调用系统验证。'**
  String get demoLockNote;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'取消验证'**
  String get demoCancelVerify;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟生物识别'**
  String get demoVerifyBiometric;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'模拟解锁'**
  String get demoVerify;

  /// Local demo interaction
  ///
  /// In zh, this message translates to:
  /// **'退出演示'**
  String get demoExitLock;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已关注'**
  String get sampleFollowed;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'点赞 · 演示'**
  String get sampleLike;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'取消点赞 · 演示'**
  String get sampleUnlike;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'查看说明译文'**
  String get sampleTranslate;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'恢复原文'**
  String get sampleOriginal;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'私信 · 演示'**
  String get sampleMessage;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'仅演示，不会向平台提交'**
  String get sampleReportHint;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已模拟发送'**
  String get sampleSent;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已模拟举报'**
  String get sampleReported;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'广告或垃圾信息'**
  String get sampleReportAds;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'骚扰或不当内容'**
  String get sampleReportAbuse;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'其他问题'**
  String get sampleReportOther;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'你好，很喜欢你的作品！'**
  String get sampleGreetings;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'谢谢分享创作过程。'**
  String get sampleThanks;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'期待你的下一幅画。'**
  String get sampleArt;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'选择示例消息，仅在本机演示。'**
  String get sampleNoSend;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟连接超时，选择已保留。'**
  String get sampleFailed;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟提交'**
  String get sampleSubmit;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟发送'**
  String get sampleSend;

  /// Accessible names for inline symbols
  ///
  /// In zh, this message translates to:
  /// **'{symbol, select, s0{空心爱心} s1{实心五角星} s2{音符} s3{太阳} s4{云朵} s5{花朵} s6{空心五角星} s7{双音符} s8{实心爱心} s9{雨伞} s10{雪人} s11{空心花朵} other{绘文字}}'**
  String sampleSymbolName(String symbol);

  /// Original is selected, decoding has not completed
  ///
  /// In zh, this message translates to:
  /// **'正在加载原图…'**
  String get sampleOriginalLoading;

  /// Sum of known chapter lengths in a complete, visible directory
  ///
  /// In zh, this message translates to:
  /// **'章节合计（字）'**
  String get novelSeriesChapterSum;

  /// Most recent chapter publication, not last edit time
  ///
  /// In zh, this message translates to:
  /// **'最近投稿'**
  String get novelSeriesLatestPost;

  /// All accessible chapters loaded with verified series count
  ///
  /// In zh, this message translates to:
  /// **'完整目录'**
  String get novelSeriesFullDirectory;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'点按绘文字插入光标处，随正文一起发送。'**
  String get sampleEmojiHint;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'显示带绘文字或贴图的评论'**
  String get sampleEmojiFilter;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'显示作者的评论和作者回复过的讨论'**
  String get sampleAuthorFilter;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'互关'**
  String get sampleMutual;

  /// Local sort behavior in the demo filter sheets
  ///
  /// In zh, this message translates to:
  /// **'应用筛选后按所选时间排序。综合和热门可在结果页体验。'**
  String get sampleFilterOrderHint;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'演示'**
  String get samplePeriod;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'演示榜单 · 名次和日期均为示例'**
  String get sampleRanking;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'完整目录'**
  String get sampleFullDirectory;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'原图已就绪'**
  String get sampleOriginalReady;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已预取相邻原图'**
  String get samplePrefetch;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'预览图'**
  String get samplePreview;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'上次看到'**
  String get samplePage;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'暂无可预览的评论'**
  String get sampleEmptyPreview;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'下载演示'**
  String get sampleQueue;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'仅使用内置图片，不写入设备。'**
  String get sampleQueueNote;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟离线'**
  String get sampleOffline;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'恢复网络'**
  String get sampleOnline;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'等待网络恢复'**
  String get sampleWaiting;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'网络中断'**
  String get sampleNetwork;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'设备空间不足'**
  String get sampleDisk;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟清理'**
  String get sampleFree;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'文件缺失'**
  String get sampleMissing;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'本页文件已丢失。补回这一页即可继续查看，其他页面会保留。'**
  String get sampleMissingHint;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'补回缺页'**
  String get sampleRestore;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'查看已有页'**
  String get sampleSee;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟缺页'**
  String get sampleRemove;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'尚未允许保存到相册'**
  String get sampleDenied;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟系统设置'**
  String get sampleSettings;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'允许保存到相册'**
  String get sampleAccess;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'仅更改演示状态，不会打开系统设置或申请相册权限。'**
  String get sampleAccessNote;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟允许'**
  String get sampleGrant;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已模拟保存到相册'**
  String get sampleSaved;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'保存到相册'**
  String get sampleAlbum;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'暂停'**
  String get samplePaused;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'继续下载'**
  String get sampleResume;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'下载中'**
  String get sampleActive;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get sampleDone;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'失败'**
  String get sampleError;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'重新演示'**
  String get sampleRestart;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'重试只补未完成的页面'**
  String get sampleRemaining;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'演示导出，不会生成文件或访问相册。'**
  String get sampleExportNote;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已完成模拟导出'**
  String get sampleEncoded;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'可用空间不足。清理空间后重试，已缓存的帧仍可播放。'**
  String get sampleRetryAfterFree;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'已加入演示队列'**
  String get sampleQueued;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'这里还没有任务'**
  String get sampleEmpty;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'当前离线，可查看已有页。恢复网络后继续下载。'**
  String get sampleNetworkNote;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'下载进度'**
  String get sampleProgress;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟腾出空间后，继续下载未完成的页面。'**
  String get sampleStorageNote;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'更换格式'**
  String get sampleFormat;

  /// Local demonstration only
  ///
  /// In zh, this message translates to:
  /// **'模拟导出'**
  String get sampleSimulate;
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
