import 'package:flutter/material.dart';
import 'package:printerconfiguration/printing/printer_controller.dart';
import 'package:printerconfiguration/tabs/invoice_tab.dart';
import 'package:printerconfiguration/tabs/printer_settings_tab.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PrinterController(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Printer Configuration',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: const MyHome(),
      ),
    );
  }
}

class MyHome extends StatefulWidget {
  const MyHome({super.key});

  @override
  State<MyHome> createState() => _MyHomeState();
}

class _MyHomeState extends State<MyHome> {
  int _index = 0;

  static const _pages = <Widget>[
    InvoiceTab(),
    PrinterSettingsTab(),
  ];

  String get _title => switch (_index) {
        0 => 'Invoice',
        _ => 'Printer Settings',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        centerTitle: true,
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: _pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Invoice',
          ),
          NavigationDestination(
            icon: Icon(Icons.print),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
