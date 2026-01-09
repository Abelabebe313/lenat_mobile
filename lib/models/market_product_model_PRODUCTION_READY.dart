import 'dart:convert';
import 'package:flutter/foundation.dart';

/// Represents a marketplace product with all associated data
class MarketPlaceModel {
  final String? id;
  final String? userId;
  final bool? isActive;
  final bool? isFeatured;
  final String? name;
  final String? description;
  final double? price;  // ← FIXED: Changed from num? to double?
  final Variants? variants;
  final String? state;
  final List<ProductCategory>? productCategories;
  final List<ProductImage>? productImages;

  MarketPlaceModel({
    this.id,
    this.userId,
    this.isActive,
    this.isFeatured,
    this.name,
    this.description,
    this.price,
    this.variants,
    this.state,
    this.productCategories,
    this.productImages,
  });

  factory MarketPlaceModel.fromJson(Map<String, dynamic> json) {
    try {
      // Handle variants - it might be a JSON string, a Map, or a List
      Map<String, dynamic> variantsData = {};
      
      try {
        dynamic rawVariants = json['variants'];
        
        if (rawVariants == null) {
          variantsData = {};
        } else if (rawVariants is String) {
          try {
            dynamic parsed = jsonDecode(rawVariants);
            if (parsed is Map) {
              variantsData = Map<String, dynamic>.from(parsed);
            }
          } catch (e) {
            variantsData = {};
          }
        } else if (rawVariants is List) {
          variantsData = {};
        } else if (rawVariants is Map) {
          variantsData = Map<String, dynamic>.from(rawVariants);
        }
      } catch (e) {
        variantsData = {};
      }
      
      // Parse product images with error handling
      List<ProductImage> productImages = [];
      try {
        if (json['product_images'] != null && json['product_images'] is List) {
          productImages = (json['product_images'] as List<dynamic>)
              .map((e) {
                try {
                  if (e is Map) {
                    return ProductImage.fromJson(Map<String, dynamic>.from(e));
                  }
                  return null;
                } catch (error) {
                  // FIXED: Log parsing errors in debug mode only
                  if (kDebugMode) {
                    print('Warning: Failed to parse product image: $error');
                  }
                  return null;
                }
              })
              .whereType<ProductImage>()
              .toList();
        }
      } catch (e) {
        productImages = [];
      }
      
      // Parse product categories with error handling
      List<ProductCategory> productCategories = [];
      try {
        if (json['product_categories'] != null && json['product_categories'] is List) {
          productCategories = (json['product_categories'] as List<dynamic>)
              .map((e) {
                try {
                  if (e is Map) {
                    return ProductCategory.fromJson(Map<String, dynamic>.from(e));
                  }
                  return null;
                } catch (error) {
                  // FIXED: Log parsing errors in debug mode only
                  if (kDebugMode) {
                    print('Warning: Failed to parse product category: $error');
                  }
                  return null;
                }
              })
              .whereType<ProductCategory>()
              .toList();
        }
      } catch (e) {
        productCategories = [];
      }
      
      return MarketPlaceModel(
        id: json['id']?.toString(),
        userId: json['user_id']?.toString(),
        isActive: json['is_active'] == true || json['is_active'] == 'true',
        isFeatured: json['is_featured'] == true || json['is_featured'] == 'true',
        name: json['name']?.toString() ?? 'Unnamed Product',
        description: json['description']?.toString() ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
        variants: Variants.fromJson(variantsData),
        state: json['state']?.toString() ?? '',
        productCategories: productCategories,
        productImages: productImages,
      );
    } catch (e, stackTrace) {
      // FIXED: Only log detailed errors in debug mode
      if (kDebugMode) {
        print('Error in MarketPlaceModel.fromJson: $e');
        print('Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  // NEW: toJson method for serialization
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'is_active': isActive,
      'is_featured': isFeatured,
      'name': name,
      'description': description,
      'price': price,
      'variants': variants?.toJson(),
      'state': state,
      'product_categories': productCategories?.map((e) => e.toJson()).toList(),
      'product_images': productImages?.map((e) => e.toJson()).toList(),
    };
  }

  // NEW: copyWith method for state management
  MarketPlaceModel copyWith({
    String? id,
    String? userId,
    bool? isActive,
    bool? isFeatured,
    String? name,
    String? description,
    double? price,
    Variants? variants,
    String? state,
    List<ProductCategory>? productCategories,
    List<ProductImage>? productImages,
  }) {
    return MarketPlaceModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      isActive: isActive ?? this.isActive,
      isFeatured: isFeatured ?? this.isFeatured,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      variants: variants ?? this.variants,
      state: state ?? this.state,
      productCategories: productCategories ?? this.productCategories,
      productImages: productImages ?? this.productImages,
    );
  }

  // NEW: Equality override
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MarketPlaceModel && other.id == id;
  }

