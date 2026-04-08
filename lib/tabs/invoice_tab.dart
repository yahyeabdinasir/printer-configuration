import 'package:flutter/material.dart';
import 'package:printerconfiguration/printing/printer_controller.dart';
import 'package:provider/provider.dart';

class InvoiceTab extends StatelessWidget {
  final InvoiceData data;
  final VoidCallback? onPrint;

  const InvoiceTab({
    super.key,
    this.data = InvoiceData.sample,
    this.onPrint,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final printer = context.watch<PrinterController>();
    final subtotal = data.items.fold<double>(
      0,
      (sum, e) => sum + (e.qty * e.unitPrice),
    );
    final tax = subtotal * data.taxRate;
    final total = subtotal + tax;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                _KeyValueRow(label: 'Invoice', value: data.invoiceNo),
                _KeyValueRow(label: 'Date', value: data.dateLabel),
                const Divider(height: 24),
                ...data.items.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ItemRow(item: e),
                  ),
                ),
                const Divider(height: 24),
                _MoneyRow(label: 'Subtotal', amount: subtotal),
                _MoneyRow(label: 'Tax (${(data.taxRate * 100).toStringAsFixed(0)}%)', amount: tax),
                const SizedBox(height: 6),
                _MoneyRow(label: 'Total', amount: total, isEmphasis: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onPrint ??
              () async {
                if (!printer.isConnected) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No printer connected. Go to Settings tab and connect.')),
                  );
                  return;
                }
                try {
                  await printer.printInvoice(data);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invoice sent to printer.')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Print failed: $e')),
                    );
                  }
                }
              },
          icon: const Icon(Icons.print),
          label: Text(printer.isConnected ? 'Print' : 'Connect printer to print'),
        ),
      ],
    );
  }
}

@immutable
class InvoiceData {
  final String title;
  final String invoiceNo;
  final String dateLabel;
  final double taxRate;
  final List<InvoiceLine> items;

  const InvoiceData({
    required this.title,
    required this.invoiceNo,
    required this.dateLabel,
    required this.taxRate,
    required this.items,
  });

  static const sample = InvoiceData(
    title: 'Sample Invoice',
    invoiceNo: '#INV-0001',
    dateLabel: '2026-04-08',
    taxRate: 0.05,
    items: [
      InvoiceLine(name: 'Burger', qty: 2, unitPrice: 3.50),
      InvoiceLine(name: 'Fries', qty: 1, unitPrice: 2.00),
      InvoiceLine(name: 'Soda', qty: 2, unitPrice: 1.25),
    ],
  );
}

@immutable
class InvoiceLine {
  final String name;
  final int qty;
  final double unitPrice;

  const InvoiceLine({
    required this.name,
    required this.qty,
    required this.unitPrice,
  });
}

class _ItemRow extends StatelessWidget {
  final InvoiceLine item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final lineTotal = item.qty * item.unitPrice;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                '${item.qty} × ${_fmtMoney(item.unitPrice)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        Text(_fmtMoney(lineTotal)),
      ],
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  const _KeyValueRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label, style: style)),
        Expanded(child: Text(value, style: style)),
      ],
    );
  }
}

class _MoneyRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isEmphasis;
  const _MoneyRow({
    required this.label,
    required this.amount,
    this.isEmphasis = false,
  });

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyLarge;
    final style = isEmphasis ? base?.copyWith(fontWeight: FontWeight.w700) : base;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(_fmtMoney(amount), style: style),
      ],
    );
  }
}

String _fmtMoney(double value) => '\$${value.toStringAsFixed(2)}';

