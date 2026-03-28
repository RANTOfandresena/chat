import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/peer.dart';
import '../../../state/app_state.dart';
import 'chat_screen.dart';

/// Écran principal : affiche la liste des pairs découverts via mDNS.
class PeersScreen extends StatelessWidget {
  const PeersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'P2P Chat',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              state.deviceName,
              style: const TextStyle(
                color: Color(0xFF8B949E),
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          // Indicateur de statut (serveur actif)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF3FB950),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'En ligne',
                  style: TextStyle(color: Color(0xFF3FB950), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
      body: !state.isInitialized
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF58A6FF)),
            )
          : state.peers.isEmpty
              ? _EmptyState()
              : _PeersList(peers: state.peers),
    );
  }
}

/// Affichée quand aucun pair n'est encore découvert.
class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.wifi_tethering,
            size: 64,
            color: Color(0xFF30363D),
          ),
          const SizedBox(height: 16),
          const Text(
            'Recherche de pairs…',
            style: TextStyle(
              color: Color(0xFF8B949E),
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Assurez-vous d\'être sur le même WiFi.',
            style: TextStyle(color: Color(0xFF484F58), fontSize: 14),
          ),
          const SizedBox(height: 32),
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF58A6FF),
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste des pairs découverts.
class _PeersList extends StatelessWidget {
  final List<Peer> peers;
  const _PeersList({required this.peers});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: peers.length,
      separatorBuilder: (_, __) => const Divider(
        color: Color(0xFF21262D),
        height: 1,
      ),
      itemBuilder: (context, index) {
        final peer = peers[index];
        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFF21262D),
            child: Text(
              peer.name[0].toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF58A6FF),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(
            peer.name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            '${peer.host}:${peer.port}',
            style: const TextStyle(
              color: Color(0xFF8B949E),
              fontSize: 12,
              fontFamily: 'monospace',
            ),
          ),
          trailing: const Icon(
            Icons.chevron_right,
            color: Color(0xFF30363D),
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatScreen(peer: peer),
              ),
            );
          },
        );
      },
    );
  }
}
