import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_shared_transition.dart';
import '../widgets/helavio_ui.dart';
import 'keluhan_screen.dart';
import 'pesan_masuk_screen.dart';

class _AliceMessage {
  const _AliceMessage({
    required this.isUser,
    required this.text,
    this.localImagePath,
    this.imageLabel,
    this.remoteImageUrls = const [],
    this.isSystemNotice = false,
  });

  final bool isUser;
  final String text;
  final String? localImagePath;
  final String? imageLabel;
  final List<String> remoteImageUrls;
  final bool isSystemNotice;

  factory _AliceMessage.fromServerJson(Map<String, dynamic> json) {
    final role = (json['role'] ?? 'user').toString().toLowerCase();
    final rawImages = json['images'] is List ? json['images'] as List : const [];
    final urls = rawImages
        .map((e) => ApiService.resolveApiMediaUrl(e.toString()))
        .where((e) => e.isNotEmpty)
        .toList();
    return _AliceMessage(
      isUser: role == 'user',
      text: (json['content'] ?? '').toString(),
      remoteImageUrls: urls,
    );
  }
}

/// Figma 234:255 (Welcome), 2136:13 (Chat & Foto), 2136:14 (Thinking & Error).
/// Sinkron dengan tabel ai_assistant_conversations & ai_assistant_messages website.
class AliceAiScreen extends StatefulWidget {
  const AliceAiScreen({super.key, this.initialPrompt, this.api});

  final String? initialPrompt;
  final ApiService? api;

  @override
  State<AliceAiScreen> createState() => _AliceAiScreenState();
}

class _AliceAiScreenState extends State<AliceAiScreen> {
  late final ApiService _api;
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final ImagePicker _picker = ImagePicker();

  Map<String, String> _mediaHeaders = const {};
  final List<_AliceMessage> _messages = [];
  String? _pendingImagePath;
  String? _pendingImageName;
  bool _initialLoading = true;
  bool _thinking = false;
  bool _thinkingWithPhoto = false;
  _AliceMessage? _pendingOutgoingMessage;
  bool _hasError = false;
  String? _errorText;
  String? _lastUserPrompt;
  String? _lastImagePath;
  bool _aiAvailable = false;
  String? _serverNotice;

