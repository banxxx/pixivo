# Pixivo

Android / iOS 优先的 Flutter 图片客户端，目前提供可运行的基础框架。

S02–S04 已落地数据、网络与分页，S05–S07 已加入统一图片缓存、持久化看图设置和多图查看器。主机合成浏览流程已通过，原生设备验证与真实在线装配继续按计划推进。默认页面使用六张本地作品，演示入口每页 4 张。

## 开发规范

后续开发从 [开发规范入口](../docs/README.md) 开始，接口、项目层级、数据模型、图片组件及依赖引入时机均在该目录维护。下文描述当前基础框架的实际状态。

## 开发环境

- Flutter 3.50.1 stable / Dart 3.14。
- Android Studio 打开当前目录，Flutter SDK 指向对应版本的 `flutter` 根目录。
- Android 包名为 `com.poso.pixivo`。
- iOS 编译和真机运行需要 macOS 与 Xcode。

在 PowerShell 中可以用明确的 SDK 路径运行，避免调用其他项目使用的旧版本。

```powershell
$flutter = 'E:\Flutter\flutter_windows_3.50.1-stable\flutter\bin\flutter.bat'
& $flutter pub get
& $flutter analyze
& $flutter test
& $flutter run
```

也可以在 Android Studio 选择 Android 设备，运行 `lib/main.dart`。

## 已有流程

- 推荐、发现、我的三页导航，切换时保留各页状态与滚动位置。
- 双列作品流、下拉刷新、滚动追加、分页失败重试、会话内收藏。
- 标题/说明搜索采用 300 毫秒防抖，发现标签使用独立的精确标签查询。
- 通过作品 ID 打开详情，图片按屏幕宽度和原始比例显示，下接推荐作品。
- 点击详情图片进入查看器，支持多页、缩放、缺页提示和按需查看原图。
- 看图设置控制图片是否延伸到状态栏，正式入口保存开关，重启时恢复。
- 基础中文本地化、纸白主题、加载／失败／空数据状态。

当前数据来自 Pen 主稿里的六张本地示例作品，转换为 WebP 放在 `assets/demo`。这些素材用于开发预览，正式数据接入时由仓储替换。
当前使用系统字体。页面构成参考 A1、A2、K2 主稿，具体页面与完整交互将继续补齐。

## 代码组织

```text
lib/
  main.dart
  app/
    app.dart                 应用与中文本地化
    providers.dart           仓储实现装配与 Provider 覆盖
    router.dart              三个导航分支和详情、查看器、设置路由
    theme/app_theme.dart     颜色与文字层级
    widgets/app_shell.dart   主导航与安全区
  core/
    errors/                  统一错误
    network/                 API 客户端、会话句柄、端点、取消、重试与诊断
    images/                  账号范围文件缓存与独立图片传输
    pagination/              单页结果与不透明游标契约
  features/
    artworks/
      domain/                作品、作者、多页资源、查询与仓储接口
      data/                  演示/远端仓储、查询适配、DTO 与 Mapper
      application/           Riverpod 数据与收藏状态
      presentation/          详情、查看器、资源选择与作品组件
    home/presentation/
    discover/presentation/
    profile/presentation/
    settings/
      domain/
      data/
      application/
      presentation/
  shared/widgets/            AppImage、页头和通用页面状态
```

页面通过 `artworkFeedProvider(query)` 使用统一分页状态，应用入口以 override 注入仓储实现，测试可替换相同依赖。仓储的 `fetchFeed(query, cursor: ...)` 返回 `PageResult<Artwork>`，`getDetail(id)` 返回 `ArtworkDetail`。首屏、刷新、追加分别处理加载和错误，详情相关推荐独立分页。

控制器按作品 ID 去重，刷新取消旧请求，查询与账号代次隔离迟到结果。空页或全重复页提供手动继续入口，重复游标通过刷新恢复。`artworkAccountScopeProvider` 在 S08 由认证模块提供响应账号变化的值，当前使用演示范围。本地收藏按已保存 ID 读取详情，可显示推荐首屏以外收藏的作品。

