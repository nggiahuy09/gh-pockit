import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:supabase/supabase.dart';

import '../error/failure.dart';
import 'sync_push_wire.dart';

/// What the engine does with a batch that got no answer (ADR-0048). None of them settles a mutation: the batch failed, not its data, and
/// any of it may have landed.
enum GPSyncPushErrorKind {
  /// The same request may work later: no network, a timeout, a 5xx, a 429, a deadlock.
  retryable,

  /// No session the server accepts. Due again at once, so the first cycle after a sign-in sends it.
  unauthenticated,

  /// The server refused the request itself, or answered in a shape this build cannot read: this build and the server disagree, and
  /// resending soon changes nothing.
  refused,
}

@immutable
final class GPSyncPushError with Equatable {
  const GPSyncPushError(this.kind, this.failure, this.code);

  final GPSyncPushErrorKind kind;
  final GPFailure failure;

  /// Kept in `sync_mutations.last_error_code`.
  final String code;

  @override
  List<Object?> get props => [kind, failure, code];
}

// postgrest keeps the HTTP status only when the body names no code of its own, so a Postgres or PostgREST code is matched first.
GPSyncPushError classifyPushError(Exception error) => switch (error) {
  TimeoutException() => const GPSyncPushError(GPSyncPushErrorKind.retryable, GPTimeoutFailure(), 'timeout'),
  // http's ClientException and every socket or TLS error.
  IOException() => const GPSyncPushError(GPSyncPushErrorKind.retryable, GPNetworkFailure(), 'network'),
  GPMalformedPushResponse() || FormatException() => const GPSyncPushError(GPSyncPushErrorKind.refused, GPUnknownFailure(), 'malformed_response'),
  PostgrestException(:final code) => _classifyCode(code),
  _ => const GPSyncPushError(GPSyncPushErrorKind.retryable, GPUnknownFailure(), 'unknown'),
};

GPSyncPushError _classifyCode(String? code) {
  if (code == null) return const GPSyncPushError(GPSyncPushErrorKind.retryable, GPUnknownFailure(), 'unknown');
  final status = int.tryParse(code);
  return switch (code) {
    // PGRST003: no pooled connection in time. 57014: statement timeout or cancel.
    'PGRST003' || '57014' || '504' => const GPSyncPushError(GPSyncPushErrorKind.retryable, GPTimeoutFailure(), 'timeout'),
    '429' => const GPSyncPushError(GPSyncPushErrorKind.retryable, GPRateLimitedFailure(), 'rate_limited'),
    // PGRST000–002: PostgREST cannot reach the database. Class 08 connection, 40 serialization or deadlock, 53 resources, 55P03 lock
    // not available, 57P0x shutdown or restart.
    'PGRST000' || 'PGRST001' || 'PGRST002' || '55P03' => const GPSyncPushError(GPSyncPushErrorKind.retryable, GPServerFailure(), 'server_error'),
    // A SQLSTATE is five characters: without the length check, HTTP 400–404 would read as class 40.
    _ when code.length == 5 && (code.startsWith('08') || code.startsWith('40') || code.startsWith('53') || code.startsWith('57P')) => const GPSyncPushError(
      GPSyncPushErrorKind.retryable,
      GPServerFailure(),
      'server_error',
    ),
    _ when status != null && status >= 500 && status < 600 => const GPSyncPushError(GPSyncPushErrorKind.retryable, GPServerFailure(), 'server_error'),
    // PGRST301–303: no, bad or expired JWT. 42501: the anon role has no EXECUTE, and the function raises it with no caller (ADR-0046).
    '401' || 'PGRST301' || 'PGRST302' || 'PGRST303' || '42501' => const GPSyncPushError(GPSyncPushErrorKind.unauthenticated, GPAuthenticationFailure(), 'unauthenticated'),
    '403' => const GPSyncPushError(GPSyncPushErrorKind.refused, GPAuthorizationFailure(), 'forbidden'),
    _ => const GPSyncPushError(GPSyncPushErrorKind.refused, GPUnknownFailure(), 'refused'),
  };
}

/// The server's code or the exception's type, never its message: a message can echo the payload (golden rule 9).
String pushErrorLogCode(Exception error) => switch (error) {
  PostgrestException(:final code?) => code,
  _ => error.runtimeType.toString(),
};
