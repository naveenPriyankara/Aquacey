// ignore_for_file: avoid_print

import 'package:url_launcher/url_launcher.dart';

class WhatsAppHelper {
  /// Opens WhatsApp chat with the given phone number
  /// 
  /// [phoneNumber] should be in format: 94771234567 (country code + number without +)
  /// [message] is optional pre-filled text
  static Future<bool> openWhatsAppChat({
    required String phoneNumber,
    String message = '',
  }) async {
    // Clean the phone number (remove spaces, dashes, etc.)
    String cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    
    // If number starts with 0, replace with country code (94 for Sri Lanka)
    if (cleanNumber.startsWith('0')) {
      cleanNumber = '94${cleanNumber.substring(1)}';
    }
    
    // Remove + if present
    cleanNumber = cleanNumber.replaceAll('+', '');
    
    // Encode the message for URL
    final encodedMessage = Uri.encodeComponent(message);
    
    // Construct WhatsApp URL
    final whatsappUrl = 'https://wa.me/$cleanNumber?text=$encodedMessage';
    final uri = Uri.parse(whatsappUrl);
    
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        return false;
      }
    } catch (e) {
      print('Error opening WhatsApp: $e');
      return false;
    }
  }
  
  /// Opens WhatsApp chat with seller
  static Future<bool> contactSeller({
    required String sellerPhone,
    required String productName,
    String? buyerName,
  }) async {
    final message = buyerName != null
        ? 'Hi, I\'m interested in "$productName". Can you provide more details?'
        : 'Hi, I\'m interested in "$productName"';
    
    return await openWhatsAppChat(
      phoneNumber: sellerPhone,
      message: message,
    );
  }
  
  /// Sends order confirmation to seller
  static Future<bool> sendOrderConfirmation({
    required String sellerPhone,
    required String orderId,
    required String productName,
    required String buyerName,
    required String deliveryAddress,
  }) async {
    final message = '''
New Order Received! 🎉

Order ID: $orderId
Product: $productName
Customer: $buyerName
Delivery Address: $deliveryAddress

Please confirm the order.
''';
    
    return await openWhatsAppChat(
      phoneNumber: sellerPhone,
      message: message,
    );
  }
}