import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../models/chat_message.dart';

/// Gère le serveur WebSocket local qui reçoit les messages des autres pairs.
///
/// Chaque instance de l'application lance un serveur sur [port] (défaut 8080).
/// Les autres appareils s'y connectent via `ws://<notre_ip>:8080/ws`.
class ChatServer {
  static const int port = 8080;

  final String localDeviceId;
  final String localDeviceName;

  HttpServer? _server;

  /// Stream sur lequel sont émis les messages entrants reçus d'autres pairs.
  final StreamController<ChatMessage> _incomingController =
      StreamController<ChatMessage>.broadcast();

  Stream<ChatMessage> get incomingMessages => _incomingController.stream;

  /// Ensemble des canaux WebSocket actuellement connectés (pairs entrants).
  final Set<WebSocketChannel> _connectedClients = {};

  ChatServer({
    required this.localDeviceId,
    required this.localDeviceName,
  });

  /// Démarre le serveur WebSocket sur [port].
  ///
  /// Le handler `webSocketHandler` de shelf_web_socket intercepte les
  /// connexions WebSocket et les expose comme des [WebSocketChannel].
  Future<void> start() async {
    final handler = webSocketHandler((WebSocketChannel channel, String? protocol) {
      _connectedClients.add(channel);

      channel.stream.listen(
        (dynamic rawMessage) {
          _handleIncomingMessage(rawMessage);
        },
        onDone: () => _connectedClients.remove(channel),
        onError: (_) => _connectedClients.remove(channel),
      );
    });

    // On écoute sur toutes les interfaces réseau (0.0.0.0) pour être
    // accessible via l'adresse IP WiFi de l'appareil.
    _server = await shelf_io.serve(
      const Pipeline().addHandler(handler),
      InternetAddress.anyIPv4,
      port,
    );

    print('[ChatServer] Serveur démarré sur le port $port');
  }

  /// Traite un message brut reçu via WebSocket.
  void _handleIncomingMessage(dynamic raw) {
    try {
      final Map<String, dynamic> json = jsonDecode(raw as String);
      final message = ChatMessage.fromJson(json, localDeviceId: localDeviceId);

      // On n'émet que les messages envoyés par d'autres (pas notre propre écho)
      if (message.senderId != localDeviceId) {
        _incomingController.add(message);
      }
    } catch (e) {
      print('[ChatServer] Erreur de décodage du message : $e');
    }
  }

  /// Arrête proprement le serveur et ferme le StreamController.
  Future<void> stop() async {
    await _server?.close(force: true);
    await _incomingController.close();
    print('[ChatServer] Serveur arrêté.');
  }
}
