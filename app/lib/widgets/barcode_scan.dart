import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:rieki_core/rieki_core.dart';

/// Phones and tablets have a camera to scan with; desktops use a USB scanner.
bool get canScanWithCamera => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// What happened to a scanned code (shown on the camera screen).
class ScanResult {
  final bool ok;
  final String message;
  const ScanResult(this.ok, this.message);
}

/// Product barcodes: EAN/UPC must pass the GS1 check digit, so a misread
/// digit is never accepted; Code 128 is taken as read.
const _formats = [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE, BarcodeFormat.code128];

/// One scan: returns the code (for filling in a product's barcode).
Future<String?> scanBarcodeOnce(BuildContext context) => Navigator.of(context).push<String>(
  MaterialPageRoute(builder: (_) => const BarcodeScanPage(title: 'Scan product barcode')),
);

/// Camera scanner. With [onCode] it keeps scanning (billing: scan item after
/// item) and shows what each code did; without, it returns the first code.
class BarcodeScanPage extends StatefulWidget {
  final String title;
  final ScanResult Function(String code)? onCode;
  const BarcodeScanPage({super.key, required this.title, this.onCode});

  @override
  State<BarcodeScanPage> createState() => _BarcodeScanPageState();
}

class _BarcodeScanPageState extends State<BarcodeScanPage> {
  final controller = MobileScannerController(formats: _formats, detectionSpeed: DetectionSpeed.normal);
  String? _seen; // last code read; needs two matching reads to count
  DateTime _seenAt = DateTime(2000);
  String? _taken; // last code acted on, ignored for a moment (no double adds)
  DateTime _takenAt = DateTime(2000);
  ScanResult? last;
  int count = 0;
  bool done = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  bool _valid(Barcode b) {
    final v = b.rawValue;
    if (v == null || v.isEmpty) return false;
    return switch (b.format) {
      BarcodeFormat.ean13 || BarcodeFormat.ean8 || BarcodeFormat.upcA => validGtin(v),
      _ => true,
    };
  }

  void _detect(BarcodeCapture capture) {
    if (done) return;
    final b = capture.barcodes.where(_valid).firstOrNull;
    if (b == null) return;
    final code = b.rawValue!;
    final now = DateTime.now();
    // Accuracy: the same code must be read twice in a row.
    if (code != _seen || now.difference(_seenAt) > const Duration(milliseconds: 1500)) {
      _seen = code;
      _seenAt = now;
      return;
    }
    _seenAt = now;
    // Holding the same pack in view must not add it again and again.
    if (code == _taken && now.difference(_takenAt) < const Duration(milliseconds: 1800)) {
      _takenAt = now;
      return;
    }
    _taken = code;
    _takenAt = now;
    _seen = null;
    HapticFeedback.mediumImpact();
    SystemSound.play(SystemSoundType.click);
    final f = widget.onCode;
    if (f == null) {
      done = true;
      Navigator.of(context).pop(code);
      return;
    }
    final r = f(code);
    setState(() {
      last = r;
      if (r.ok) count++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(tooltip: 'Torch', onPressed: () => controller.toggleTorch(), icon: const Icon(Icons.flashlight_on_outlined)),
          if (widget.onCode != null) TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final w = Rect.fromCenter(center: Offset(box.maxWidth / 2, box.maxHeight * 0.38), width: box.maxWidth * 0.82, height: 170);
          return Stack(
            children: [
              MobileScanner(controller: controller, scanWindow: w, onDetect: _detect),
              Positioned.fromRect(
                rect: w,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 3),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(child: Container(height: 2, color: Colors.redAccent.withValues(alpha: 0.8))),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                top: w.bottom + 18,
                child: const Text(
                  'Keep the barcode inside the box, along the red line. Hold steady — it reads by itself.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, shadows: [Shadow(blurRadius: 6)]),
                ),
              ),
              if (last != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 28,
                  child: Material(
                    color: last!.ok ? const Color(0xFF1F7A4D) : const Color(0xFFB3261E),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(last!.ok ? Icons.check_circle : Icons.error_outline, color: Colors.white),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              last!.message + (last!.ok && count > 1 ? '  ·  $count scanned' : ''),
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
