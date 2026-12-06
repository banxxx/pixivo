import 'dart:io';

import 'package:flutter/services.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/download_models.dart';
import 'download_image_processor.dart';

/// All persisted paths are relative to application support and this account.
final class FileDownloadFiles implements DownloadFiles, GeneratedDownloadFiles {
  FileDownloadFiles({
    required this._rootDirectory,
    required this.scopeDirectory,
    DownloadImageProcessor? imageProcessor,
    Future<int?> Function()? availableBytes,
    AssetBundle? assetBundle,
  }) : _processor = imageProcessor ?? PlatformDownloadImageProcessor(),
       _availableBytes = availableBytes ?? _platformAvailableBytes,
       _assets = assetBundle ?? rootBundle {
    _validateSegments(scopeDirectory);
    if (scopeDirectory.split('/').length != 2 ||
        !scopeDirectory.startsWith('pixivo_downloads/')) {
      throw ArgumentError('Invalid download scope directory.');
    }
  }

  final Future<Directory> Function() _rootDirectory;
  final String scopeDirectory;
  final DownloadImageProcessor _processor;
  final Future<int?> Function() _availableBytes;
  final AssetBundle _assets;
  Future<Directory>? _root;

  Future<Directory> _resolveRoot() => _root ??= _openRoot();

  Future<Directory> _openRoot() async {
    try {
      final root = await _rootDirectory();
      await root.create(recursive: true);
      return Directory(await root.resolveSymbolicLinks());
    } catch (_) {
      _root = null;
      rethrow;
    }
  }

