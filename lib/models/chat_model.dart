// lib/models/chat_model.dart
// Complete chat model with all required classes

class Chat {
  final String id;
  final List<String> participants;
  final Map<String, dynamic> participantNames;
  final String lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final String? productId;
  final String? productName;
  final String otherUserName;

  Chat({
    required this.id,
    required this.participants,
    required this.participantNames,
    required this.lastMessage,
    this.lastMessageTime,
    required this.unreadCount,
    this.productId,
    this.productName,
    required this.otherUserName,
  });

  factory Chat.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Chat(
      id: documentId,
      participants: List<String>.from(data['participants'] ?? []),
      participantNames: Map<String, dynamic>.from(data['participantNames'] ?? {}),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: data['lastMessageTime']?.toDate(),
      unreadCount: data['unreadCount'] ?? 0,
      productId: data['productId'],
      productName: data['productName'],
      otherUserName: data['otherUserName'] ?? 'Unknown User',
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String message;
  final DateTime timestamp;
  final bool isRead;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.message,
    required this.timestamp,
    required this.isRead,
  });

  factory ChatMessage.fromFirestore(Map<String, dynamic> data, String documentId) {
    return ChatMessage(
      id: documentId,
      senderId: data['senderId'] ?? '',
      message: data['message'] ?? '',
      timestamp: data['timestamp']?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] ?? false,
    );
  }
}

// Legacy class name alias for backward compatibility
// If your code uses ChatRoom anywhere, it will map to Chat
typedef ChatRoom = Chat;