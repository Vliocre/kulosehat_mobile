import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../theme/helavio_theme.dart';
import 'alice_ai_screen.dart';

/// Figma 2140:734 (Keluhan Pasien - Form), 2140:735 (Riwayat Keluhan),
/// and 2140:736 (Detail Keluhan).
class KeluhanScreen extends StatefulWidget {
  final ApiService? api;
  const KeluhanScreen({super.key, this.api});

  @override
  State<KeluhanScreen> createState() => _KeluhanScreenState();
}

class _KeluhanScreenState extends State<KeluhanScreen> {
  static const List<String> _symptomChips = [
    'Demam',
    'Batuk & Pilek',
    'Pusing',
    'Nyeri Maag',
    'Alergi / Ruam',
    'Susah Tidur',
    'Nyeri Otot',
  ];

  late final ApiService _api = widget.api ?? ApiService();
  final TextEditingController _description = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final Set<String> _selectedSymptoms = {'Demam'};

  String? _attachedFileName;
  bool _sending = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _openHistory() {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => _KeluhanHistory(api: _api)));
  }

  Future<void> _pickAttachment() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _attachedFileName = picked.name);
      }
    } catch (_) {
      _showMessage('Tidak dapat membuka galeri saat ini.');
    }
  }

  Future<void> _submit() async {
    if (_sending) return;
    final text = _description.text.trim();
    if (text.isEmpty) {
      _showMessage('Detail keluhan tidak boleh kosong.');
      return;
    }

    final title = _selectedSymptoms.isNotEmpty
        ? _selectedSymptoms.join(', ')
        : (text.length > 48 ? '${text.substring(0, 48)}...' : text);

    setState(() => _sending = true);
    try {
      final result = await _api.createKeluhan(title, text);
      if (!mounted) return;
      final ok =
          result['success'] == true ||
          result['data'] != null ||
          result['id'] != null;
      if (ok) {
        _description.clear();
        setState(() => _attachedFileName = null);
        _showMessage('Keluhan berhasil dikirim ke dokter.');
        _openHistory();
      } else {
        _showMessage(
          result['message']?.toString() ?? 'Gagal mengirim keluhan.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('Tidak bisa terhubung ke server.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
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
                        'Keluhan Pasien',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('keluhan-history-button'),
                      tooltip: 'Riwayat Keluhan',
                      onPressed: _openHistory,
                      icon: const Icon(
                        Icons.history_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: HelavioColors.headerGradient,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.add_box_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Konsultasi dengan Dokter',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Ceritakan gejala, durasi, dan obat yang sudah diminum agar dokter meninjau lebih akurat.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFFD5F2EC),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pilih gejala cepat (opsional)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: HelavioColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final chip in _symptomChips)
                      ChoiceChip(
                        label: Text(chip),
                        selected: _selectedSymptoms.contains(chip),
                        showCheckmark: false,
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _selectedSymptoms.add(chip);
                          } else {
                            _selectedSymptoms.remove(chip);
                          }
                        }),
                        selectedColor: HelavioColors.tealDark,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _selectedSymptoms.contains(chip)
                              ? Colors.white
                              : HelavioColors.ink,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: BorderSide(
                            color: _selectedSymptoms.contains(chip)
                                ? HelavioColors.tealDark
                                : HelavioColors.border,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Detail Keluhan',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: HelavioColors.ink,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: HelavioColors.softTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Wajib diisi',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: HelavioColors.tealDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const ValueKey('keluhan-description-field'),
                        controller: _description,
                        maxLines: 5,
                        maxLength: 500,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText:
                              'Contoh: Saya demam sejak dua hari lalu, disertai batuk kering dan pusing berputar setiap bangun tidur.',
                          hintStyle: const TextStyle(
                            fontSize: 13,
                            color: HelavioColors.subtle,
                            height: 1.45,
                          ),
                          filled: true,
                          fillColor: HelavioColors.canvas,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: HelavioColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: HelavioColors.border,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: _pickAttachment,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: HelavioColors.softTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.image_outlined,
                                size: 18,
                                color: HelavioColors.tealDark,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _attachedFileName ??
                                      'Lampirkan Foto / Hasil Lab',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: HelavioColors.tealDark,
                                  ),
                                ),
                              ),
                              const Text(
                                'Opsional',
                                style: TextStyle(
                                  fontSize: 11,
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
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AliceAiScreen(
                        initialPrompt: _description.text.trim().isNotEmpty
                            ? _description.text.trim()
                            : null,
                      ),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: HelavioColors.softTintAlt,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: HelavioColors.tealDark,
                          child: Icon(
                            Icons.smart_toy_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Butuh panduan awal cepat?',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: HelavioColors.ink,
                                ),
                              ),
                              Text(
                                'Tanya Alice AI sambil menunggu balasan dokter',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: HelavioColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: HelavioColors.tealDark,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: HelavioColors.dockShadow,
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  key: const ValueKey('keluhan-submit-button'),
                  onPressed: _sending ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: HelavioColors.tealDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 17),
                  label: Text(
                    _sending ? 'Mengirim...' : 'Kirim Keluhan',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeluhanHistory extends StatefulWidget {
  const _KeluhanHistory({required this.api});

  final ApiService api;

  @override
  State<_KeluhanHistory> createState() => _KeluhanHistoryState();
}

class _KeluhanHistoryState extends State<_KeluhanHistory> {
  static const _filters = ['Semua', 'Dijawab', 'Menunggu'];

  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await widget.api.getKeluhan(throwOnError: true);
      if (!mounted) return;
      setState(() {
        _items = raw.whereType<Map<String, dynamic>>().toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  bool _isAnswered(Map<String, dynamic> item) {
    final reply =
        item['jawaban']?.toString() ??
        item['answer']?.toString() ??
        item['tanggapan']?.toString() ??
        '';
    return reply.trim().isNotEmpty || item['status'] == 'dijawab';
  }

  List<Map<String, dynamic>> get _filtered {
    return _items.where((item) {
      if (_selectedFilter == 'Dijawab') return _isAnswered(item);
      if (_selectedFilter == 'Menunggu') return !_isAnswered(item);
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;

    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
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
                        'Riwayat Keluhan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _load,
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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                for (final f in _filters) ...[
                  ChoiceChip(
                    label: Text(f),
                    selected: _selectedFilter == f,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selectedFilter = f),
                    selectedColor: HelavioColors.tealDark,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _selectedFilter == f
                          ? Colors.white
                          : HelavioColors.muted,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                      side: BorderSide(
                        color: _selectedFilter == f
                            ? HelavioColors.tealDark
                            : HelavioColors.border,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: HelavioColors.tealDark,
                    ),
                  )
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: HelavioColors.muted),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _load,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : visible.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.inbox_outlined,
                            size: 46,
                            color: HelavioColors.teal,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Belum ada keluhan terkirim',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: HelavioColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Keluhan dan balasan dokter akan tercatat di sini.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: HelavioColors.muted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Tulis keluhan baru'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    color: HelavioColors.tealDark,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      itemCount: visible.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        final answered = _isAnswered(item);
                        final title =
                            item['title']?.toString() ??
                            item['judul']?.toString() ??
                            'Keluhan Pasien';
                        final body =
                            item['description']?.toString() ??
                            item['isi']?.toString() ??
                            '';
                        return InkWell(
                          onTap: () async {
                            final deleted = await Navigator.of(context).push<bool>(
                              MaterialPageRoute<bool>(
                                builder: (_) => _KeluhanDetail(
                                  api: widget.api,
                                  item: item,
                                ),
                              ),
                            );
                            if (deleted == true) _load();
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: HelavioColors.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: answered
                                        ? HelavioColors.successSoft
                                        : HelavioColors.warningSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    answered
                                        ? 'Dijawab dokter'
                                        : 'Menunggu dokter',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: answered
                                          ? HelavioColors.successInk
                                          : HelavioColors.warningInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: HelavioColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: HelavioColors.muted,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        answered
                                            ? 'Tanggapan dokter tersedia'
                                            : 'Sedang dalam antrean peninjauan',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: answered
                                              ? HelavioColors.tealDark
                                              : HelavioColors.muted,
                                        ),
                                      ),
                                    ),
                                    const Text(
                                      'Lihat detail >',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: HelavioColors.tealDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: HelavioColors.dockShadow,
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: HelavioColors.tealDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text(
                    'Tulis Keluhan Baru',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeluhanDetail extends StatefulWidget {
  const _KeluhanDetail({required this.api, required this.item});

  final ApiService api;
  final Map<String, dynamic> item;

  @override
  State<_KeluhanDetail> createState() => _KeluhanDetailState();
}

class _KeluhanDetailState extends State<_KeluhanDetail> {
  bool _deleting = false;

  Future<void> _delete() async {
    final id = widget.item['id'];
    if (id == null || _deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Keluhan?'),
        content: const Text('Keluhan ini akan dihapus dari riwayat Anda.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: HelavioColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      final res = await widget.api.deleteKeluhan(id);
      if (!mounted) return;
      if (res['success'] == true) {
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message']?.toString() ?? 'Gagal menghapus keluhan.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.item['title']?.toString() ??
        widget.item['judul']?.toString() ??
        'Detail Keluhan';
    final body =
        widget.item['description']?.toString() ??
        widget.item['isi']?.toString() ??
        '';
    final reply =
        widget.item['jawaban']?.toString() ??
        widget.item['answer']?.toString() ??
        widget.item['tanggapan']?.toString() ??
        '';
    final answered = reply.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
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
                        'Detail Keluhan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _deleting ? null : _delete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: answered
                              ? HelavioColors.successSoft
                              : HelavioColors.warningSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          answered ? 'Dijawab dokter' : 'Menunggu dokter',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: answered
                                ? HelavioColors.successInk
                                : HelavioColors.warningInk,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Isi keluhan kamu',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: HelavioColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: HelavioColors.ink,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: answered
                          ? HelavioColors.teal.withValues(alpha: 0.3)
                          : HelavioColors.border,
                    ),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: HelavioColors.tealDark,
                            child: Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                          SizedBox(width: 9),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Jawaban Dokter',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: HelavioColors.ink,
                                ),
                              ),
                              Text(
                                'Ditinjau tim medis Helavio',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: HelavioColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        answered
                            ? reply
                            : 'Keluhan kamu sedang menunggu peninjauan dokter. Kamu akan menerima notifikasi saat jawaban tersedia.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: HelavioColors.ink,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _deleting ? null : _delete,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFCDADA)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: HelavioColors.dangerInk,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Hapus Keluhan',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: HelavioColors.dangerInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
