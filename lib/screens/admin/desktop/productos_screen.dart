import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/owned_store.dart';
import '../../../data/models/product.dart';
import '../../../services/owner_api.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../util/clp.dart';
import '../../../widgets/mo_status_badge.dart';
import 'desktop_kit.dart';

/// The five product statuses the backend understands (the buyer-facing
/// `paused` state isn't editable here). Used for the status dropdown + table
/// pill, with es-CL labels matching the public badge.
const List<MoStatus> _editableStatuses = [
  MoStatus.available,
  MoStatus.lowstock,
  MoStatus.soldout,
  MoStatus.oncommission,
  MoStatus.hidden,
];

String _statusApiValue(MoStatus s) {
  switch (s) {
    case MoStatus.available:
      return 'available';
    case MoStatus.lowstock:
      return 'lowstock';
    case MoStatus.soldout:
      return 'soldout';
    case MoStatus.oncommission:
      return 'oncommission';
    case MoStatus.hidden:
      return 'hidden';
    case MoStatus.paused:
      return 'paused';
  }
}

String _statusLabel(MoStatus s) {
  switch (s) {
    case MoStatus.available:
      return 'Disponible';
    case MoStatus.lowstock:
      return 'Quedan pocos';
    case MoStatus.soldout:
      return 'Agotado';
    case MoStatus.oncommission:
      return 'Por encargo';
    case MoStatus.hidden:
      return 'Oculto';
    case MoStatus.paused:
      return 'En pausa';
  }
}

(Color, Color) _statusPalette(MoStatus s) {
  switch (s) {
    case MoStatus.available:
      return (MoColors.successBg, MoColors.successInk);
    case MoStatus.lowstock:
    case MoStatus.soldout:
      return (MoColors.warnBg, MoColors.warnInk);
    case MoStatus.oncommission:
      return (MoColors.caramelSoft, MoColors.caramelDark);
    case MoStatus.hidden:
      return (MoColors.borderSoft, MoColors.inkMuted);
    case MoStatus.paused:
      return (MoColors.dangerBg, MoColors.dangerInk);
  }
}

/// Desktop admin · **Productos**. Header + toolbar (search, filter pills, view
/// toggle) + a full-width products table. Reads the owner's first store from
/// [ownerDashboardProvider], then the full product list (incl. hidden) from
/// [ownerProductsProvider]. "+ Nuevo producto" and the per-row "Editar" open a
/// [_ProductEditorSheet]; the kebab menu offers delete with confirmation. Every
/// mutation invalidates [ownerProductsProvider] so the table refreshes.
class DesktopProductosScreen extends ConsumerWidget {
  const DesktopProductosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(ownerDashboardProvider);
    return dash.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const DskNoStore(),
      data: (d) {
        final store = d?.firstStore;
        if (store == null) return const DskNoStore();
        return _ProductosBody(store: store);
      },
    );
  }
}

class _ProductosBody extends ConsumerWidget {
  final OwnedStore store;
  const _ProductosBody({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(ownerProductsProvider(store.id));
    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(
        child: Text('No pudimos cargar tus productos. Intenta de nuevo.'),
      ),
      data: (products) {
        final available =
            products.where((p) => p.status == MoStatus.available).length;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                store: store,
                total: products.length,
                available: available,
              ),
              const _Toolbar(),
              _ProductsTable(store: store, products: products),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final OwnedStore store;
  final int total;
  final int available;
  const _Header({
    required this.store,
    required this.total,
    required this.available,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Mis productos',
                    style: MoType.display(28, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                    '$total ${total == 1 ? 'producto' : 'productos'} · '
                    '$available ${available == 1 ? 'disponible' : 'disponibles'}',
                    style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(width: MoSp.x4),
          DskButton.ghost('Importar de Instagram',
              onPressed: () =>
                  dskSoon(context, 'Importar desde Instagram — próximamente')),
          const SizedBox(width: 10),
          DskButton.primary('+ Nuevo producto',
              onPressed: () => _openProductEditor(context, store: store)),
        ],
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar();

  // Filter chips — only the first ("Todo") is active in the design.
  static const _filters = ['Todo', 'Disponibles', 'Por encargo', 'Agotados', 'Ocultos'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const _SearchField(),
          const SizedBox(width: 10),
          for (var i = 0; i < _filters.length; i++) ...[
            DskPill(_filters[i],
                active: i == 0,
                onTap: () =>
                    dskSoon(context, 'Filtrar por "${_filters[i]}" — próximamente')),
            if (i != _filters.length - 1) const SizedBox(width: 10),
          ],
          const Spacer(),
          const _ViewToggle(),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: TextField(
        readOnly: true,
        style: MoType.ui(12.5).copyWith(color: MoColors.ink),
        cursorColor: MoColors.caramel,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Buscar...',
          hintStyle: MoType.ui(12.5).copyWith(color: MoColors.inkMuted),
          filled: true,
          fillColor: MoColors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MoR.md),
            borderSide: const BorderSide(color: MoColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MoR.md),
            borderSide: const BorderSide(color: MoColors.caramel),
          ),
        ),
      ),
    );
  }
}

