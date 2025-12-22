import 'dart:convert';

class MarketPlaceModel {
  String? id;
  String? userId;
  bool? isActive;
  bool? isFeatured;
  String? name;
  String? description;
  double? price;
  Variants? variants;
  String? state;
  List<ProductCategory>? productCategories;
  List<ProductImage>? productImages;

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
          // null - use empty map
          variantsData = {};
        } else if (rawVariants is String) {
          // If it's a string, try to parse it
          try {
            dynamic parsed = jsonDecode(rawVariants);
            if (parsed is Map) {
              variantsData = Map<String, dynamic>.from(parsed);
            }
          } catch (e) {
            // Failed to parse - use empty map
            variantsData = {};
          }
        } else if (rawVariants is List) {
          // If it's an empty array [], convert to empty Map
          variantsData = {};
        } else if (rawVariants is Map) {
          // If it's already a Map (possibly Map<dynamic, dynamic>), cast it properly
          variantsData = Map<String, dynamic>.from(rawVariants);
        }
      } catch (e) {
        // Any error in variants parsing - use empty map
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
      print('Error in MarketPlaceModel.fromJson: $e');
      print('Stack trace: $stackTrace');
      print('JSON data: $json');
      rethrow;
    }
  }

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

  String get formattedPrice {
    if (price == null) return '0 ብር';
    
    // Format price to show as integer if it's a whole number, otherwise show 2 decimal places
    if (price == price!.truncateToDouble()) {
      return '${price!.toInt()} ብር';
    }
    return '${price!.toStringAsFixed(2)} ብር';
  }
}

class Variants {
  List<String>? size;
  List<String>? color;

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
      sizeList = null;
    }
    
    try {
      if (json['color'] != null && json['color'] is List) {
        colorList = (json['color'] as List).map((e) => e.toString()).toList();
      }
    } catch (e) {
      colorList = null;
    }
    
    return Variants(
      size: sizeList,
      color: colorList,
    );
  }
}

class ProductCategory {
  Category category;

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
}

class Category {
  String name;

  Category({
    required this.name,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      name: json['name']?.toString() ?? 'Uncategorized',
    );
  }
}

class ProductImage {
  String productId;
  String mediaId;
  Medium medium;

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
}

class Medium {
  String url;
  String? blurHash;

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
}
