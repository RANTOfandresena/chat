import 'dart:convert';

import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../models/chat_message.dart';
import '../../../models/peer.dart';

/// Gère les connexions WebSocket sortantes vers les pairs.
///
/// Pour chaque pair avec lequel on discute, on maintient un canal WebSocket
/// actif. Les messages sont sérialisés en JSON avant envoi.
class ChatClient {
  final String localDeviceId;
  final String localDeviceName;

  final _uuid = const Uuid();

  /// Map : peerId → canal WebSocket ouvert vers ce pair.
  final Map<String, WebSocketChannel> _channels = {};

  ChatClient({
    required this.localDeviceId,
    required this.localDeviceName,
  });

  /// Ouvre (ou réutilise) une connexion WebSocket vers [peer].
  Future<WebSocketChannel> _getOrConnect(Peer peer) async {
    if (_channels.containsKey(peer.id)) {
      return _channels[peer.id]!;
    }

    final channel = WebSocketChannel.connect(Uri.parse(peer.wsUrl));

    // Attendre que la connexion soit établie (handshake WebSocket)
    await channel.ready;

    _channels[peer.id] = channel;
    print('[ChatClient] Connecté à ${peer.name} (${peer.wsUrl})');
    return channel;
  }

  /// Envoie [content] au [peer] via WebSocket.
  ///
  /// Crée le message avec les métadonnées locales et le sérialise en JSON.
  Future<ChatMessage> sendMessage({
    required Peer peer,
    required String content,
  }) async {
    final message = ChatMessage(
      id: _uuid.v4(),
      senderId: localDeviceId,
      senderName: localDeviceName,  // pseudo de l'appareil inclus dans chaque message
      content: content,
      timestamp: DateTime.now(),
      isMe: true,
    );

    try {
      final channel = await _getOrConnect(peer);
      channel.sink.add(jsonEncode(message.toJson()));
    } catch (e) {
      // En cas d'erreur (déconnexion, timeout), on retire le canal
      _channels.remove(peer.id);
      print('[ChatClient] Erreur d\'envoi vers ${peer.name} : $e');
      rethrow;
    }

    return message;
  }

  /// Ferme la connexion vers un pair spécifique.
  Future<void> disconnect(Peer peer) async {
    final channel = _channels.remove(peer.id);
    await channel?.sink.close();
  }

  /// Ferme toutes les connexions ouvertes.
  Future<void> disposeAll() async {
    for (final channel in _channels.values) {
      await channel.sink.close();
    }
    _channels.clear();
  }
}
