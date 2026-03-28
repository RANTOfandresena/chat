class Peer {
  final String id;
  final String name;
  final String host; 
  final int port;

  const Peer({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
  });

  String get wsUrl => 'ws://$host:$port/ws';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Peer && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Peer($name @ $host:$port)';
}
