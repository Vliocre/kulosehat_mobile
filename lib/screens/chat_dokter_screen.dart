import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../services/helavio_realtime_service.dart';
import '../theme/helavio_theme.dart';
import '../widgets/helavio_shared_transition.dart';

class _DoctorChatMessage {
  const _DoctorChatMessage({
    required this.id,
    required this.isUser,
    required this.senderName,
    required this.text,
    required this.timeLabel,
    this.imageUrl,
    this.isRead = false,
  });

  final int id;
  final bool isUser;
  final String senderName;
  final String text;
  final String timeLabel;
  final String? imageUrl;
  final bool isRead;

  _DoctorChatMessage copyWith({bool? isRead}) {
    return _DoctorChatMessage(
      id: id,
      isUser: isUser,
      senderName: senderName,
      text: text,
      timeLabel: timeLabel,
      imageUrl: imageUrl,
      isRead: isRead ?? this.isRead,
    );
  }

  factory _DoctorChatMessage.fromJson(Map<String, dynamic> json) {
    final rawUrl = (json['image_url'] ?? '').toString().trim();
    return _DoctorChatMessage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      isUser: json['is_mine'] == true,
      senderName: (json['sender_name'] ?? '').toString(),
      text: (json['pesan'] ?? '').toString(),
      timeLabel: _formatIsoTime(json['created_at']?.toString()),
      imageUrl: rawUrl.isEmpty ? null : ApiService.resolveApiMediaUrl(rawUrl),
      isRead: json['dibaca_at'] != null,
    );
  }

  factory _DoctorChatMessage.fromRealtime(
    RealtimeMessageEvent event, {
    required bool isMine,
  }) {
    final label = event.timeLabel.isNotEmpty
        ? event.timeLabel
        : _formatIsoTime(event.createdAt);
    return _DoctorChatMessage(
      id: event.messageId,
      isUser: isMine,
      senderName: event.senderName,
      text: event.pesan,
      timeLabel: label,
      imageUrl: event.apiImageUrl,
      isRead: event.dibacaAt != null && event.dibacaAt!.isNotEmpty,
    );
  }
}

