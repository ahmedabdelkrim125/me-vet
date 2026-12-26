import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/invoice_return.dart';

class SalesReturnsRepository {
  SalesReturnsRepository._();

  static final SalesReturnsRepository instance = SalesReturnsRepository._();

  Future<List<InvoiceReturn>> getForInvoice(String invoiceId) =>
      _getBy('invoice_id', invoiceId);

  Future<List<InvoiceReturn>> getForCustomer(String customerId) =>
      _getBy('customer_id', customerId);

  Future<List<InvoiceReturn>> _getBy(String column, String value) async {
    final rows = await Supabase.instance.client
        .from('sales_returns')
        .select(
          'code, return_date, total_amount, invoices(code), '
          'sales_return_items(product_name, quantity, unit_price, line_total)',
        )
        .eq(column, value)
        .order('return_date', ascending: false);
    return rows.map(InvoiceReturn.fromJson).toList();
  }
}
