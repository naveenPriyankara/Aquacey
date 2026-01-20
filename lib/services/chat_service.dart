// lib/services/chat_service.dart
// COMPLETE FIXED VERSION with proper Firestore structure

// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:kkk/models/chat_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId => _auth.currentUser!.uid;

  /// Create or get existing chat between two users
  Future<String> createOrGetChat({
    required String otherUserId,
    required String otherUserName,
    String? productId,
    String? productName,
  }) async {
    try {
      // Create a consistent chatId using sorted user IDs
      final List<String> userIds = [currentUserId, otherUserId];
      userIds.sort(); // Sort to ensure consistency
      final chatId = '${userIds[0]}_${userIds[1]}';

      print('🔍 Creating/Getting chat: $chatId');

      // Check if chat already exists
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();

      if (chatDoc.exists) {
        print('✅ Chat already exists: $chatId');
        return chatId;
      }

      // Create new chat document
      print('📝 Creating new chat: $chatId');
      await _firestore.collection('chats').doc(chatId).set({
        'participants': [currentUserId, otherUserId],
        'participantNames': {
          currentUserId: _auth.currentUser?.displayName ?? 'User',
          otherUserId: otherUserName,
        },
        'lastMessage': '',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount': {
          currentUserId: 0,
          otherUserId: 0,
        },
        'productId': productId,
        'productName': productName,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Chat created successfully: $chatId');
      return chatId;
    } catch (e) {
      print('❌ Error creating chat: $e');
      rethrow;
    }
  }

  /// Send a message
  Future<void> sendMessage({
    required String chatId,
    required String message,
  }) async {
    try {
      print('📤 Sending message to chat: $chatId');

      // Add message to subcollection
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add({
        'senderId': currentUserId,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // Update chat document with last message
      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': message,
        'lastMessageTime': FieldValue.serverTimestamp(),
      });

      print('✅ Message sent successfully');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  /// Get messages stream
  Stream<List<ChatMessage>> getMessages(String chatId) {
    print('📥 Getting messages for chat: $chatId');
    
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ChatMessage(
          id: doc.id,
          senderId: data['senderId'] ?? '',
          message: data['message'] ?? '',
          timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isRead: data['isRead'] ?? false,
        );
      }).toList();
    });
  }

  /// Get all chats for current user
  Stream<List<Chat>> getUserChats() {
    print('📥 Getting chats for user: $currentUserId');
    
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: currentUserId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        
        // Get other user's name
        final participantNames = data['participantNames'] as Map<String, dynamic>?;
        String otherUserName = 'Unknown User';
        if (participantNames != null) {
          participantNames.forEach((key, value) {
            if (key != currentUserId) {
              otherUserName = value as String;
            }
          });
        }

        return Chat(
          id: doc.id,
          participants: List<String>.from(data['participants'] ?? []),
          participantNames: participantNames ?? {},
          lastMessage: data['lastMessage'] ?? '',
          lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
          unreadCount: (data['unreadCount'] as Map<String, dynamic>?)?[currentUserId] ?? 0,
          productId: data['productId'],
          productName: data['productName'],
          otherUserName: otherUserName,
        );
      }).toList();
    });
  }

  /// Mark messages as read
  Future<void> markMessagesAsRead(String chatId) async {
    try {
      print('✅ Marking messages as read for chat: $chatId');

      // Get unread messages
      final messagesSnapshot = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('senderId', isNotEqualTo: currentUserId)
          .where('isRead', isEqualTo: false)
          .get();

      // Update each message
      final batch = _firestore.batch();
      for (var doc in messagesSnapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();

      // Reset unread count
      await _firestore.collection('chats').doc(chatId).update({
        'unreadCount.$currentUserId': 0,
      });
    } catch (e) {
      print('❌ Error marking messages as read: $e');
    }
  }

  /// Delete a chat
  Future<void> deleteChat(String chatId) async {
    try {
      print('🗑️ Deleting chat: $chatId');

      // Delete all messages
      final messagesSnapshot = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get();

      final batch = _firestore.batch();
      for (var doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      // Delete chat document
      await _firestore.collection('chats').doc(chatId).delete();

      print('✅ Chat deleted successfully');
    } catch (e) {
      print('❌ Error deleting chat: $e');
      rethrow;
    }
  }

  Future<dynamic> getOrCreateChatRoom({required String sellerId, required sellerName, required String productId, required productName, required productImageUrl}) async {}
}