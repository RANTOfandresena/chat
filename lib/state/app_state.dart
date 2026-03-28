import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../models/chat_message.dart';
import '../../../models/peer.dart';
import '../../../services/chat_client.dart';
import '../../../services/chat_discovery.dart';
import '../../../services/chat_server.dart';

/// État global de l'application, exposé via [ChangeNotifier] (InheritedWidget).
///
/// Orchestre [ChatServer], [ChatDiscovery] et [ChatClient].
class AppState extends ChangeNotifier {
  late final String deviceId;
  late final String deviceName;

  late final ChatServer _server;
  late final ChatDiscovery _discovery;
  late final ChatClient _client;

  StreamSubscription<List<Peer>>? _peersSub;
  StreamSubscription<ChatMessage>? _incomingSub;

  List<Peer> peers = [];

  /// Messages groupés par peerId
  final Map<String, List<ChatMessage>> _conversations = {};

  bool isInitialized = false;

  AppState() {
    deviceId = const Uuid().v4();
    // Pseudo généré aléatoirement (on pourrait laisser l'utilisateur le saisir)
    deviceName = 'Utilisateur-${deviceId.substring(0, 4).toUpperCase()}';
  }

  /// Initialise le serveur, la découverte et le client.
  Future<void> init() async {
    _server = ChatServer(
      localDeviceId: deviceId,
      localDeviceName: deviceName,
    );
    _discovery = ChatDiscovery(
      localDeviceId: deviceId,
      localDeviceName: deviceName,
    );
    _client = ChatClient(
      localDeviceId: deviceId,
      localDeviceName: deviceName,
    );

    await _server.start();
    await _discovery.register();
    await _discovery.startDiscovery();

    // Écoute les mises à jour de la liste des pairs
    _peersSub = _discovery.peersStream.listen((updatedPeers) {
      peers = updatedPeers;
      notifyListeners();
    });

    // Écoute les messages entrants et les route dans la bonne conversation
    _incomingSub = _server.incomingMessages.listen((message) {
      _addMessage(message.senderId, message);
    });

    isInitialized = true;
    notifyListeners();
  }

  /// Retourne (ou crée) la liste des messages pour une conversation avec [peerId].
  List<ChatMessage> conversationWith(String peerId) {
    return _conversations[peerId] ?? [];
  }

  /// Envoie un message à [peer] et l'ajoute à la conversation locale.
  Future<void> sendMessage(Peer peer, String content) async {
    final message = await _client.sendMessage(peer: peer, content: content);
    _addMessage(peer.id, message);
  }

  void _addMessage(String peerId, ChatMessage message) {
    _conversations.putIfAbsent(peerId, () => []).add(message);
    notifyListeners();
  }

  @override
  Future<void> dispose() async {
    await _peersSub?.cancel();
    await _incomingSub?.cancel();
    await _server.stop();
    await _discovery.dispose();
    await _client.disposeAll();
    super.dispose();
  }
}
