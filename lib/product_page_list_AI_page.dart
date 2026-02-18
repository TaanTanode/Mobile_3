import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ProductListPage extends StatefulWidget {
  const ProductListPage({Key? key}) : super(key: key);

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  late Future<List<dynamic>> _futureProducts;

  @override
  void initState() {
    super.initState();
    _futureProducts = fetchProducts();
  }

  Future<List<dynamic>> fetchProducts() async {
    final uri = Uri.parse('https://itpart.net/mobile/api/products.php');
    final resp = await http.get(uri).timeout(const Duration(seconds: 10));
    if (resp.statusCode == 200) {
      final decoded = json.decode(resp.body);
      if (decoded is List) return decoded;
      if (decoded is Map && decoded['data'] is List) return decoded['data'];
      // Fallback: if server returns an object containing products
      return [decoded];
    }
    throw Exception('Failed to load products: ${resp.statusCode}');
  }

  String? findImageUrl(Map<String, dynamic> item) {
    final candidates = ['imageUrl','image', 'gambar', 'foto', 'img', 'image_url', 'picture', 'photo', 'gambar_url'];
    for (final key in candidates) {
      if (item.containsKey(key)) {
        final val = item[key];
        if (val is String && val.isNotEmpty) return val;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        centerTitle: true,
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _futureProducts,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) return const Center(child: Text('No products'));

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              if (item is! Map<String, dynamic>) {
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: const Icon(Icons.inventory),
                    title: Text(item.toString()),
                  ),
                );
              }

              final imageUrlRaw = findImageUrl(item);
              final imageUrl = buildFullImageUrl(imageUrlRaw);
              final title = findTitle(item);
              final subtitle = findSubtitle(item);
              final price = findPrice(item);
              final star = findStar(item);

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 3,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: imageUrl != null && (imageUrl.startsWith('http') || imageUrl.startsWith('https'))
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) => const Icon(Icons.broken_image, size: 40),
                            )
                          : Container(
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.photo, size: 40, color: Colors.grey),
                            ),
                    ),
                  ),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subtitle != null && subtitle.isNotEmpty) Text(subtitle),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                              if (star != null) ...[
                                const Icon(Icons.star, color: Colors.amber, size: 16),
                                const SizedBox(width: 6),
                                Text(star, style: const TextStyle(fontSize: 13)),
                                const SizedBox(width: 12),
                              ],
                        ],
                      ),
                    ],
                  ),
                  trailing: (price != null && price.isNotEmpty)
                      ? Text(
                          price,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16),
                        )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }

  String findTitle(Map<String, dynamic> item) {
    final keys = ['name', 'nama', 'title', 'product', 'product_name', 'judul'];
    for (final k in keys) {
      if (item.containsKey(k) && item[k] is String && (item[k] as String).isNotEmpty) return item[k];
    }
    // try common label fields
    for (final e in item.entries) {
      if (e.value is String && (e.value as String).length > 1) return e.value.toString();
    }
    return 'Product';
  }

  String? findSubtitle(Map<String, dynamic> item) {
    final keys = ['description', 'keterangan', 'desc', 'detail', 'ket'];
    for (final k in keys) {
      if (item.containsKey(k) && item[k] is String) return item[k];
    }
    return null;
  }

  String? findPrice(Map<String, dynamic> item) {
    final keys = ['price', 'harga', 'cost', 'amount'];
    for (final k in keys) {
      if (item.containsKey(k)) return item[k].toString();
    }
    return null;
  }

  String? findStar(Map<String, dynamic> item) {
    final keys = ['star', 'rating', 'rate'];
    for (final k in keys) {
      if (item.containsKey(k)) return item[k].toString();
    }
    return null;
  }

  String? buildFullImageUrl(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) return trimmed;
    // Images from this API are returned as filenames; prefix with the site's images folder
    final encoded = Uri.encodeComponent(trimmed);
    return 'https://itpart.net/mobile/images/' + encoded;
  }
}
