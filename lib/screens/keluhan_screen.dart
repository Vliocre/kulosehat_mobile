import 'package:flutter/material.dart';
import '../services/api_service.dart';

const _teal = Color(0xFF0F796B);
const _mint = Color(0xFFEAF7F4);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF19B5A1), Color(0xFF108779)],
);

class KeluhanScreen extends StatefulWidget {
  final ApiService? api;
  const KeluhanScreen({super.key, this.api});
  @override
  State<KeluhanScreen> createState() => _KeluhanScreenState();
}

class _KeluhanScreenState extends State<KeluhanScreen> {
  late final ApiService _api = widget.api ?? ApiService();
  final _description = TextEditingController();
  bool _sending = false;
  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _history() {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => _KeluhanHistory(api: _api)));
  }

  Future<void> _submit() async {
    if (_sending) return;
    final text = _description.text.trim();
    if (text.isEmpty) {
      _message('Detail keluhan tidak boleh kosong.');
      return;
    }
    setState(() => _sending = true);
    try {
      final result = await _api
          .createKeluhan(
            text.length > 30 ? '${text.substring(0, 30)}...' : text,
            text,
          )
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      if (result['success'] == true || result['message'] == 'created') {
        _description.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Keluhan berhasil dikirim.'),
            action: SnackBarAction(label: 'Lihat riwayat', onPressed: _history),
          ),
        );
      } else {
        _message(result['message']?.toString() ?? 'Gagal mengirim keluhan.');
      }
    } catch (_) {
      if (mounted) {
        _message(
          'Keluhan belum dapat dikirim. Periksa koneksi lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => _Page(
    title: 'Keluhan Pasien',
    action: PopupMenuButton<String>(
      tooltip: 'Menu keluhan',
      onSelected: (_) => _history(),
      icon: const _RoundIcon(Icons.settings, size: 14),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'history',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.history_rounded, color: _teal),
            title: Text('Riwayat Keluhan'),
          ),
        ),
      ],
    ),
    children: [
      const _Intro(
        icon: Icons.medical_services_outlined,
        title: 'Konsultasi Keluhan',
        subtitle:
            'Isi form dibawah ini secara lengkap, agar dokter dapat meninjau dan memberikan diagnosis dengan jelas',
      ),
      const SizedBox(height: 31),
      const Text(
        'Detail Keluhan',
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      const SizedBox(height: 14),
      TextField(
        key: const ValueKey('keluhan-description'),
        controller: _description,
        enabled: !_sending,
        minLines: 6,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        style: const TextStyle(fontSize: 13, height: 1.3),
        decoration: InputDecoration(
          hintText:
              'Contoh : Saya demam sejak dua hari, batuk dan pusing berputar saat bangun tidur',
          hintStyle: const TextStyle(
            fontSize: 13,
            color: Color(0xFF5B5B5B),
            height: 1.3,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFF26B8A6), width: .7),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFF26B8A6), width: .7),
          ),
        ),
      ),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: _sending
            ? null
            : () => _message(
                'Lampiran belum didukung server. Saat ini keluhan dikirim sebagai teks.',
              ),
        icon: const Icon(Icons.description_outlined, size: 15),
        label: const Text('Lampirkan File', style: TextStyle(fontSize: 11)),
        style: OutlinedButton.styleFrom(
          foregroundColor: _teal,
          minimumSize: const Size.fromHeight(35),
          side: const BorderSide(color: Color(0xFF26B8A6), width: .7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
      const SizedBox(height: 2),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: _gradient,
          borderRadius: BorderRadius.circular(11),
        ),
        child: TextButton.icon(
          key: const ValueKey('keluhan-send'),
          onPressed: _sending ? null : _submit,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(35),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            disabledForegroundColor: Colors.white70,
          ),
          icon: _sending
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.send_rounded, size: 15),
          label: Text(
            _sending ? 'Mengirim...' : 'Kirim Keluhan',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ],
  );
}

class _KeluhanHistory extends StatefulWidget {
  final ApiService api;
  const _KeluhanHistory({required this.api});
  @override
  State<_KeluhanHistory> createState() => _KeluhanHistoryState();
}

