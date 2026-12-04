import 'dart:convert';
import 'dart:io';

import 'package:clipkeo/services/wallet_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'token': 'test-api-token',
      'user_id': 'test-user-1',
    });
  });

  group('WalletService withdrawal idempotency', () {
    test('retry after timeout reuses the same key and clears it after success', () async {
      final sentKeys = <String>[];
      var attempts = 0;

      final client = MockClient((request) async {
        attempts++;
        final keyEntry = request.headers.entries.firstWhere(
          (entry) => entry.key.toLowerCase() == 'idempotency-key',
        );
        sentKeys.add(keyEntry.value);

        if (attempts == 1) {
          throw const SocketException('simulated connection timeout');
        }

        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Penarikan diterima.',
            'data': {
              'wd_id': 42,
              'idempotent_replay': true,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final firstService = WalletService(client: client);
      final firstResult = await firstService.requestWithdraw(
        amount: '50000',
        methodId: 7,
        pin: '123456',
      );

      expect(firstResult.status, WithdrawalRequestStatus.uncertain);
      expect(await firstService.getPendingWithdrawalAttempt(), isNotNull);

      // Simulate a new auth token after logout/login for the same account.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', 'renewed-api-token');

      // A new service instance must still recover the same account's attempt.
      final retryService = WalletService(client: client);
      final retryResult = await retryService.requestWithdraw(
        amount: '50000',
        methodId: 7,
        pin: '123456',
      );

      expect(retryResult.status, WithdrawalRequestStatus.success);
      expect(retryResult.withdrawalId, 42);
      expect(attempts, 2);
      expect(sentKeys, hasLength(2));
      expect(sentKeys[0], sentKeys[1]);
      expect(await retryService.getPendingWithdrawalAttempt(), isNull);
    });

    test('different details are blocked while an earlier request is uncertain', () async {
      var attempts = 0;

      final client = MockClient((request) async {
        attempts++;
        throw const SocketException('simulated connection timeout');
      });
      addTearDown(client.close);

      final service = WalletService(client: client);
      final firstResult = await service.requestWithdraw(
        amount: '50000',
        methodId: 7,
        pin: '123456',
      );

      expect(firstResult.status, WithdrawalRequestStatus.uncertain);

      final changedPayloadResult = await service.requestWithdraw(
        amount: '60000',
        methodId: 7,
        pin: '123456',
      );

      expect(
        changedPayloadResult.status,
        WithdrawalRequestStatus.pendingRequestMismatch,
      );
      expect(attempts, 1);
    });

    test('invalid PIN response preserves the key for a safe retry', () async {
      final sentKeys = <String>[];
      var attempts = 0;

      final client = MockClient((request) async {
        attempts++;
        sentKeys.add(
          request.headers.entries
              .firstWhere((entry) => entry.key.toLowerCase() == 'idempotency-key')
              .value,
        );

        if (attempts == 1) {
          return http.Response(
            jsonEncode({
              'status': 'error',
              'message': 'PIN transaksi tidak valid.',
            }),
            401,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Penarikan diterima.',
            'data': {'wd_id': 43},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final service = WalletService(client: client);
      final rejected = await service.requestWithdraw(
        amount: '50000',
        methodId: 7,
        pin: '000000',
      );

      expect(rejected.status, WithdrawalRequestStatus.uncertain);
      expect(await service.getPendingWithdrawalAttempt(), isNotNull);

      final retry = await service.requestWithdraw(
        amount: '50000',
        methodId: 7,
        pin: '123456',
      );

      expect(retry.status, WithdrawalRequestStatus.success);
      expect(sentKeys, hasLength(2));
      expect(sentKeys[0], sentKeys[1]);
      expect(await service.getPendingWithdrawalAttempt(), isNull);
    });

    test('definitive insufficient-balance response clears the pending attempt', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'message': 'Saldo tidak mencukupi.',
          }),
          400,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final service = WalletService(client: client);
      final result = await service.requestWithdraw(
        amount: '50000',
        methodId: 7,
        pin: '123456',
      );

      expect(result.status, WithdrawalRequestStatus.rejected);
      expect(await service.getPendingWithdrawalAttempt(), isNull);
    });
  });

  group('WalletService payout methods API', () {
    test('loads the authenticated user payout methods from the website API', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, endsWith('/api/payout-methods'));
        expect(request.headers['Authorization'], 'Bearer test-api-token');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 12,
                'bank_name': 'Bank Test',
                'account_number': '1234567890',
                'account_name': 'Test User',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final service = WalletService(client: client);
      final methods = await service.getPayoutMethods();

      expect(methods, hasLength(1));
      expect(methods.first['id'], 12);
      expect(methods.first['bank_name'], 'Bank Test');
    });

    test('does not turn an API authorization error into an empty bank list', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Unauthenticated.',
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final service = WalletService(client: client);

      await expectLater(
        service.getPayoutMethods(),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Unauthenticated.',
          ),
        ),
      );
    });

    test('returns an empty list only when the API successfully returns no methods', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': true, 'data': []}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(client.close);

      final service = WalletService(client: client);

      expect(await service.getPayoutMethods(), isEmpty);
    });
  });

}
