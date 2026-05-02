import 'package:flutter/material.dart';

/// View-model for the owner's admin dashboard.
class OwnedStore {
  final String id;
  final String slug;
  final String name;
  final String emoji;
  final String? description;
  final String? city;
  final String? building;
  final String whatsappPhone;
  final Color bgColor;
  final bool isPaused;
  final int leadsUsed;
  final int leadsCap;
  final int productCount;

  const OwnedStore({
    required this.id,
    required this.slug,
    required this.name,
    required this.emoji,
    this.description,
    this.city,
    this.building,
    required this.whatsappPhone,
    required this.bgColor,
    required this.isPaused,
    required this.leadsUsed,
    required this.leadsCap,
    required this.productCount,
  });

  factory OwnedStore.fromJson(Map<String, dynamic> j) => OwnedStore(
        id: j['id'] as String,
        slug: j['slug'] as String,
        name: j['name'] as String,
        emoji: (j['emoji'] as String?) ?? '🏪',
        description: j['description'] as String?,
        city: j['city'] as String?,
        building: j['building'] as String?,
        whatsappPhone: (j['whatsapp_phone'] as String?) ?? '',
        bgColor: _parseHex((j['bg_color'] as String?) ?? '#F5E1C8'),
        isPaused: (j['is_paused'] as bool?) ?? false,
        leadsUsed: (j['leads_used'] as int?) ?? 0,
        leadsCap: (j['leads_cap'] as int?) ?? 1000,
        productCount: (j['product_count'] as int?) ?? 0,
      );

  static Color _parseHex(String hex) {
    var h = hex.replaceFirst('#', '');
    if (h.length == 6) h = 'FF$h';
    return Color(int.parse(h, radix: 16));
  }
}
