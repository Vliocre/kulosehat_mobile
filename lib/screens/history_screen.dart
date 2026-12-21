import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_shared_transition.dart';
import 'chat_dokter_screen.dart';
import 'keluhan_screen.dart';

class _ConsultationRecord {
  const _ConsultationRecord({
    required this.id,
    required this.isPremium,
    required this.title,
    required this.description,
    required this.response,
    required this.statusKey,
    required this.statusLabel,
    required this.createdAtRaw,
    this.doctorName = '',
    this.doctorSpecialty = 'Dokter Umum',
  });

  final int id;
  final bool isPremium;
  final String title;
  final String description;
  final String response;
  final String statusKey;
  final String statusLabel;
  final String createdAtRaw;
  final String doctorName;
  final String doctorSpecialty;

  DateTime? get timestamp => DateTime.tryParse(createdAtRaw)?.toLocal();
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.api});

  final ApiService? api;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _filters = [
    'Semua',
    'Chat Dokter',
    'Keluhan Reguler',
    'Menunggu',
    'Dijawab',
  ];

  late final ApiService _api;
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String _selectedFilter = 'Semua';
  List<_ConsultationRecord> _records = [];

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _loadHistory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    if (mounted) setState(() => _isLoading = true);

    final combined = <_ConsultationRecord>[];
    final seenPremiumIds = <int>{};

    try {
      final results = await Future.wait([
        _api.getPremiumConversations().catchError(
          (_) => <String, dynamic>{'success': false},
        ),
        _api.getHistory().catchError((_) => <dynamic>[]),
        _api.getKeluhan().catchError((_) => <dynamic>[]),
      ]);

      final premiumRes = results[0] as Map<String, dynamic>;
      if (premiumRes['success'] == true && premiumRes['data'] is Map) {
        final convs = (premiumRes['data'] as Map)['conversations'];
        if (convs is List) {
          for (final raw in convs.whereType<Map>()) {
            final item = Map<String, dynamic>.from(raw);
            final id = (item['id'] as num?)?.toInt() ?? 0;
            if (id > 0) seenPremiumIds.add(id);
            final pStatus = (item['premium_status'] ?? 'requested').toString();
            combined.add(
              _ConsultationRecord(
                id: id,
                isPremium: true,
                title: (item['judul'] ?? 'Konsultasi Dokter').toString(),
                description: (item['last_message'] ?? '').toString(),
                response: '',
                statusKey: pStatus,
                statusLabel: _premiumStatusLabel(pStatus),
                createdAtRaw:
                    (item['last_message_at'] ?? item['created_at'] ?? '')
                        .toString(),
                doctorName:
                    (item['partner_name'] ?? item['doctor_name'] ?? 'Dokter')
                        .toString(),
                doctorSpecialty:
                    (item['doctor_specialty'] ?? 'Dokter Umum').toString(),
              ),
            );
          }
        }
      }

      final historyList = results[1] as List<dynamic>;
      final keluhanList = results[2] as List<dynamic>;
      final regularSource = historyList.isNotEmpty ? historyList : keluhanList;

      for (final raw in regularSource.whereType<Map>()) {
        final item = Map<String, dynamic>.from(raw);
        final jenis = (item['jenis'] ?? 'gratis').toString().toLowerCase();
        final id = (item['id'] as num?)?.toInt() ?? 0;
        if (jenis == 'premium' && seenPremiumIds.contains(id)) continue;

        final statusRaw = (item['status'] ?? 'menunggu').toString().toLowerCase();
        final answer =
            (item['response'] ?? item['jawaban'] ?? item['answer'] ?? '')
                .toString()
                .trim();

        combined.add(
          _ConsultationRecord(
            id: id,
            isPremium: jenis == 'premium',
            title:
                (item['title'] ??
                        item['judul'] ??
                        item['subject'] ??
                        'Keluhan kesehatan')
                    .toString(),
            description:
                (item['description'] ??
                        item['isi'] ??
                        item['pesan'] ??
                        item['note'] ??
                        '')
                    .toString(),
            response: answer,
            statusKey: statusRaw,
            statusLabel: statusRaw == 'dijawab' ? 'Dijawab' : 'Menunggu',
            createdAtRaw: (item['created_at'] ?? item['date'] ?? '').toString(),
          ),
        );
      }

      combined.sort((a, b) {
        final da = a.timestamp;
        final db = b.timestamp;
        if (da != null && db != null) return db.compareTo(da);
        return b.id.compareTo(a.id);
      });
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _records = combined;
      _isLoading = false;
    });
  }

  static String _premiumStatusLabel(String status) {
    return switch (status) {
      'active' => 'Aktif',
      'requested' => 'Menunggu',
      'closed' => 'Selesai',
      'paused' => 'Dijeda',
      'rejected' => 'Ditolak',
      _ => status,
    };
  }

  static String _formatDate(String raw) {
    if (raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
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
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} · $hh:$mm';
  }

  static String _initials(String name) {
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

  List<_ConsultationRecord> get _filtered {
    final q = _searchController.text.trim().toLowerCase();
    return _records.where((r) {
      final matchesFilter = switch (_selectedFilter) {
        'Chat Dokter' => r.isPremium,
        'Keluhan Reguler' => !r.isPremium,
        'Menunggu' =>
          r.statusKey == 'menunggu' || r.statusKey == 'requested',
        'Dijawab' =>
          r.statusKey == 'dijawab' ||
              r.statusKey == 'active' ||
              r.statusKey == 'closed',
        _ => true,
      };
      final matchesQuery =
          q.isEmpty ||
          r.title.toLowerCase().contains(q) ||
          r.description.toLowerCase().contains(q) ||
          r.doctorName.toLowerCase().contains(q) ||
          r.statusLabel.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;
    final waitingCount = _records
        .where((r) => r.statusKey == 'menunggu' || r.statusKey == 'requested')
        .length;
    final answeredCount = _records
        .where(
          (r) =>
              r.statusKey == 'dijawab' ||
              r.statusKey == 'active' ||
              r.statusKey == 'closed',
        )
        .length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: HelavioColors.canvas,
        body: Column(
          children: [
            // Curved Helavio Teal Header + Search
            Container(
              decoration: const BoxDecoration(
                gradient: HelavioColors.headerGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(26),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
                  child: Column(
                    children: [
                      Row(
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
                              'Riwayat Konsultasi',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Muat ulang',
                            onPressed: _loadHistory,
                            icon: const Icon(
                              Icons.refresh_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                color: HelavioColors.tealDark,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: HelavioColors.ink,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Cari keluhan, dokter, atau status...',
                                    hintStyle: TextStyle(
                                      fontSize: 13.5,
                                      color: HelavioColors.muted,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                              if (_searchController.text.isNotEmpty)
                                IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: HelavioColors.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Summary Stat Row
            if (!_isLoading && _records.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    _summaryChip('Total', '${_records.length}', HelavioColors.ink),
                    const SizedBox(width: 8),
                    _summaryChip(
                      'Menunggu',
                      '$waitingCount',
                      HelavioColors.warningInk,
                    ),
                    const SizedBox(width: 8),
                    _summaryChip(
                      'Ditangani',
                      '$answeredCount',
                      HelavioColors.tealDark,
                    ),
                  ],
                ),
              ),

            // Filter Pills
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final label = _filters[index];
                  final active = _selectedFilter == label;
                  return InkWell(
                    onTap: () => setState(() => _selectedFilter = label),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: active ? HelavioColors.tealDark : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : HelavioColors.ink,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // List Content
            Expanded(
              child: RefreshIndicator(
                color: HelavioColors.tealDark,
                onRefresh: _loadHistory,
                child: _buildList(visible),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryChip(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: HelavioColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<_ConsultationRecord> items) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: HelavioColors.tealDark),
      );
    }

    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: HelavioColors.softTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    color: HelavioColors.tealDark,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Belum ada riwayat konsultasi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: HelavioColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Kirim keluhan reguler atau mulai percakapan dengan dokter untuk melihat riwayatnya di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: HelavioColors.muted,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const KeluhanScreen(),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: HelavioColors.tealDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Buat Keluhan Baru'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildCard(items[index]),
    );
  }

  Widget _buildCard(_ConsultationRecord record) {
    final (badgeBg, badgeFg) = switch (record.statusKey) {
      'dijawab' || 'active' => (
        HelavioColors.successSoft,
        HelavioColors.successInk,
      ),
      'menunggu' || 'requested' || 'paused' => (
        HelavioColors.warningSoft,
        HelavioColors.warningInk,
      ),
      'rejected' => (HelavioColors.dangerSoft, HelavioColors.dangerInk),
      _ => (HelavioColors.softTint, HelavioColors.tealDark),
    };

    final formattedDate = _formatDate(record.createdAtRaw);

    final content = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: HelavioColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  record.statusLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: HelavioColors.canvas,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  record.isPremium ? 'Chat Dokter' : 'Keluhan Reguler',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: HelavioColors.muted,
                  ),
                ),
              ),
              const Spacer(),
              if (record.isPremium)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: HelavioColors.tealDark,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            record.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: HelavioColors.ink,
              height: 1.3,
            ),
          ),
          if (record.doctorName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                if (record.isPremium && record.id > 0) ...[
                  HelavioHero(
                    tag: 'history-doctor-avatar-${record.id}',
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: HelavioColors.softTint,
                      child: Text(
                        _initials(record.doctorName),
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.tealDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    '${record.doctorName} · ${record.doctorSpecialty}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: HelavioColors.tealDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (record.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              record.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: HelavioColors.muted,
              ),
            ),
          ],
          if (!record.isPremium) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: record.response.isNotEmpty
                    ? HelavioColors.softTint
                    : HelavioColors.canvas,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.response.isNotEmpty
                        ? 'Jawaban Dokter'
                        : 'Status Antrean',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: record.response.isNotEmpty
                          ? HelavioColors.tealDark
                          : HelavioColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    record.response.isNotEmpty
                        ? record.response
                        : 'Keluhan Anda sedang menunggu tanggapan dokter umum.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: record.response.isNotEmpty
                          ? HelavioColors.ink
                          : HelavioColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (formattedDate.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 13.5,
                  color: HelavioColors.subtle,
                ),
                const SizedBox(width: 5),
                Text(
                  formattedDate,
                  style: const TextStyle(
                    fontSize: 12,
                    color: HelavioColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    if (!record.isPremium || record.id <= 0) {
      return content;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChatDokterScreen(
              conversationId: record.id,
              doctorName: record.doctorName.isNotEmpty
                  ? record.doctorName
                  : 'Dokter Helavio',
              doctorSpecialty: record.doctorSpecialty,
              doctorInitials: _initials(record.doctorName),
              api: _api,
              avatarHeroTag: 'history-doctor-avatar-${record.id}',
            ),
          ),
        );
        if (mounted) _loadHistory();
      },
      child: content,
    );
  }
}