/// Grid/Tabla segmented control. Track is `creamSoft`; the active segment
/// ("Tabla") is a white chip with a soft shadow.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          _ViewSegment(label: 'Grid', active: false),
          _ViewSegment(label: 'Tabla', active: true),
        ],
      ),
    );
  }
}

class _ViewSegment extends StatelessWidget {
  final String label;
  final bool active;
  const _ViewSegment({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? MoColors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(4),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => dskSoon(context, 'Vista $label — próximamente'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: active
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000), // rgba(0,0,0,0.08)
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
                )
              : null,
          child: Text(label,
              style: MoType.ui(11, weight: FontWeight.w600)
                  .copyWith(color: MoColors.ink)),
        ),
      ),
    );
  }
}

// ── Table ────────────────────────────────────────────────────────────────

// Column flex weights. The HTML table auto-sizes columns; we approximate with
// flex so the "Producto" cell dominates and the rest stay compact.
const int _flexProducto = 34;
const int _flexPrecio = 12;
const int _flexStock = 9;
const int _flexEstado = 14;
const int _flexVisible = 11;
const double _wMenu = 40; // trailing actions column (fixed)

class _ProductsTable extends StatelessWidget {
  final OwnedStore store;
  final List<Product> products;
  const _ProductsTable({required this.store, required this.products});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 14, 32, 32),
      child: products.isEmpty
          ? const _EmptyProducts()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _HeaderRow(),
                for (final p in products)
                  _ProductRow(store: store, product: p),
              ],
            ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  Widget _h(String text, int flex) => Expanded(
        flex: flex,
        child: Text(
          text.toUpperCase(),
          style: MoType.ui(10, weight: FontWeight.w700)
              .copyWith(color: MoColors.inkMuted, letterSpacing: 1.2),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: MoColors.cream,
        border: Border(bottom: BorderSide(color: MoColors.border)),
      ),
      child: Row(
        children: [
          _h('Producto', _flexProducto),
          _h('Precio', _flexPrecio),
          _h('Stock', _flexStock),
          _h('Estado', _flexEstado),
          _h('Visible', _flexVisible),
          const SizedBox(width: _wMenu),
        ],
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  final OwnedStore store;
  final Product product;
  const _ProductRow({required this.store, required this.product});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () =>
            _openProductEditor(context, store: store, product: product),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Producto: thumbnail + name + desc
              Expanded(
                flex: _flexProducto,
                child: Row(
                  children: [
                    _Thumbnail(colors: product.gradient),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MoType.ui(12.5, weight: FontWeight.w600)
                                  .copyWith(color: MoColors.ink)),
                          if (product.description.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(product.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MoType.ui(11)
                                    .copyWith(color: MoColors.inkMuted)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Precio
              Expanded(
                flex: _flexPrecio,
                child: Text(clp(product.price),
                    style: MoType.display(12.5, weight: FontWeight.w700)),
              ),
              // Stock
              Expanded(
                flex: _flexStock,
                child: Text('${product.stock}',
                    style: MoType.ui(12.5).copyWith(color: MoColors.ink)),
              ),
              // Estado
              Expanded(
                flex: _flexEstado,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _StatusPill(status: product.status),
                ),
              ),
              // Visible
              Expanded(
                flex: _flexVisible,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(
                    product.visible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 16,
                    color: product.visible
                        ? MoColors.successInk
                        : MoColors.inkMuted,
                  ),
                ),
              ),
              // Trailing actions menu
              SizedBox(
                width: _wMenu,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _RowMenu(store: store, product: product),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kebab menu per row: Editar / Eliminar. Delete confirms first, then calls
/// the API and invalidates the products provider.
class _RowMenu extends ConsumerWidget {
  final OwnedStore store;
  final Product product;
  const _RowMenu({required this.store, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: 'Acciones',
      icon: const Icon(Icons.more_vert, size: 18, color: MoColors.inkMuted),
      padding: EdgeInsets.zero,
      splashRadius: 18,
      onSelected: (value) {
        if (value == 'edit') {
          _openProductEditor(context, store: store, product: product);
        } else if (value == 'delete') {
          _confirmDelete(context, ref, store: store, product: product);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'edit',
          child: Text('Editar',
              style: MoType.ui(12.5).copyWith(color: MoColors.ink)),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Text('Eliminar',
              style: MoType.ui(12.5).copyWith(color: MoColors.dangerInk)),
        ),
      ],
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref, {
  required OwnedStore store,
  required Product product,
}) async {
  // Capture before the async gap so we don't touch `context` afterwards.
  final messenger = ScaffoldMessenger.of(context);
  final api = ref.read(ownerApiProvider);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: MoColors.white,
      title: Text('Eliminar producto',
          style: MoType.display(18, weight: FontWeight.w600)),
      content: Text(
        '¿Seguro que quieres eliminar "${product.name}"? Esta acción no se '
        'puede deshacer.',
        style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text('Cancelar',
              style: MoType.ui(12.5, weight: FontWeight.w600)
                  .copyWith(color: MoColors.inkSoft)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text('Eliminar',
              style: MoType.ui(12.5, weight: FontWeight.w700)
                  .copyWith(color: MoColors.dangerInk)),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  final result = await api.deleteProduct(store.id, product.id);
  if (result.error != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('No se pudo eliminar: ${result.error}'),
        behavior: SnackBarBehavior.floating,
      ));
    return;
  }
  ref.invalidate(ownerProductsProvider(store.id));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(
      content: Text('Producto eliminado'),
      behavior: SnackBarBehavior.floating,
    ));
}

/// 40px rounded thumbnail: a top-left→bottom-right gradient with a subtle inner
/// dark wash at the bottom (`inset 0 -6px 12px rgba(0,0,0,0.10)` in the design).
class _Thumbnail extends StatelessWidget {
  final List<Color> colors;
  const _Thumbnail({required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MoR.sm),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.center,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0x1A000000)], // inner dark wash
          ),
        ),
      ),
    );
  }
}

