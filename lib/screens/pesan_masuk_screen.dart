import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../services/helavio_realtime_service.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_shared_transition.dart';
import 'chat_dokter_screen.dart';
import 'premium_plans_screen.dart';

class DoctorOption {
  const DoctorOption({
    required this.id,
    required this.name,
    required this.specialty,
    this.workplace = '',
    this.about = '',
  });

  final int id;
  final String name;
  final String specialty;
  final String workplace;
  final String about;

  String get initials => _initialsFromName(name);

  factory DoctorOption.fromJson(Map<String, dynamic> json) {
    return DoctorOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? 'Dokter Helavio').toString(),
      specialty: (json['specialty'] ?? 'Dokter Umum').toString(),
      workplace: (json['workplace'] ?? '').toString(),
      about: (json['about'] ?? '').toString(),
    );
  }
}

class DoctorThread {
  const DoctorThread({
    required this.id,
    required this.doctorId,
    required this.initials,
    required this.name,
    required this.specialty,
    required this.judul,
    required this.lastMessage,
    required this.timeLabel,
    required this.unreadCount,
    required this.premiumStatus,
    required this.lastMessageIsMine,
    required this.lastMessageRead,
    required this.avatarBg,
    required this.avatarFg,
  });

  final int id;
  final int doctorId;
  final String initials;
  final String name;
  final String specialty;
  final String judul;
  final String lastMessage;
  final String timeLabel;
  final int unreadCount;
  final String premiumStatus;
  final bool lastMessageIsMine;
  final bool lastMessageRead;
  final Color avatarBg;
  final Color avatarFg;

  bool get isFinished =>
      premiumStatus == 'closed' || premiumStatus == 'rejected';
  bool get isActive =>
      premiumStatus == 'active' || premiumStatus == 'requested';

  String get statusChip => switch (premiumStatus) {
    'active' => 'Aktif',
    'requested' => 'Menunggu',
    'closed' => 'Selesai',
    'paused' => 'Dijeda',
    'rejected' => 'Ditolak',
    _ => '',
  };

  factory DoctorThread.fromJson(Map<String, dynamic> json, int colorSeed) {
    final palette = _avatarPalette[colorSeed % _avatarPalette.length];
    final name = (json['partner_name'] ?? json['doctor_name'] ?? 'Dokter')
        .toString();
    return DoctorThread(
      id: (json['id'] as num?)?.toInt() ?? 0,
      doctorId: (json['doctor_id'] as num?)?.toInt() ?? 0,
      initials: _initialsFromName(name),
      name: name,
      specialty: (json['doctor_specialty'] ?? 'Dokter Umum').toString(),
      judul: (json['judul'] ?? '').toString(),
      lastMessage: (json['last_message'] ?? '').toString(),
      timeLabel: _formatThreadTime(json['last_message_at']?.toString()),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      premiumStatus: (json['premium_status'] ?? 'requested').toString(),
      lastMessageIsMine: json['last_message_is_mine'] == true,
      lastMessageRead: json['last_message_read'] == true,
      avatarBg: palette.$1,
      avatarFg: palette.$2,
    );
  }
}

const List<(Color, Color)> _avatarPalette = [
  (Color(0xFFDDF3EC), Color(0xFF0B6357)),
  (Color(0xFFE3EFFD), Color(0xFF1D4ED8)),
  (Color(0xFFF0E8FF), Color(0xFF6D28D9)),
  (Color(0xFFFFF3DD), Color(0xFFB45309)),
  (Color(0xFFFCE7F3), Color(0xFFBE185D)),
];