  Future<File> _resolve(String relativePath, {bool allowScope = false}) async {
    _validateSegments(relativePath);
    if (!relativePath.startsWith('$scopeDirectory/') &&
        !(allowScope && relativePath == scopeDirectory)) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final root = await _resolveRoot();
    var location = root.uri;
    final segments = relativePath.split('/');
    for (var index = 0; index < segments.length; index++) {
      final uri = location.resolve(segments[index]);
      final type = await FileSystemEntity.type(
        uri.toFilePath(),
        followLinks: false,
      );
      if (type == FileSystemEntityType.link ||
          (index < segments.length - 1 &&
              type != FileSystemEntityType.directory &&
              type != FileSystemEntityType.notFound)) {
        throw const DownloadFailure(DownloadFailureKind.invalidFile);
      }
      location = Uri.directory(uri.toFilePath());
    }
    return File(root.uri.resolve(relativePath).toFilePath());
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DownloadFailure {
      rethrow;
    } on RequestCancelled {
      rethrow;
    } on FileSystemException {
      throw const DownloadFailure(DownloadFailureKind.storage);
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.unknown);
    }
  }

  @override
  Future<DownloadedFile> writeGif({
    required String partPath,
    required String destinationStem,
    required Uint8List bytes,
    required CancellationSignal cancellation,
  }) => _guard(() async {
    if (bytes.length < 14 ||
        bytes.length > 24 * 1024 * 1024 ||
        String.fromCharCodes(bytes.take(3)) != 'GIF' ||
        bytes.last != 0x3b) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final file = await _resolve(partPath);
    await file.parent.create(recursive: true);
    try {
      cancellation.throwIfCancelled();
      await file.writeAsBytes(bytes, flush: true);
      cancellation.throwIfCancelled();
      return await finish(
        partPath: partPath,
        destinationStem: destinationStem,
        format: DownloadFormat.original,
        cancellation: cancellation,
      );
    } finally {
      if (await file.exists()) await file.delete();
    }
  });

  @override
  Future<void> prepare(String relativePartPath) => _guard(() async {
    final file = await _resolve(relativePartPath);
    await file.parent.create(recursive: true);
  });

  @override
  Future<void> copyAsset(
    Uri asset,
    String relativePartPath, {
    CancellationSignal? cancellation,
  }) => _guard(() async {
    if (asset.scheme != 'asset' ||
        asset.host.isNotEmpty ||
        asset.hasQuery ||
        asset.hasFragment ||
        !asset.path.startsWith('/assets/demo/') ||
        asset.pathSegments.contains('..')) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    cancellation?.throwIfCancelled();
    final file = await _resolve(relativePartPath);
    await file.parent.create(recursive: true);
    final bytes = await _assets.load(asset.path.substring(1));
    cancellation?.throwIfCancelled();
    await file.writeAsBytes(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      flush: true,
    );
    cancellation?.throwIfCancelled();
  });

  @override
  Future<DownloadedFile> finish({
    required String partPath,
    required String destinationStem,
    required DownloadFormat format,
    CancellationSignal? cancellation,
  }) => _guard(() async {
    final source = await _resolve(partPath);
    final stem = await _resolve(destinationStem);
    if (source.parent.path != stem.parent.path) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    cancellation?.throwIfCancelled();
    if (!await source.exists()) {
      return _recoverCompleted(destinationStem, format, cancellation);
    }
    final sourceInfo = await _processor.inspect(source);
    cancellation?.throwIfCancelled();
    if (sourceInfo.extension == 'gif' && format != DownloadFormat.original) {
      throw const DownloadFailure(DownloadFailureKind.unsupported);
    }
    final extension = format == DownloadFormat.original
        ? sourceInfo.extension
        : extensionForFormat(format);
    final relativeOutput = '$destinationStem.$extension';
    final output = await _resolve(relativeOutput);
    if (source.path == output.path) {
      return DownloadedFile(
        relativePath: relativeOutput,
        byteCount: await source.length(),
      );
    }
    if (format == DownloadFormat.original ||
        extension == sourceInfo.extension) {
      cancellation?.throwIfCancelled();
      await source.rename(output.path);
      return DownloadedFile(
        relativePath: relativeOutput,
        byteCount: await output.length(),
      );
    }
    final converted = await _resolve('$partPath.converted.$extension');
    try {
      await _processor.convert(
        source,
        converted,
        format,
        cancellation: cancellation,
      );
      cancellation?.throwIfCancelled();
      final convertedInfo = await _processor.inspect(converted);
      if (convertedInfo.extension != extension ||
          convertedInfo.width != sourceInfo.width ||
          convertedInfo.height != sourceInfo.height) {
        throw const DownloadFailure(DownloadFailureKind.conversion);
      }
      await converted.rename(output.path);
      return DownloadedFile(
        relativePath: relativeOutput,
        originalRelativePath: partPath,
        byteCount: await output.length(),
      );
    } finally {
      if (await converted.exists()) await converted.delete();
    }
  });

  Future<DownloadedFile> _recoverCompleted(
    String destinationStem,
    DownloadFormat format,
    CancellationSignal? cancellation,
  ) async {
    final extensions = format == DownloadFormat.original
        ? const ['jpg', 'png', 'webp', 'gif']
        : [extensionForFormat(format)];
    final recovered = <DownloadedFile>[];
    for (final extension in extensions) {
      cancellation?.throwIfCancelled();
      final relativePath = '$destinationStem.$extension';
      final candidate = await _resolve(relativePath);
      if (!await candidate.exists()) continue;
      final info = await _processor.inspect(candidate);
      if (info.extension != extension) {
        throw const DownloadFailure(DownloadFailureKind.invalidFile);
      }
      recovered.add(
        DownloadedFile(
          relativePath: relativePath,
          byteCount: await candidate.length(),
        ),
      );
    }
    cancellation?.throwIfCancelled();
    if (recovered.length == 1) return recovered.single;
    throw DownloadFailure(
      recovered.isEmpty
          ? DownloadFailureKind.notFound
          : DownloadFailureKind.invalidFile,
    );
  }

  @override
  Future<DownloadedFile?> inspect(String relativePath) => _guard(() async {
    final file = await _resolve(relativePath);
    if (!await file.exists()) return null;
    await _processor.inspect(file);
    return DownloadedFile(
      relativePath: relativePath,
      byteCount: await file.length(),
    );
  });

  @override
  Future<Uri?> fileUri(String relativePath) => _guard(() async {
    if (await inspect(relativePath) == null) return null;
    return (await _resolve(relativePath)).uri;
  });

  Future<Uri> validateFileUri(Uri uri) => _guard(() async {
    if (uri.scheme != 'file' ||
        uri.host.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final root = await _resolveRoot();
    final rootPath = root.uri.path;
    if (!uri.path.startsWith(rootPath)) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final relative = Uri.decodeComponent(uri.path.substring(rootPath.length));
    final verified = await fileUri(relative);
    if (verified == null) {
      throw const DownloadFailure(DownloadFailureKind.notFound);
    }
    return verified;
  });

  @override
  Future<void> deleteFiles(List<String> relativePaths) => _guard(() async {
    final files = <File>[];
    for (final path in relativePaths) {
      files.add(await _resolve(path));
    }
    for (final file in files) {
      if (await file.exists()) await file.delete();
    }
  });

  @override
  Future<void> deleteJob(String relativeDirectory) => _guard(() async {
    if (relativeDirectory.split('/').length != 3) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final directory = Directory((await _resolve(relativeDirectory)).path);
    if (!await directory.exists()) return;
    // Validate all children before deleting so links can never escape the scope.
    final entries = await directory
        .list(recursive: true, followLinks: false)
        .toList();
    if (entries.any((entry) => entry is Link)) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    await directory.delete(recursive: true);
  });

  @override
  Future<DownloadStorageUsage> usage(String scopeDirectory) => _guard(() async {
    if (scopeDirectory != this.scopeDirectory) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final directory = Directory(
      (await _resolve(scopeDirectory, allowScope: true)).path,
    );
    var bytes = 0;
    if (await directory.exists()) {
      await for (final entry in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entry is File) bytes += await entry.length();
      }
    }
    int? available;
    try {
      available = await _availableBytes();
    } catch (_) {
      // A missing platform estimate does not prevent local file management.
    }
    return DownloadStorageUsage(
      usedBytes: bytes,
      availableBytes: available != null && available >= 0 ? available : null,
    );
  });
}

void _validateSegments(String value) {
  if (value.isEmpty ||
      value
          .split('/')
          .any(
            (segment) =>
                segment.isEmpty ||
                segment == '.' ||
                segment == '..' ||
                !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(segment),
          )) {
    throw const DownloadFailure(DownloadFailureKind.invalidFile);
  }
}

Future<int?> _platformAvailableBytes() =>
    const MethodChannel('com.poso.pixivo/storage')
        .invokeMethod<int>('availableBytes');