/// Status badge — bg/ink + copy chosen per [MoStatus].
class _StatusPill extends StatelessWidget {
  final MoStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, ink) = _statusPalette(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(MoR.pill),
      ),
      child: Text(_statusLabel(status),
          style: MoType.ui(11, weight: FontWeight.w700).copyWith(color: ink)),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  const _EmptyProducts();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MoSp.x9),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inventory_2_outlined,
              size: 40, color: MoColors.inkMuted),
          const SizedBox(height: MoSp.x3),
          Text('Aún no tienes productos',
              style: MoType.display(18, weight: FontWeight.w600)),
          const SizedBox(height: MoSp.x1),
          Text('Toca "+ Nuevo producto" para cargar el primero.',
              style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
        ],
      ),
    );
  }
}

// ── Product editor ─────────────────────────────────────────────────────────

/// Opens the create/edit product sheet as a centered modal dialog. [product]
/// null → create mode; non-null → edit mode (pre-filled).
void _openProductEditor(
  BuildContext context, {
  required OwnedStore store,
  Product? product,
}) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _ProductEditorSheet(store: store, product: product),
  );
}

/// Modal product editor. Holds local controllers for every field; on Guardar it
/// either creates (via [CreateProductPayload]) or patches (full field map) the
/// product, invalidates [ownerProductsProvider], closes, and surfaces errors as
/// a SnackBar. Designed as a compact white card centered over the admin.
class _ProductEditorSheet extends ConsumerStatefulWidget {
  final OwnedStore store;
  final Product? product;
  const _ProductEditorSheet({required this.store, this.product});

  @override
  ConsumerState<_ProductEditorSheet> createState() =>
      _ProductEditorSheetState();
}

