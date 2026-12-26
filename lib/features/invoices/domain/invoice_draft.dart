import '../../inventory/domain/models/product_model.dart';

class CustomerProductPrice {
  final String customerId;
  final String productId;
  final double lastPrice;

  const CustomerProductPrice({
    required this.customerId,
    required this.productId,
    required this.lastPrice,
  });

  factory CustomerProductPrice.fromJson(Map<String, dynamic> json) {
    return CustomerProductPrice(
      customerId: json['customer_id'] as String,
      productId: json['product_id'] as String,
      lastPrice: (json['last_price'] as num).toDouble(),
    );
  }
}

class InvoiceItemDraft {
  final String? invoiceItemId;
  final String? productId;
  final ProductModel product;
  double quantity;
  double unitPrice;
  final double? previousCustomerPrice;

  InvoiceItemDraft({
    required this.product,
    this.productId,
    this.invoiceItemId,
    this.quantity = 1,
    required this.unitPrice,
    this.previousCustomerPrice,
  });

  double get total => unitPrice * quantity;

  Map<String, dynamic> toRpcJson() {
    final json = <String, dynamic>{
      if (invoiceItemId != null) 'invoice_item_id': invoiceItemId,
      'product_name': product.name,
      'unit_price': unitPrice,
      'quantity': quantity,
    };

    if (productId != null && productId!.isNotEmpty) {
      json['product_id'] = productId;
    }

    return json;
  }
}

class InvoiceDraft {
  static const int itemsPerPage = 15;

  final List<InvoiceItemDraft> items = [];

  static int pageCountFor(int itemCount) =>
      itemCount == 0 ? 1 : (itemCount / itemsPerPage).ceil();

  static List<InvoiceItemDraft> pageOf(List<InvoiceItemDraft> items, int page) {
    if (page < 1) return [];

    final start = (page - 1) * itemsPerPage;
    if (start >= items.length) return [];

    final end = (start + itemsPerPage).clamp(0, items.length);
    return items.sublist(start, end);
  }

  int get pageCount => pageCountFor(items.length);

  List<InvoiceItemDraft> itemsForPage(int page) => pageOf(items, page);

  void remove(InvoiceItemDraft item) {
    items.remove(item);
  }
}

double suggestedPrice(
  ProductModel product,
  Map<String, CustomerProductPrice> prices,
) {
  return prices[product.id]?.lastPrice ?? product.basePrice;
}
