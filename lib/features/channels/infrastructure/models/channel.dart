import 'channel_status.dart';

class Channel {
  final String id;
  final String name; // Trendyol, N11, Hepsiburada...
  final String type; // 'marketplace' vb.
  final ChannelStatus status;
  final DateTime? lastSyncAt;
  final bool isActive;

  Channel({
    required this.id,
    required this.name,
    required this.type,
    required this.status,
    required this.isActive,
    this.lastSyncAt,
  });

  factory Channel.fromJson(Map<String, dynamic> json) {
    final statusStr = json['status'] as String? ?? 'disconnected';

    ChannelStatus mapStatus(String s) {
      switch (s.toLowerCase()) {
        case 'connected':
          return ChannelStatus.connected;
        case 'error':
          return ChannelStatus.error;
        case 'syncing':
          return ChannelStatus.syncing;
        case 'disconnected':
        default:
          return ChannelStatus.disconnected;
      }
    }

    return Channel(
      id: json['id'].toString(),
      name: json['name'] as String? ?? 'Kanal',
      type: json['type'] as String? ?? 'marketplace',
      status: mapStatus(statusStr),
      isActive: json['isActive'] as bool? ?? true,
      lastSyncAt: json['lastSyncAt'] != null
          ? DateTime.tryParse(json['lastSyncAt'] as String)
          : null,
    );
  }
}
