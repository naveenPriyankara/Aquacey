class Product {
  final String id;
  final String name;
  final double retailPrice;
  final double wholesalePrice;
  final double rating;
  final bool isAvailable;
  final String region;
  final String imageUrl;
  final String sellerId;

  Product({
    required this.id,
    required this.name,
    required this.retailPrice,
    required this.wholesalePrice,
    required this.rating,
    required this.isAvailable,
    required this.region,
    required this.imageUrl,
    required this.sellerId,
  });

  factory Product.fromMap(Map<String, dynamic> data, String id) {
    return Product(
      id: id,
      name: data['name'] ?? '',
      retailPrice: (data['retailPrice'] as num).toDouble(),
      wholesalePrice: (data['wholesalePrice'] as num).toDouble(),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      isAvailable: data['isAvailable'] ?? true,
      region: data['region'] ?? 'Unknown',
      imageUrl: data['imageUrl'] ?? '',
      sellerId: data['sellerId'] ?? '',
    );
  }
}