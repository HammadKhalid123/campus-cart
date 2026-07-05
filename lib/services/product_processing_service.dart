import 'package:flutter/foundation.dart';

import '../models/product_model.dart';

class ProductProcessingService {
  ProductProcessingService._();

  static Future<List<ProductModel>> filterByQuery({
    required List<ProductModel> products,
    required String query,
  }) {
    return compute(_filterProducts, {
      'products': products.map((product) => product.toJson()).toList(),
      'query': query,
    }).then(
      (value) => value
          .map((json) => ProductModel.fromJson(Map<String, dynamic>.from(json)))
          .toList(),
    );
  }
}

List<Map<String, dynamic>> _filterProducts(Map<String, dynamic> payload) {
  final query = (payload['query'] ?? '').toString().trim().toLowerCase();
  final products = (payload['products'] as List? ?? const [])
      .map((item) => Map<String, dynamic>.from(item as Map))
      .toList();

  if (query.isEmpty) {
    return products;
  }

  return products.where((product) {
    final title = (product['title'] ?? '').toString().toLowerCase();
    final description = (product['description'] ?? '').toString().toLowerCase();
    return title.contains(query) || description.contains(query);
  }).toList();
}