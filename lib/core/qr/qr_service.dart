import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:societybox/core/design_system/app_theme.dart';

/// Reusable bottom sheet for displaying an asset or check-in QR code.
class SbQrDisplaySheet extends StatelessWidget {
  const SbQrDisplaySheet({
    super.key,
    required this.title,
    required this.qrData,
    this.subtitle,
  });

  final String title;
  final String qrData;
  final String? subtitle;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String qrData,
    String? subtitle,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SbQrDisplaySheet(
        title: title,
        qrData: qrData,
        subtitle: subtitle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SbSpacing.xl,
        SbSpacing.sm,
        SbSpacing.xl,
        SbSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: SbSpacing.xs),
            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: SbSpacing.lg),
          Container(
            padding: const EdgeInsets.all(SbSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: qrData,
              version: QrVersions.auto,
              size: 200,
            ),
          ),
          const SizedBox(height: SbSpacing.md),
          SelectableText(
            qrData,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

/// Reusable QR/Barcode scanner screen returning the scanned string.
class SbQrScannerScreen extends StatefulWidget {
  const SbQrScannerScreen({super.key, this.title = 'Scan QR Code'});

  final String title;

  @override
  State<SbQrScannerScreen> createState() => _SbQrScannerScreenState();
}

class _SbQrScannerScreenState extends State<SbQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: MobileScanner(
        controller: _controller,
        onDetect: (capture) {
          if (_handled) return;
          for (final barcode in capture.barcodes) {
            final value = barcode.rawValue;
            if (value != null && value.isNotEmpty) {
              _handled = true;
              Navigator.of(context).pop(value);
              break;
            }
          }
        },
      ),
    );
  }
}
