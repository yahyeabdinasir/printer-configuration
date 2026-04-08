import 'package:flutter/material.dart';
import 'package:printerconfiguration/printing/printer_controller.dart';
import 'package:provider/provider.dart';

class PrinterSettingsTab extends StatelessWidget {
  const PrinterSettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final printer = context.watch<PrinterController>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Printer configuration',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  switch (printer.state) {
                    PrinterConnectionState.connected => 'Status: Connected',
                    PrinterConnectionState.connecting => 'Status: Connecting…',
                    _ => 'Status: Disconnected',
                  },
                ),
                if (printer.selectedDevice != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Selected: ${printer.selectedDevice!.name} (${printer.selectedDevice!.address})',
                  ),
                ],
                if (printer.lastError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    printer.lastError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        await printer.ensureBluetoothEnabled();
                        await printer.refreshBondedDevices();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Load paired devices'),
                    ),
                    FilledButton.icon(
                      onPressed: printer.state == PrinterConnectionState.connecting
                          ? null
                          : () async {
                              await printer.connectSelected();
                            },
                      icon: const Icon(Icons.link),
                      label: const Text('Connect'),
                    ),
                    OutlinedButton.icon(
                      onPressed: printer.isConnected ? () async => printer.disconnect() : null,
                      icon: const Icon(Icons.link_off),
                      label: const Text('Disconnect'),
                    ),
                    FilledButton.icon(
                      onPressed: printer.isConnected
                          ? () async {
                              try {
                                await printer.testPrint();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Test print sent.')),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Test print failed: $e')),
                                  );
                                }
                              }
                            }
                          : null,
                      icon: const Icon(Icons.print),
                      label: const Text('Test print'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Paired devices',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              if (printer.bondedDevices.isEmpty)
                const ListTile(
                  title: Text('No paired devices loaded yet.'),
                  subtitle: Text('Tap “Load paired devices”. Pair your printer in Android Bluetooth settings first.'),
                )
              else
                for (final d in printer.bondedDevices)
                  RadioListTile<String>(
                    value: d.address,
                    groupValue: printer.selectedDevice?.address,
                    onChanged: (_) => printer.selectDevice(d),
                    title: Text(d.name),
                    subtitle: Text(d.address),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

