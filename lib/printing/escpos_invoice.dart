import 'dart:typed_data';

import 'package:esc_pos_utils/esc_pos_utils.dart';
import 'package:printerconfiguration/tabs/invoice_tab.dart';

/// Builds ESC/POS bytes for a typical 80mm receipt printer.
/// Most Bixolon Bluetooth printers support ESC/POS-compatible commands.
Future<Uint8List> buildInvoiceReceiptBytes(InvoiceData data) async {
  final profile = await CapabilityProfile.load();
  final gen = Generator(PaperSize.mm80, profile);

  final bytes = <int>[];

  bytes.addAll(gen.reset());
  bytes.addAll(gen.text(
    data.title,
    styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2),
  ));
  bytes.addAll(gen.emptyLines(1));

  bytes.addAll(gen.row([
    PosColumn(text: 'Invoice:', width: 4, styles: const PosStyles(bold: true)),
    PosColumn(text: data.invoiceNo, width: 8),
  ]));
  bytes.addAll(gen.row([
    PosColumn(text: 'Date:', width: 4, styles: const PosStyles(bold: true)),
    PosColumn(text: data.dateLabel, width: 8),
  ]));

  bytes.addAll(gen.hr());

  for (final item in data.items) {
    final lineTotal = item.qty * item.unitPrice;
    bytes.addAll(gen.row([
      PosColumn(text: item.name, width: 7, styles: const PosStyles(bold: true)),
      PosColumn(text: _money(lineTotal), width: 5, styles: const PosStyles(align: PosAlign.right)),
    ]));
    bytes.addAll(gen.row([
      PosColumn(text: '${item.qty} x ${_money(item.unitPrice)}', width: 12),
    ]));
  }

  bytes.addAll(gen.hr());

  final subtotal = data.items.fold<double>(0, (sum, e) => sum + (e.qty * e.unitPrice));
  final tax = subtotal * data.taxRate;
  final total = subtotal + tax;

  bytes.addAll(_totalsRow(gen, 'Subtotal', subtotal));
  bytes.addAll(_totalsRow(gen, 'Tax', tax));
  bytes.addAll(gen.row([
    PosColumn(text: 'TOTAL', width: 6, styles: const PosStyles(bold: true, height: PosTextSize.size2)),
    PosColumn(
      text: _money(total),
      width: 6,
      styles: const PosStyles(align: PosAlign.right, bold: true, height: PosTextSize.size2),
    ),
  ]));

  bytes.addAll(gen.emptyLines(1));
  bytes.addAll(gen.text('Thank you!', styles: const PosStyles(align: PosAlign.center)));
  bytes.addAll(gen.emptyLines(2));
  bytes.addAll(gen.cut());

  return Uint8List.fromList(bytes);
}

List<int> _totalsRow(Generator gen, String label, double amount) {
  return gen.row([
    PosColumn(text: label, width: 6),
    PosColumn(text: _money(amount), width: 6, styles: const PosStyles(align: PosAlign.right)),
  ]);
}

String _money(double v) => '\$${v.toStringAsFixed(2)}';

