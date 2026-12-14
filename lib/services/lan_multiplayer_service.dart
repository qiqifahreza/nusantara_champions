import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/element_type.dart';
import '../models/game_models.dart';

class LanMultiplayerService {
  static const int wsPort = 45454;
  static const int udpDiscoveryPort = 45455;
  static const int udpBeaconPort = 45456;

  bool isHost = false;
  String roomCode = '';

  HttpServer? _httpServer;
  RawDatagramSocket? _udpResponder;
  Timer? _beaconTimer;
  WebSocket? _peerSocket;
  StreamSubscription? _wsSub;
  bool _disposed = false;

  VoidCallback? onPeerConnected;
  VoidCallback? onPeerDisconnected;
  void Function(int playerIdx, ElementType element, bool confirmed)? onElementUpdate;
  void Function(int playerIdx)? onPeerReady;
  void Function(PlayerInput input)? onRemoteInput;
  void Function(BattleSnapshot snapshot)? onRemoteSnapshot;
  void Function()? onPeerRematch;

  Future<List<String>> _getAllLocalIpv4() async {
    if (kIsWeb) return [];
    final list = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && !addr.address.startsWith('169.254.')) {
            list.add(addr.address);
          }
        }
      }
    } catch (_) {}
    return list;
  }

  List<InternetAddress> _broadcastTargets(List<String> localIps) {
    final targets = <String>{'255.255.255.255'};
    for (final ip in localIps) {
      final parts = ip.split('.');
      if (parts.length == 4) {
        targets.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
      }
    }
    return targets.map((s) => InternetAddress(s)).toList();
  }

  Future<String> createRoom() async {
    await close();
    _disposed = false;
    isHost = true;
    roomCode = (1000 + Random().nextInt(9000)).toString();
    final localIps = await _getAllLocalIpv4();
    final targets = _broadcastTargets(localIps);

    _httpServer = await HttpServer.bind(InternetAddress.anyIPv4, wsPort, shared: true);
    _httpServer!.listen((HttpRequest req) async {
      if (_disposed) return;
      if (WebSocketTransformer.isUpgradeRequest(req)) {
        final codeParam = req.uri.queryParameters['code'];
        if (codeParam != roomCode || _peerSocket != null) {
          req.response.statusCode = HttpStatus.forbidden;
          await req.response.close();
          return;
        }
        final ws = await WebSocketTransformer.upgrade(req);
        _stopDiscoveryBroadcasts();
        _attachPeerSocket(ws);
        _sendJson({'type': 'welcome', 'code': roomCode});
        onPeerConnected?.call();
      } else {
        req.response.statusCode = HttpStatus.ok;
        req.response.write('Nusantara Champions Room');
        await req.response.close();
      }
    });

    // 1. Passive UDP Discovery Responder (port 45455)
    try {
      _udpResponder = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        udpDiscoveryPort,
        reuseAddress: true,
      );
      _udpResponder!.broadcastEnabled = true;
      _udpResponder!.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read && _udpResponder != null) {
          final dg = _udpResponder!.receive();
          if (dg == null) return;
          final msg = utf8.decode(dg.data, allowMalformed: true).trim();
          if (msg == 'NC_DISCOVER:$roomCode') {
            final reply = utf8.encode('NC_HOST:$roomCode');
            _udpResponder!.send(reply, dg.address, dg.port);
          }
        }
      });
    } catch (_) {}

    // 2. Active UDP Beacon (port 45456) for cross-OS automatic discovery without IP
    try {
      final beaconSender = _udpResponder ??
          await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0, reuseAddress: true);
      beaconSender.broadcastEnabled = true;
      _beaconTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (_disposed || _peerSocket != null) return;
        final payload = utf8.encode('NC_BEACON:$roomCode');
        for (final t in targets) {
          try {
            beaconSender.send(payload, t, udpBeaconPort);
          } catch (_) {}
        }
      });
    } catch (_) {}

    return roomCode;
  }

  void _stopDiscoveryBroadcasts() {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    try {
      _udpResponder?.close();
    } catch (_) {}
    _udpResponder = null;
  }

  Future<bool> joinRoom(String code) async {
    await close();
    _disposed = false;
    isHost = false;
    roomCode = code.trim();
    final localIps = await _getAllLocalIpv4();

    // 1. Check localhost (helpful if testing 2 windows on same desktop)
    if (await _tryConnectWs('127.0.0.1', wsPort, roomCode, timeoutMs: 250)) {
      return true;
    }

    // 2. Simultaneous UDP Discovery + UDP Beacon listening across all WiFi interfaces
    final foundIp = await _discoverHostViaUdp(roomCode, localIps);
    if (_disposed) return false;
    if (foundIp != null) {
      if (await _tryConnectWs(foundIp, wsPort, roomCode)) {
        return true;
      }
    }

    // 3. Parallel /24 subnet scan across all active WiFi/LAN interfaces (fallback if UDP blocked)
    return await _scanAllSubnetsAndConnect(roomCode, localIps);
  }

  Future<String?> _discoverHostViaUdp(String code, List<String> localIps) async {
    final completer = Completer<String?>();
    RawDatagramSocket? probeSock;
    RawDatagramSocket? beaconListener;
    Timer? sendTimer;
    Timer? timeoutTimer;

    try {
      probeSock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      probeSock.broadcastEnabled = true;

      probeSock.listen((event) {
        if (event == RawSocketEvent.read && !completer.isCompleted) {
          final dg = probeSock?.receive();
          if (dg == null) return;
          final msg = utf8.decode(dg.data, allowMalformed: true).trim();
          if (msg == 'NC_HOST:$code') {
            completer.complete(dg.address.address);
          }
        }
      });

      try {
        beaconListener = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          udpBeaconPort,
          reuseAddress: true,
        );
        beaconListener.broadcastEnabled = true;
        beaconListener.listen((event) {
          if (event == RawSocketEvent.read && !completer.isCompleted) {
            final dg = beaconListener?.receive();
            if (dg == null) return;
            final msg = utf8.decode(dg.data, allowMalformed: true).trim();
            if (msg == 'NC_BEACON:$code') {
              completer.complete(dg.address.address);
            }
          }
        });
      } catch (_) {}

      final targets = _broadcastTargets(localIps);
      void sendProbe() {
        if (_disposed || completer.isCompleted) return;
        final data = utf8.encode('NC_DISCOVER:$code');
        for (final t in targets) {
          try {
            probeSock?.send(data, t, udpDiscoveryPort);
          } catch (_) {}
        }
      }

      sendProbe();
      sendTimer = Timer.periodic(const Duration(milliseconds: 280), (_) => sendProbe());
      timeoutTimer = Timer(const Duration(milliseconds: 1400), () {
        if (!completer.isCompleted) completer.complete(null);
      });

      return await completer.future;
    } catch (_) {
      return null;
    } finally {
      sendTimer?.cancel();
      timeoutTimer?.cancel();
      probeSock?.close();
      beaconListener?.close();
    }
  }

  Future<bool> _scanAllSubnetsAndConnect(String code, List<String> localIps) async {
    final scannedPrefixes = <String>{};
    for (final ip in localIps) {
      if (_disposed) return false;
      final parts = ip.split('.');
      if (parts.length != 4) continue;
      final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
      if (!scannedPrefixes.add(prefix)) continue;
      final selfLast = int.tryParse(parts[3]) ?? -1;

      for (int start = 1; start <= 254; start += 48) {
        if (_disposed) return false;
        final batch = <Future<String?>>[];
        for (int i = start; i < start + 48 && i <= 254; i++) {
          if (i == selfLast) continue;
          batch.add(_probeTcp('$prefix.$i', wsPort));
        }
        final hits = await Future.wait(batch);
        for (final hitIp in hits) {
          if (hitIp != null && await _tryConnectWs(hitIp, wsPort, code)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  Future<String?> _probeTcp(String ip, int port) async {
    try {
      final s = await Socket.connect(ip, port, timeout: const Duration(milliseconds: 220));
      await s.close();
      return ip;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _tryConnectWs(String ip, int port, String code, {int timeoutMs = 1800}) async {
    try {
      final ws = await WebSocket.connect('ws://$ip:$port/?code=$code')
          .timeout(Duration(milliseconds: timeoutMs));
      _attachPeerSocket(ws);
      onPeerConnected?.call();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _attachPeerSocket(WebSocket ws) {
    _peerSocket = ws;
    _wsSub = ws.listen(
      (data) {
        try {
          final map = jsonDecode(data as String) as Map<String, dynamic>;
          _handleMessage(map);
        } catch (_) {}
      },
      onDone: () {
        if (!_disposed) onPeerDisconnected?.call();
      },
      onError: (_) {
        if (!_disposed) onPeerDisconnected?.call();
      },
    );
  }

  void _handleMessage(Map<String, dynamic> msg) {
    switch (msg['type'] as String?) {
      case 'element':
        final pIdx = msg['player'] as int? ?? 0;
        final elIdx = (msg['el'] as int? ?? 0).clamp(0, 8);
        final confirmed = msg['confirmed'] as bool? ?? false;
        onElementUpdate?.call(pIdx, ElementType.values[elIdx], confirmed);
        break;
      case 'ready':
        onPeerReady?.call(msg['player'] as int? ?? 0);
        break;
      case 'input':
        onRemoteInput?.call(PlayerInput.fromJson(msg['data'] as Map<String, dynamic>));
        break;
      case 'state':
        onRemoteSnapshot?.call(BattleSnapshot.fromJson(msg['data'] as Map<String, dynamic>));
        break;
      case 'rematch':
        onPeerRematch?.call();
        break;
    }
  }

  void sendElementUpdate(int playerIdx, ElementType element, bool confirmed) {
    _sendJson({'type': 'element', 'player': playerIdx, 'el': element.index, 'confirmed': confirmed});
  }

  void sendReady(int playerIdx) => _sendJson({'type': 'ready', 'player': playerIdx});
  void sendInput(PlayerInput input) => _sendJson({'type': 'input', 'data': input.toJson()});
  void sendSnapshot(BattleSnapshot snapshot) => _sendJson({'type': 'state', 'data': snapshot.toJson()});
  void sendRematch() => _sendJson({'type': 'rematch'});

  void _sendJson(Map<String, dynamic> map) {
    final ws = _peerSocket;
    if (ws == null || ws.readyState != WebSocket.open) return;
    try {
      ws.add(jsonEncode(map));
    } catch (_) {}
  }

  Future<void> close() async {
    _disposed = true;
    _stopDiscoveryBroadcasts();
    await _wsSub?.cancel();
    _wsSub = null;
    try {
      await _peerSocket?.close();
    } catch (_) {}
    _peerSocket = null;
    try {
      await _httpServer?.close(force: true);
    } catch (_) {}
    _httpServer = null;
  }
}
