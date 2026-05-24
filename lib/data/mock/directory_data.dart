import 'package:flutter/material.dart';

/// Mock data for the public store directory ("Vitrina de tiendas").
///
/// Ported faithfully from the design source `tokens-directory.jsx`
/// (MO_DEMO_DIRECTORY, MO_DEMO_NEIGHBORHOODS, MO_DEMO_CATEGORIES).
///
/// This is a buyer-facing discovery surface organized by barrio. There are
/// no prices here — discovery only — so no CLP fields are modeled.

/// A single store as shown in the directory.
class DirectoryStore {
  final String id;
  final String name;
  final String owner;

  /// Two-letter monogram drawn on the gradient thumbnail.
  final String initial;

  /// Category label, e.g. "Tortas".
  final String cat;
  final List<String> tags;

  /// Neighborhood (the `n` field in the source data).
  final String neighborhood;
  final String building;
  final double rating;
  final int sales;
  final bool open;

  /// Badge: 'top' | 'nuevo' | null.
  final String? badge;

  /// Gradient stops for the thumbnail (topLeft -> bottomRight).
  final Color imgFrom;
  final Color imgTo;

  /// The "Esta semana" featured item copy.
  final String featured;

  /// Available items this week.
  final int weekItems;

  const DirectoryStore({
    required this.id,
    required this.name,
    required this.owner,
    required this.initial,
    required this.cat,
    required this.tags,
    required this.neighborhood,
    required this.building,
    required this.rating,
    required this.sales,
    required this.open,
    required this.badge,
    required this.imgFrom,
    required this.imgTo,
    required this.featured,
    required this.weekItems,
  });
}

/// A neighborhood ("barrio") tile.
class DirNeighborhood {
  final String id;
  final String name;
  final int count;
  final bool hot;
  final Color color;

  const DirNeighborhood({
    required this.id,
    required this.name,
    required this.count,
    required this.hot,
    required this.color,
  });
}

/// A category tile.
class DirCategory {
  final String id;
  final String name;

  /// A single decorative glyph (ported from the source `icon`).
  final String icon;
  final int count;

  const DirCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.count,
  });
}

/// The 10 real storefronts shown in the directory. Each `id` is the slug of a
/// live store at `/<id>`. (Ported from MO_DEMO_DIRECTORY, trimmed to the
/// stores that actually exist.)
const List<DirectoryStore> kDirectoryStores = [
  // FOOD
  DirectoryStore(
    id: 'vero',
    name: 'Las tortas de Vero',
    owner: 'Vero G.',
    initial: 'VG',
    cat: 'Tortas',
    tags: ['sin gluten', 'por encargo'],
    neighborhood: 'Providencia',
    building: 'Edif. Los Cuentos',
    rating: 4.9,
    sales: 148,
    open: true,
    badge: 'top',
    imgFrom: Color(0xFFC08A4F),
    imgTo: Color(0xFF3E2615),
    featured: 'Tres leches de chocolate',
    weekItems: 5,
  ),
  DirectoryStore(
    id: 'cami',
    name: 'Galletas de Cami',
    owner: 'Cami R.',
    initial: 'CR',
    cat: 'Galletas',
    tags: ['vegano'],
    neighborhood: 'Ñuñoa',
    building: 'Plaza Ñuñoa',
    rating: 4.8,
    sales: 92,
    open: true,
    badge: 'nuevo',
    imgFrom: Color(0xFFD4A36A),
    imgTo: Color(0xFF8B6035),
    featured: 'Cookies de chocochip vegano',
    weekItems: 4,
  ),
  DirectoryStore(
    id: 'jose',
    name: 'Pan de Jose',
    owner: 'Jose M.',
    initial: 'JM',
    cat: 'Panadería',
    tags: ['masa madre'],
    neighborhood: 'Maipú',
    building: 'Villa El Abrazo',
    rating: 4.9,
    sales: 312,
    open: true,
    badge: null,
    imgFrom: Color(0xFFD8B57A),
    imgTo: Color(0xFF6F4A1B),
    featured: 'Hogaza de masa madre 1kg',
    weekItems: 6,
  ),
  DirectoryStore(
    id: 'ines',
    name: 'Sushi de Inés',
    owner: 'Inés P.',
    initial: 'IP',
    cat: 'Sushi',
    tags: ['salmón'],
    neighborhood: 'Las Condes',
    building: 'Edif. Apoquindo 4500',
    rating: 4.7,
    sales: 204,
    open: true,
    badge: null,
    imgFrom: Color(0xFFA8C77E),
    imgTo: Color(0xFF3E5524),
    featured: 'Combo 30 piezas mix',
    weekItems: 8,
  ),
  DirectoryStore(
    id: 'eli',
    name: 'Empanadas Tía Eli',
    owner: 'Eli C.',
    initial: 'EC',
    cat: 'Comida casera',
    tags: ['chilenas', 'al horno'],
    neighborhood: 'Macul',
    building: 'Pasaje Las Lilas',
    rating: 5.0,
    sales: 421,
    open: false,
    badge: 'top',
    imgFrom: Color(0xFFC68B5A),
    imgTo: Color(0xFF5C3A20),
    featured: 'Empanadas pino al horno ×6',
    weekItems: 3,
  ),
  DirectoryStore(
    id: 'mati',
    name: 'Mermeladas Mati',
    owner: 'Mati S.',
    initial: 'MS',
    cat: 'Conservas',
    tags: ['frutos rojos'],
    neighborhood: 'La Reina',
    building: 'Casa con jardín',
    rating: 4.8,
    sales: 67,
    open: true,
    badge: null,
    imgFrom: Color(0xFFB8324C),
    imgTo: Color(0xFF7A1F33),
    featured: 'Mermelada de frambuesa 250g',
    weekItems: 12,
  ),
  DirectoryStore(
    id: 'soo',
    name: 'Comida coreana Soo',
    owner: 'Soo K.',
    initial: 'SK',
    cat: 'Comida casera',
    tags: ['kimchi', 'asiática'],
    neighborhood: 'Providencia',
    building: 'Edif. Bellavista 02',
    rating: 4.9,
    sales: 138,
    open: true,
    badge: 'nuevo',
    imgFrom: Color(0xFFD9A93C),
    imgTo: Color(0xFF6F4A1B),
    featured: 'Bibimbap para 2',
    weekItems: 5,
  ),
  DirectoryStore(
    id: 'tomas',
    name: 'Café de cafetera Tomás',
    owner: 'Tomás L.',
    initial: 'TL',
    cat: 'Café & bebidas',
    tags: ['de origen'],
    neighborhood: 'Ñuñoa',
    building: 'Av. Irarrázaval 1840',
    rating: 4.7,
    sales: 89,
    open: true,
    badge: null,
    imgFrom: Color(0xFF6B4226),
    imgTo: Color(0xFF1F0F08),
    featured: 'Bolsa 250g · grano colombiano',
    weekItems: 7,
  ),
  // SERVICES + ARTESANIA
  DirectoryStore(
    id: 'trinity',
    name: 'Plantas Trinity',
    owner: 'Trinity B.',
    initial: 'TB',
    cat: 'Plantas',
    tags: ['interior', 'fáciles'],
    neighborhood: 'Providencia',
    building: 'Bellavista 030',
    rating: 4.9,
    sales: 211,
    open: true,
    badge: 'top',
    imgFrom: Color(0xFFA8C77E),
    imgTo: Color(0xFF3E5524),
    featured: 'Pothos en macetero artesanal',
    weekItems: 18,
  ),
  DirectoryStore(
    id: 'loreto',
    name: 'Velas artesanales Loreto',
    owner: 'Loreto F.',
    initial: 'LF',
    cat: 'Artesanía',
    tags: ['soja', 'aromáticas'],
    neighborhood: 'Las Condes',
    building: 'Edif. El Bosque 250',
    rating: 4.8,
    sales: 145,
    open: true,
    badge: null,
    imgFrom: Color(0xFFE8C7A1),
    imgTo: Color(0xFFA8865E),
    featured: 'Vela aromática vainilla 200g',
    weekItems: 9,
  ),
];