  static const _quickPrompts = [
    'Demam dua hari disertai pusing dan batuk kering',
    'Bantu baca hasil cek kolesterol dan gula darah',
    'Pertolongan awal saat maag kambuh malam hari',
  ];

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final headers = await _api.authMediaHeaders();
    if (!mounted) return;
    _mediaHeaders = headers;
    await _loadHistory();
    if (!mounted) return;
    if (widget.initialPrompt != null && widget.initialPrompt!.trim().isNotEmpty) {
      await _sendMessage(widget.initialPrompt!.trim());
    }
  }

  Future<void> _loadHistory() async {
    if (mounted) {
      setState(() => _initialLoading = true);
    }
    try {
      final res = await _api.getAiAssistant();
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final rawMessages = data['messages'] is List
            ? data['messages'] as List
            : const [];
        final loaded = rawMessages
            .whereType<Map>()
            .map((m) => _AliceMessage.fromServerJson(Map<String, dynamic>.from(m)))
            .toList();
        setState(() {
          _messages
            ..clear()
            ..addAll(loaded);
          _aiAvailable = data['ai_available'] == true;
          final notice = (data['notice'] ?? '').toString().trim();
          _serverNotice = notice.isEmpty ? null : notice;
          _initialLoading = false;
          _hasError = false;
          _errorText = null;
        });
        if (loaded.isNotEmpty) {
          _scrollToBottom();
        }
      } else {
        setState(() => _initialLoading = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _initialLoading = false);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _pendingImagePath = picked.path;
        _pendingImageName = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat mengakses kamera/galeri.')),
      );
    }
  }

  void _showPhotoPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD0DDD9),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Kirim Foto Obat atau Hasil Lab',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: HelavioColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: HelavioColors.softTint,
                  child: Icon(
                    Icons.camera_alt_outlined,
                    color: HelavioColors.tealDark,
                  ),
                ),
                title: const Text('Ambil Foto dari Kamera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: HelavioColors.softTint,
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: HelavioColors.tealDark,
                  ),
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendMessage([String? preset, String? retryImagePath]) async {
    final text = (preset ?? _input.text).trim();
    final photoPath = retryImagePath ?? _pendingImagePath;
    final photoName = _pendingImageName;
    if (text.isEmpty && photoPath == null) return;
    if (_thinking) return;

    setState(() {
      _input.clear();
      _pendingImagePath = null;
      _pendingImageName = null;
      _thinking = true;
      _thinkingWithPhoto = photoPath != null && photoPath.isNotEmpty;
      _pendingOutgoingMessage = _AliceMessage(
        isUser: true,
        text: text,
        localImagePath: photoPath,
        imageLabel: photoName,
      );
      _hasError = false;
      _errorText = null;
      _lastUserPrompt = text;
      _lastImagePath = photoPath;
    });
    _scrollToBottom();

    try {
      final res = await _api.sendAiAssistantMessage(
        content: text,
        imagePath: photoPath,
      );
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final msgMap = data['message'] is Map
            ? Map<String, dynamic>.from(data['message'] as Map)
            : <String, dynamic>{};
        final saved = _AliceMessage.fromServerJson(msgMap);
        final aiAvailable = data['ai_available'] == true;
        final notice = (data['notice'] ?? '').toString().trim();
        final assistantReply = data['reply'] is Map
            ? _AliceMessage.fromServerJson(
                Map<String, dynamic>.from(data['reply'] as Map),
              )
            : null;

        setState(() {
          _aiAvailable = aiAvailable;
          if (notice.isNotEmpty) _serverNotice = notice;
          _pendingOutgoingMessage = null;
          _messages.add(
            _AliceMessage(
              isUser: true,
              text: saved.text,
              localImagePath: photoPath,
              imageLabel: photoName,
              remoteImageUrls: saved.remoteImageUrls,
            ),
          );
          if (assistantReply != null) {
            _messages.add(assistantReply);
          } else if (notice.isNotEmpty) {
            _messages.add(
              _AliceMessage(
                isUser: false,
                text: notice,
                isSystemNotice: !aiAvailable,
              ),
            );
          }
          _thinking = false;
          _thinkingWithPhoto = false;
        });
        _scrollToBottom();
      } else {
        setState(() {
          _thinking = false;
          _thinkingWithPhoto = false;
          _pendingOutgoingMessage = null;
          _hasError = true;
          _errorText = (res['message'] ?? 'Pesan gagal dikirim ke server.')
              .toString();
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _thinking = false;
        _thinkingWithPhoto = false;
        _pendingOutgoingMessage = null;
        _hasError = true;
        _errorText =
            'Tidak dapat terhubung ke server Helavio. Periksa koneksi internet kamu.';
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 140,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _resetChat() async {
    if (_messages.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Riwayat Alice AI?'),
        content: const Text(
          'Riwayat pesan dan lampiran foto di Alice AI akan dihapus dari aplikasi dan website.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: HelavioColors.danger,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final res = await _api.resetAiAssistant();
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _messages.clear();
          _thinking = false;
          _thinkingWithPhoto = false;
          _pendingOutgoingMessage = null;
          _hasError = false;
          _errorText = null;
          _pendingImagePath = null;
          _pendingImageName = null;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] ?? 'Gagal mereset riwayat Alice AI.').toString(),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal terhubung ke server.')),
      );
    }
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
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Row(
                  children: [
                    _AliceHeaderCircleButton(
                      tooltip: 'Kembali',
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    HelavioHero(
                      tag: 'helavio-alice-orb',
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: Color(0xFF09544A),
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(7),
                        child: SvgPicture.asset(
                          helavioAsset('mdi_face_woman'),
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Alice',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            _thinking
                                ? 'Sedang berpikir...'
                                : (_aiAvailable
                                      ? 'Asisten Kesehatan · Aktif'
                                      : 'Asisten Kesehatan · Sinkron Web'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFD5F2EC),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _AliceHeaderCircleButton(
                      tooltip: 'Percakapan baru',
                      onTap: _resetChat,
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _AliceHeaderCircleButton(
                      tooltip: 'Keluhan Dokter',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const KeluhanScreen(),
                        ),
                      ),
                      child: const Icon(
                        Icons.history_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!_initialLoading && !_aiAvailable && _serverNotice != null)
            Container(
              width: double.infinity,
              color: HelavioColors.softTint,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.sync_rounded,
                    size: 15,
                    color: HelavioColors.tealDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Riwayat pesan & foto tersimpan di akun Helavio. Model AI server belum diaktifkan.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: HelavioColors.tealDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _initialLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: HelavioColors.tealDark,
                    ),
                  )
                : (_messages.isEmpty &&
                          _pendingOutgoingMessage == null &&
                          !_thinking &&
                          !_hasError
                      ? _buildWelcome()
                      : _buildChatList()),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildWelcome() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(11),
            child: SvgPicture.asset(
              helavioAsset('mdi_face_woman'),
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Ada keluhan apa hari ini?',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: HelavioColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tulis gejala atau kirim foto obat dan hasil lab. Riwayat tersimpan dan sinkron antara aplikasi mobile dan website Helavio.',
          style: TextStyle(
            fontSize: 13,
            color: HelavioColors.muted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        InkWell(
          onTap: _showPhotoPickerSheet,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HelavioColors.border),
              boxShadow: HelavioColors.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: HelavioColors.softTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    color: HelavioColors.tealDark,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kirim foto obat atau hasil lab',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: HelavioColors.ink,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Ambil lewat kamera atau pilih dari galeri',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: HelavioColors.muted,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Atau mulai dari pertanyaan cepat',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: HelavioColors.muted,
          ),
        ),
        const SizedBox(height: 10),
        for (final prompt in _quickPrompts) ...[
          InkWell(
            onTap: () => _sendMessage(prompt),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: HelavioColors.border),
              ),
              child: Text(
                prompt,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: HelavioColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        const Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 14,
              color: HelavioColors.muted,
            ),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Bukan pengganti diagnosis dokter. Jika darurat, segera ke IGD.',
                style: TextStyle(fontSize: 11, color: HelavioColors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChatList() {
    return RefreshIndicator(
      color: HelavioColors.tealDark,
      onRefresh: _loadHistory,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          const Center(
            child: Text(
              'Tersinkronisasi dengan Website',
              style: TextStyle(fontSize: 11.5, color: HelavioColors.muted),
            ),
          ),
          const SizedBox(height: 12),
          for (final msg in _messages) ...[
            if (msg.isUser) _buildUserBubble(msg) else _buildAliceCard(msg),
            const SizedBox(height: 12),
          ],
          if (_pendingOutgoingMessage != null) ...[
            _buildUserBubble(_pendingOutgoingMessage!),
            const SizedBox(height: 12),
          ],
          if (_thinking) _AliceThinkingCard(hasPhoto: _thinkingWithPhoto),
          if (_hasError) _buildErrorCard(),
        ],
      ),
    );
  }

  Widget _buildUserBubble(_AliceMessage msg) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: const BoxDecoration(
            color: HelavioColors.teal,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (msg.remoteImageUrls.isNotEmpty) ...[
                for (final url in msg.remoteImageUrls) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      headers: _mediaHeaders,
                      width: double.infinity,
                      height: 140,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _fallbackThumb(msg.localImagePath, msg.imageLabel),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ] else if (msg.localImagePath != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(msg.localImagePath!),
                    width: double.infinity,
                    height: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        _fallbackThumb(msg.localImagePath, msg.imageLabel),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (msg.text.isNotEmpty)
                Text(
                  msg.text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackThumb(String? localPath, String? label) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (localPath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(localPath),
                width: 38,
                height: 38,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.image_outlined, color: Colors.white),
              ),
            )
          else
            const Icon(Icons.image_outlined, color: Colors.white),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label ?? 'foto_lampiran.jpg',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAliceCard(_AliceMessage msg) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: HelavioColors.tealDark,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: SvgPicture.asset(
                helavioAsset('mdi_face_woman'),
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              msg.isSystemNotice ? 'Status Alice AI' : 'Alice',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: HelavioColors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HelavioColors.border),
            boxShadow: HelavioColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                msg.text,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: HelavioColors.ink,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _AliceActionChip(
                    icon: Icons.copy_rounded,
                    label: 'Salin',
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: msg.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Teks disalin.')),
                      );
                    },
                  ),
                  _AliceActionChip(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Chat Dokter',
                    highlighted: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PesanMasukScreen(api: _api),
                      ),
                    ),
                  ),
                  _AliceActionChip(
                    icon: Icons.medical_services_outlined,
                    label: 'Ke Keluhan Dokter',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const KeluhanScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HelavioColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pengiriman gagal',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: HelavioColors.dangerInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _errorText ??
                'Periksa koneksi internet kamu lalu kirim ulang pesan terakhir.',
            style: const TextStyle(
              fontSize: 12,
              color: HelavioColors.dangerInk,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton(
                onPressed: () {
                  if (_lastUserPrompt != null || _lastImagePath != null) {
                    _sendMessage(_lastUserPrompt ?? '', _lastImagePath);
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: HelavioColors.tealDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                child: const Text(
                  'Kirim ulang',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const KeluhanScreen(),
                  ),
                ),
                child: const Text(
                  'Buka Keluhan',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: HelavioColors.border),
            boxShadow: HelavioColors.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_pendingImageName != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: HelavioColors.softTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_pendingImagePath != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(
                            File(_pendingImagePath!),
                            width: 24,
                            height: 24,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.image_outlined,
                              size: 16,
                              color: HelavioColors.tealDark,
                            ),
                          ),
                        )
                      else
                        const Icon(
                          Icons.image_outlined,
                          size: 16,
                          color: HelavioColors.tealDark,
                        ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _pendingImageName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: HelavioColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => setState(() {
                          _pendingImagePath = null;
                          _pendingImageName = null;
                        }),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              TextField(
                controller: _input,
                minLines: 1,
                maxLines: 3,
                enabled: !_thinking,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: HelavioColors.ink,
                  height: 1.35,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: _thinking
                      ? 'Alice sedang berpikir...'
                      : 'Tulis keluhan atau pertanyaan...',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: HelavioColors.subtle,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.fromLTRB(2, 2, 2, 10),
                ),
              ),
              Row(
                children: [
                  _ComposerMediaButton(
                    tooltip: 'Kamera',
                    icon: Icons.camera_alt_outlined,
                    onTap: _thinking
                        ? null
                        : () => _pickPhoto(ImageSource.camera),
                  ),
                  const SizedBox(width: 8),
                  _ComposerMediaButton(
                    tooltip: 'Galeri',
                    icon: Icons.photo_outlined,
                    onTap: _thinking
                        ? null
                        : () => _pickPhoto(ImageSource.gallery),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: FilledButton(
                      key: const ValueKey('alice-send-button'),
                      onPressed: _thinking ? null : () => _sendMessage(),
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: HelavioColors.tealDark,
                        disabledBackgroundColor:
                            HelavioColors.tealDark.withValues(alpha: 0.45),
                        shape: const CircleBorder(),
                      ),
                      child: _thinking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.arrow_upward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AliceHeaderCircleButton extends StatelessWidget {
  const _AliceHeaderCircleButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF09544A),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 36, height: 36, child: Center(child: child)),
        ),
      ),
    );
  }
}

class _ComposerMediaButton extends StatelessWidget {
  const _ComposerMediaButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFFEEF5F3),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 36,
            child: Icon(
              icon,
              size: 19,
              color: onTap == null
                  ? HelavioColors.subtle
                  : HelavioColors.tealDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _AliceThinkingCard extends StatefulWidget {
  const _AliceThinkingCard({required this.hasPhoto});

  final bool hasPhoto;

  @override
  State<_AliceThinkingCard> createState() => _AliceThinkingCardState();
}

class _AliceThinkingCardState extends State<_AliceThinkingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final shimmerColor = Color.lerp(
          const Color(0xFFEAF3F1),
          const Color(0xFFD2E7E3),
          0.5 + 0.5 * math.sin(t * 2 * math.pi),
        )!;
        final shimmerColorAlt = Color.lerp(
          const Color(0xFFEAF3F1),
          const Color(0xFFD2E7E3),
          0.5 + 0.5 * math.sin((t + 0.35) * 2 * math.pi),
        )!;

        return Column(
          key: const ValueKey('alice-thinking-card'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: HelavioColors.tealDark,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(4),
                  child: SvgPicture.asset(
                    helavioAsset('mdi_face_woman'),
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                const Text(
                  'Alice',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: HelavioColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: HelavioColors.border),
                boxShadow: HelavioColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF5F3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (index) {
                            final phase = (t * 2 * math.pi) - (index * 0.85);
                            final wave = math.max(0.0, math.sin(phase));
                            return Transform.translate(
                              offset: Offset(0, -3.5 * wave),
                              child: Container(
                                width: 6.5,
                                height: 6.5,
                                margin: const EdgeInsets.only(right: 4),
                                decoration: BoxDecoration(
                                  color: HelavioColors.tealDark.withValues(
                                    alpha: 0.45 + 0.55 * wave,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Alice sedang berpikir...',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: HelavioColors.tealDark,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                widget.hasPhoto
                                    ? 'Menganalisis foto dan menyusun panduan awal'
                                    : 'Menyusun panduan kesehatan untuk kamu',
                                style: const TextStyle(
                                  fontSize: 11.2,
                                  color: HelavioColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _skeletonBar(shimmerColor, 1.0),
                  const SizedBox(height: 8),
                  _skeletonBar(shimmerColorAlt, 0.84),
                  const SizedBox(height: 8),
                  _skeletonBar(shimmerColor, 0.58),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _skeletonBar(Color color, double widthFactor) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

class _AliceActionChip extends StatelessWidget {
  const _AliceActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: highlighted ? HelavioColors.softTint : HelavioColors.canvas,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: highlighted
                ? HelavioColors.teal.withValues(alpha: 0.35)
                : HelavioColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: highlighted ? HelavioColors.tealDark : HelavioColors.muted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: highlighted
                    ? HelavioColors.tealDark
                    : HelavioColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
