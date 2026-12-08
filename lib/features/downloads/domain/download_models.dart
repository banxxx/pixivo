import 'dart:typed_data';

import '../../../core/network/cancellation_signal.dart';

enum DownloadQuality { original, large, medium }

enum DownloadFormat { original, jpeg, png, webp }

enum DownloadKind { images, animationGif }

enum DownloadPageStatus {
  queued,
  waitingForNetwork,
  downloading,
  paused,
  transcoding,
  completed,
  failed,
  canceled,
  missing,
}

enum DownloadFailureKind {
  network,
  timeout,
  permissionDenied,
  notFound,
  storage,
  invalidFile,
  unsupported,
  conversion,
  unknown,
}

final class DownloadFailure implements Exception {
  const DownloadFailure(this.kind);
  final DownloadFailureKind kind;

  @override
  String toString() => 'DownloadFailure(${kind.name})';
}

final class DownloadPreferences {
  const DownloadPreferences({
    this.wifiOnly = false,
    this.maxConcurrent = 2,
    this.quality = DownloadQuality.original,
  }) : assert(maxConcurrent >= 1 && maxConcurrent <= 4);

  final bool wifiOnly;
  final int maxConcurrent;
  final DownloadQuality quality;

  DownloadPreferences copyWith({
    bool? wifiOnly,
    int? maxConcurrent,
    DownloadQuality? quality,
  }) => DownloadPreferences(
    wifiOnly: wifiOnly ?? this.wifiOnly,
    maxConcurrent: maxConcurrent ?? this.maxConcurrent,
    quality: quality ?? this.quality,
  );
}

final class DownloadPage {
  const DownloadPage({
    required this.index,
    required this.source,
    this.status = DownloadPageStatus.queued,
    this.attempt = 0,
    this.transferId,
    this.relativePath,
    this.originalRelativePath,
    this.receivedBytes = 0,
    this.totalBytes,
    this.byteCount = 0,
    this.speedBytesPerSecond,
    this.remainingSeconds,
    this.failure,
  });

  final int index;
  final Uri source;
  final DownloadPageStatus status;
  final int attempt;
  final String? transferId;
  final String? relativePath;
  final String? originalRelativePath;
  final int receivedBytes;
  final int? totalBytes;
  final int byteCount;
  final double? speedBytesPerSecond;
  final int? remainingSeconds;
  final DownloadFailure? failure;

  bool get isActive => const {
    DownloadPageStatus.queued,
    DownloadPageStatus.waitingForNetwork,
    DownloadPageStatus.downloading,
    DownloadPageStatus.transcoding,
  }.contains(status);

  bool get isRetryable => const {
    DownloadPageStatus.failed,
    DownloadPageStatus.canceled,
    DownloadPageStatus.missing,
  }.contains(status);

  DownloadPage copyWith({
    Uri? source,
    DownloadPageStatus? status,
    int? attempt,
    String? transferId,
    String? relativePath,
    String? originalRelativePath,
    int? receivedBytes,
    int? totalBytes,
    int? byteCount,
    double? speedBytesPerSecond,
    int? remainingSeconds,
    DownloadFailure? failure,
    bool clearFailure = false,
    bool clearFiles = false,
    bool clearTransfer = false,
    bool clearOriginal = false,
    bool resetProgress = false,
  }) => DownloadPage(
    index: index,
    source: source ?? this.source,
    status: status ?? this.status,
    attempt: attempt ?? this.attempt,
    transferId: clearTransfer ? null : transferId ?? this.transferId,
    relativePath: clearFiles ? null : relativePath ?? this.relativePath,
    originalRelativePath: clearFiles || clearOriginal
        ? null
        : originalRelativePath ?? this.originalRelativePath,
    receivedBytes: resetProgress ? 0 : receivedBytes ?? this.receivedBytes,
    totalBytes: resetProgress ? null : totalBytes ?? this.totalBytes,
    byteCount: clearFiles ? 0 : byteCount ?? this.byteCount,
    speedBytesPerSecond: resetProgress
        ? null
        : speedBytesPerSecond ?? this.speedBytesPerSecond,
    remainingSeconds: resetProgress
        ? null
        : remainingSeconds ?? this.remainingSeconds,
    failure: clearFailure ? null : failure ?? this.failure,
  );
}

final class DownloadJob {
  DownloadJob({
    required this.id,
    required this.artworkId,
    required this.title,
    required this.artistName,
    required this.quality,
    required this.format,
    required List<DownloadPage> pages,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.thumbnail,
    this.kind = DownloadKind.images,
  }) : pages = List.unmodifiable(pages),
       createdAt = createdAt.toUtc(),
       updatedAt = updatedAt.toUtc();

