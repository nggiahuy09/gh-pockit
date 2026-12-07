import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ghpockit/core/error/failure.dart';
import 'package:ghpockit/core/sync/sync_push_error.dart';
import 'package:ghpockit/core/sync/sync_push_wire.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

PostgrestException _server(String code) => PostgrestException(message: 'body', code: code);

void main() {
  group('classifyPushError', () {
    const retryable = GPSyncPushErrorKind.retryable;
    const unauthenticated = GPSyncPushErrorKind.unauthenticated;
    const refused = GPSyncPushErrorKind.refused;

    final cases = <String, (Exception, GPSyncPushError)>{
      'timeout': (TimeoutException('push'), const GPSyncPushError(retryable, GPTimeoutFailure(), 'timeout')),
      'socket': (const SocketException('offline'), const GPSyncPushError(retryable, GPNetworkFailure(), 'network')),
      'TLS handshake': (const HandshakeException('bad cert'), const GPSyncPushError(retryable, GPNetworkFailure(), 'network')),
      // IOClient's socket failure is a ClientException that also implements SocketException; a bare one (the connection dropped mid-answer)
      // is still retried, under the generic failure, as `lib/` cannot name a dev dependency's type.
      'http ClientException': (http.ClientException('reset'), const GPSyncPushError(retryable, GPUnknownFailure(), 'unknown')),
      '500': (_server('500'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '502 from the gateway': (_server('502'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '503': (_server('503'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '504': (_server('504'), const GPSyncPushError(retryable, GPTimeoutFailure(), 'timeout')),
      '429': (_server('429'), const GPSyncPushError(retryable, GPRateLimitedFailure(), 'rate_limited')),
      'PGRST001 database unreachable': (_server('PGRST001'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      'PGRST003 pool timeout': (_server('PGRST003'), const GPSyncPushError(retryable, GPTimeoutFailure(), 'timeout')),
      '57014 statement timeout': (_server('57014'), const GPSyncPushError(retryable, GPTimeoutFailure(), 'timeout')),
      '40P01 deadlock': (_server('40P01'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '40001 serialization': (_server('40001'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '08006 connection failure': (_server('08006'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '53300 too many connections': (_server('53300'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '57P01 admin shutdown': (_server('57P01'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '55P03 lock not available': (_server('55P03'), const GPSyncPushError(retryable, GPServerFailure(), 'server_error')),
      '401': (_server('401'), const GPSyncPushError(unauthenticated, GPAuthenticationFailure(), 'unauthenticated')),
      'PGRST301 bad JWT': (_server('PGRST301'), const GPSyncPushError(unauthenticated, GPAuthenticationFailure(), 'unauthenticated')),
      'PGRST303 expired JWT': (_server('PGRST303'), const GPSyncPushError(unauthenticated, GPAuthenticationFailure(), 'unauthenticated')),
      '42501 no caller': (_server('42501'), const GPSyncPushError(unauthenticated, GPAuthenticationFailure(), 'unauthenticated')),
      '403': (_server('403'), const GPSyncPushError(refused, GPAuthorizationFailure(), 'forbidden')),
      '400': (_server('400'), const GPSyncPushError(refused, GPUnknownFailure(), 'refused')),
      '404': (_server('404'), const GPSyncPushError(refused, GPUnknownFailure(), 'refused')),
      'PGRST202 function missing': (_server('PGRST202'), const GPSyncPushError(refused, GPUnknownFailure(), 'refused')),
      '22023 not an array': (_server('22023'), const GPSyncPushError(refused, GPUnknownFailure(), 'refused')),
      '54000 batch over 64': (_server('54000'), const GPSyncPushError(refused, GPUnknownFailure(), 'refused')),
      'malformed answer': (const GPMalformedPushResponse(GPPushResponseProblem.badField), const GPSyncPushError(refused, GPUnknownFailure(), 'malformed_response')),
      'body not JSON': (const FormatException('<html>'), const GPSyncPushError(refused, GPUnknownFailure(), 'malformed_response')),
      'postgrest exception with no code': (const PostgrestException(message: 'body'), const GPSyncPushError(retryable, GPUnknownFailure(), 'unknown')),
      'anything else': (Exception('?'), const GPSyncPushError(retryable, GPUnknownFailure(), 'unknown')),
    };

    for (final MapEntry(key: name, value: (error, expected)) in cases.entries) {
      test(name, () => expect(classifyPushError(error), expected));
    }
  });

  group('pushErrorLogCode', () {
    test('is the server’s code, never its message', () {
      expect(pushErrorLogCode(const PostgrestException(message: 'failing row contains (125000)', code: '23514')), '23514');
    });

    test('is the exception’s type when the server sent no code', () {
      expect(pushErrorLogCode(const SocketException('host 10.0.0.1')), 'SocketException');
      expect(pushErrorLogCode(const PostgrestException(message: 'body')), 'PostgrestException');
    });
  });
}
