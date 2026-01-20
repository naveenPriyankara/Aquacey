// lib/pages/shop_page.dart
// ignore_for_file: deprecated_member_use

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluid_bottom_nav_bar/fluid_bottom_nav_bar.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math' show cos, sqrt, asin, sin;
import 'package:kkk/pages/product_details.dart';
import 'package:kkk/pages/homepage.dart';
import 'package:kkk/pages/item_adder.dart';
import 'package:kkk/pages/user_profile_details.dart';

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  int _selectedIndex = 0;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _showAvailableOnly = false;
  Position? _currentPosition;
  bool _isLoadingLocation = false;
  bool _showNearbyOnly = false;

  final List<String> _categories = [
    'All',
    'Fish',
    'Plants',
    'Equipment',
    'Food',
    'Others',
  ];

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    
    setState(() => _selectedIndex = index);

    if (index == 0) {
      // Already on Shop page
    } else if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const AddProductPage(product: {}, productId: ''),
        ),
      );
    } else if (index == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileDetailsPage()),
      );
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions permanently denied');
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
        _showNearbyOnly = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Showing nearby products within 50km'),
            backgroundColor: const Color(0xFF4CAF50),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red[400],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 120,
            floating: true,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              title: const Text(
                'Shop',
                style: TextStyle(
                  color: Color(0xFF2D2047),
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white,
                      const Color(0xFF6B4CE6).withOpacity(0.05),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Container(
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
                child: TextField(
                  onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF6B4CE6)),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: () => setState(() => _searchQuery = ''),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),
          ),

          // Categories
          SliverToBoxAdapter(
            child: Container(
              height: 50,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final category = _categories[index];
                  final isSelected = _selectedCategory == category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilterChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() => _selectedCategory = category);
                      },
                      backgroundColor: Colors.white,
                      selectedColor: const Color(0xFF6B4CE6),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : const Color(0xFF2D2047),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected
                              ? const Color(0xFF6B4CE6)
                              : Colors.grey.shade300,
                        ),
                      ),
                      elevation: isSelected ? 4 : 0,
                      shadowColor: const Color(0xFF6B4CE6).withOpacity(0.3),
                    ),
                  );
                },
              ),
            ),
          ),

          // Filter Toggles
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                children: [
                  // Available Only Toggle
                  Row(
                    children: [
                      const Icon(Icons.filter_list, size: 20, color: Color(0xFF6B4CE6)),
                      const SizedBox(width: 8),
                      const Text(
                        'Show available only',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF2D2047),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      Switch(
                        value: _showAvailableOnly,
                        onChanged: (value) => setState(() => _showAvailableOnly = value),
                        activeColor: const Color(0xFF6B4CE6),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Nearby Only Toggle
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 20, color: Color(0xFF6B4CE6)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Show nearby only (50km)',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF2D2047),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (_isLoadingLocation)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF6B4CE6),
                          ),
                        )
                      else
                        Switch(
                          value: _showNearbyOnly,
                          onChanged: (value) {
                            if (value && _currentPosition == null) {
                              _getCurrentLocation();
                            } else {
                              setState(() => _showNearbyOnly = value);
                            }
                          },
                          activeColor: const Color(0xFF6B4CE6),
                        ),
                    ],
                  ),
                  if (_showNearbyOnly && _currentPosition != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B4CE6).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_searching,
                              size: 16,
                              color: Color(0xFF6B4CE6),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Showing products within 50km of your location',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Products Grid
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('products')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF6B4CE6),
                    ),
                  ),
                );
              }

              if (snapshot.hasError) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading products',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B4CE6).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            size: 64,
                            color: Color(0xFF6B4CE6),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'No products available',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D2047),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Be the first to add a product!',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // Filter products
              var filteredProducts = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final name = (data['name'] ?? '').toString().toLowerCase();
                final category = (data['category'] ?? 'Others').toString();
                
                final matchesSearch = name.contains(_searchQuery);
                final matchesCategory = _selectedCategory == 'All' || 
                    category == _selectedCategory;
                final matchesAvailability = !_showAvailableOnly || 
                    (data['isAvailable'] ?? true);
                
                // Add location filtering
                bool matchesLocation = true;
                if (_showNearbyOnly && _currentPosition != null) {
                  final location = data['location'];
                  if (location != null) {
                    final lat = location['latitude'];
                    final lon = location['longitude'];
                    if (lat != null && lon != null) {
                      final distance = LocationHelper.calculateDistance(
                        _currentPosition!.latitude,
                        _currentPosition!.longitude,
                        lat.toDouble(),
                        lon.toDouble(),
                      );
                      matchesLocation = distance <= 50;
                    } else {
                      matchesLocation = false;
                    }
                  } else {
                    matchesLocation = false;
                  }
                }
                
                return matchesSearch && matchesCategory && matchesAvailability && matchesLocation;
              }).toList();

              // Sort by distance if nearby filter is on
              if (_showNearbyOnly && _currentPosition != null) {
                filteredProducts.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  
                  final aLocation = aData['location'];
                  final bLocation = bData['location'];
                  
                  if (aLocation == null || bLocation == null) return 0;
                  
                  final aDistance = LocationHelper.calculateDistance(
                    _currentPosition!.latitude,
                    _currentPosition!.longitude,
                    aLocation['latitude'].toDouble(),
                    aLocation['longitude'].toDouble(),
                  );
                  
                  final bDistance = LocationHelper.calculateDistance(
                    _currentPosition!.latitude,
                    _currentPosition!.longitude,
                    bLocation['latitude'].toDouble(),
                    bLocation['longitude'].toDouble(),
                  );
                  
                  return aDistance.compareTo(bDistance);
                });
              }

              if (filteredProducts.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No products found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your filters',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.68,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final doc = filteredProducts[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
                      final isOwnProduct = data['sellerId'] == currentUserId;

                      return _buildProductCard(
                        context,
                        data,
                        doc.id,
                        isOwnProduct,
                      );
                    },
                    childCount: filteredProducts.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: FluidNavBar(
        icons: [
          FluidNavBarIcon(
            icon: Icons.shopping_bag_outlined,
            backgroundColor: const Color(0xFF6B4CE6),
            extras: {"label": "Shop"},
          ),
          FluidNavBarIcon(
            icon: Icons.storefront_outlined,
            backgroundColor: const Color(0xFF6B4CE6),
            extras: {"label": "store"},
          ),
          FluidNavBarIcon(
            icon: Icons.add_circle_outline,
            backgroundColor: const Color(0xFF6B4CE6),
            extras: {"label": "Add Item"},
          ),
          FluidNavBarIcon(
            icon: Icons.person_outline,
            backgroundColor: const Color(0xFF6B4CE6),
            extras: {"label": "Profile"},
          ),
        ],
        onChange: _onItemTapped,
        style: const FluidNavBarStyle(
          barBackgroundColor: Color(0xFF2D2047),
          iconUnselectedForegroundColor: Colors.white70,
          iconSelectedForegroundColor: Colors.white,
        ),
        scaleFactor: 1.2,
        defaultIndex: _selectedIndex,
        itemBuilder: (icon, item) => Semantics(
          label: icon.extras!["label"],
          child: item,
        ),
      ),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    Map<String, dynamic> data,
    String productId,
    bool isOwnProduct,
  ) {
    final name = data['name'] ?? 'Unnamed Product';
    final retailPrice = data['retailPrice'] ?? 0;
    final imageUrl = data['imageUrl'] ?? '';
    final isAvailable = data['isAvailable'] ?? true;
    final sellerName = data['sellerName'] ?? 'Unknown Seller';
    final region = data['region'] ?? 'Unknown Location';
    
    // Calculate distance if nearby filter is on
    double? distance;
    if (_showNearbyOnly && _currentPosition != null) {
      final location = data['location'];
      if (location != null) {
        final lat = location['latitude'];
        final lon = location['longitude'];
        if (lat != null && lon != null) {
          distance = LocationHelper.calculateDistance(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
            lat.toDouble(),
            lon.toDouble(),
          );
        }
      }
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailPage(
              productId: productId, 
              productData: data,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            height: 120,
                            color: Colors.grey[200],
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF6B4CE6),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            height: 120,
                            color: Colors.grey[200],
                            child: const Icon(Icons.image_not_supported, size: 40),
                          ),
                        )
                      : Container(
                          height: 120,
                          color: Colors.grey[200],
                          child: const Icon(Icons.image, size: 40),
                        ),
                ),
                // Distance Badge (show when nearby filter is on)
                if (distance != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B4CE6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Colors.white,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${distance.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (isOwnProduct)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B4CE6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Your Item',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                // Status Badge
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isAvailable
                          ? const Color(0xFF4CAF50)
                          : Colors.red[400],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isAvailable ? 'Available' : 'Sold',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D2047),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: Color(0xFF6B4CE6),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            region,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 12,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            sellerName,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rs. ${retailPrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6B4CE6),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B4CE6).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color: Color(0xFF6B4CE6),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Location Helper Class
class LocationHelper {
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371;
    
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);
    
    final double a = (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        (sin(dLon / 2) * sin(dLon / 2));
    
    final double c = 2 * asin(sqrt(a));
    
    return earthRadius * c;
  }
  
  static double _toRadians(double degree) {
    return degree * (3.141592653589793 / 180);
  }
}