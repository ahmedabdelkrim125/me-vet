import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/payment_method.dart';

class CustomerAccountRemoteDataSource {
  const CustomerAccountRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<dynamic>> getCustomerLedger({
    required String customerId,
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      return await _fetchCustomerLedger(
        customerId: customerId,
        from: from,
        to: to,
      );
    } catch (error, stackTrace) {
      if (!_isAuthenticationFailure(error)) rethrow;

      if (kDebugMode) {
        debugPrint(
          '[CustomerLedger] auth failure; attempting one refresh: $error',
        );
        debugPrint('$stackTrace');
      }

      try {
        await _client.auth.refreshSession();
      } catch (refreshError) {
        if (kDebugMode) {
          debugPrint(
            '[CustomerLedger] session refresh failed: $refreshError',
          );
        }

        rethrow;
      }

      return _fetchCustomerLedger(
        customerId: customerId,
        from: from,
        to: to,
      );
    }
  }

  Future<double?> getCustomerCurrentBalance({
    required String customerId,
  }) async {
    try {
      return await _fetchCustomerCurrentBalance(customerId);
    } catch (error, stackTrace) {
      if (!_isAuthenticationFailure(error)) rethrow;

      if (kDebugMode) {
        debugPrint(
          '[CustomerBalance] auth failure; attempting one refresh: $error',
        );
        debugPrint('$stackTrace');
      }

      try {
        await _client.auth.refreshSession();
      } catch (refreshError) {
        if (kDebugMode) {
          debugPrint(
            '[CustomerBalance] session refresh failed: $refreshError',
          );
        }

        rethrow;
      }

      return _fetchCustomerCurrentBalance(customerId);
    }
  }

  Future<String?> getRepresentativeName({
    required String repId,
  }) async {
    try {
      return await _fetchRepresentativeName(repId);
    } catch (error, stackTrace) {
      if (!_isAuthenticationFailure(error)) rethrow;

      if (kDebugMode) {
        debugPrint(
          '[RepresentativeName] auth failure; attempting one refresh: $error',
        );
        debugPrint('$stackTrace');
      }

      try {
        await _client.auth.refreshSession();
      } catch (refreshError) {
        if (kDebugMode) {
          debugPrint(
            '[RepresentativeName] session refresh failed: $refreshError',
          );
        }

        rethrow;
      }

      return _fetchRepresentativeName(repId);
    }
  }

  Future<List<dynamic>> _fetchCustomerLedger({
    required String customerId,
    DateTime? from,
    DateTime? to,
  }) async {
    final result = await _client.rpc(
      'get_customer_ledger',
      params: {
        'p_customer_id': customerId,
        'p_from': from?.toIso8601String(),
        'p_to': to?.toIso8601String(),
      },
    );

    return result as List<dynamic>;
  }

  Future<double?> _fetchCustomerCurrentBalance(
    String customerId,
  ) async {
    final result = await _client.rpc(
      'get_customer_current_balance',
      params: {
        'p_customer_id': customerId,
      },
    );

    if (result == null) return null;
    return (result as num).toDouble();
  }

  Future<String?> _fetchRepresentativeName(String repId) async {
    final result = await _client
        .from('profiles')
        .select('name')
        .eq('id', repId)
        .maybeSingle();

    if (result == null) return null;
    return result['name'] as String?;
  }

  bool _isAuthenticationFailure(Object error) {
    if (error is AuthException) return true;

    if (error is PostgrestException) {
      return error.code == '401' ||
          error.code == 'PGRST301' ||
          error.code == 'PGRST303';
    }

    if (error is FunctionException) {
      return error.status == 401;
    }

    return false;
  }

  Future<Map<String, dynamic>> recordCustomerPayment({
    required String customerId,
    required double amount,
    String? invoiceId,
    required String source,
    String? notes,
  }) async {
    final result = await _client.rpc(
      'record_customer_payment',
      params: {
        'p_customer_id': customerId,
        'p_amount': amount,
        'p_invoice_id': invoiceId,
        'p_source': source,
        'p_notes': notes,
      },
    );

    return result as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> recordCustomerPaymentV2({
    required String customerId,
    required double amount,
    String? invoiceId,
    required String source,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    final result = await _client.rpc(
      'record_customer_payment_v2',
      params: {
        'p_customer_id': customerId,
        'p_amount': amount,
        'p_invoice_id': invoiceId,
        'p_source': source,
        'p_payment_method': paymentMethod.backendValue,
        'p_notes': notes,
      },
    );

    return result as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> recordCustomerAccountPayment({
    required String customerId,
    required double amount,
    required PaymentMethod paymentMethod,
    String? notes,
  }) async {
    final result = await _client.rpc(
      'record_customer_account_payment',
      params: {
        'p_customer_id': customerId,
        'p_amount': amount,
        'p_payment_method': paymentMethod.backendValue,
        'p_notes': notes,
      },
    );

    return result as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> recordCustomerAccountPaymentSplit({
    required String customerId,
    required List<PaymentSplitEntry> payments,
    String? notes,
  }) async {
    final result = await _client.rpc(
      'record_customer_account_payment_split',
      params: {
        'p_customer_id': customerId,
        'p_payments': payments.map((p) => p.toRpcJson()).toList(),
        'p_notes': notes,
      },
    );

    return result as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createSalesReturn({
    required String customerId,
    required String invoiceId,
    required List<Map<String, dynamic>> items,
    required String reason,
    String? notes,
  }) async {
    final result = await _client.rpc(
      'create_sales_return',
      params: {
        'p_customer_id': customerId,
        'p_invoice_id': invoiceId,
        'p_items': items,
        'p_reason': reason,
        'p_notes': notes,
      },
    );

    return result as Map<String, dynamic>;
  }

  Future<Map<String, double>> getReturnedQuantities({
    required String invoiceId,
  }) async {
    final result = await _client
        .from('sales_returns')
        .select('id, sales_return_items(invoice_item_id, quantity)')
        .eq('invoice_id', invoiceId);

    final returnedQuantities = <String, double>{};

    for (final row in result as List<dynamic>) {
      final items = row['sales_return_items'] as List<dynamic>?;

      if (items == null) continue;

      for (final item in items) {
        final itemId = item['invoice_item_id'] as String;
        final quantity = (item['quantity'] as num).toDouble();

        returnedQuantities[itemId] =
            (returnedQuantities[itemId] ?? 0) + quantity;
      }
    }

    return returnedQuantities;
  }
}
