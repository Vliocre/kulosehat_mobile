import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'api_service.dart';

/// Parsed realtime message event delivered over Laravel Reverb (Pusher protocol v7).
class RealtimeMessageEvent {
  const RealtimeMessageEvent({
    required this.keluhanId,
    required this.conversationStatus,
    required this.senderId,
    required this.recipientId,
    required this.recipientUnreadCount,
    required this.messageId,
    required this.senderName,
    required this.senderRole,
    required this.pesan,
    required this.hasImage,
    required this.createdAt,
    required this.timeLabel,
    this.apiImageUrl,
    this.dibacaAt,
  });

  final int keluhanId;
  final String conversationStatus;
  final int senderId;
  final int recipientId;
  final int recipientUnreadCount;
  final int messageId;
  final String senderName;
  final String senderRole;
  final String pesan;
  final bool hasImage;
  final String? apiImageUrl;
  final String? dibacaAt;
  final String? createdAt;
  final String timeLabel;

  factory RealtimeMessageEvent.fromPayload(Map<String, dynamic> payload) {
    final msg = payload['message'] is Map
        ? Map<String, dynamic>.from(payload['message'] as Map)
        : <String, dynamic>{};

    final rawApiUrl = (msg['api_image_url'] ?? '').toString().trim();
    return RealtimeMessageEvent(
      keluhanId: (payload['keluhan_id'] as num?)?.toInt() ??
          (msg['keluhan_id'] as num?)?.toInt() ??
          0,
      conversationStatus: (payload['conversation_status'] ?? '').toString(),
      senderId: (payload['sender_id'] as num?)?.toInt() ??
          (msg['sender_id'] as num?)?.toInt() ??
          0,
      recipientId: (payload['recipient_id'] as num?)?.toInt() ?? 0,
      recipientUnreadCount:
          (payload['recipient_unread_count'] as num?)?.toInt() ?? 0,
      messageId: (msg['id'] as num?)?.toInt() ?? 0,
      senderName: (msg['sender_name'] ?? 'Dokter').toString(),
      senderRole: (msg['sender_role'] ?? 'pengguna').toString(),
      pesan: (msg['pesan'] ?? '').toString(),
      hasImage: msg['has_image'] == true || rawApiUrl.isNotEmpty,
      apiImageUrl:
          rawApiUrl.isEmpty ? null : ApiService.resolveApiMediaUrl(rawApiUrl),
      dibacaAt: msg['dibaca_at']?.toString(),
      createdAt: msg['created_at']?.toString(),
      timeLabel: (msg['time_label'] ?? '').toString(),
    );
  }
}

/// Parsed conversation lifecycle event (accepted, closed, rejected, read, created).
class RealtimeConversationEvent {
  const RealtimeConversationEvent({
    required this.keluhanId,
    required this.action,
    required this.actorId,
    required this.premiumStatus,
    required this.patientId,
    required this.doctorId,
    required this.patientUnreadCount,
    required this.doctorUnreadCount,
  });

  final int keluhanId;
  final String action;
  final int actorId;
  final String premiumStatus;
  final int patientId;
  final int doctorId;
  final int patientUnreadCount;
  final int doctorUnreadCount;

  int unreadCountForUser(int userId) {
    if (userId == patientId) return patientUnreadCount;
    if (userId == doctorId) return doctorUnreadCount;
    return 0;
  }

