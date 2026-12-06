import 'dart:typed_data';

import '../../../core/network/cancellation_signal.dart';

enum FeedbackCategory { problem, suggestion, other }

enum FeedbackFailure {
  unavailable,
  invalid,
  attachmentUnavailable,
  attachmentInvalid,
  environmentUnavailable,
  rejected,
  canceled,
  unknown,
}

/// An explicitly selected image. No file paths, account data or logs are kept.
final class FeedbackAttachment {
  FeedbackAttachment({
    required this.id,
    required this.mimeType,
    required List<int> bytes,
  }) : bytes = Uint8List.fromList(bytes).asUnmodifiableView();
  final String id, mimeType;
  final Uint8List bytes;
  bool get isValid =>
      id.isNotEmpty &&
      const ['image/png', 'image/jpeg', 'image/webp'].contains(mimeType) &&
      bytes.isNotEmpty &&
      bytes.length <= 5 * 1024 * 1024;
}

final class FeedbackDraft {
  FeedbackDraft({
    this.category = FeedbackCategory.problem,
    this.description = '',
    this.contact = '',
    this.includeEnvironment = false,
    Iterable<FeedbackAttachment> attachments = const [],
  }) : attachments = List.unmodifiable(attachments);
  final FeedbackCategory category;
  final String description, contact;
  final bool includeEnvironment;
  final List<FeedbackAttachment> attachments;
  bool get dirty =>
      description.isNotEmpty ||
      contact.isNotEmpty ||
      includeEnvironment ||
      attachments.isNotEmpty ||
      category != FeedbackCategory.problem;
  bool get valid =>
      description.trim().isNotEmpty &&
      description.runes.length <= 1000 &&
      contact.runes.length <= 254 &&
      attachments.length <= 3 &&
      attachments.every((a) => a.isValid) &&
      attachments.map((a) => a.id).toSet().length == attachments.length;
  FeedbackDraft copyWith({
    FeedbackCategory? category,
    String? description,
    String? contact,
    bool? includeEnvironment,
    Iterable<FeedbackAttachment>? attachments,
  }) => FeedbackDraft(
    category: category ?? this.category,
    description: description ?? this.description,
    contact: contact ?? this.contact,
    includeEnvironment: includeEnvironment ?? this.includeEnvironment,
    attachments: attachments ?? this.attachments,
  );
}

final class FeedbackEnvironment {
  const FeedbackEnvironment({
    required this.appVersion,
    required this.systemVersion,
  });
  final String appVersion, systemVersion;
}

final class FeedbackSubmission {
  const FeedbackSubmission({required this.draft, this.environment});
  final FeedbackDraft draft;
  final FeedbackEnvironment? environment;
}

/// A repository may return this only after the receiver confirms acceptance.
final class FeedbackReceipt {
  const FeedbackReceipt(this.id);
  final String id;
}

final class FeedbackException implements Exception {
  const FeedbackException(this.failure);
  final FeedbackFailure failure;
  @override
  String toString() => 'FeedbackException(${failure.name})';
}

abstract interface class FeedbackRepository {
  Future<FeedbackReceipt> submit(
    FeedbackSubmission submission,
    CancellationSignal cancellation,
  );
}

abstract interface class FeedbackAttachmentPicker {
  Future<List<FeedbackAttachment>> pick(
    int remaining,
    CancellationSignal cancellation,
  );
}

abstract interface class FeedbackEnvironmentReader {
  Future<FeedbackEnvironment> read();
}
