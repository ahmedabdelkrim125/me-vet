class InvoiceReturnLine {
  final String productName;
  final double quantity;
  final double unitPrice;
  final double total;

  const InvoiceReturnLine({
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });

  factory InvoiceReturnLine.fromJson(Map<String, dynamic> json) {
    return InvoiceReturnLine(
      productName: json['product_name'] as String? ?? '',
      quantity: (json['quantity'] as num).toDouble(),
      unitPrice: (json['unit_price'] as num).toDouble(),
      total: (json['line_total'] as num).toDouble(),
    );
  }
}

class InvoiceReturn {
  final String code;
  final String invoiceCode;
  final DateTime date;
  final double total;
  final List<InvoiceReturnLine> lines;

  const InvoiceReturn({
    required this.code,
    required this.invoiceCode,
    required this.date,
    required this.total,
    required this.lines,
  });

  factory InvoiceReturn.fromJson(Map<String, dynamic> json) {
    final invoice = json['invoices'] as Map<String, dynamic>?;
    return InvoiceReturn(
      code: json['code'] as String,
      invoiceCode: invoice?['code'] as String? ?? '',
      date: DateTime.parse(json['return_date'] as String).toLocal(),
      total: (json['total_amount'] as num).toDouble(),
      lines: (json['sales_return_items'] as List<dynamic>? ?? const [])
          .map((row) => InvoiceReturnLine.fromJson(row as Map<String, dynamic>))
          .toList(),
    );
  }
}
