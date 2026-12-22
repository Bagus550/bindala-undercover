class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;
  final bool isSystem;
  final String? senderAvatarEmoji;
  final int? senderAvatarColorValue;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestamp,
    this.isSystem = false,
    this.senderAvatarEmoji,
    this.senderAvatarColorValue,
  });
}