`ArtworkMapper` 将 JSON 转为不可变领域模型，处理单图、多页、可空字段、逐条容错、带时区的创建时间和说明纯文本。正式图片来源与分页来源集中校验，测试使用 `.invalid` 来源和合成响应。`RemoteArtworkRepository` 已通过 HTTP 适配调用这些转换入口。

`app/providers.dart` 提供远端仓储 override、会话源和 API 客户端 Provider。测试通过假会话与 HTTP adapter 验证 application → Repository → HTTP → Mapper 的调用链。正式接入时由认证模块提供 `ApiSessionSource`，并在退出/切换时使旧句柄失效，当前入口采用演示装配。

HTTP 客户端集中处理超时、取消、GET 有限重试、`Retry-After`、来源校验与受控重定向。收藏请求使用表单，写入结果不明确时由后续收藏控制器核对状态。兼容头与 `filter` 为可选配置，真实必要值和含空白字符标签的编码仍需确认。

演示仓储支持可配置页大小、注入作品详情和会话内收藏写入。默认素材用于正常浏览，`test/support/artwork_scenarios.dart` 提供多图、缺资源和失败场景。演示查询用于本地开发，其排行和过滤范围按实现提供。
收藏当前存在于会话内存。看图设置通过声明的单一布尔偏好键持久化，恢复/保存错误在设置页反馈。账号登录、业务数据库、下载与 Rust 模块属于后续工作。

图片列表使用 Sliver 按需构建，临近视口 300 logical px 范围使用预览资源。`AppImage` 统一展示占位、进度和局部重试，解码宽度根据实际显示宽度与设备像素比计算，并通过禁止放大解码限制小预览的内存占用。查看器使用同一文件缓存，原图由用户明确请求。

图片文件服务独立管理 CDN 请求头、来源和重定向。缓存按账号范围与代次隔离，相同 URI 的不同解码尺寸复用磁盘文件，范围关闭先取消传输并等待写入结束再清理。当前默认 Referer 和 CDN 缓存策略需要在 S09 联调确认，严格 `no-store` 资源的内存传输策略仍待补充。
原生平台尚需真机验证，组件测试不能替代 Android APK 和 iOS 的实际构建、运行与性能测试。

## 验证

`test/features/artworks/` 覆盖领域不变量、查询身份、取消、JSON 映射、分页地址、演示及远端仓储。`test/core/network/` 覆盖协议错误、限流、重试、来源、重定向与会话变化，`test/app/` 覆盖远端仓储的应用装配。`test/widget_test.dart` 覆盖导航与滚动位置恢复、跨页收藏状态、详情与缺失作品、穿透位置、缺图回退以及详情和相关推荐的独立重试。

S05–S07 本地主机验证结果为 250 项测试通过，79 个 Dart 文件格式检查通过，静态分析和锁定依赖解析通过。新增测试覆盖真实图片解码、缓存复用、损坏重试、账号切换、偏好写入与恢复、查看器和完整浏览操作。合成缓存使用纯内存文件系统与假 HTTP，偏好使用假存储。`.github/workflows/flutter-checks.yml` 固定 Flutter 3.50.1，执行锁定依赖解析、格式、分析和主机测试，GitHub 实际运行待记录。

`integration_test/app_test.dart` 与主机测试共用合成浏览场景，直接装配 `PixivoApp` 与假仓储、假偏好。开发者可在已配置的 Android 或 macOS/iOS 环境中执行设备测试，当前尚未记录设备运行结果。

```powershell
& $flutter test integration_test/app_test.dart -d DEVICE_ID
```

修改 DTO 声明后，使用项目对应的 Dart SDK 生成解析代码，再执行格式、分析与测试。

```powershell
$pixivoDart = 'E:\Flutter\flutter_windows_3.50.1-stable\flutter\bin\dart.bat'
& $pixivoDart run build_runner build
& $pixivoDart format --output=none --set-exit-if-changed lib test integration_test
& $flutter analyze
& $flutter test
```

项目中只配置公开的依赖和应用参数。后续账号与签名配置由开发者自行操作。
