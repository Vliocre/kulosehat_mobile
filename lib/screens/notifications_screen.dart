import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/notification_inbox.dart';
import '../widgets/helavio_ui.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.inbox,
    required this.onBack,
  });
  final NotificationInbox inbox;
  final VoidCallback onBack;
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  int _tab = 0;
  static const _dark = Color(0xFF0F6055);
  static const _categories = [
    null,
    NoticeCategory.update,
    NoticeCategory.transaction,
  ];

  Widget _scaled(double height, double scale, Widget child) => SizedBox(
    height: height * scale,
    width: 393 * scale,
    child: FittedBox(
      alignment: Alignment.topCenter,
      child: SizedBox(width: 393, height: height, child: child),
    ),
  );

  Widget _button(
    String key,
    double x,
    double y,
    double w,
    double h,
    VoidCallback onTap,
  ) => helavioAt(
    x,
    y,
    w,
    h,
    Semantics(
      button: true,
      label: key,
      child: InkWell(
        key: ValueKey(key),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
      ),
    ),
  );

  Future<void> _read([HelavioNotice? notice]) async {
    try {
      await widget.inbox.markRead(notice);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status belum tersimpan. Coba lagi.')),
        );
      }
    }
  }

  void _detail(HelavioNotice notice) {
    _read(notice);
    final size = MediaQuery.sizeOf(context);
    final scale = math.min(size.width / 393, (size.height - 48) / 515);
    showDialog<void>(
      context: context,
      barrierColor: const Color(0x80000000),
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7 * scale),
        ),
        child: SizedBox(
          width: 323 * scale,
          height: 515 * scale,
          child: FittedBox(
            child: SizedBox(
              width: 323,
              height: 515,
              child: Stack(
                children: [
                  helavioAt(
                    20,
                    28,
                    283,
                    390,
                    SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          helavioText(
                            notice.title,
                            13,
                            weight: FontWeight.w600,
                          ),
                          const SizedBox(height: 13),
                          helavioText(
                            notice.description,
                            8,
                            weight: FontWeight.w400,
                          ),
                        ],
                      ),
                    ),
                  ),
                  helavioAt(
                    27,
                    452,
                    269,
                    39,
                    Material(
                      color: _dark,
                      borderRadius: BorderRadius.circular(7),
                      child: InkWell(
                        key: const ValueKey('notification-detail-ok'),
                        onTap: () => Navigator.pop(context),
                        child: Center(
                          child: helavioText(
                            'OK',
                            15,
                            color: Colors.white,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _settings() {
    final scale = MediaQuery.sizeOf(context).width / 393;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: const Color(0x80000000),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24 * scale)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewPaddingOf(sheetContext).bottom,
        ),
        child: _scaled(
          177,
          scale,
          Stack(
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
                  child: helavioText('Pengaturan', 15, weight: FontWeight.w700),
                ),
              ),
              helavioAt(
                -5,
                65,
                403.001,
                1,
                helavioSvg('notification_sheet_line'),
              ),
              helavioAt(
                -3,
                119,
                403.001,
                1,
                helavioSvg('notification_sheet_line'),
              ),
              helavioAt(
                38.386,
                85,
                21.2258,
                16,
                helavioSvg('notification_eye'),
              ),
              helavioAt(
                70,
                85,
                275,
                18,
                helavioText('Tandai semua sudah dibaca', 13),
              ),
              _button('notification-mark-all-read', 20, 66, 353, 53, () {
                Navigator.pop(sheetContext);
                _read();
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.inbox,
    builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = math.min(
            constraints.maxWidth / 393,
            (constraints.maxHeight - MediaQuery.paddingOf(context).top) / 400,
          );
          final inset = MediaQuery.paddingOf(context).top;
          final items = widget.inbox.notices
              .where((n) => _tab == 0 || n.category == _categories[_tab])
              .toList();
          return ColoredBox(
            color: const Color(0xFFF4F8F7),
            child: Stack(
              children: [
                Positioned(
                  top: -194 * scale,
                  left: 0,
                  right: 0,
                  height: 291 * scale + inset,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0B6357), Color(0xFF0F796B)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x300B6357),
                          offset: Offset(0, 3),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _scaled(
                        97,
                        scale,
                        Stack(
                          children: [
                            helavioAt(
                              164,
                              23,
                              90,
                              20,
                              helavioText(
                                'Notifikasi',
                                14,
                                color: Colors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                            helavioAt(
                              25,
                              19,
                              25,
                              25,
                              helavioSvg('notification_back'),
                            ),
                            _button(
                              'notification-back',
                              16,
                              10,
                              44,
                              44,
                              widget.onBack,
                            ),
                            helavioAt(
                              343,
                              19,
                              25,
                              25,
                              helavioSvg('notification_circle'),
                            ),
                            helavioAt(
                              348,
                              24,
                              15,
                              15,
                              helavioSvg('notification_settings'),
                            ),
                            _button(
                              'notification-settings',
                              334,
                              10,
                              44,
                              44,
                              _settings,
                            ),
                            helavioAt(
                              0,
                              59,
                              393,
                              29,
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    left: 18,
                                    right: 18,
                                  ),
                                  child: Row(
                                    children: [
                                      for (var i = 0; i < 3; i++) ...[
                                        if (i > 0)
                                          SizedBox(width: i == 1 ? 3 : 4),
                                        _chip(i),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.only(top: 24 * scale),
                          children: [
                            if (items.isEmpty)
                              Padding(
                                padding: EdgeInsets.all(24 * scale),
                                child: Text(
                                  'Belum ada notifikasi ${_tab == 2 ? 'transaksi' : 'pembaruan'}.',
                                  style: TextStyle(
                                    fontSize: 11 * scale,
                                    color: const Color(0xFF707070),
                                  ),
                                ),
                              ),
                            for (final notice in items)
                              _scaled(
                                100,
                                scale,
                                Stack(
                                  children: [
                                    helavioAt(
                                      23,
                                      0,
                                      349,
                                      22,
                                      helavioText(
                                        notice.title,
                                        13,
                                        weight: widget.inbox.isRead(notice)
                                            ? FontWeight.w500
                                            : FontWeight.w600,
                                        lines: 1,
                                      ),
                                    ),
                                    helavioAt(
                                      23,
                                      28,
                                      349,
                                      21,
                                      helavioText(
                                        notice.description,
                                        8,
                                        weight: FontWeight.w400,
                                        lines: 2,
                                      ),
                                    ),
                                    helavioAt(
                                      23,
                                      53,
                                      349,
                                      12,
                                      helavioText(
                                        notice.dateLabel,
                                        8,
                                        color: const Color(0xFF707070),
                                        weight: FontWeight.w400,
                                      ),
                                    ),
                                    helavioAt(
                                      23,
                                      75,
                                      349.001,
                                      1,
                                      helavioSvg('line10'),
                                    ),
                                    _button(
                                      'notification-${notice.id}',
                                      23,
                                      0,
                                      349,
                                      76,
                                      () => _detail(notice),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _chip(int index) {
    final selected = _tab == index;
    final count = widget.inbox.unreadFor(_categories[index]);
    return Material(
      color: selected ? Colors.white : _dark,
      borderRadius: BorderRadius.circular(55),
      child: InkWell(
        key: ValueKey('notification-tab-$index'),
        borderRadius: BorderRadius.circular(55),
        onTap: () => setState(() => _tab = index),
        child: SizedBox(
          width: index == 0 ? 150 : 119,
          height: 29,
          child: Stack(
            children: [
              Positioned(
                left: 13,
                top: 8,
                child: helavioText(
                  ['Semua notifikasi', 'Pembaruan', 'Transaksi'][index],
                  10,
                  color: selected ? _dark : Colors.white,
                  weight: FontWeight.w700,
                ),
              ),
              if (count > 0)
                Positioned(
                  right: index == 0 ? 11 : 8,
                  top: 9,
                  child: Container(
                    width: 30,
                    height: 11,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF0000),
                      borderRadius: BorderRadius.circular(55),
                    ),
                    child: Center(
                      child: helavioText(
                        '$count',
                        7,
                        color: Colors.white,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
