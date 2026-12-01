import 'package:flutter/material.dart';
import '../services/api_service.dart';

const _teal = Color(0xFF0F796B);
const _darkTeal = Color(0xFF005C4F);
const _mint = Color(0xFFEAF7F4);
const _border = Color(0xFFDCEDE8);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF19B5A1), Color(0xFF108779)],
);

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  List<Map<String, dynamic>> _categories = [];
  String _selectedGroup = 'Bayi';
  String _searchQuery = '';

  static const List<String> _groupLabels = [
    'Bayi',
    'Remaja',
    'Dewasa',
    'Lansia',
  ];

  static const Map<String, IconData> _groupIcons = {
    'Bayi': Icons.child_care_rounded,
    'Remaja': Icons.emoji_people_rounded,
    'Dewasa': Icons.person_outline_rounded,
    'Lansia': Icons.elderly_rounded,
  };

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTopics() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final rawTopics = await _api.getDiseaseTopics(
        categorySlug: _groupSlug(_selectedGroup),
      );
      final topics = _normalizeTopics(rawTopics, _selectedGroup);
      if (!mounted) return;

      setState(() {
        _categories = topics;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _categories = [];
        _isLoading = false;
      });
    }
  }

  String _groupSlug(String label) {
    return label.toLowerCase();
  }

  List<Map<String, dynamic>> _normalizeTopics(
    List<dynamic> raw,
    String selectedGroup,
  ) {
    if (raw.isEmpty) {
      return [];
    }

    final topics = <Map<String, dynamic>>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final name = _readFirstText(item, const [
          'name',
          'nama',
          'title',
          'judul',
          'label',
          'penyakit',
          'nama_penyakit',
          'disease',
          'disease_name',
          'nama_disease',
          'topic',
          'nama_topik',
        ], fallback: 'Topik Penyakit');
        final summary = _readFirstText(item, const [
          'summary',
          'ringkasan',
          'description',
          'deskripsi',
          'excerpt',
        ], fallback: '');
        final description = _readTopicContent(item);
        final group = _extractGroup(item, fallback: selectedGroup);
        topics.add({
          'id': item['id'],
          'slug': _readFirstText(item, const [
            'slug',
            'topic_slug',
            'slug_topik',
            'kode',
          ], fallback: ''),
          'name': name,
          'summary': summary.isNotEmpty ? _cleanDisplayText(summary) : description,
          'description': description,
          'group': group,
          'raw': item,
        });
        continue;
      }

      final name = item.toString();
      topics.add({
        'name': name,
        'summary': 'Informasi penyakit tersedia di sini.',
        'description': 'Informasi penyakit tersedia di sini.',
        'group': selectedGroup,
        'raw': {'name': name},
      });
    }
    return topics;
  }

  String _readTopicContent(Map<String, dynamic> item) {
    final mainText = _readFirstText(item, const [
      'guide',
      'guides',
      'guideline',
      'guidelines',
      'panduan',
      'panduan_penyakit',
      'article',
      'artikel',
      'description',
      'deskripsi',
      'summary',
      'ringkasan',
      'excerpt',
      'intro',
      'introduction',
      'subtitle',
      'materi',
      'isi_singkat',
      'isi_lengkap',
      'full_content',
      'fullContent',
      'content_html',
      'isi_html',
      'html',
      'description_html',
      'text',
      'teks',
      'isi',
      'content',
      'konten',
      'body',
      'detail',
      'details',
      'keterangan',
      'penjelasan',
      'explanation',
      'pengertian',
      'overview',
      'definition',
      'what_is',
      'whatIs',
    ], fallback: '');

    final sections = <String>[
      _labelContent('Pengertian', item['pengertian'] ?? item['definition']),
      _labelContent('Gejala', item['gejala'] ?? item['symptoms']),
      _labelContent('Penyebab', item['penyebab'] ?? item['causes']),
      _labelContent(
        'Perawatan',
        item['perawatan'] ?? item['care'] ?? item['tata_laksana'],
      ),
      _labelContent(
        'Pencegahan',
        item['pencegahan'] ??
            item['prevention'] ??
            item['cara_pencegahan'] ??
            item['preventive_measures'] ??
            item['how_to_prevent'],
      ),
      _labelContent(
        'Tanda Bahaya',
        item['tanda_bahaya'] ?? item['danger_signs'] ?? item['dangerSigns'],
      ),
      _labelContent(
        'Rekomendasi',
        item['rekomendasi'] ??
            item['recommendation'] ??
            item['anjuran'] ??
            item['advice'],
      ),
      _labelContent(
        'Solusi',
        item['solusi'] ?? item['treatment'] ?? item['penanganan'],
      ),
      _labelContent('Risiko', item['risiko'] ?? item['risk'] ?? item['risks']),
      _labelContent('Diagnosis', item['diagnosis']),
      _labelContent('Komplikasi', item['komplikasi'] ?? item['complications']),
      _readContentText(item['sections'] ?? item['section']),
      _readContentText(item['guides'] ?? item['guide']),
      _readContentText(item['guidelines'] ?? item['guideline']),
      _readContentText(item['steps'] ?? item['step']),
      _readContentText(item['items']),
    ].where((text) => text.trim().isNotEmpty).toList();

    final combined = <String>[if (mainText.isNotEmpty) mainText, ...sections];
    if (combined.isNotEmpty) return _cleanDisplayText(combined.join('\n\n'));

    return 'Informasi lengkap penyakit untuk level kesehatan Anda.';
  }

  String _labelContent(String label, dynamic value) {
    final text = _readContentText(value);
    if (text.isEmpty) return '';
    return '$label\n$text';
  }

  String _cleanDisplayText(String text) {
    return text
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .trim();
  }

  String _readFirstText(
    Map<String, dynamic> item,
    List<String> keys, {
    required String fallback,
  }) {
    for (final key in keys) {
      final value = item[key];
      final text = _readContentText(value);
      if (text.isNotEmpty) {
        return text;
      }
    }

    return fallback;
  }

  String _readContentText(dynamic value) {
    if (value == null) return '';
    if (value is String) return value.trim();
    if (value is num || value is bool) return value.toString();
    if (value is Iterable) {
      return value
          .map(_readContentText)
          .where((text) => text.trim().isNotEmpty)
          .join('\n\n');
    }
    if (value is Map) {
      final title = _readContentText(
        value['heading'] ??
            value['judul'] ??
            value['title'] ??
            value['label'] ??
            value['name'] ??
            value['section_title'] ??
            value['subtitle'],
      );
      final body = _readContentText(
        value['body'] ??
            value['content'] ??
            value['konten'] ??
            value['description'] ??
            value['deskripsi'] ??
            value['summary'] ??
            value['excerpt'] ??
            value['full_content'] ??
            value['html'] ??
            value['content_html'] ??
            value['text'] ??
            value['teks'] ??
            value['isi'] ??
            value['detail'] ??
            value['keterangan'] ??
            value['pencegahan'] ??
            value['prevention'] ??
            value['pengertian'] ??
            value['definition'] ??
            value['gejala'] ??
            value['symptoms'] ??
            value['penyebab'] ??
            value['causes'] ??
            value['value'] ??
            value['items'] ??
            value['data'] ??
            value['attributes'],
      );

      if (title.isNotEmpty && body.isNotEmpty && title != body) {
        return '$title\n$body';
      }
      if (body.isNotEmpty) return body;
      return title;
    }
    return value.toString().trim();
  }

  String _extractGroup(Map<String, dynamic> item, {required String fallback}) {
    final rawParts = <String>[];
    final fields = [
      item['group'],
      item['age_group'],
      item['kategori_usia'],
      item['kelompok_usia'],
      item['usia'],
      item['umur'],
      item['age'],
      item['age_category'],
      item['ageCategory'],
      item['category_group'],
      item['kategori'],
      item['kategori_penyakit'],
      item['type'],
      item['category'],
      item['categories'],
      item['segment'],
      item['category_slug'],
      item['category_name'],
    ];

    for (final value in fields) {
      final text = _readNestedText(value);
      if (text.isNotEmpty) rawParts.add(text.toLowerCase());
    }

    final raw = rawParts.join(' ');
    if (raw.contains('bayi') ||
        raw.contains('infant') ||
        raw.contains('child')) {
      return 'Bayi';
    }
    if (raw.contains('remaja') ||
        raw.contains('teen') ||
        raw.contains('youth')) {
      return 'Remaja';
    }
    if (raw.contains('dewasa') || raw.contains('adult')) {
      return 'Dewasa';
    }
    if (raw.contains('lansia') ||
        raw.contains('senior') ||
        raw.contains('elder')) {
      return 'Lansia';
    }
    return fallback;
  }

  String _readNestedText(dynamic value) {
    if (value == null) return '';
    if (value is String) return value.trim();
    if (value is Iterable) {
      return value
          .map(_readNestedText)
          .where((text) => text.isNotEmpty)
          .join(' ');
    }
    if (value is Map) {
      return _readNestedText(
        value['name'] ??
            value['nama'] ??
            value['title'] ??
            value['judul'] ??
            value['label'] ??
            value['slug'] ??
            value['type'],
      );
    }
    return value.toString().trim();
  }

  List<Map<String, dynamic>> get _filteredCategories {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _categories;
    return _categories.where((topic) {
      final name = (topic['name'] as String? ?? '').toLowerCase();
      final desc = (topic['description'] as String? ?? '').toLowerCase();
      return name.contains(q) || desc.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return _TopicPage(
      title: 'Topik Penyakit',
      action: IconButton(
        tooltip: 'Muat ulang',
        onPressed: _isLoading ? null : _loadTopics,
        icon: const _RoundIcon(Icons.refresh_rounded, size: 16),
      ),
      children: [
        const _TopicIntro(
          icon: Icons.menu_book_rounded,
          title: 'Panduan Kesehatan Keluarga',
          subtitle:
              'Pilih kelompok usia untuk melihat panduan gejala, perawatan mandiri, pencegahan, dan tanda bahaya.',
        ),
        const SizedBox(height: 20),
        _buildSearchField(),
        const SizedBox(height: 16),
        _buildGroupFilter(),
        const SizedBox(height: 18),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator(color: _teal)),
          )
        else
          _buildCategoryList(),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      style: const TextStyle(fontSize: 13, color: Color(0xFF1B3A34)),
      decoration: InputDecoration(
        hintText: 'Cari topik penyakit atau gejala...',
        hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF6B857E)),
        prefixIcon: const Icon(Icons.search_rounded, color: _teal, size: 20),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  color: Color(0xFF6B857E),
                  size: 18,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
        filled: true,
        fillColor: const Color(0xFFF6FBF9),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF26B8A6), width: 1.2),
        ),
      ),
    );
  }

  Widget _buildGroupFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Kelompok Usia',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _darkTeal,
              ),
            ),
            if (!_isLoading)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_filteredCategories.length} Topik',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _teal,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _groupLabels.map((label) {
              final active = label == _selectedGroup;
              final icon = _groupIcons[label] ?? Icons.medical_services_outlined;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Material(
                  color: active ? _teal : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: active ? _teal : _border,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      if (_selectedGroup == label) return;
                      setState(() {
                        _selectedGroup = label;
                      });
                      _loadTopics();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: active ? Colors.white : _teal,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              color: active ? Colors.white : _darkTeal,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryList() {
    final items = _filteredCategories;
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _mint,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            const Icon(Icons.search_off_rounded, size: 44, color: _teal),
            const SizedBox(height: 14),
            const Text(
              'Tidak ada topik untuk kategori ini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _teal,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba pilih kelompok usia lain atau muat ulang halaman.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF4B625B), fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _loadTopics,
              style: TextButton.styleFrom(foregroundColor: _teal),
              child: const Text('Muat ulang'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildTopicCard(items[i], index: i + 1),
        ],
      ],
    );
  }

  Widget _buildTopicCard(Map<String, dynamic> topic, {required int index}) {
    final title = topic['name'] as String;
    final summary =
        (topic['summary'] as String?) ?? (topic['description'] as String);
    final group = topic['group'] as String;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openTopicDetail(topic),
        child: Stack(
          children: [
            Positioned.fill(
              left: 0,
              right: null,
              child: Container(width: 4, color: _teal),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _mint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      index.toString().padLeft(2, '0'),
                      style: const TextStyle(
                        color: _teal,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _darkTeal,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: _teal,
                              size: 20,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          summary,
                          style: const TextStyle(
                            color: Color(0xFF4F6660),
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _mint,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                group,
                                style: const TextStyle(
                                  color: _teal,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Gejala • Perawatan • Pencegahan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Color(0xFF7B948D),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  Future<void> _openTopicDetail(Map<String, dynamic> topic) async {
    final title = topic['name'] as String;
    final group = topic['group'] as String;
    var raw = Map<String, dynamic>.from(
      topic['raw'] as Map<String, dynamic>? ?? const {},
    );
    var description = _readTopicContent(raw);
    if (description.trim().isEmpty ||
        description ==
            'Informasi lengkap penyakit untuk level kesehatan Anda.') {
      description = topic['description'] as String;
    }

    final slugCandidates = <String>{
      _readFirstText(raw, const [
        'slug',
        'topic_slug',
        'slug_topik',
      ], fallback: ''),
      (topic['slug'] as String?) ?? '',
      if (raw['id'] != null) raw['id'].toString(),
      _topicSlug(topic),
    }.where((value) => value.trim().isNotEmpty).toList();

    for (final slug in slugCandidates) {
      final detail = await _api.getDiseaseTopicDetail(
        categorySlug: _groupSlug(group),
        topicSlug: slug,
      );
      if (detail.isNotEmpty) {
        final merged = <String, dynamic>{...raw, ...detail};
        final detailContent = _readTopicContent(merged);
        if (detailContent.trim().isNotEmpty &&
            detailContent !=
                'Informasi lengkap penyakit untuk level kesehatan Anda.') {
          raw = merged;
          description = detailContent;
          break;
        }
      }
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DiseaseTopicDetailScreen(
          title: title,
          description: description,
          group: group,
          raw: raw,
        ),
      ),
    );
  }

  String _topicSlug(Map<String, dynamic> topic) {
    final explicitSlug = topic['slug'] as String? ?? '';
    if (explicitSlug.trim().isNotEmpty) return explicitSlug.trim();

    final title = topic['name'] as String? ?? '';
    return title
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }
}

class DiseaseTopicDetailScreen extends StatelessWidget {
  final String title;
  final String description;
  final String group;
  final Map<String, dynamic>? raw;

  const DiseaseTopicDetailScreen({
    super.key,
    required this.title,
    required this.description,
    required this.group,
    this.raw,
  });

  List<String> _extractList(dynamic value) {
    if (value is Iterable) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return value
          .split(RegExp(r'\r?\n'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final data = raw ?? const <String, dynamic>{};
    final summary = (data['summary'] ?? data['ringkasan'] ?? '')
        .toString()
        .trim();
    final symptoms = _extractList(data['symptoms'] ?? data['gejala']);
    final care = _extractList(data['care'] ?? data['perawatan']);
    final prevention = _extractList(data['prevention'] ?? data['pencegahan']);
    final dangerSigns = _extractList(
      data['danger_signs'] ?? data['tanda_bahaya'],
    );
    final hasStructuredSections =
        symptoms.isNotEmpty ||
        care.isNotEmpty ||
        prevention.isNotEmpty ||
        dangerSigns.isNotEmpty;

    return _TopicPage(
      title: 'Detail Panduan',
      children: [
        _TopicIntro(
          icon: Icons.medical_information_rounded,
          title: title,
          subtitle: summary.isNotEmpty
              ? summary
              : 'Panduan kesehatan untuk kategori $group.',
          badge: 'Kategori $group',
        ),
        const SizedBox(height: 18),
        if (hasStructuredSections) ...[
          if (symptoms.isNotEmpty) ...[
            _SectionCard(
              icon: Icons.sick_outlined,
              fallbackIcon: Icons.coronavirus_outlined,
              title: 'Gejala yang Sering Muncul',
              items: symptoms,
            ),
            const SizedBox(height: 14),
          ],
          if (care.isNotEmpty) ...[
            _SectionCard(
              icon: Icons.healing_rounded,
              fallbackIcon: Icons.healing_rounded,
              title: 'Langkah Perawatan Mandiri',
              items: care,
            ),
            const SizedBox(height: 14),
          ],
          if (prevention.isNotEmpty) ...[
            _SectionCard(
              icon: Icons.verified_user_outlined,
              fallbackIcon: Icons.verified_user_outlined,
              title: 'Langkah Pencegahan',
              items: prevention,
            ),
            const SizedBox(height: 14),
          ],
          if (dangerSigns.isNotEmpty) ...[
            _SectionCard(
              icon: Icons.warning_amber_rounded,
              fallbackIcon: Icons.warning_amber_rounded,
              title: 'Tanda Bahaya (Segera ke Dokter)',
              items: dangerSigns,
              isDanger: true,
            ),
            const SizedBox(height: 14),
          ],
        ] else ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    group,
                    style: const TextStyle(
                      color: _teal,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _darkTeal,
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  description,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.65,
                    color: Color(0xFF425A54),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: _teal, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Informasi ini bersifat edukasi awal. Segera hubungi dokter atau fasilitas kesehatan terdekat bila gejala memburuk.',
                  style: TextStyle(
                    color: _darkTeal,
                    fontSize: 11.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final IconData fallbackIcon;
  final String title;
  final List<String> items;
  final bool isDanger;

  const _SectionCard({
    required this.icon,
    required this.fallbackIcon,
    required this.title,
    required this.items,
    this.isDanger = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isDanger ? const Color(0xFFB45309) : _teal;
    final softBg = isDanger ? const Color(0xFFFFF7ED) : _mint;
    final borderColor = isDanger ? const Color(0xFFFED7AA) : _border;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(fallbackIcon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDanger ? const Color(0xFF9A3412) : _darkTeal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SelectableText(
                    items[i],
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: Color(0xFF3E5650),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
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

class _TopicIntro extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;

  const _TopicIntro({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 112),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    decoration: BoxDecoration(
      color: _teal,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF199D8D),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (badge != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF199D8D),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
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

class _TopicPage extends StatelessWidget {
  final String title;
  final Widget? action;
  final List<Widget> children;

  const _TopicPage({required this.title, required this.children, this.action});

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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                        tooltip: 'Back',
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
                    MediaQuery.sizeOf(context).width * .075,
                    0,
                    MediaQuery.sizeOf(context).width * .075,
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