class _KeluhanHistoryState extends State<_KeluhanHistory> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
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
      final data = await widget.api
          .getKeluhan(throwOnError: true)
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(
        () => _items = data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Riwayat belum dapat dimuat. Periksa koneksi lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Page(
    title: 'Riwayat Keluhan',
    action: IconButton(
      tooltip: 'Muat ulang',
      onPressed: _loading ? null : _load,
      icon: const _RoundIcon(Icons.refresh_rounded, size: 16),
    ),
    children: [
      const _Intro(
        icon: Icons.history_rounded,
        title: 'Perjalanan konsultasimu',
        subtitle:
            'Lihat keluhan yang telah dikirim dan tanggapan dari dokter di sini.',
      ),
      const SizedBox(height: 28),
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator(color: _teal)),
        )
      else if (_error != null)
        _Empty(
          icon: Icons.cloud_off_rounded,
          title: 'Belum berhasil terhubung',
          text: _error!,
          action: TextButton(onPressed: _load, child: const Text('Coba lagi')),
        )
      else if (_items.isEmpty)
        _Empty(
          icon: Icons.inbox_outlined,
          title: 'Belum ada keluhan',
          text: 'Keluhan yang kamu kirim akan muncul di sini.',
          action: TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tulis keluhan'),
          ),
        )
      else
        ..._items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: Color(0xFFDCEDE8)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () async {
                  final deleted = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) =>
                          _KeluhanDetail(item: item, api: widget.api),
                    ),
                  );
                  if (deleted == true && mounted) _load();
                },
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: _teal,
                            size: 22,
                          ),
                          const Spacer(),
                          _Status(item),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _title(item),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _teal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _descriptionText(item),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF657A75),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _date(item),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF657A75),
                              ),
                            ),
                          ),
                          const Text(
                            'Lihat detail',
                            style: TextStyle(fontSize: 11, color: _teal),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: _teal,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _KeluhanDetail extends StatefulWidget {
  final Map<String, dynamic> item;
  final ApiService api;
  const _KeluhanDetail({required this.item, required this.api});
  @override
  State<_KeluhanDetail> createState() => _KeluhanDetailState();
}

class _KeluhanDetailState extends State<_KeluhanDetail> {
  bool _deleting = false;
  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus keluhan?'),
        content: const Text(
          'Keluhan ini akan dihapus dari riwayat. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      final result = await widget.api
          .deleteKeluhan(widget.item['id'])
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      if (result['success'] == true ||
          ['deleted', 'success'].contains(result['message'])) {
        Navigator.pop(context, true);
        return;
      }
      throw StateError('Delete failed');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Keluhan belum berhasil dihapus. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final response = _responseText(item);
    return _Page(
      title: 'Detail Keluhan',
      children: [
        _Intro(
          icon: Icons.assignment_outlined,
          title: _title(item),
          subtitle: _date(item),
        ),
        const SizedBox(height: 26),
        Align(alignment: Alignment.centerLeft, child: _Status(item)),
        const SizedBox(height: 24),
        const Text(
          'Detail keluhan',
          style: TextStyle(fontWeight: FontWeight.w700, color: _teal),
        ),
        const SizedBox(height: 12),
        SelectableText(
          _descriptionText(item),
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 26),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.medical_services_outlined, color: _teal, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Jawaban dokter',
                    style: TextStyle(fontWeight: FontWeight.w700, color: _teal),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SelectableText(
                response.isEmpty
                    ? 'Belum ada tanggapan dari dokter. Silakan periksa riwayat secara berkala.'
                    : response,
                style: const TextStyle(color: Color(0xFF47655C), height: 1.6),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        if (item['id'] != null)
          OutlinedButton.icon(
            onPressed: _deleting ? null : _delete,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB74545),
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(_deleting ? 'Menghapus...' : 'Hapus keluhan'),
          ),
      ],
    );
  }
}

String _value(dynamic value, [String fallback = '—']) {
  if (value == null) return fallback;
  if (value is Map) {
    return _value(value['name'] ?? value['text'] ?? value['label'], fallback);
  }
  final result = value.toString().trim();
  return result.isEmpty ? fallback : result;
}

String _firstValue(
  Map<String, dynamic> item,
  List<String> keys, [
  String fallback = '—',
]) {
  for (final key in keys) {
    final val = _value(item[key], '');
    if (val.isNotEmpty) return val;
  }
  return fallback;
}

String _title(Map<String, dynamic> item) => _firstValue(
  item,
  const ['title', 'judul', 'subject'],
  'Keluhan kesehatan',
);

String _descriptionText(Map<String, dynamic> item) => _firstValue(
  item,
  const ['description', 'isi', 'pesan', 'keluhan', 'note'],
);

String _responseText(Map<String, dynamic> item) => _firstValue(
  item,
  const ['response', 'jawaban', 'answer', 'tanggapan'],
  '',
);

String _date(Map<String, dynamic> item) {
  final raw = _value(item['created_at'] ?? item['date'], '');
  final date = DateTime.tryParse(raw)?.toLocal();
  if (date == null) return raw.isEmpty ? 'Tanggal tidak tersedia' : raw;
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
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _Status extends StatelessWidget {
  final Map<String, dynamic> item;
  const _Status(this.item);
  @override
  Widget build(BuildContext context) {
    final status = _value(item['status'] ?? item['state'], 'Menunggu');
    final answered = [
      'dijawab',
      'answered',
      'selesai',
      'resolved',
    ].contains(status.toLowerCase());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: answered ? _mint : const Color(0xFFFFF4DE),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: answered ? _teal : const Color(0xFF93661D),
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  const _RoundIcon(this.icon, {this.size = 18});
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 13,
    backgroundColor: _teal,
    child: Icon(icon, size: size, color: Colors.white),
  );
}

class _Intro extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const _Intro({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 116),
    padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 22),
    decoration: BoxDecoration(
      color: _teal,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 35,
          height: 35,
          margin: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF199D8D),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, color: Colors.white, size: 23),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.45,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Page extends StatelessWidget {
  final String title;
  final Widget? action;
  final List<Widget> children;
  const _Page({required this.title, required this.children, this.action});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Stack(
      children: [
        Container(
          height: 126 + MediaQuery.paddingOf(context).top,
          decoration: const BoxDecoration(
            gradient: _gradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(48)),
            boxShadow: [
              BoxShadow(
                color: Color(0x250F796B),
                blurRadius: 5,
                offset: Offset(0, 3),
              ),
            ],
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                height: 88,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 65),
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      child: IconButton(
                        tooltip: 'Kembali',
                        onPressed: () => Navigator.maybePop(context),
                        icon: const _RoundIcon(Icons.reply_rounded),
                      ),
                    ),
                    if (action != null) Positioned(right: 12, child: action!),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    MediaQuery.sizeOf(context).width * .095,
                    0,
                    MediaQuery.sizeOf(context).width * .08,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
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

class _Empty extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final Widget action;
  const _Empty({
    required this.icon,
    required this.title,
    required this.text,
    required this.action,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: _mint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        Icon(icon, size: 44, color: _teal),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700, color: _teal),
        ),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.5),
        ),
        const SizedBox(height: 12),
        action,
      ],
    ),
  );
}
