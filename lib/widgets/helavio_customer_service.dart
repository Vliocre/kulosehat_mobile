import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'helavio_ui.dart';

const helavioAdminPhone = '+6285922069016';
const helavioAdminPhoneDisplay = '+62-859-2206-9016';

Future<void> showHelavioCustomerService(
  BuildContext context, {
  Future<bool> Function(Uri)? openDialer,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  final scale = MediaQuery.sizeOf(context).width / 393;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    barrierColor: const Color(0x80000000),
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24 * scale)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => _CustomerServiceSheet(openDialer: openDialer),
  );
}

class _CustomerServiceSheet extends StatefulWidget {
  final Future<bool> Function(Uri)? openDialer;
  const _CustomerServiceSheet({this.openDialer});

  @override
  State<_CustomerServiceSheet> createState() => _CustomerServiceSheetState();
}

class _CustomerServiceSheetState extends State<_CustomerServiceSheet> {
  bool _opening = false;

  Future<void> _contact() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final uri = Uri(scheme: 'tel', path: helavioAdminPhone);
      final opened =
          await (widget.openDialer?.call(uri) ??
              launchUrl(uri, mode: LaunchMode.externalApplication));
      if (!opened && mounted) await _fallback();
    } catch (_) {
      if (mounted) await _fallback();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _fallback() => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Hubungi admin'),
      content: const Text(
        'Aplikasi telepon tidak dapat dibuka. Kamu bisa menyalin nomor admin: '
        '$helavioAdminPhoneDisplay',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Tutup'),
        ),
        TextButton(
          onPressed: () async {
            await Clipboard.setData(
              const ClipboardData(text: helavioAdminPhone),
            );
            if (dialogContext.mounted) Navigator.pop(dialogContext);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Nomor admin disalin')),
              );
            }
          },
          child: const Text('Salin nomor'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final bottom = MediaQuery.viewPaddingOf(context).bottom;
      final scale = math.min(
        constraints.maxWidth / 393,
        (constraints.maxHeight - bottom) / 177,
      );
      // The Figma panel starts at y675: 177 visible pixels on the 852px frame.
      return Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          key: const ValueKey('customer-service-sheet'),
          width: constraints.maxWidth,
          height: 177 * scale,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 393,
              height: 177,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  helavioAt(
                    177,
                    8,
                    40,
                    5,
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFCECECE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  helavioAt(
                    0,
                    30,
                    393,
                    20,
                    Center(
                      child: helavioText(
                        'Costumer Service',
                        15,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  helavioAt(
                    -5,
                    65,
                    403.001,
                    1,
                    helavioSvg('customer_service_line'),
                  ),
                  helavioAt(
                    -3,
                    119,
                    403.001,
                    1,
                    helavioSvg('customer_service_line'),
                  ),
                  helavioAt(
                    40,
                    80,
                    24,
                    24,
                    helavioSvg('customer_service_phone'),
                  ),
                  helavioAt(
                    74,
                    84,
                    300,
                    18,
                    helavioText(
                      'Hubungi admin ($helavioAdminPhoneDisplay)',
                      13,
                    ),
                  ),
                  helavioAt(
                    20,
                    66,
                    353,
                    53,
                    Semantics(
                      button: true,
                      label: 'Hubungi admin $helavioAdminPhoneDisplay',
                      child: InkWell(
                        key: const ValueKey('customer-service-contact'),
                        onTap: _opening ? null : _contact,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
