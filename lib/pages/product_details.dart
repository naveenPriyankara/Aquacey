// lib/pages/product_detail_page.dart
// ignore_for_file: deprecated_member_use, avoid_print

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:kkk/pages/checkoutpage.dart';
import 'package:kkk/pages/chat_detail_page.dart';
import 'package:kkk/services/chat_service.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

class ProductDetailPage extends StatefulWidget {
  final String productId;
  final Map<String, dynamic> productData;

  const ProductDetailPage({
    super.key,
    required this.productId,
    required this.productData,
  });

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool _isFavorite = false;
  String? _sellerPhoneNumber;
  bool _isLoadingContact = false;

  @override
  void initState() {
    super.initState();
    _loadSellerContact();
  }

  Future<void> _loadSellerContact() async {
    if (!mounted) return;

    setState(() {
      _isLoadingContact = true;
    });

    try {
      final sellerId = widget.productData['sellerId'];

      if (sellerId == null) {
        print('❌ No sellerId in product data');
        setState(() {
          _isLoadingContact = false;
        });
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(sellerId.toString())
          .get();

      if (!userDoc.exists) {
        print('❌ User document not found for seller: $sellerId');
        setState(() {
          _isLoadingContact = false;
        });
        return;
      }

      final userData = userDoc.data();
      final contact = userData?['contact'];

      if (contact != null && contact.toString().isNotEmpty) {
        setState(() {
          _sellerPhoneNumber = contact.toString();
          _isLoadingContact = false;
        });
        print('✅ Seller contact loaded: $contact');
      } else {
        print('⚠️ Contact field empty or null');
        setState(() {
          _isLoadingContact = false;
        });
      }
    } catch (e) {
      print('❌ Error loading seller contact: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().contains('permission-denied')
                  ? 'Permission denied. Please check Firestore rules.'
                  : 'Error loading seller contact',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      setState(() {
        _isLoadingContact = false;
      });
    }
  }

  Future<void> _launchWhatsApp() async {
    if (_sellerPhoneNumber == null || _sellerPhoneNumber!.isEmpty) {
      _showError('Seller contact not available');
      return;
    }

    try {
      // Clean and format phone number
      String cleanNumber = _sellerPhoneNumber!.replaceAll(
        RegExp(r'[^\d+]'),
        '',
      );

      // Convert Sri Lankan format: 07XXXXXXXX -> 9477XXXXXXXX
      if (cleanNumber.startsWith('07')) {
        cleanNumber = '94${cleanNumber.substring(1)}';
      } else if (cleanNumber.startsWith('0')) {
        cleanNumber = '94${cleanNumber.substring(1)}';
      }

      // Remove any + symbols
      cleanNumber = cleanNumber.replaceAll('+', '');

      print('📱 Launching WhatsApp with number: $cleanNumber');

      // Prepare message
      final productName = widget.productData['name'] ?? 'this product';
      final message = Uri.encodeComponent(
        'Hi! I\'m interested in your product: $productName\n\nCan you provide more details?',
      );

      // Create WhatsApp URL
      final whatsappUrl = 'https://wa.me/$cleanNumber?text=$message';
      final uri = Uri.parse(whatsappUrl);

      print('🔗 WhatsApp URL: $whatsappUrl');

      // Try to launch
      if (await canLaunchUrl(uri)) {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (!launched) {
          _showError('Could not open WhatsApp');
        }
      } else {
        _showError('WhatsApp is not installed');
      }
    } catch (e) {
      print('❌ WhatsApp launch error: $e');
      _showError('Failed to open WhatsApp: $e');
    }
  }

  // ignore: unused_element
  Future<void> _startChat() async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser;

      print('current user: ${currentUserId?.uid}');
      print(' seller id: ${widget.productData['sellerId']}');

      if (currentUserId == null) {
        throw Exception('User not logged in');
      }

      final sellerId = widget.productData['sellerId'];
      final sellerName = widget.productData['sellerName'] ?? 'Seller';
      final productName = widget.productData['name'] ?? 'Product';
      // ignore: unused_local_variable
      final productImageUrl = widget.productData['imageUrl'];

      if (sellerId == null) {
        throw Exception('Seller ID not found');
      }

      // Import the service
      final participants = [currentUserId.uid, sellerId.toString()]..sort();
      // ignore: unused_local_variable
      final chatService = ChatService();
      final chatId = '${participants[0]}_${participants[1]}';
      final chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);
      final chatDoc = await chatRef.get();
      if (!chatDoc.exists) {
        // Create new chat document
        await chatRef.set({
          'participants': participants,
          'participantNames': {
            currentUserId.uid:
                FirebaseAuth.instance.currentUser?.displayName ?? 'User',
            sellerId.toString(): sellerName,
          },
          'lastMessage': '',
          'lastMessageTime': FieldValue.serverTimestamp(),
          'unreadCount': {
            currentUserId.uid: 0,
            sellerId.toString(): 0,
          },
          'productId': widget.productId,
          'productName': productName,
          'createdAt': FieldValue.serverTimestamp(),
        });
        print('✅ New chat created: $chatId');
      } else {
        print('✅ Chat already exists: $chatId');
      }

      // Navigate to ChatDetailPage
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatDetailPage(
              chatId: chatId,
              otherUserName: sellerName,
              productName: productName,
              sellerId: sellerId,
              sellerName: sellerName,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        print('❌ Error starting chat: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting chat: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _launchPhoneCall() async {
    if (_sellerPhoneNumber == null || _sellerPhoneNumber!.isEmpty) {
      _showError('Seller contact not available');
      return;
    }

    try {
      final cleanNumber = _sellerPhoneNumber!.replaceAll(RegExp(r'[^\d+]'), '');
      final uri = Uri.parse('tel:$cleanNumber');

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _showError('Could not launch phone dialer');
      }
    } catch (e) {
      print('❌ Phone call error: $e');
      _showError('Failed to make call');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _handleBuyNow() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CheckoutPage(
          productData: widget.productData,
          productId: widget.productId,
          product: widget.productData,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.productData['name'] ?? 'Unnamed Product';
    final bio = widget.productData['bio'] ?? 'No description available';
    final retailPrice = widget.productData['retailPrice'] ?? 0;
    final wholesalePrice = widget.productData['wholesalePrice'] ?? 0;
    final imageUrl = widget.productData['imageUrl'] ?? '';
    final isAvailable = widget.productData['isAvailable'] ?? true;
    final sellerName = widget.productData['sellerName'] ?? 'Unknown Seller';
    final region = widget.productData['region'] ?? 'Unknown Location';

    final location = widget.productData['location'];
    LatLng? productLocation;
    if (location != null) {
      productLocation = LatLng(
        location['latitude'] ?? 0,
        location['longitude'] ?? 0,
      );
    }

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isOwnProduct = widget.productData['sellerId'] == currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: CustomScrollView(
        slivers: [
          // App Bar with Image
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            backgroundColor: Colors.white,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Color(0xFF2D2047),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: IconButton(
                  icon: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: _isFavorite ? Colors.red : const Color(0xFF2D2047),
                  ),
                  onPressed: () => setState(() => _isFavorite = !_isFavorite),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'product_${widget.productId}',
                child: imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: Colors.grey[200],
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF6B4CE6),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.image_not_supported,
                            size: 64,
                          ),
                        ),
                      )
                    : Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.image, size: 64),
                      ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF5F5F7),
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Info Card
                  Container(
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2D2047),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isAvailable
                                    ? const Color(0xFF4CAF50).withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isAvailable ? 'Available' : 'Sold Out',
                                style: TextStyle(
                                  color: isAvailable
                                      ? const Color(0xFF4CAF50)
                                      : Colors.red[600],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Seller Info
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6B4CE6).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Color(0xFF6B4CE6),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Seller',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  Text(
                                    sellerName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2D2047),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isOwnProduct)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6B4CE6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Your Product',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        // SELLER CONTACT SECTION - Only show for other people's products
                        if (!isOwnProduct) ...[
                          const SizedBox(height: 16),
                          _isLoadingContact
                              ? Container(
                                  padding: const EdgeInsets.all(20),
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF6B4CE6),
                                    ),
                                  ),
                                )
                              : _sellerPhoneNumber != null &&
                                    _sellerPhoneNumber!.isNotEmpty
                              ? Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        const Color(
                                          0xFF6B4CE6,
                                        ).withOpacity(0.15),
                                        const Color(
                                          0xFF6B4CE6,
                                        ).withOpacity(0.05),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF6B4CE6,
                                      ).withOpacity(0.3),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF6B4CE6),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.phone,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Contact Seller',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _sellerPhoneNumber!,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF2D2047),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: _launchPhoneCall,
                                              icon: const Icon(
                                                Icons.call,
                                                size: 18,
                                              ),
                                              label: const Text('Call'),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFF4CAF50,
                                                ),
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 12,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                elevation: 2,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: _launchWhatsApp,
                                              icon: const Icon(
                                                Icons.chat,
                                                size: 18,
                                              ),
                                              label: const Text('WhatsApp'),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFF25D366,
                                                ),
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 12,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                elevation: 2,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      //const SizedBox(height: 8),
                                      //SizedBox(
                                        //width: double.infinity,
                                        //child: ElevatedButton.icon(
                                         // onPressed: _startChat,
                                          //icon: const Icon(
                                          //  Icons.message,
                                          //  size: 18,
                                         // ),
                                          //label: const Text('Chat in App'),
                                       //   style: ElevatedButton.styleFrom(
                                         //   backgroundColor: const Color(
                                         //     0xFF6B4CE6,
                                          //  ),
                                          //  foregroundColor: Colors.white,
                                          //  padding: const EdgeInsets.symmetric(
                                           //   vertical: 12,
                                           // ),
                                          //  shape: RoundedRectangleBorder(
                                          //    borderRadius:
                                          //        BorderRadius.circular(12),
                                          //  ),
                                          //  elevation: 2,
                                         // ),
                                       // ),
                                     // ),
                                    ],
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.orange.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        color: Colors.orange[700],
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'Seller contact not available',
                                          style: TextStyle(
                                            color: Colors.orange[700],
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ],

                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 20),

                        // Prices
                        Row(
                          children: [
                            Expanded(
                              child: _buildPriceCard(
                                'Retail Price',
                                retailPrice,
                                Icons.sell_outlined,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildPriceCard(
                                'Wholesale Price',
                                wholesalePrice,
                                Icons.inventory_2_outlined,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Description
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Description',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D2047),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          bio,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Location Map
                  if (productLocation != null)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      height: 200,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: productLocation,
                            initialZoom: 13.0,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.none,
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.kkk',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: productLocation,
                                  width: 40,
                                  height: 40,
                                  child: const Icon(
                                    Icons.location_on,
                                    color: Color(0xFF6B4CE6),
                                    size: 40,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Region Info
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B4CE6).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.location_city,
                            color: Color(0xFF6B4CE6),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Region',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                region,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2D2047),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ],
      ),

      // Bottom Navigation - Buy Button
      bottomNavigationBar: !isOwnProduct && isAvailable
          ? Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                child: ElevatedButton.icon(
                  onPressed: _handleBuyNow,
                  icon: const Icon(Icons.shopping_cart),
                  label: const Text('Buy Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B4CE6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildPriceCard(String label, dynamic price, IconData icon) {
    double priceValue = 0.0;
    if (price is int) {
      priceValue = price.toDouble();
    } else if (price is double) {
      priceValue = price;
    } else if (price is String) {
      priceValue = double.tryParse(price) ?? 0.0;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF6B4CE6).withOpacity(0.1),
            const Color(0xFF6B4CE6).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF6B4CE6).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF6B4CE6), size: 24),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 4),
          Text(
            'Rs. ${priceValue.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF6B4CE6),
            ),
          ),
        ],
      ),
    );
  }
}
