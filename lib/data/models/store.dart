import 'package:flutter/material.dart';

class Store {
  final String slug;
  final String name;
  final String emoji;
  final String description;
  final String city;
  final String building;
  final String whatsappPhone;
  final double rating;
  final int reviewCount;
  final int salesCount;
  final int yearsActive;
  final Color bgColor;
  final bool isPaused;
  final int leadsUsed;
  final int leadsCap;
  final List<String> openingDays;
  final String pickupHours;
  final String policy;
  final String bio;

  const Store({
    required this.slug,
    required this.name,
    required this.emoji,
    required this.description,
    required this.city,
    required this.building,
    required this.whatsappPhone,
    required this.rating,
    required this.reviewCount,
    required this.salesCount,
    required this.yearsActive,
    required this.bgColor,
    required this.isPaused,
    required this.leadsUsed,
    required this.leadsCap,
    required this.openingDays,
    required this.pickupHours,
    required this.policy,
    required this.bio,
  });

  bool get leadsExhausted => leadsUsed >= leadsCap;
}
