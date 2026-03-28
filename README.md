# Flutter P2P Chat

Application de chat **peer-to-peer** sur réseau local WiFi, sans serveur central. 
Les appareils se découvrent automatiquement via **mDNS** et communiquent via **WebSocket**.

---

## Fonctionnalités

- **Découverte automatique** des appareils sur le même WiFi (aucune saisie d'IP)
- **Chat en temps réel** avec bulles de messages
- **Pseudo généré automatiquement** à chaque lancement
- **100% local** — aucune connexion internet requise, aucun serveur central
- **Symétrique** — chaque appareil est à la fois serveur et client

---

## Plateformes supportées

| Plateforme | Support |
|------------|---------|
| Android | ok |
| iOS | Non testé|
| Web | (mDNS et `dart:io` non disponibles dans le browser) |
| Desktop | Non testé |

---

## Architecture

Chaque appareil joue **les deux rôles simultanément** dès le lancement :

```
┌─────────────────────────────────────────────────────────┐
│ Appareil A │
│ │
│ ChatServer (port 8080) ◄──── reçoit les messages │
│ ChatDiscovery ◄──── annonce + écoute mDNS │
│ ChatClient ────► envoie les messages │
└─────────────────────────────────────────────────────────┘
 ▲ WebSocket ▼ mDNS
┌─────────────────────────────────────────────────────────┐
│ Appareil B │
│ │
│ ChatServer (port 8080) ◄──── reçoit les messages │
│ ChatDiscovery ◄──── annonce + écoute mDNS │
│ ChatClient ────► envoie les messages │
└─────────────────────────────────────────────────────────┘
```

### Flux au démarrage

```
1. ChatServer.start() → ouvre un serveur WebSocket sur 0.0.0.0:8080
2. ChatDiscovery.register() → annonce "_chat-p2p._tcp" sur le réseau mDNS
3. ChatDiscovery.startDiscovery() → écoute les annonces des autres appareils
4. IpLookupType.any → résout hostname .local → adresse IPv4
5. ChatClient.sendMessage() → ouvre ws://<ip_pair>:8080/ws et envoie le JSON
```

---

## Structure des fichiers

```
flutter_p2p_chat/
├── android/
│ └── app/src/main/AndroidManifest.xml ← permissions réseau Android
├── ios/
│ └── Runner/Info.plist ← permissions mDNS iOS
└── lib/
 ├── main.dart ← point d'entrée, Provider setup
 ├── models/
 │ ├── chat_message.dart ← modèle message (JSON ↔ objet)
 │ └── peer.dart ← modèle pair découvert
 ├── services/
 │ ├── chat_server.dart ← serveur WebSocket (shelf)
 │ ├── chat_discovery.dart ← mDNS : annonce + découverte (nsd)
 │ └── chat_client.dart ← client WebSocket sortant
 ├── state/
 │ └── app_state.dart ← état global (ChangeNotifier)
 └── screens/
 ├── peers_screen.dart ← liste des pairs découverts
 └── chat_screen.dart ← interface de chat
```

---

## Dépendances

| Package | Version | Rôle |
|----------------------|----------|-------------------------------------------|
| `nsd` | ^2.1.3 | Découverte mDNS / Bonjour / NSD |
| `shelf` | ^1.4.0 | Framework HTTP pour le serveur local |
| `shelf_web_socket` | ^2.0.0 | Handler WebSocket pour shelf |
| `web_socket_channel` | ^3.0.0 | Client WebSocket |
| `uuid` | ^3.0.7 | Génération d'identifiants uniques |
| `provider` | ^6.0.0 | Gestion d'état (ChangeNotifier) |
| `intl` | ^0.19.0 | Formatage des dates et heures |

---

## Permissions requises

### Android — `android/app/src/main/AndroidManifest.xml`

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
<uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
```

### iOS — `ios/Runner/Info.plist`

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>Cette app utilise le réseau local pour découvrir et communiquer
avec d'autres appareils sur le même WiFi.</string>

<key>NSBonjourServices</key>
<array>
 <string>_chat-p2p._tcp</string>
</array>
```

---

## Installation et lancement

```bash
# 1. Cloner le projet
git clone https://github.com/ton-user/flutter-p2p-chat.git
cd flutter-p2p-chat

# 2. Installer les dépendances
flutter pub get

# 3. Lancer sur un appareil connecté
flutter run
```

> **Pour tester le chat**, lance l'app sur **deux appareils physiques** connectés au même réseau WiFi.

---

## Points importants

| Sujet | Détail |
|-------|--------|
| Émulateur Android | Le multicast mDNS ne fonctionne pas — utiliser un vrai appareil |
| iOS 14+ | `NSLocalNetworkUsageDescription` obligatoire dans `Info.plist` |
| Port 8080 | Le port doit être libre sur chaque appareil |
| Même WiFi | Les deux appareils doivent être sur le **même réseau** WiFi |
| `nsd` v2.x | `resolveService()` n'existe pas — l'IP est obtenue via `IpLookupType.any` |

---

## Détail technique — Résolution d'adresse IP

Le package `nsd` v2.x ne fournit pas de `resolveService()`. L'adresse IP du pair est obtenue directement dans le listener via l'option `ipLookupType: IpLookupType.any` :

```dart
// nsd remplit automatiquement service.addresses grâce à IpLookupType.any
_discovery = await nsd.startDiscovery(
 '_chat-p2p._tcp',
 ipLookupType: nsd.IpLookupType.any,
);

// Dans le listener :
final String ipAddress = service.addresses!
 .firstWhere((a) => a.type == InternetAddressType.IPv4)
 .address; // → "192.168.1.42"
```

---

## Améliorations possibles

- [ ] Historique des messages (SQLite / Hive)
- [ ] Notifications de messages reçus
- [ ] Chiffrement de bout en bout (E2E)
- [ ] Envoi d'images et fichiers
- [ ] Saisie du pseudo par l'utilisateur
- [ ] Indicateur "en train d'écrire…"
- [ ] Support multi-room / groupes

---

## Licence

MIT — libre d'utilisation, modification et distribution.