String _initialsFromName(String name) {
  final cleaned = name
      .replaceFirst(RegExp(r'^(dr\.|drg\.|prof\.)\s*', caseSensitive: false), '')
      .trim();
  final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'DR';
  if (parts.length == 1) {
    return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

String _formatThreadTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  final now = DateTime.now();
  final sameDay =
      dt.year == now.year && dt.month == now.month && dt.day == now.day;
  if (sameDay) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
  final yesterday = now.subtract(const Duration(days: 1));
  if (dt.year == yesterday.year &&
      dt.month == yesterday.month &&
      dt.day == yesterday.day) {
    return 'Kemarin';
  }
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${dt.day} ${months[dt.month - 1]}';
}

/// Figma 2142:902 (Pesan Masuk bergaya WhatsApp, sinkron dengan website Laravel).
class PesanMasukScreen extends StatefulWidget {
  const PesanMasukScreen({
    super.key,
    this.api,
    this.preselectedDoctorId,
    this.enableChatPolling = true,
  });

  final ApiService? api;
  final int? preselectedDoctorId;
  final bool enableChatPolling;

  @override
  State<PesanMasukScreen> createState() => _PesanMasukScreenState();
}

class _PesanMasukScreenState extends State<PesanMasukScreen> {
  static const _filters = ['Semua', 'Belum dibaca', 'Aktif', 'Selesai'];

  late final ApiService _api;
  final TextEditingController _search = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  HelavioRealtimeService? _realtime;
  StreamSubscription<RealtimeMessageEvent>? _msgSub;
  StreamSubscription<RealtimeConversationEvent>? _convSub;

  String _selectedFilter = 'Semua';
  bool _loading = true;
  String? _errorMessage;
  bool _isPremium = false;
  int? _activeConversationId;
  List<DoctorThread> _threads = [];
  List<DoctorOption> _doctors = [];
  bool _handledPreselect = false;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _loadAll();
    if (widget.enableChatPolling) {
      _connectInboxRealtime();
    }
  }

  Future<void> _connectInboxRealtime() async {
    final userId = await _api.getCurrentUserId();
    if (!mounted || userId == null || userId <= 0) return;

    final realtime = HelavioRealtimeService(api: _api);
    _realtime = realtime;

    _msgSub = realtime.messages.listen((_) {
      if (mounted) unawaited(_loadAll(silent: true));
    });
    _convSub = realtime.conversationUpdates.listen((_) {
      if (mounted) unawaited(_loadAll(silent: true));
    });

    unawaited(realtime.connect(['private-user.$userId.inbox']));
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _convSub?.cancel();
    if (_realtime != null) {
      unawaited(_realtime!.dispose());
    }
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }

    try {
      final results = await Future.wait([
        _api.getPremiumConversations(),
        _api.getDoctors(),
      ]);
      if (!mounted) return;

      final convRes = results[0];
      final docRes = results[1];

      if (convRes['success'] != true && docRes['success'] != true) {
        setState(() {
          _loading = false;
          _errorMessage = (convRes['message'] ??
                  docRes['message'] ??
                  'Gagal memuat daftar konsultasi dari server.')
              .toString();
        });
        return;
      }

      final convData = convRes['data'] is Map
          ? Map<String, dynamic>.from(convRes['data'] as Map)
          : <String, dynamic>{};
      final docData = docRes['data'] is Map
          ? Map<String, dynamic>.from(docRes['data'] as Map)
          : <String, dynamic>{};

      final rawThreads = convData['conversations'] is List
          ? convData['conversations'] as List
          : const [];
      final rawDoctors = docData['doctors'] is List
          ? docData['doctors'] as List
          : const [];

      final parsedThreads = <DoctorThread>[];
      for (var i = 0; i < rawThreads.length; i++) {
        final item = rawThreads[i];
        if (item is Map) {
          parsedThreads.add(
            DoctorThread.fromJson(Map<String, dynamic>.from(item), i),
          );
        }
      }

      final parsedDoctors = rawDoctors
          .whereType<Map>()
          .map((d) => DoctorOption.fromJson(Map<String, dynamic>.from(d)))
          .toList();

      setState(() {
        _threads = parsedThreads;
        _doctors = parsedDoctors;
        _isPremium =
            convData['is_premium'] == true || docData['is_premium'] == true;
        _activeConversationId =
            (docData['active_conversation_id'] as num?)?.toInt();
        _loading = false;
        _errorMessage = null;
      });

      if (!_handledPreselect && widget.preselectedDoctorId != null) {
        _handledPreselect = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _handlePreselectedDoctor(widget.preselectedDoctorId!);
          }
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage =
            'Tidak dapat terhubung ke server Helavio. Periksa koneksi internet Anda.';
      });
    }
  }

  void _handlePreselectedDoctor(int doctorId) {
    for (final thread in _threads) {
      if (thread.doctorId == doctorId && thread.isActive) {
        _openChat(thread);
        return;
      }
    }
    for (final doc in _doctors) {
      if (doc.id == doctorId) {
        _onSelectDoctorToStart(doc);
        return;
      }
    }
  }

  List<DoctorThread> get _filtered {
    final q = _search.text.trim().toLowerCase();
    return _threads.where((t) {
      final matchesFilter = switch (_selectedFilter) {
        'Belum dibaca' => t.unreadCount > 0,
        'Aktif' => t.isActive,
        'Selesai' => t.isFinished,
        _ => true,
      };
      final matchesSearch =
          q.isEmpty ||
          t.name.toLowerCase().contains(q) ||
          t.judul.toLowerCase().contains(q) ||
          t.lastMessage.toLowerCase().contains(q);
      return matchesFilter && matchesSearch;
    }).toList();
  }

  Future<void> _openChat(DoctorThread thread) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatDokterScreen(
          conversationId: thread.id,
          doctorName: thread.name,
          doctorSpecialty: thread.specialty,
          doctorInitials: thread.initials,
          api: _api,
          enablePolling: widget.enableChatPolling,
          avatarHeroTag: 'inbox-doctor-avatar-${thread.id}',
        ),
      ),
    );
    if (mounted) {
      _loadAll();
    }
  }

  Future<void> _openPremiumUpgrade() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PremiumPlansScreen(api: _api),
      ),
    );
    if (mounted) {
      _loadAll();
    }
  }

  void _openNewConsultationPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.4,
          maxChildSize: 0.88,
          builder: (_, scrollController) => Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD0DDD9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Mulai Konsultasi Dokter',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: HelavioColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isPremium
                      ? 'Pilih dokter terverifikasi untuk memulai chat sinkron dengan website.'
                      : 'Konsultasi langsung dokter memerlukan Helavio Premium aktif.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: HelavioColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                if (!_isPremium) ...[
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openPremiumUpgrade();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.tealDark,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.workspace_premium_rounded, size: 18),
                    label: const Text('Aktifkan Helavio Premium'),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeConversationId != null) ...[
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      final active = _threads.firstWhere(
                        (t) => t.id == _activeConversationId,
                        orElse: () => _threads.first,
                      );
                      _openChat(active);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.softTint,
                      foregroundColor: HelavioColors.tealDark,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text('Lanjutkan Konsultasi Aktif'),
                  ),
                  const SizedBox(height: 12),
                ],
                Expanded(
                  child: _doctors.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada dokter terverifikasi yang tersedia.',
                            style: TextStyle(color: HelavioColors.muted),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: _doctors.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final doc = _doctors[idx];
                            final palette =
                                _avatarPalette[idx % _avatarPalette.length];
                            return ListTile(
                              tileColor: HelavioColors.canvas,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              leading: CircleAvatar(
                                backgroundColor: palette.$1,
                                child: Text(
                                  doc.initials,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: palette.$2,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              title: Text(
                                doc.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: HelavioColors.ink,
                                ),
                              ),
                              subtitle: Text(
                                doc.workplace.isNotEmpty
                                    ? '${doc.specialty} · ${doc.workplace}'
                                    : doc.specialty,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: HelavioColors.muted,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                color: HelavioColors.tealDark,
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                _onSelectDoctorToStart(doc);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onSelectDoctorToStart(DoctorOption doctor) async {
    if (!_isPremium) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Aktifkan Helavio Premium terlebih dahulu untuk memulai chat dokter.',
          ),
        ),
      );
      await _openPremiumUpgrade();
      return;
    }

    if (_activeConversationId != null) {
      final active = _threads.where((t) => t.id == _activeConversationId);
      if (active.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Anda masih memiliki konsultasi aktif. Membuka ruang percakapan aktif.',
            ),
          ),
        );
        await _openChat(active.first);
        return;
      }
    }

    await _showStartConsultationSheet(doctor);
  }

  Future<void> _showStartConsultationSheet(DoctorOption doctor) async {
    final judulCtrl = TextEditingController();
    final pesanCtrl = TextEditingController();
    String? imagePath;
    String? imageName;
    bool submitting = false;
    String? formError;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD0DDD9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Konsultasi dengan ${doctor.name}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: HelavioColors.ink,
                    ),
                  ),
                  Text(
                    doctor.specialty,
                    style: const TextStyle(
                      fontSize: 12,
                      color: HelavioColors.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: judulCtrl,
                    decoration: InputDecoration(
                      labelText: 'Judul Keluhan',
                      hintText: 'Contoh: Demam 2 hari disertai batuk',
                      filled: true,
                      fillColor: HelavioColors.canvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pesanCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: 'Keluhan / Pesan Awal',
                      hintText: 'Jelaskan gejala yang Anda rasakan...',
                      filled: true,
                      fillColor: HelavioColors.canvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: submitting
                            ? null
                            : () async {
                                final file = await _picker.pickImage(
                                  source: ImageSource.gallery,
                                  maxWidth: 1600,
                                  imageQuality: 85,
                                );
                                if (file != null) {
                                  setSheetState(() {
                                    imagePath = file.path;
                                    imageName = file.name;
                                  });
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: HelavioColors.softTint,
                          foregroundColor: HelavioColors.tealDark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.photo_outlined, size: 17),
                        label: Text(
                          imageName == null ? 'Lampirkan Foto' : 'Ganti Foto',
                        ),
                      ),
                      if (imageName != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            imageName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: HelavioColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      formError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: HelavioColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            final judul = judulCtrl.text.trim();
                            final pesan = pesanCtrl.text.trim();
                            if (judul.isEmpty || pesan.isEmpty) {
                              setSheetState(() {
                                formError =
                                    'Judul keluhan dan pesan awal wajib diisi.';
                              });
                              return;
                            }
                            setSheetState(() {
                              submitting = true;
                              formError = null;
                            });
                            try {
                              final res = await _api.startPremiumConversation(
                                doctorId: doctor.id,
                                judul: judul,
                                pesan: pesan,
                                imagePath: imagePath,
                              );
                              if (!ctx.mounted) return;
                              if (res['success'] == true &&
                                  res['data'] is Map) {
                                final data = Map<String, dynamic>.from(
                                  res['data'] as Map,
                                );
                                final conv = data['conversation'] is Map
                                    ? Map<String, dynamic>.from(
                                        data['conversation'] as Map,
                                      )
                                    : <String, dynamic>{};
                                final newId =
                                    (conv['id'] as num?)?.toInt() ?? 0;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                await _loadAll();
                                if (!mounted || newId <= 0) return;
                                await Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ChatDokterScreen(
                                      conversationId: newId,
                                      doctorName: doctor.name,
                                      doctorSpecialty: doctor.specialty,
                                      doctorInitials: doctor.initials,
                                      api: _api,
                                      enablePolling: widget.enableChatPolling,
                                    ),
                                  ),
                                );
                                if (mounted) _loadAll();
                              } else {
                                setSheetState(() {
                                  submitting = false;
                                  formError = (res['message'] ??
                                          'Gagal memulai konsultasi.')
                                      .toString();
                                });
                              }
                            } catch (_) {
                              if (!ctx.mounted) return;
                              setSheetState(() {
                                submitting = false;
                                formError =
                                    'Gagal terhubung ke server Helavio.';
                              });
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: HelavioColors.tealDark,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Kirim & Mulai Chat'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    judulCtrl.dispose();
    pesanCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('pesan-new-chat-fab'),
        backgroundColor: HelavioColors.tealDark,
        foregroundColor: Colors.white,
        onPressed: _openNewConsultationPicker,
        child: const Icon(Icons.chat_bubble_outline_rounded),
      ),
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 14),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Pesan Masuk',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sinkronkan pesan',
                      onPressed: _loading ? null : _loadAll,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari dokter, topik, atau pesan...',
                hintStyle: const TextStyle(
                  fontSize: 13.5,
                  color: HelavioColors.subtle,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: HelavioColors.muted,
                  size: 20,
                ),
                filled: true,
                fillColor: HelavioColors.canvas,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final f = _filters[index];
                final active = _selectedFilter == f;
                return ChoiceChip(
                  label: Text(f),
                  selected: active,
                  onSelected: (_) => setState(() => _selectedFilter = f),
                  selectedColor: HelavioColors.tealDark,
                  backgroundColor: HelavioColors.canvas,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : HelavioColors.muted,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                    side: BorderSide.none,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildBody(items)),
        ],
      ),
    );
  }

  Widget _buildBody(List<DoctorThread> items) {
    if (_loading && _threads.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: HelavioColors.tealDark),
      );
    }

    if (_errorMessage != null && _threads.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 38,
                color: HelavioColors.muted,
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: HelavioColors.muted),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _loadAll,
                style: FilledButton.styleFrom(
                  backgroundColor: HelavioColors.tealDark,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (items.isEmpty) {
      return RefreshIndicator(
        color: HelavioColors.tealDark,
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 90),
          children: [
            const Icon(
              Icons.forum_outlined,
              size: 46,
              color: HelavioColors.teal,
            ),
            const SizedBox(height: 12),
            Text(
              _threads.isEmpty
                  ? 'Belum ada percakapan dokter'
                  : 'Tidak ada percakapan yang cocok',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: HelavioColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _threads.isEmpty
                  ? (_isPremium
                        ? 'Mulai konsultasi dengan dokter terverifikasi. Pesan otomatis sinkron antara aplikasi dan website.'
                        : 'Aktifkan Helavio Premium untuk konsultasi langsung dengan dokter terverifikasi.')
                  : 'Coba ubah filter atau kata kunci pencarian.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: HelavioColors.muted),
            ),
            const SizedBox(height: 18),
            Center(
              child: FilledButton.icon(
                onPressed: _isPremium
                    ? _openNewConsultationPicker
                    : _openPremiumUpgrade,
                style: FilledButton.styleFrom(
                  backgroundColor: HelavioColors.tealDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  _isPremium
                      ? Icons.add_comment_outlined
                      : Icons.workspace_premium_rounded,
                  size: 18,
                ),
                label: Text(
                  _isPremium ? 'Mulai Chat Dokter' : 'Lihat Paket Premium',
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: HelavioColors.tealDark,
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 88),
        itemCount: items.length + 1,
        separatorBuilder: (_, index) => index == items.length - 1
            ? const SizedBox.shrink()
            : const Divider(
                height: 1,
                indent: 76,
                endIndent: 16,
                color: HelavioColors.divider,
              ),
        itemBuilder: (context, index) {
          if (index == items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.sync_rounded,
                    size: 13,
                    color: HelavioColors.subtle,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Sinkron otomatis dengan website Helavio',
                    style: TextStyle(fontSize: 11.5, color: HelavioColors.subtle),
                  ),
                ],
              ),
            );
          }

          final thread = items[index];
          return InkWell(
            key: ValueKey('pesan-thread-${thread.id}'),
            onTap: () => _openChat(thread),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  HelavioHero(
                    tag: 'inbox-doctor-avatar-${thread.id}',
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: thread.avatarBg,
                      child: Text(
                        thread.initials,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: thread.avatarFg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                thread.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: HelavioColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              thread.timeLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: thread.unreadCount > 0
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: thread.unreadCount > 0
                                    ? HelavioColors.tealDark
                                    : HelavioColors.subtle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (thread.lastMessageIsMine)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Icon(
                                  thread.lastMessageRead
                                      ? Icons.done_all_rounded
                                      : Icons.done_rounded,
                                  size: 15,
                                  color: thread.lastMessageRead
                                      ? HelavioColors.teal
                                      : HelavioColors.subtle,
                                ),
                              ),
                            Expanded(
                              child: Text(
                                thread.lastMessage.isNotEmpty
                                    ? thread.lastMessage
                                    : thread.judul,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: HelavioColors.muted,
                                ),
                              ),
                            ),
                            if (thread.statusChip.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: thread.isActive
                                      ? HelavioColors.softTint
                                      : HelavioColors.canvas,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  thread.statusChip,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: thread.isActive
                                        ? HelavioColors.tealDark
                                        : HelavioColors.muted,
                                  ),
                                ),
                              ),
                            ],
                            if (thread.unreadCount > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: HelavioColors.tealDark,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${thread.unreadCount}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