String _formatIsoTime(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// Figma 2146:2543 (Chat Dokter bergaya WhatsApp, sinkron dengan website Laravel).
class ChatDokterScreen extends StatefulWidget {
  const ChatDokterScreen({
    super.key,
    required this.conversationId,
    required this.doctorName,
    this.doctorSpecialty = 'Dokter Umum',
    this.doctorInitials = 'DR',
    this.api,
    this.enablePolling = true,
    this.avatarHeroTag,
  });

  final int conversationId;
  final String doctorName;
  final String doctorSpecialty;
  final String doctorInitials;
  final ApiService? api;
  final bool enablePolling;
  final String? avatarHeroTag;

  @override
  State<ChatDokterScreen> createState() => _ChatDokterScreenState();
}

class _ChatDokterScreenState extends State<ChatDokterScreen> {
  late final ApiService _api;
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final ImagePicker _picker = ImagePicker();

  Timer? _pollTimer;
  HelavioRealtimeService? _realtime;
  StreamSubscription<RealtimeMessageEvent>? _realtimeMsgSub;
  StreamSubscription<RealtimeConversationEvent>? _realtimeConvSub;
  VoidCallback? _connListener;

  Map<String, String> _mediaHeaders = const {};
  List<_DoctorChatMessage> _messages = [];

  int? _currentUserId;
  bool _wsConnected = false;
  bool _loading = true;
  bool _sending = false;
  bool _closing = false;
  String? _errorMessage;
  String _judul = '';
  String _premiumStatus = 'requested';
  bool _canSend = false;
  String _partnerName = '';
  String _partnerSpecialty = '';
  String? _pendingImagePath;
  String? _pendingImageName;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _partnerName = widget.doctorName;
    _partnerSpecialty = widget.doctorSpecialty;
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final results = await Future.wait([
      _api.authMediaHeaders(),
      _api.getCurrentUserId(),
    ]);
    if (!mounted) return;
    _mediaHeaders = results[0] as Map<String, String>;
    _currentUserId = results[1] as int?;
    await _loadDetail(showLoader: true);

    if (widget.enablePolling && mounted) {
      _setupRealtime();
      _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!mounted || _sending || _closing) return;
        // Skip periodic polling whenever WebSocket connection is active.
        if (_wsConnected) return;
        if (_premiumStatus == 'requested' || _premiumStatus == 'active') {
          _loadDetail(showLoader: false);
        }
      });
    }
  }

  void _setupRealtime() {
    final realtime = HelavioRealtimeService(api: _api);
    _realtime = realtime;

    _connListener = () {
      if (!mounted) return;
      final connected = realtime.isConnected.value;
      if (connected != _wsConnected) {
        setState(() => _wsConnected = connected);
      }
    };
    realtime.isConnected.addListener(_connListener!);

    _realtimeMsgSub = realtime.messages.listen((event) {
      if (!mounted || event.keluhanId != widget.conversationId) return;
      if (_messages.any((m) => m.id > 0 && m.id == event.messageId)) return;

      final isMine = _currentUserId != null
          ? event.senderId == _currentUserId
          : event.senderRole != 'dokter';

      setState(() {
        _messages = [
          ..._messages,
          _DoctorChatMessage.fromRealtime(event, isMine: isMine),
        ];
        if (event.conversationStatus.isNotEmpty) {
          _premiumStatus = event.conversationStatus;
        }
      });
      _scrollToBottom();

      if (!isMine) {
        unawaited(_api.markPremiumConversationRead(widget.conversationId));
      }
    });

    _realtimeConvSub = realtime.conversationUpdates.listen((event) {
      if (!mounted || event.keluhanId != widget.conversationId) return;

      if (event.action == 'read') {
        if (_currentUserId == null || event.actorId != _currentUserId) {
          setState(() {
            _messages = _messages
                .map((m) => m.isUser ? m.copyWith(isRead: true) : m)
                .toList();
          });
        }
        return;
      }

      if (event.premiumStatus.isNotEmpty &&
          event.premiumStatus != _premiumStatus) {
        setState(() {
          _premiumStatus = event.premiumStatus;
          if (_premiumStatus == 'closed' || _premiumStatus == 'rejected') {
            _canSend = false;
          }
        });
        unawaited(_loadDetail(showLoader: false));
      }
    });

    unawaited(
      realtime.connect(['private-premium.conversation.${widget.conversationId}']),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _realtimeMsgSub?.cancel();
    _realtimeConvSub?.cancel();
    if (_realtime != null) {
      if (_connListener != null) {
        _realtime!.isConnected.removeListener(_connListener!);
      }
      unawaited(_realtime!.dispose());
    }
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadDetail({required bool showLoader}) async {
    if (showLoader && mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    try {
      final res = await _api.getPremiumConversationDetail(widget.conversationId);
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final conv = data['conversation'] is Map
            ? Map<String, dynamic>.from(data['conversation'] as Map)
            : <String, dynamic>{};
        final rawMessages = data['messages'] is List
            ? data['messages'] as List
            : const [];
        final parsed = rawMessages
            .whereType<Map>()
            .map((m) {
              final map = Map<String, dynamic>.from(m);
              if (map['is_mine'] == true &&
                  _currentUserId == null &&
                  map['sender_id'] is num) {
                _currentUserId = (map['sender_id'] as num).toInt();
              }
              return _DoctorChatMessage.fromJson(map);
            })
            .toList();
        final hadCount = _messages.length;

        setState(() {
          _messages = parsed;
          _judul = (conv['judul'] ?? _judul).toString();
          _premiumStatus = (conv['premium_status'] ?? _premiumStatus).toString();
          _canSend = conv['can_send'] == true;
          final partner = (conv['partner_name'] ?? conv['doctor_name'] ?? '')
              .toString()
              .trim();
          if (partner.isNotEmpty) _partnerName = partner;
          final spec = (conv['doctor_specialty'] ?? '').toString().trim();
          if (spec.isNotEmpty) _partnerSpecialty = spec;
          _loading = false;
          _errorMessage = null;
        });

        if (showLoader || parsed.length > hadCount) {
          _scrollToBottom();
        }
      } else if (showLoader) {
        setState(() {
          _loading = false;
          _errorMessage = (res['message'] ?? 'Gagal memuat percakapan.')
              .toString();
        });
      }
    } catch (_) {
      if (showLoader && mounted) {
        setState(() {
          _loading = false;
          _errorMessage = 'Tidak dapat terhubung ke server Helavio.';
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickAttachment(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() {
        _pendingImagePath = file.path;
        _pendingImageName = file.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat mengakses kamera/galeri.')),
      );
    }
  }

  void _showAttachmentSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD0DDD9),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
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
                  _pickAttachment(ImageSource.camera);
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
                title: const Text('Pilih Foto dari Galeri'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAttachment(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    final imagePath = _pendingImagePath;
    if ((text.isEmpty && imagePath == null) || !_canSend || _sending) return;

    setState(() => _sending = true);
    try {
      final res = await _api.sendPremiumMessage(
        widget.conversationId,
        pesan: text,
        imagePath: imagePath,
      );
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map) {
        final msg = _DoctorChatMessage.fromJson(
          Map<String, dynamic>.from(res['data'] as Map),
        );
        setState(() {
          if (!_messages.any((m) => m.id > 0 && m.id == msg.id)) {
            _messages.add(msg);
          }
          _composer.clear();
          _pendingImagePath = null;
          _pendingImageName = null;
          _sending = false;
        });
        _scrollToBottom();
      } else {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] ?? 'Pesan gagal dikirim.').toString(),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Koneksi terputus. Pesan gagal dikirim.'),
        ),
      );
    }
  }

  Future<void> _confirmCloseSession() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Akhiri Konsultasi?'),
        content: const Text(
          'Setelah diakhiri, sesi tidak dapat menerima pesan baru, tetapi riwayat percakapan tetap tersimpan di aplikasi dan website.',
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
            child: const Text('Akhiri Sesi'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _closing = true);
    try {
      final res = await _api.closePremiumConversation(widget.conversationId);
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _premiumStatus = 'closed';
          _canSend = false;
          _closing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] ?? 'Konsultasi berhasil diselesaikan.').toString(),
            ),
          ),
        );
      } else {
        setState(() => _closing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] ?? 'Gagal mengakhiri konsultasi.').toString(),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _closing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal terhubung ke server.')),
      );
    }
  }

  String get _statusSubtitle => switch (_premiumStatus) {
    'active' => '$_partnerSpecialty · Konsultasi aktif',
    'requested' => '$_partnerSpecialty · Menunggu dokter menerima',
    'closed' => '$_partnerSpecialty · Sesi selesai',
    'paused' => '$_partnerSpecialty · Sesi dijeda',
    'rejected' => '$_partnerSpecialty · Ditolak',
    _ => _partnerSpecialty,
  };

  String get _bannerLabel => switch (_premiumStatus) {
    'active' => _wsConnected
        ? 'Terhubung realtime · Sinkron dengan website Helavio'
        : 'Sesi aktif · Sinkron dengan website Helavio',
    'requested' => _wsConnected
        ? 'Realtime aktif · Menunggu dokter menerima konsultasi'
        : 'Menunggu dokter menerima konsultasi · Pesan tambahan tetap tersimpan',
    'closed' => 'Sesi konsultasi selesai · Riwayat hanya baca',
    'paused' => 'Sesi dijeda sementara',
    'rejected' => 'Permintaan konsultasi ditolak dokter',
    _ => 'Status sesi: $_premiumStatus',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF3F1),
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: HelavioColors.headerGradient,
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 10, 12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    HelavioHero(
                      tag: widget.avatarHeroTag,
                      child: CircleAvatar(
                        radius: 19,
                        backgroundColor: Colors.white,
                        child: Text(
                          widget.doctorInitials,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: HelavioColors.tealDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _partnerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            _statusSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFD2F3EC),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Muat ulang chat',
                      onPressed: () => _loadDetail(showLoader: false),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                if (_wsConnected)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF16A34A),
                      shape: BoxShape.circle,
                    ),
                  )
                else
                  Icon(
                    _premiumStatus == 'active'
                        ? Icons.verified_rounded
                        : Icons.schedule_rounded,
                    size: 15,
                    color: _premiumStatus == 'active'
                        ? HelavioColors.tealDark
                        : HelavioColors.muted,
                  ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _bannerLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: HelavioColors.ink,
                    ),
                  ),
                ),
                if (_premiumStatus == 'active')
                  GestureDetector(
                    onTap: _closing ? null : _confirmCloseSession,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HelavioColors.dangerSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _closing ? '...' : 'Akhiri',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: HelavioColors.dangerInk,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: HelavioColors.tealDark),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: HelavioColors.muted),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _loadDetail(showLoader: true),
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

    return RefreshIndicator(
      color: HelavioColors.tealDark,
      onRefresh: () => _loadDetail(showLoader: false),
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        children: [
          if (_judul.isNotEmpty) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Topik: $_judul',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: HelavioColors.tealDark,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_messages.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Belum ada pesan dalam percakapan ini.',
                  style: TextStyle(fontSize: 13, color: HelavioColors.muted),
                ),
              ),
            )
          else
            for (final msg in _messages) ...[
              _buildMessageBubble(msg),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 10),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_pendingImagePath != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8, left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: HelavioColors.softTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(
                        File(_pendingImagePath!),
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.image_outlined,
                          size: 18,
                          color: HelavioColors.tealDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _pendingImageName ?? 'lampiran.jpg',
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
            Row(
              children: [
                IconButton(
                  tooltip: 'Lampirkan foto',
                  onPressed: (_canSend && !_sending)
                      ? _showAttachmentSheet
                      : null,
                  icon: Icon(
                    Icons.attach_file_rounded,
                    color: _canSend
                        ? HelavioColors.tealDark
                        : HelavioColors.subtle,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _composer,
                    enabled: _canSend && !_sending,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: _canSend
                          ? 'Ketik pesan ke dokter...'
                          : 'Percakapan hanya dapat dibaca',
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: HelavioColors.subtle,
                      ),
                      filled: true,
                      fillColor: HelavioColors.canvas,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: FilledButton(
                    key: const ValueKey('chat-dokter-send-button'),
                    onPressed: (_canSend && !_sending) ? _send : null,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: HelavioColors.tealDark,
                      shape: const CircleBorder(),
                    ),
                    child: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(_DoctorChatMessage msg) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 11, 13, 8),
          decoration: BoxDecoration(
            color: msg.isUser ? const Color(0xFFD9F2EC) : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
              bottomRight: Radius.circular(msg.isUser ? 4 : 16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (msg.imageUrl != null) ...[
                GestureDetector(
                  onTap: () => _openImagePreview(msg.imageUrl!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      msg.imageUrl!,
                      headers: _mediaHeaders,
                      width: double.infinity,
                      height: 165,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: HelavioColors.softTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.image_outlined,
                              size: 18,
                              color: HelavioColors.tealDark,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Lampiran foto',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: HelavioColors.tealDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (msg.text.isNotEmpty) const SizedBox(height: 8),
              ],
              if (msg.text.isNotEmpty)
                Text(
                  msg.text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: HelavioColors.ink,
                    height: 1.4,
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.timeLabel,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: HelavioColors.muted,
                    ),
                  ),
                  if (msg.isUser) ...[
                    const SizedBox(width: 4),
                    Icon(
                      msg.isRead
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 14,
                      color: msg.isRead
                          ? HelavioColors.teal
                          : HelavioColors.muted,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openImagePreview(String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.network(url, headers: _mediaHeaders),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