  final String id;
  final String artworkId;
  final String title;
  final String artistName;
  final Uri? thumbnail;
  final DownloadQuality quality;
  final DownloadFormat format;
  final DownloadKind kind;
  final List<DownloadPage> pages;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted =>
      pages.isNotEmpty &&
      pages.every((page) => page.status == DownloadPageStatus.completed);
  bool get hasActivePages => pages.any((page) => page.isActive);
  bool get isPaused =>
      pages.any((page) => page.status == DownloadPageStatus.paused);
  bool get hasFailures => pages.any((page) => page.isRetryable);
  int get completedPages =>
      pages.where((page) => page.status == DownloadPageStatus.completed).length;
  int get byteCount => pages.fold(0, (total, page) => total + page.byteCount);
  int get receivedBytes =>
      pages.fold(0, (total, page) => total + page.receivedBytes);
  int? get totalBytes => pages.every((page) => page.totalBytes != null)
      ? pages.fold<int>(0, (total, page) => total + page.totalBytes!)
      : null;
  double get progress => pages.isEmpty
      ? 0
      : pages.fold<double>(0, (total, page) {
              if (page.status == DownloadPageStatus.completed) return total + 1;
              final size = page.totalBytes;
              return total +
                  (size != null && size > 0
                      ? (page.receivedBytes / size).clamp(0, 1)
                      : 0);
            }) /
            pages.length;

  DownloadJob copyWith({List<DownloadPage>? pages, DateTime? updatedAt}) =>
      DownloadJob(
        id: id,
        artworkId: artworkId,
        title: title,
        artistName: artistName,
        thumbnail: thumbnail,
        quality: quality,
        format: format,
        kind: kind,
        pages: pages ?? this.pages,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

final class DownloadStorageUsage {
  const DownloadStorageUsage({this.usedBytes = 0, this.availableBytes});
  final int usedBytes;
  final int? availableBytes;
}

final class DownloadedFile {
  const DownloadedFile({
    required this.relativePath,
    required this.byteCount,
    this.originalRelativePath,
  });
  final String relativePath;
  final String? originalRelativePath;
  final int byteCount;
}

final class LocalDownloadPage {
  const LocalDownloadPage({required this.index, required this.uri});
  final int index;
  final Uri uri;
}

final class DownloadBatchResult {
  DownloadBatchResult({
    Set<String> succeeded = const {},
    Map<String, DownloadFailure> failures = const {},
  }) : succeeded = Set.unmodifiable(succeeded),
       failures = Map.unmodifiable(failures);
  final Set<String> succeeded;
  final Map<String, DownloadFailure> failures;
}

final class ShareOrigin {
  const ShareOrigin({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });
  final double left;
  final double top;
  final double width;
  final double height;
}

enum DownloadShareOutcome { shared, dismissed, unavailable }

final class TransferRequest {
  const TransferRequest({
    required this.id,
    required this.url,
    required this.relativePath,
    required this.wifiOnly,
  });
  final String id;
  final Uri url;
  final String relativePath;
  final bool wifiOnly;
}

final class TransferUpdate {
  const TransferUpdate({
    required this.id,
    required this.status,
    this.receivedBytes = 0,
    this.totalBytes,
    this.speedBytesPerSecond,
    this.remainingSeconds,
    this.failure,
  });
  final String id;
  final DownloadPageStatus status;
  final int receivedBytes;
  final int? totalBytes;
  final double? speedBytesPerSecond;
  final int? remainingSeconds;
  final DownloadFailure? failure;
}

abstract interface class DownloadStore {
  Future<List<DownloadJob>> readJobs(String scope);
  Future<void> saveJob(String scope, DownloadJob job);
  Future<void> deleteJob(String scope, String jobId);
  Future<DownloadPreferences> readPreferences(String scope);
  Future<void> writePreferences(String scope, DownloadPreferences preferences);
}

abstract interface class DownloadTransport {
  Stream<TransferUpdate> get updates;
  Future<void> initialize();
  Future<void> configure(DownloadPreferences preferences);
  Future<bool> start(TransferRequest request);
  Future<bool> pause(String transferId);
  Future<bool> resume(String transferId);
  Future<void> cancel(String transferId);
  Future<void> forget(Set<String> transferIds);
  Future<Map<String, TransferUpdate>> recover(Set<String> transferIds);
  Future<void> close();
}

abstract interface class DownloadFiles {
  Future<void> prepare(String relativePartPath);
  Future<void> copyAsset(
    Uri asset,
    String relativePartPath, {
    CancellationSignal? cancellation,
  });
  Future<DownloadedFile> finish({
    required String partPath,
    required String destinationStem,
    required DownloadFormat format,
    CancellationSignal? cancellation,
  });
  Future<DownloadedFile?> inspect(String relativePath);
  Future<Uri?> fileUri(String relativePath);
  Future<void> deleteFiles(List<String> relativePaths);
  Future<void> deleteJob(String relativeDirectory);
  Future<DownloadStorageUsage> usage(String scopeDirectory);
}

/// Optional capability for results created locally instead of HTTP transfers.
abstract interface class GeneratedDownloadFiles {
  Future<DownloadedFile> writeGif({
    required String partPath,
    required String destinationStem,
    required Uint8List bytes,
    required CancellationSignal cancellation,
  });
}

abstract interface class DownloadMediaActions {
  Future<void> exportImage(Uri file);
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  });
}

/// Optional native actions for an explicitly selected, verified generated file.
abstract interface class DownloadFileMediaActions {
  Future<DownloadShareOutcome> shareFile(
    Uri file, {
    ShareOrigin? origin,
    required bool Function() isCurrent,
  });
  Future<bool> openAlbumSettings();
}