  // NEW: HashCode override
  @override
  int get hashCode => id.hashCode;

  String get mainImageUrl {
    if (productImages?.isEmpty ?? true) {
      return '';
    }
    return productImages!.first.medium.url;
  }

  String get mainImageBlurHash {
    if (productImages?.isEmpty ?? true) {
      return '';
    }
    return productImages!.first.medium.blurHash ?? '';
  }

  List<String> get categoryNames {
    return productCategories?.map((e) => e.category.name).toList() ?? [];
  }

  // IMPROVED: Made currency configurable
  String getFormattedPrice({String currency = 'ብር'}) {
    if (price == null) return '0 $currency';
    
    // Format price to show as integer if it's a whole number, otherwise show 2 decimal places
    if (price == price!.truncateToDouble()) {
      return '${price!.toInt()} $currency';
    }
    return '${price!.toStringAsFixed(2)} $currency';
  }

  // Backward compatibility
  String get formattedPrice => getFormattedPrice();

  // NEW: Validation method
  bool get isValid {
    return id != null && 
           id!.isNotEmpty && 
           (price ?? 0) >= 0 &&
           (name?.isNotEmpty ?? false);
  }
}

class Variants {
  final List<String>? size;
  final List<String>? color;

  Variants({
    this.size,
    this.color,
  });

  factory Variants.fromJson(Map<String, dynamic> json) {
    List<String>? sizeList;
    List<String>? colorList;
    
    try {
      if (json['size'] != null && json['size'] is List) {
        sizeList = (json['size'] as List).map((e) => e.toString()).toList();
      }
    } catch (e) {
      if (kDebugMode) print('Warning: Failed to parse size variants: $e');
      sizeList = null;
    }
    
    try {
      if (json['color'] != null && json['color'] is List) {
        colorList = (json['color'] as List).map((e) => e.toString()).toList();
      }
    } catch (e) {
      if (kDebugMode) print('Warning: Failed to parse color variants: $e');
      colorList = null;
    }
    
    return Variants(
      size: sizeList,
      color: colorList,
    );
  }

  // NEW: toJson method
  Map<String, dynamic> toJson() {
    return {
      'size': size,
      'color': color,
    };
  }

  // NEW: Check if variants exist
  bool get hasVariants => (size?.isNotEmpty ?? false) || (color?.isNotEmpty ?? false);
}

class ProductCategory {
  final Category category;

  ProductCategory({
    required this.category,
  });

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> categoryData = {};
    if (json['category'] != null) {
      if (json['category'] is Map) {
        categoryData = Map<String, dynamic>.from(json['category']);
      }
    }
    
    return ProductCategory(
      category: Category.fromJson(categoryData),
    );
  }

  // NEW: toJson method
  Map<String, dynamic> toJson() {
    return {
      'category': category.toJson(),
    };
  }
}

class Category {
  final String name;

  Category({
    required this.name,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      name: json['name']?.toString() ?? 'Uncategorized',
    );
  }

  // NEW: toJson method
  Map<String, dynamic> toJson() {
    return {
      'name': name,
    };
  }
}

class ProductImage {
  final String productId;
  final String mediaId;
  final Medium medium;

  ProductImage({
    required this.productId,
    required this.mediaId,
    required this.medium,
  });

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> mediumData = {};
    if (json['medium'] != null) {
      if (json['medium'] is Map) {
        mediumData = Map<String, dynamic>.from(json['medium']);
      }
    }
    
    return ProductImage(
      productId: json['product_id']?.toString() ?? '',
      mediaId: json['media_id']?.toString() ?? '',
      medium: Medium.fromJson(mediumData),
    );
  }

  // NEW: toJson method
  Map<String, dynamic> toJson() {
    return {
      'product_id': productId,
      'media_id': mediaId,
      'medium': medium.toJson(),
    };
  }
}

class Medium {
  final String url;
  final String? blurHash;

  Medium({
    required this.url,
    this.blurHash,
  });

  factory Medium.fromJson(Map<String, dynamic> json) {
    return Medium(
      url: json['url']?.toString() ?? '',
      blurHash: json['blur_hash']?.toString(),
    );
  }

  // NEW: toJson method
  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'blur_hash': blurHash,
    };
  }
}

