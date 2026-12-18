import '../../core/services.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scandine/features/menu/menu_page.dart';
import 'package:scandine/data/repositories/auth_repository.dart';

class TableScanPage extends ConsumerStatefulWidget {
  const TableScanPage({super.key, this.initialTableId});

  final String? initialTableId;

  @override
  ConsumerState<TableScanPage> createState() => _TableScanPageState();
}

class _TableScanPageState extends ConsumerState<TableScanPage> {
  bool scanned = false;
  bool signingIn = false;
  bool torchEnabled = false;
  final TextEditingController tableController = TextEditingController();
  late final MobileScannerController scannerController;

  @override
  void initState() {
    super.initState();
    scannerController = MobileScannerController(
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.normal,
    );
    final initialTableId = widget.initialTableId;
    if (initialTableId != null) {
      tableController.text = initialTableId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) handleScan(initialTableId);
      });
    }
  }

  @override
  void dispose() {
    tableController.dispose();
    scannerController.dispose();
    super.dispose();
  }

  Future<void> handleScan(String tableId) async {
    if (scanned) return;
    final normalizedTableId = tableId.trim();
    if (normalizedTableId.isEmpty ||
        normalizedTableId.contains('/') ||
        normalizedTableId.length > 128) {
      showError('Please enter or scan a table number.');
      return;
    }

    setState(() {
      scanned = true;
      signingIn = true;
    });

    try {
      await ref.read(authRepositoryProvider).ensureAnonymousCustomer();
      final tableSnapshot = await FirebaseFirestore.instance
          .collection('tables')
          .doc(normalizedTableId)
          .get();
      final tableData = tableSnapshot.data();

      if (!tableSnapshot.exists || tableData?['active'] != true) {
        if (!mounted) return;
        setState(() {
          scanned = false;
          signingIn = false;
        });
        showError(
          'Unknown or inactive table. Please check the code and try again.',
        );
        return;
      }

      if (!mounted) return;
      logEvent('scan_success');
      HapticFeedback.mediumImpact();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MenuPage(tableId: normalizedTableId)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        scanned = false;
        signingIn = false;
      });
      showError('Unable to start table session: $error');
    }
  }

  void showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> toggleTorch() async {
    await scannerController.toggleTorch();
    if (!mounted) return;
    setState(() => torchEnabled = !torchEnabled);
  }

  Future<void> submitManualTable() async {
    await handleScan(tableController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan table QR"),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: torchEnabled ? "Turn torch off" : "Turn torch on",
            onPressed: signingIn ? null : toggleTorch,
            icon: Icon(torchEnabled ? Icons.flash_on : Icons.flash_off),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: scannerController,
            onDetect: (BarcodeCapture capture) {
              if (scanned) return;

              for (final barcode in capture.barcodes) {
                final String? value = barcode.rawValue;

                if (value != null && value.isNotEmpty) {
                  handleScan(value);
                  break;
                }
              }
            },
          ),
          IgnorePointer(
            child: Center(
              child: FractionallySizedBox(
                widthFactor: .68,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        width: 3,
                        color: Theme.of(context).colorScheme.primaryContainer,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text('Centre the table QR here'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: tableController,
                          enabled: !signingIn,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: "Table number",
                            hintText: "Enter table ID",
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => submitManualTable(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: signingIn ? null : submitManualTable,
                          child: const Text("Open"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (signingIn)
            const ColoredBox(
              color: Color(0x66000000),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
