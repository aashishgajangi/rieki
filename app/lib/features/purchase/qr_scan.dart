import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:zxing2/qrcode.dart' hide BarcodeFormat;

bool get _hasCamera => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// Decodes the first QR code found in an image file (fully offline).
String? decodeQrFromBytes(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) return null;
  // Large photos: scale down for speed; QR still readable.
  final src = image.width > 1600 ? img.copyResize(image, width: 1600) : image;
  final source = RGBLuminanceSource(
    src.width,
    src.height,
    src.convert(numChannels: 4).getBytes(order: img.ChannelOrder.abgr).buffer.asInt32List(),
  );
  for (final binarizer in [HybridBinarizer(source), GlobalHistogramBinarizer(source)]) {
    try {
      return QRCodeReader().decode(BinaryBitmap(binarizer), hints: DecodeHints()..put(DecodeHintType.tryHarder)).text;
    } catch (_) {}
  }
  return null;
}

/// Picks an image (photo, screenshot, WhatsApp image) and reads its QR.
/// Shows a message and returns null if none is found.
Future<String?> pickQrImage(BuildContext context) async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Images',
        extensions: ['png', 'jpg', 'jpeg', 'webp', 'bmp'],
        mimeTypes: ['image/*'],
        uniformTypeIdentifiers: ['public.image'],
      ),
    ],
  );
  if (file == null) return null;
  final v = await compute(decodeQrFromBytes, await file.readAsBytes());
  if (v == null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No QR code found in that image. Try a closer or clearer photo.')),
    );
  }
  return v;
}

/// Returns the text inside a QR: camera on phones, image file or paste on
/// desktop. Null if cancelled.
Future<String?> scanQr(BuildContext context) async {
  if (_hasCamera) {
    return Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const _CameraScanPage()));
  }
  return showDialog<String>(context: context, builder: (_) => const _DesktopQrDialog());
}

class _CameraScanPage extends StatefulWidget {
  const _CameraScanPage();
  @override
  State<_CameraScanPage> createState() => _CameraScanPageState();
}

class _CameraScanPageState extends State<_CameraScanPage> {
  final controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool done = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan e-invoice QR'),
        actions: [
          IconButton(
            tooltip: 'Choose photo',
            onPressed: () async {
              final v = await pickQrImage(context);
              if (v != null && context.mounted && !done) {
                done = true;
                Navigator.of(context).pop(v);
              }
            },
            icon: const Icon(Icons.photo_library_outlined),
          ),
          IconButton(
            tooltip: 'Torch',
            onPressed: () => controller.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: (capture) {
              final v = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
              if (v != null && !done) {
                done = true;
                Navigator.of(context).pop(v);
              }
            },
          ),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            right: 24,
            bottom: 40,
            child: Text(
              'Point at the QR code on the top-right of the supplier\'s tax invoice. '
              'Big e-invoice QRs are dense — hold steady and close.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, shadows: [Shadow(blurRadius: 6)]),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopQrDialog extends StatefulWidget {
  const _DesktopQrDialog();
  @override
  State<_DesktopQrDialog> createState() => _DesktopQrDialogState();
}

class _DesktopQrDialogState extends State<_DesktopQrDialog> {
  final text = TextEditingController();
  String? error;
  bool busy = false;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Images', extensions: ['png', 'jpg', 'jpeg', 'webp', 'bmp'], mimeTypes: ['image/*']),
      ],
    );
    if (file == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    final bytes = await file.readAsBytes();
    final v = await compute(decodeQrFromBytes, bytes);
    if (!mounted) return;
    if (v == null) {
      setState(() {
        busy = false;
        error = 'No QR code found in that image. Crop closer to the QR, or use a clearer photo/screenshot.';
      });
    } else {
      Navigator.of(context).pop(v);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Read e-invoice QR'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.tonalIcon(
              onPressed: busy ? null : _pickImage,
              icon: busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.image_outlined),
              label: const Text('Choose photo / screenshot of the bill'),
            ),
            const SizedBox(height: 16),
            const Text('…or paste the QR text (from a phone scanner app):'),
            const SizedBox(height: 8),
            TextField(
              controller: text,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'eyJhbGciOi…'),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => text.text.trim().isEmpty ? null : Navigator.pop(context, text.text.trim()),
          child: const Text('Use pasted text'),
        ),
      ],
    );
  }
}
