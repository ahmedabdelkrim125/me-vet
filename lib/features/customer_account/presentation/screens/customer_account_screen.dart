import 'package:mivet_app/core/utils/number_format.dart';
import 'package:mivet_app/core/network/cached_http_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mivet_app/core/di/service_locator.dart';
import 'package:mivet_app/core/errors/app_toast.dart';
import 'package:mivet_app/core/theme/app_color_scheme_extension.dart';
import 'package:mivet_app/core/theme/app_text_styles.dart';
import 'package:mivet_app/core/utils/responsive_extension.dart';
import '../../presentation/cubit/customer_account_cubit.dart';
import '../../presentation/cubit/customer_account_state.dart';
import '../widgets/account_summary_card.dart';
import '../widgets/collection_receipt_preview.dart';
import '../widgets/payment_dialog.dart';
import '../widgets/refund_credit_dialog.dart';
import '../widgets/transaction_list.dart';
import 'customer_invoices_screen.dart';
import 'customer_statement_pdf_screen.dart';
import 'sales_return_screen.dart';

class CustomerAccountScreen extends StatelessWidget {
  final String customerId;
  final String customerName;
  final double? fallbackBalance;

  const CustomerAccountScreen({
    super.key,
    required this.customerId,
    required this.customerName,
    this.fallbackBalance,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CustomerAccountCubit>()
        ..init(
          customerId: customerId,
          customerName: customerName,
          fallbackBalance: fallbackBalance,
        ),
      child: const _CustomerAccountView(),
    );
  }
}

class _CustomerAccountView extends StatelessWidget {
  const _CustomerAccountView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: BlocConsumer<CustomerAccountCubit, CustomerAccountState>(
          listenWhen: (p, c) =>
              p.actionStatus != c.actionStatus ||
              p.ledgerError != c.ledgerError,
          listener: (context, state) {
            final cubit = context.read<CustomerAccountCubit>();

            if (state.ledgerError != null) {
              showAppError(context, state.ledgerError!);
              cubit.acknowledgeLedgerError();
            } else if (state.actionStatus ==
                    CustomerAccountActionStatus.success &&
                state.actionSuccessMessage != null) {
              showAppSuccess(context, state.actionSuccessMessage!);
              cubit.acknowledgeAction();
            } else if (state.actionStatus ==
                    CustomerAccountActionStatus.failure &&
                state.actionError != null) {
              showAppError(context, state.actionError!);
              cubit.acknowledgeAction();
            }
          },
          builder: (context, state) {
            return Column(
              children: [
                _Header(customerName: state.customerName),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () {
                      CachedHttpClient.instance.clear();
                      return context.read<CustomerAccountCubit>().refresh();
                    },
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 30.h),
                      children: [
                        AccountSummaryCard(
                          customerName: state.customerName,
                          balance: state.balance,
                        ),
                        SizedBox(height: 14.h),
                        _ActionsBar(
                          customerId: state.customerId,
                          customerName: state.customerName,
                          balance: state.balance,
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'حركة الحساب',
                          style: AppTextStyles.cairoMedium16.copyWith(
                            color: colors.text,
                            fontSize: 13.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        TransactionList(
                          transactions: state.ledger?.transactions ?? const [],
                          isLoading: state.isLoading,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String customerName;

  const _Header({required this.customerName});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      color: colors.surface,
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 16.w, 16.h),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(
              Icons.arrow_forward,
              color: colors.primary,
              size: 22.sp,
            ),
          ),
          Expanded(
            child: Text(
              'الحساب والمعاملات — $customerName',
              style: AppTextStyles.cairoBold18.copyWith(
                color: colors.primary,
                fontSize: 15.sp,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionsBar extends StatelessWidget {
  final String customerId;
  final String customerName;
  final double balance;

  const _ActionsBar({
    required this.customerId,
    required this.customerName,
    required this.balance,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CustomerAccountCubit>();

    final actions = Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => _collect(context, cubit),
            child: const Text('تحصيل'),
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context)
                .push(
                  MaterialPageRoute(
                    builder: (_) => BlocProvider.value(
                      value: cubit,
                      child: SalesReturnScreen(
                        customerId: customerId,
                        customerName: customerName,
                      ),
                    ),
                  ),
                )
                .then((_) => cubit.refresh()),
            child: const Text('مرتجع مبيعات'),
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _openStatement(context, cubit),
            child: const Text(
              'كشف حساب آخر 6 شهور',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );

    if (balance >= 0) return actions;

    return Column(
      children: [
        actions,
        SizedBox(height: 10.h),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _refund(context, cubit),
            icon: const Icon(Icons.payments_outlined, size: 18),
            label: Text(
                'رد رصيد للعميل (${formatDecimal(balance.abs())} ج.م)'),
          ),
        ),
      ],
    );
  }

  Future<void> _refund(
    BuildContext context,
    CustomerAccountCubit cubit,
  ) async {
    final done = await showRefundCreditDialog(
      context,
      customerId: customerId,
      customerName: customerName,
      credit: balance.abs(),
    );
    if (done == true && context.mounted) {
      showAppSuccess(context, 'تم رد المبلغ للعميل');
      await cubit.refresh();
    }
  }

  Future<void> _collect(
    BuildContext context,
    CustomerAccountCubit cubit,
  ) async {
    await showPaymentDialog(context);
    if (!context.mounted) return;

    final state = cubit.state;

    if (state.receipt != null) {
      await showCollectionReceiptPreview(context, state.receipt!);
      cubit.acknowledgeReceipt();
    } else if (state.receiptError != null) {
      if (context.mounted) showAppError(context, state.receiptError!);
      cubit.acknowledgeReceipt();
    }
  }

  Future<void> _openStatement(
    BuildContext context,
    CustomerAccountCubit cubit,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CustomerInvoicesScreen(
          customerId: customerId,
          customerName: customerName,
          currentBalance: cubit.state.balance,
          onExportPdf: () => _openStatementPdf(context, cubit),
        ),
      ),
    );
    if (!cubit.isClosed) await cubit.refresh();
  }

  void _openStatementPdf(BuildContext context, CustomerAccountCubit cubit) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const CustomerStatementPdfScreen(),
        ),
      ),
    );
  }
}
