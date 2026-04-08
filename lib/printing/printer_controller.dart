import 'dart:async';
import 'dart:typed_data';

import 'package:esc_pos_utils/esc_pos_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial_plus/flutter_bluetooth_serial_plus.dart';
import 'package:printerconfiguration/printing/escpos_invoice.dart';
import 'package:printerconfiguration/tabs/invoice_tab.dart';

enum PrinterConnectionState {
  disconnected,
  connecting,
  connected,
}

@immutable
class PrinterDevice {
  final String name;
  final String address;
  final bool isBonded;

  const PrinterDevice({
    required this.name,
    required this.address,
    required this.isBonded,
  });

  factory PrinterDevice.fromBt(BluetoothDevice d) => PrinterDevice(
        name: (d.name?.trim().isNotEmpty ?? false) ? d.name!.trim() : 'Unknown device',
        address: d.address,
        isBonded: d.isBonded,
      );
}

class PrinterController extends ChangeNotifier {
  PrinterConnectionState _state = PrinterConnectionState.disconnected;
  PrinterConnectionState get state => _state;

  List<PrinterDevice> _bonded = const [];
  List<PrinterDevice> get bondedDevices => _bonded;

  PrinterDevice? _selected;
  PrinterDevice? get selectedDevice => _selected;

  BluetoothConnection? _connection;
  StreamSubscription<Uint8List>? _inputSub;

  String? _lastError;
  String? get lastError => _lastError;

  bool get isConnected => _state == PrinterConnectionState.connected;

  Future<void> ensureBluetoothEnabled() async {
    final enabled = await FlutterBluetoothSerial.instance.isEnabled ?? false;
    if (!enabled) {
      await FlutterBluetoothSerial.instance.requestEnable();
    }
  }

  Future<void> refreshBondedDevices() async {
    _lastError = null;
    try {
      final devices = await FlutterBluetoothSerial.instance.getBondedDevices();
      _bonded = devices.map(PrinterDevice.fromBt).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      notifyListeners();
    } catch (e) {
      _lastError = 'Failed to load paired devices: $e';
      notifyListeners();
    }
  }

  void selectDevice(PrinterDevice? device) {
    _selected = device;
    notifyListeners();
  }

  Future<void> connectSelected() async {
    final device = _selected;
    if (device == null) {
      _lastError = 'Select a printer first.';
      notifyListeners();
      return;
    }

    if (_state == PrinterConnectionState.connected) {
      await disconnect();
    }

    _lastError = null;
    _state = PrinterConnectionState.connecting;
    notifyListeners();

    try {
      await ensureBluetoothEnabled();
      final conn = await BluetoothConnection.toAddress(device.address);
      _connection = conn;

      _inputSub?.cancel();
      _inputSub = conn.input?.listen(
        (_) {},
        onDone: _handleDisconnected,
      );

      _state = PrinterConnectionState.connected;
      notifyListeners();
    } catch (e) {
      _connection = null;
      _state = PrinterConnectionState.disconnected;
      _lastError = 'Failed to connect: $e';
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    _lastError = null;
    try {
      _inputSub?.cancel();
      _inputSub = null;
      await _connection?.close();
      _connection = null;
    } finally {
      _state = PrinterConnectionState.disconnected;
      notifyListeners();
    }
  }

  Future<void> send(Uint8List bytes) async {
    final conn = _connection;
    if (conn == null || !conn.isConnected) {
      _lastError = 'Printer not connected.';
      _state = PrinterConnectionState.disconnected;
      notifyListeners();
      throw StateError('Printer not connected');
    }

    conn.output.add(bytes);
    await conn.output.allSent;
  }

  Future<void> printInvoice(InvoiceData invoice) async {
    final bytes = await buildInvoiceReceiptBytes(invoice);
    await send(bytes);
  }

  Future<void> testPrint() async {
    final profile = await CapabilityProfile.load();
    final gen = Generator(PaperSize.mm80, profile);
    final bytes = <int>[]
      ..addAll(gen.reset())
      ..addAll(gen.text('BIXOLON / Bluetooth Test', styles: const PosStyles(bold: true)))
      ..addAll(gen.text('If you can read this, printing works.'))
      ..addAll(gen.emptyLines(2))
      ..addAll(gen.cut());
    await send(Uint8List.fromList(bytes));
  }

  void _handleDisconnected() {
    _connection = null;
    _state = PrinterConnectionState.disconnected;
    notifyListeners();
  }

  @override
  void dispose() {
    _inputSub?.cancel();
    _connection?.dispose();
    super.dispose();
  }
}

