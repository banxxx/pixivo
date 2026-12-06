import 'dart:async';

import 'package:dio/dio.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';

ImageSourceRegistry syntheticSources({
  int customs = 0,
  bool customBackup = false,
  bool verified = true,
  String revision = 'synthetic-v1',
}) => ImageSourceRegistry(
  revision: revision,
  sources: [
    for (var i = 1; i <= 3; i++)
      ImageSource(
        id: 'source-$i',
        label: '内置镜像 $i',
        kind: ImageSourceKind.builtIn,
        mapping: BaseImageMapping('https://source-$i.example.invalid'),
        revision: '1',
      ),
    for (var i = 1; i <= customs; i++)
      ImageSource(
        id: 'custom-$i',
        label: i == 1 ? '我的图片源' : '备用图片源 $i',
        kind: ImageSourceKind.custom,
        mapping: BaseImageMapping('https://custom-$i.example.invalid'),
        revision: '1',
        verifiedRevision: verified ? '1' : null,
        allowBackup: customBackup,
      ),
  ],
);

class MemorySourceSelection implements ImageSourceSelectionRepository {
  MemorySourceSelection([
    this.value = const ImageSourceSelection(
      preferredId: 'source-1',
      automatic: true,
    ),
  ]);
  ImageSourceSelection value;
  bool failRead = false, failWrite = false;
  Completer<void>? pendingRead, pendingWrite;
  int writes = 0;
  @override
  Future<ImageSourceSelection> read() async {
    await pendingRead?.future;
    if (failRead) throw StateError('synthetic');
    return value;
  }

  @override
  Future<void> write(ImageSourceSelection next) async {
    writes++;
    await pendingWrite?.future;
    if (failWrite) throw StateError('synthetic');
    value = next;
  }
}

class SyntheticSourceAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  FutureOr<ResponseBody> Function(RequestOptions request)? respond;
  bool closed = false;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond?.call(options) ??
        ResponseBody.fromBytes(
          [1, 2, 3],
          200,
          headers: {
            'content-type': ['image/png'],
          },
        );
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}
