import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:nsd/nsd.dart' as nsd; 
import '../models/peer.dart';
import 'chat_server.dart';

const String _kServiceType = '_chat-p2p._tcp';

class ChatDiscovery {
  final String localDeviceId;
  final String localDeviceName;

  nsd.Registration? _registration;
  nsd.Discovery? _discovery;

  final StreamController<List<Peer>> _peersController =
      StreamController<List<Peer>>.broadcast();

  Stream<List<Peer>> get peersStream => _peersController.stream;

  final Map<String, Peer> _peers = {};

  ChatDiscovery({
    required this.localDeviceId,
    required this.localDeviceName,
  });

  // ---------------------------------------------------------------------------
  // Annonce du service local
  // ---------------------------------------------------------------------------

  Future<void> register() async {
    final service = nsd.Service(
      name: localDeviceName,
      type: _kServiceType,
      port: ChatServer.port,
      txt: {
        'deviceId': Uint8List.fromList(localDeviceId.codeUnits),
      },
    );

    // nsd.register() — fonction top-level du package, retourne Future<Registration>
    // Sans le préfixe "nsd.", Dart appellerait cette méthode elle-même → boucle infinie
    _registration = await nsd.register(service);
    print('[ChatDiscovery] Service annoncé : $localDeviceName');
  }

  // ---------------------------------------------------------------------------
  // Découverte des pairs
  // ---------------------------------------------------------------------------

  Future<void> startDiscovery() async {
    // nsd.startDiscovery() — fonction top-level, retourne Future<Discovery>
    // ipLookupType: any → service.addresses est peuplé automatiquement
    _discovery = await nsd.startDiscovery(
      _kServiceType,
      ipLookupType: nsd.IpLookupType.any,
    );

    _discovery!.addServiceListener((service, status) {
      if (status == nsd.ServiceStatus.found) {
        _onServiceFound(service);
      } else if (status == nsd.ServiceStatus.lost) {
        _onServiceLost(service);
      }
    });

    print('[ChatDiscovery] Recherche de pairs lancée…');
  }

  void _onServiceFound(nsd.Service service) {
    try {
      // -----------------------------------------------------------------------
      // CONVERSION HOST → STRING
      //
      // Grâce à `ipLookupType: IpLookupType.any`, le package nsd peuple
      // automatiquement `service.addresses` (List<InternetAddress>?).
      // On préfère une IPv4 ; `.address` retourne la String "192.168.x.x".
      // -----------------------------------------------------------------------
      final addresses = service.addresses;
      if (addresses == null || addresses.isEmpty) {
        print('[ChatDiscovery] Aucune adresse pour ${service.name}, ignoré.');
        return;
      }

      final chosen = addresses.firstWhere(
        (a) => a.type == InternetAddressType.IPv4,
        orElse: () => addresses.first,
      );
      final String ipAddress = chosen.address; // String IPv4 numérique
      // -----------------------------------------------------------------------

      final txtDeviceId = _decodeTxtField(service.txt, 'deviceId');
      if (txtDeviceId == localDeviceId) return; // c'est nous-mêmes

      final peer = Peer(
        id: txtDeviceId ?? ipAddress,
        name: service.name ?? 'Inconnu',
        host: ipAddress,
        port: service.port ?? ChatServer.port,
      );

      _peers[peer.id] = peer;
      _peersController.add(List.unmodifiable(_peers.values));
      print('[ChatDiscovery] Pair trouvé : $peer');
    } catch (e) {
      print('[ChatDiscovery] Erreur : $e');
    }
  }

  void _onServiceLost(nsd.Service service) {
    _peers.removeWhere((_, peer) => peer.name == service.name);
    _peersController.add(List.unmodifiable(_peers.values));
    print('[ChatDiscovery] Pair perdu : ${service.name}');
  }

  String? _decodeTxtField(Map<String, Uint8List?>? txt, String key) {
    final bytes = txt?[key];
    if (bytes == null) return null;
    return String.fromCharCodes(bytes);
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  Future<void> dispose() async {
    if (_registration != null) await nsd.unregister(_registration!);
    if (_discovery != null) await nsd.stopDiscovery(_discovery!);
    await _peersController.close();
    print('[ChatDiscovery] Arrêté.');
  }
}