/// 8 neighborhoods — ported 1:1 from MO_DEMO_NEIGHBORHOODS.
const List<DirNeighborhood> kDirNeighborhoods = [
  DirNeighborhood(
    id: 'providencia',
    name: 'Providencia',
    count: 38,
    hot: true,
    color: Color(0xFFC08A4F),
  ),
  DirNeighborhood(
    id: 'nunoa',
    name: 'Ñuñoa',
    count: 27,
    hot: true,
    color: Color(0xFFA93B5E),
  ),
  DirNeighborhood(
    id: 'las-condes',
    name: 'Las Condes',
    count: 31,
    hot: false,
    color: Color(0xFF3E5524),
  ),
  DirNeighborhood(
    id: 'vitacura',
    name: 'Vitacura',
    count: 19,
    hot: false,
    color: Color(0xFF7A1F33),
  ),
  DirNeighborhood(
    id: 'maipu',
    name: 'Maipú',
    count: 24,
    hot: true,
    color: Color(0xFF6F4A1B),
  ),
  DirNeighborhood(
    id: 'la-reina',
    name: 'La Reina',
    count: 15,
    hot: false,
    color: Color(0xFF5C3A20),
  ),
  DirNeighborhood(
    id: 'macul',
    name: 'Macul',
    count: 12,
    hot: false,
    color: Color(0xFFA8865E),
  ),
  DirNeighborhood(
    id: 'la-florida',
    name: 'La Florida',
    count: 21,
    hot: true,
    color: Color(0xFF6B4226),
  ),
];

/// 10 categories — ported 1:1 from MO_DEMO_CATEGORIES.
const List<DirCategory> kDirCategories = [
  DirCategory(id: 'tortas', name: 'Tortas y postres', icon: '◐', count: 47),
  DirCategory(id: 'pan', name: 'Panadería', icon: '▣', count: 22),
  DirCategory(id: 'casera', name: 'Comida casera', icon: '◷', count: 61),
  DirCategory(id: 'galletas', name: 'Galletas', icon: '◯', count: 18),
  DirCategory(id: 'cafe', name: 'Café y bebidas', icon: '◓', count: 14),
  DirCategory(id: 'conserva', name: 'Conservas', icon: '◇', count: 9),
  DirCategory(id: 'plantas', name: 'Plantas', icon: '✦', count: 12),
  DirCategory(id: 'belleza', name: 'Belleza & cuidado', icon: '◐', count: 24),
  DirCategory(id: 'artesania', name: 'Artesanía', icon: '✧', count: 38),
  DirCategory(id: 'sushi', name: 'Sushi', icon: '▰', count: 8),
];