  factory RealtimeConversationEvent.fromPayload(Map<String, dynamic> payload) {
    return RealtimeConversationEvent(
      keluhanId: (payload['keluhan_id'] as num?)?.toInt() ?? 0,
      action: (payload['action'] ?? '').toString(),
      actorId: (payload['actor_id'] as num?)?.toInt() ?? 0,
      premiumStatus: (payload['premium_status'] ?? '').toString(),
      patientId: (payload['patient_id'] as num?)?.toInt() ?? 0,
      doctorId: (payload['doctor_id'] as num?)?.toInt() ?? 0,
      patientUnreadCount:
          (payload['patient_unread_count'] as num?)?.toInt() ?? 0,
      doctorUnreadCount: (payload['doctor_unread_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Decoded envelope from a Pusher/Reverb WebSocket text frame.
class ParsedRealtimeFrame {
  const ParsedRealtimeFrame({
    required this.event,
    required this.data,
    this.channel,
  });

  final String event;
  final Map<String, dynamic> data;
  final String? channel;
}

typedef WebSocketChannelFactory = WebSocketChannel Function(Uri uri);

/// Lightweight pure-Dart WebSocket client for Laravel Reverb (Pusher Protocol v7).
/// Falls back silently when Reverb is disabled or unreachable so polling can take over.
class HelavioRealtimeService {
  HelavioRealtimeService({
    required ApiService api,
    WebSocketChannelFactory? channelFactory,
  })  : _api = api,
        _channelFactory = channelFactory ?? WebSocketChannel.connect;

  final ApiService _api;
  final WebSocketChannelFactory _channelFactory;

  final ValueNotifier<bool> isConnected = ValueNotifier<bool>(false);
  final StreamController<RealtimeMessageEvent> _messageController =
      StreamController<RealtimeMessageEvent>.broadcast();
  final StreamController<RealtimeConversationEvent> _conversationController =
      StreamController<RealtimeConversationEvent>.broadcast();

  Stream<RealtimeMessageEvent> get messages => _messageController.stream;
  Stream<RealtimeConversationEvent> get conversationUpdates =>
      _conversationController.stream;

  final Set<String> _channels = <String>{};
  final Set<String> _subscribedChannels = <String>{};

  WebSocketChannel? _ws;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;

  Map<String, dynamic>? _config;
  String? _socketId;
  int _reconnectAttempts = 0;
  bool _disposed = false;
  bool _connecting = false;

  /// Pure helper to parse a raw Pusher/Reverb JSON frame.
  static ParsedRealtimeFrame? parseFrame(dynamic raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final event = (decoded['event'] ?? '').toString();
      if (event.isEmpty) return null;

      final rawData = decoded['data'];
      Map<String, dynamic> dataMap = <String, dynamic>{};
      if (rawData is Map) {
        dataMap = Map<String, dynamic>.from(rawData);
      } else if (rawData is String && rawData.trim().isNotEmpty) {
        try {
          final inner = jsonDecode(rawData);
          if (inner is Map) {
            dataMap = Map<String, dynamic>.from(inner);
          }
        } catch (_) {}
      }

      return ParsedRealtimeFrame(
        event: event,
        data: dataMap,
        channel: decoded['channel']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Build Reverb WebSocket URI from backend `/api/realtime/config`.
  static Uri? buildWebSocketUri(
    Map<String, dynamic> config, {
    String? apiBaseUrl,
  }) {
    if (config['enabled'] != true) return null;
    final key = (config['key'] ?? '').toString().trim();
    var host = (config['host'] ?? '').toString().trim();
    if (key.isEmpty || host.isEmpty) return null;

    if (const ['localhost', '127.0.0.1', '0.0.0.0'].contains(host)) {
      final fallbackHost = Uri.tryParse(apiBaseUrl ?? ApiService.baseUrl)?.host;
      if (fallbackHost != null && fallbackHost.isNotEmpty) {
        host = fallbackHost;
      }
    }

    final scheme = (config['scheme'] ?? 'http').toString().toLowerCase() ==
            'https'
        ? 'wss'
        : 'ws';
    final defaultPort = scheme == 'wss' ? 443 : 8080;
    final port = (config['port'] as num?)?.toInt() ?? defaultPort;

    return Uri(
      scheme: scheme,
      host: host,
      port: port,
      path: '/app/$key',
      queryParameters: const {
        'protocol': '7',
        'client': 'helavio-flutter',
        'version': '1.0',
        'flash': 'false',
      },
    );
  }

  Future<void> connect(Iterable<String> channels) async {
    if (_disposed) return;
    _channels.addAll(channels.where((c) => c.trim().isNotEmpty));
    if (_connecting) return;

    if (_ws != null && _socketId != null && isConnected.value) {
      await _subscribePendingChannels();
      return;
    }

    _connecting = true;
    try {
      final config = await _api.getRealtimeConfig();
      if (_disposed) return;
      _config = config;

      final uri = buildWebSocketUri(config);
      if (uri == null) {
        _setConnected(false);
        return;
      }

      await _openSocket(uri);
    } catch (e) {
      debugPrint('HelavioRealtimeService connect error: $e');
      _setConnected(false);
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  Future<void> _openSocket(Uri uri) async {
    await _closeSocketOnly();
    if (_disposed) return;

    try {
      final channel = _channelFactory(uri);
      _ws = channel;
      _wsSub = channel.stream.listen(
        _handleIncomingFrame,
        onError: (Object err) {
          debugPrint('HelavioRealtimeService socket error: $err');
          _handleDisconnect();
        },
        onDone: _handleDisconnect,
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('HelavioRealtimeService failed opening $uri: $e');
      _handleDisconnect();
    }
  }

  void _handleIncomingFrame(dynamic raw) {
    if (_disposed) return;
    final frame = parseFrame(raw);
    if (frame == null) return;

    switch (frame.event) {
      case 'pusher:connection_established':
        final socketId = frame.data['socket_id']?.toString();
        if (socketId != null && socketId.isNotEmpty) {
          _socketId = socketId;
          _reconnectAttempts = 0;
          _setConnected(true);
          final activityTimeout =
              (frame.data['activity_timeout'] as num?)?.toInt() ?? 30;
          _startHeartbeat(activityTimeout);
          unawaited(_subscribePendingChannels());
        }
        break;
      case 'pusher:ping':
        _sendJson({'event': 'pusher:pong', 'data': <String, dynamic>{}});
        break;
      case 'pusher:pong':
        break;
      case 'pusher:error':
        debugPrint('HelavioRealtimeService pusher:error ${frame.data}');
        break;
      case 'message.sent':
      case '.message.sent':
        if (!_messageController.isClosed) {
          _messageController.add(RealtimeMessageEvent.fromPayload(frame.data));
        }
        break;
      case 'conversation.updated':
      case '.conversation.updated':
        if (!_conversationController.isClosed) {
          _conversationController.add(
            RealtimeConversationEvent.fromPayload(frame.data),
          );
        }
        break;
      default:
        break;
    }
  }

  Future<void> _subscribePendingChannels() async {
    final socketId = _socketId;
    if (socketId == null || _ws == null || _disposed) return;

    final authEndpoint =
        (_config?['auth_endpoint'] ?? '/api/broadcasting/auth').toString();

    for (final channelName in _channels.toList()) {
      if (_disposed || _subscribedChannels.contains(channelName)) continue;

      if (channelName.startsWith('private-')) {
        final auth = await _api.authenticateBroadcastChannel(
          authEndpoint: authEndpoint,
          socketId: socketId,
          channelName: channelName,
        );
        if (_disposed || auth == null || auth.isEmpty) continue;
        _subscribedChannels.add(channelName);
        _sendJson({
          'event': 'pusher:subscribe',
          'data': {'auth': auth, 'channel': channelName},
        });
      } else {
        _subscribedChannels.add(channelName);
        _sendJson({
          'event': 'pusher:subscribe',
          'data': {'channel': channelName},
        });
      }
    }
  }

  void _sendJson(Map<String, dynamic> payload) {
    try {
      _ws?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _startHeartbeat(int activityTimeoutSeconds) {
    _heartbeatTimer?.cancel();
    final intervalSeconds = (activityTimeoutSeconds - 5).clamp(15, 60);
    _heartbeatTimer = Timer.periodic(
      Duration(seconds: intervalSeconds),
      (_) {
        if (_disposed || !isConnected.value) return;
        _sendJson({'event': 'pusher:ping', 'data': <String, dynamic>{}});
      },
    );
  }

  void _handleDisconnect() {
    if (_disposed) return;
    _heartbeatTimer?.cancel();
    _socketId = null;
    _subscribedChannels.clear();
    _setConnected(false);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed || _config?['enabled'] != true) return;
    _reconnectTimer?.cancel();
    final delaySeconds = [2, 4, 8, 15][_reconnectAttempts.clamp(0, 3)];
    _reconnectAttempts += 1;
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      if (_disposed) return;
      final uri = _config != null ? buildWebSocketUri(_config!) : null;
      if (uri != null) {
        unawaited(_openSocket(uri));
      }
    });
  }

  void _setConnected(bool value) {
    if (_disposed) return;
    if (isConnected.value != value) {
      isConnected.value = value;
    }
  }

  Future<void> _closeSocketOnly() async {
    _heartbeatTimer?.cancel();
    _socketId = null;
    _subscribedChannels.clear();
    await _wsSub?.cancel();
    _wsSub = null;
    try {
      await _ws?.sink.close();
    } catch (_) {}
    _ws = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    await _closeSocketOnly();
    await _messageController.close();
    await _conversationController.close();
    isConnected.dispose();
  }
}