class _ProductEditorSheetState extends ConsumerState<_ProductEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _stock;
  late final TextEditingController _imageUrl;
  late MoStatus _status;
  late bool _visible;
  bool _saving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _price = TextEditingController(text: p != null ? '${p.price}' : '');
    _description = TextEditingController(text: p?.description ?? '');
    _stock = TextEditingController(text: p != null ? '${p.stock}' : '0');
    _imageUrl = TextEditingController(text: p?.imageUrl ?? '');
    _status = p?.status ?? MoStatus.available;
    // `paused` isn't an editable option; fall back to available.
    if (!_editableStatuses.contains(_status)) _status = MoStatus.available;
    _visible = p?.visible ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    _stock.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final price = int.tryParse(_price.text.trim());
    if (name.isEmpty) {
      _toast('Ponle un nombre al producto');
      return;
    }
    if (price == null || price < 0) {
      _toast('El precio debe ser un número válido');
      return;
    }
    final stock = int.tryParse(_stock.text.trim()) ?? 0;
    final description = _description.text.trim();
    final imageUrl = _imageUrl.text.trim();

    setState(() => _saving = true);
    final api = ref.read(ownerApiProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final ({String? error}) result;
    if (_isEditing) {
      result = await api.updateProduct(widget.store.id, widget.product!.id, {
        'name': name,
        'price': price,
        'description': description,
        'status': _statusApiValue(_status),
        'stock': stock,
        'visible': _visible,
        'image_url': imageUrl.isEmpty ? null : imageUrl,
      });
    } else {
      // The create endpoint accepts name/price/description/gradient only;
      // stock/status/visible default server-side and can be tuned via Editar.
      result = await api.createProduct(
        widget.store.id,
        CreateProductPayload(
          name: name,
          price: price,
          description: description.isEmpty ? null : description,
        ),
      );
    }

    if (!mounted) return;
    if (result.error != null) {
      setState(() => _saving = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('No se pudo guardar: ${result.error}'),
          behavior: SnackBarBehavior.floating,
        ));
      return;
    }

    ref.invalidate(ownerProductsProvider(widget.store.id));
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(_isEditing ? 'Producto actualizado' : 'Producto creado'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: MoColors.white,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: MoSp.x7, vertical: MoSp.x7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MoR.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(MoSp.x6, MoSp.x5, MoSp.x4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Editar producto' : 'Nuevo producto',
                      style: MoType.display(20, weight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    color: MoColors.inkMuted,
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    MoSp.x6, MoSp.x3, MoSp.x6, MoSp.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _LabeledField(
                      label: 'Nombre',
                      child: _input(_name, hint: 'Ej: Torta tres leches'),
                    ),
                    const SizedBox(height: MoSp.x4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _LabeledField(
                            label: 'Precio (CLP)',
                            child: _input(
                              _price,
                              hint: '18000',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: MoSp.x3),
                        Expanded(
                          child: _LabeledField(
                            label: 'Stock',
                            child: _input(
                              _stock,
                              hint: '0',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: MoSp.x4),
                    _LabeledField(
                      label: 'Descripción',
                      child: _input(
                        _description,
                        hint: 'Breve descripción del producto',
                        maxLines: 3,
                      ),
                    ),
                    const SizedBox(height: MoSp.x4),
                    _LabeledField(
                      label: 'Estado',
                      child: _StatusDropdown(
                        value: _status,
                        onChanged: (s) => setState(() => _status = s),
                      ),
                    ),
                    const SizedBox(height: MoSp.x4),
                    _LabeledField(
                      label: 'Imagen (URL)',
                      child: _input(
                        _imageUrl,
                        hint: 'https://… (opcional)',
                        keyboardType: TextInputType.url,
                      ),
                    ),
                    const SizedBox(height: MoSp.x4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: MoColors.cream,
                        border: Border.all(color: MoColors.border),
                        borderRadius: BorderRadius.circular(MoR.md),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Visible en la tienda',
                                    style: MoType.ui(12.5,
                                        weight: FontWeight.w600)),
                                Text(
                                    'Si lo apagas, tus vecinas no lo verán.',
                                    style: MoType.ui(11).copyWith(
                                        color: MoColors.inkMuted)),
                              ],
                            ),
                          ),
                          Switch(
                            value: _visible,
                            activeThumbColor: MoColors.caramel,
                            onChanged: (v) => setState(() => _visible = v),
                          ),
                        ],
                      ),
                    ),
                    if (!_isEditing) ...[
                      const SizedBox(height: MoSp.x3),
                      Text(
                        'El stock, estado y visibilidad se ajustan después de '
                        'crear el producto, desde "Editar".',
                        style: MoType.ui(11)
                            .copyWith(color: MoColors.inkMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.fromLTRB(MoSp.x6, MoSp.x3, MoSp.x6, MoSp.x5),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: MoColors.borderSoft)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  DskButton.ghost('Cancelar',
                      onPressed:
                          _saving ? null : () => Navigator.of(context).pop()),
                  const SizedBox(width: MoSp.x2),
                  _saving
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 18),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : DskButton.primary('Guardar', onPressed: _save),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input(
    TextEditingController controller, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: MoType.ui(13).copyWith(color: MoColors.ink),
      cursorColor: MoColors.caramel,
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: MoType.ui(13).copyWith(color: MoColors.inkMuted),
        filled: true,
        fillColor: MoColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.caramel),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: MoType.ui(10, weight: FontWeight.w700).copyWith(
            color: MoColors.inkMuted,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  final MoStatus value;
  final ValueChanged<MoStatus> onChanged;
  const _StatusDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<MoStatus>(
          value: value,
          isExpanded: true,
          isDense: true,
          icon: const Icon(Icons.keyboard_arrow_down,
              size: 18, color: MoColors.inkMuted),
          style: MoType.ui(13).copyWith(color: MoColors.ink),
          dropdownColor: MoColors.white,
          items: [
            for (final s in _editableStatuses)
              DropdownMenuItem(value: s, child: Text(_statusLabel(s))),
          ],
          onChanged: (s) {
            if (s != null) onChanged(s);
          },
        ),
      ),
    );
  }
}
