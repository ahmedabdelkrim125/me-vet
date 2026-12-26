import 'package:mivet_app/core/utils/number_format.dart';
import 'package:flutter/material.dart';
import 'package:mivet_app/core/theme/app_color_scheme_extension.dart';
import 'package:mivet_app/core/theme/app_text_styles.dart';
import 'package:mivet_app/core/utils/responsive_extension.dart';

class InvoiceQuantityField extends StatefulWidget {
  final double quantity;
  final ValueChanged<double> onQuantityChanged;

  const InvoiceQuantityField({
    super.key,
    required this.quantity,
    required this.onQuantityChanged,
  });

  @override
  State<InvoiceQuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<InvoiceQuantityField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: formatQuantity(widget.quantity));
  }

  @override
  void didUpdateWidget(covariant InvoiceQuantityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final parsed = parseDecimal(_controller.text);
    if (parsed != widget.quantity) {
      _controller.text = formatQuantity(widget.quantity);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 46.w,
      height: 30.h,
      margin: EdgeInsets.symmetric(horizontal: 4.w),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: colors.border),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: AppTextStyles.cairoMedium16
            .copyWith(color: colors.text, fontSize: 12.sp),
        inputFormatters: const [
          DecimalInputFormatter(),
        ],
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (value) {
          final qty = parseDecimal(value);
          if (qty != null && qty > 0) {
            widget.onQuantityChanged(qty);
          }
        },
      ),
    );
  }
}
