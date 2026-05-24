import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../util/clp.dart';
import 'desktop_kit.dart';

/// Desktop modular store editor — "Diseñar mi tienda" (Entrega 5).
///
/// Recreates `DesktopStoreEditor` from the design source (`store-editor.jsx`):
/// a three-pane composer where the owner ("Vero") builds her storefront from
/// modular blocks.
///
///   • LEFT  — block library: searchable grid of block types to add.
///   • CENTER — live canvas: a framed browser preview rendering the added
///     modules in order, each selectable + reorderable.
///   • RIGHT — inspector: contextual settings for the selected block.
///
/// A top bar carries the store identity, a Mobile/Desktop device toggle, and
/// the "Ver preview" / "Publicar cambios" actions.
///
/// State is fully local (no backend): the list of modules (type + order +
/// per-block field values), the selected module, the device target, and the
/// library search query. Reordering, selection, adding, duplicating, deleting
/// and toggles all mutate local state and reflect immediately in the preview.
class DesktopTiendaEditorScreen extends StatefulWidget {
  const DesktopTiendaEditorScreen({super.key});

  @override
  State<DesktopTiendaEditorScreen> createState() =>
      _DesktopTiendaEditorScreenState();
}

class _DesktopTiendaEditorScreenState extends State<DesktopTiendaEditorScreen> {
  /// The modules currently composed on the canvas, in render order.
  late List<_Module> _modules;

  /// Id of the selected module (drives the inspector). Empty = none.
  String _selectedId = 'm3';

  /// Active device target for the canvas frame label / preview hints.
  bool _desktopTarget = true;

  /// Library search query.
  String _query = '';

  int _nextId = 100;

  @override
  void initState() {
    super.initState();
    _modules = _defaultModules();
  }

  _Module? get _selected {
    for (final m in _modules) {
      if (m.id == _selectedId) return m;
    }
    return _modules.isEmpty ? null : _modules.first;
  }

  void _select(String id) => setState(() => _selectedId = id);

  void _addBlock(_BlockDef def) {
    setState(() {
      final id = 'm${_nextId++}';
      _modules.add(_Module(id: id, type: def.type, title: def.label));
      _selectedId = id;
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final m = _modules.removeAt(oldIndex);
      _modules.insert(newIndex, m);
    });
  }

  void _duplicate(_Module m) {
    setState(() {
      final i = _modules.indexOf(m);
      final id = 'm${_nextId++}';
      _modules.insert(
        i + 1,
        _Module(
          id: id,
          type: m.type,
          title: m.title,
          visibleMobile: m.visibleMobile,
        ),
      );
      _selectedId = id;
    });
  }

  void _remove(_Module m) {
    setState(() {
      final i = _modules.indexOf(m);
      _modules.remove(m);
      if (_selectedId == m.id) {
        _selectedId = _modules.isEmpty
            ? ''
            : _modules[i.clamp(0, _modules.length - 1)].id;
      }
    });
  }

  void _toggleMobile(_Module m) =>
      setState(() => m.visibleMobile = !m.visibleMobile);

  @override
  Widget build(BuildContext context) {
    // The desktop shell already provides kDeskBg behind us; we paint our own
    // white top bar + bordered panes on top.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopBar(
          desktopTarget: _desktopTarget,
          onTarget: (v) => setState(() => _desktopTarget = v),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // LEFT — block library
              SizedBox(
                width: 280,
                child: _LibraryPane(
                  query: _query,
                  onQuery: (q) => setState(() => _query = q),
                  onAdd: _addBlock,
                ),
              ),
              // CENTER — canvas
              Expanded(
                child: _CanvasPane(
                  modules: _modules,
                  selectedId: _selectedId,
                  desktopTarget: _desktopTarget,
                  onSelect: _select,
                  onReorder: _reorder,
                  onDuplicate: _duplicate,
                  onRemove: _remove,
                  onOpenLibrary: () => dskSoon(
                      context, 'Toca un bloque de la biblioteca para agregarlo'),
                ),
              ),
              // RIGHT — inspector
              SizedBox(
                width: 320,
                child: _InspectorPane(
                  module: _selected,
                  onDuplicate: _selected == null
                      ? null
                      : () => _duplicate(_selected!),
                  onToggleMobile: _selected == null
                      ? null
                      : () => _toggleMobile(_selected!),
                  onRemove:
                      _selected == null ? null : () => _remove(_selected!),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// TOP BAR
// ════════════════════════════════════════════════════════════════════════

class _TopBar extends StatelessWidget {
  final bool desktopTarget;
  final ValueChanged<bool> onTarget;
  const _TopBar({required this.desktopTarget, required this.onTarget});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: const BoxDecoration(
        color: MoColors.white,
        border: Border(bottom: BorderSide(color: MoColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: MoSp.x5),
      child: Row(
        children: [
          // Left — store identity
          Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // TODO(design): "← Admin" back affordance is handled by the
                // surrounding shell sidebar; shown here as a static breadcrumb.
                Text('← Admin',
                    style:
                        MoType.ui(13).copyWith(color: MoColors.inkSoft)),
                const SizedBox(width: MoSp.x3),
                Container(width: 1, height: 18, color: MoColors.border),
                const SizedBox(width: MoSp.x3),
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: MoColors.caramelSoft,
                    borderRadius: BorderRadius.circular(MoR.sm),
                  ),
                  child: Text('VG',
                      style: MoType.display(11, weight: FontWeight.w700)
                          .copyWith(color: MoColors.caramelDark)),
                ),
                const SizedBox(width: MoSp.x2),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Diseñar mi tienda',
                        style:
                            MoType.ui(13, weight: FontWeight.w600)),
                    Text('myoning.com/vero · cambios sin guardar',
                        style: MoType.ui(10.5)
                            .copyWith(color: MoColors.inkMuted)),
                  ],
                ),
              ],
            ),
          ),
          // Center — device toggle
          _DeviceToggle(desktopTarget: desktopTarget, onTarget: onTarget),
          // Right — actions
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                DskButton.ghost('Ver preview',
                    onPressed: () => dskSoon(context, 'Ver preview — próximamente')),
                const SizedBox(width: MoSp.x2),
                DskButton.primary('Publicar cambios',
                    onPressed: () =>
                        dskSoon(context, 'Publicar cambios — próximamente')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceToggle extends StatelessWidget {
  final bool desktopTarget;
  final ValueChanged<bool> onTarget;
  const _DeviceToggle({required this.desktopTarget, required this.onTarget});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segment('Mobile', !desktopTarget, () => onTarget(false)),
          _segment('Desktop', desktopTarget, () => onTarget(true)),
        ],
      ),
    );
  }

  Widget _segment(String label, bool active, VoidCallback onTap) {
    return Material(
      color: active ? MoColors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(MoR.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(MoR.sm),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(label,
              style: MoType.ui(12, weight: FontWeight.w600).copyWith(
                  color: active ? MoColors.ink : MoColors.inkSoft)),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// LEFT PANE — block library
// ════════════════════════════════════════════════════════════════════════

class _LibraryPane extends StatelessWidget {
  final String query;
  final ValueChanged<String> onQuery;
  final ValueChanged<_BlockDef> onAdd;
  const _LibraryPane({
    required this.query,
    required this.onQuery,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final blocks = q.isEmpty
        ? _blockLibrary
        : _blockLibrary
            .where((b) =>
                b.label.toLowerCase().contains(q) ||
                b.desc.toLowerCase().contains(q))
            .toList();

    return Container(
      decoration: const BoxDecoration(
        color: MoColors.white,
        border: Border(right: BorderSide(color: MoColors.border)),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        children: [
          const DskEyebrow('Bloques · arrastrar', color: MoColors.inkMuted),
          const SizedBox(height: MoSp.x3),
          _SearchField(value: query, onChanged: onQuery),
          const SizedBox(height: MoSp.x4),
          // 2-column grid of block chips. GridView would clash with the outer
          // ListView scroll, so we lay rows out manually.
          for (var i = 0; i < blocks.length; i += 2) ...[
            if (i > 0) const SizedBox(height: MoSp.x2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _BlockChip(blocks[i], onTap: () => onAdd(blocks[i]))),
                const SizedBox(width: MoSp.x2),
                Expanded(
                  child: i + 1 < blocks.length
                      ? _BlockChip(blocks[i + 1],
                          onTap: () => onAdd(blocks[i + 1]))
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
          if (blocks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: MoSp.x4),
              child: Text('Sin resultados para "$query".',
                  style: MoType.ui(12).copyWith(color: MoColors.inkMuted)),
            ),
          const SizedBox(height: MoSp.x4),
          const _LibraryTip(),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _SearchField({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      controller: TextEditingController.fromValue(
        TextEditingValue(
          text: value,
          selection: TextSelection.collapsed(offset: value.length),
        ),
      ),
      style: MoType.ui(12).copyWith(color: MoColors.ink),
      cursorColor: MoColors.caramel,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Buscar bloques...',
        hintStyle: MoType.ui(12).copyWith(color: MoColors.inkMuted),
        filled: true,
        fillColor: MoColors.creamSoft,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.sm),
          borderSide: const BorderSide(color: MoColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.sm),
          borderSide: const BorderSide(color: MoColors.caramel),
        ),
      ),
    );
  }
}

class _BlockChip extends StatelessWidget {
  final _BlockDef block;
  final VoidCallback onTap;
  const _BlockChip(this.block, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    // TODO(design): source chips are draggable onto the canvas; here a tap
    // appends the block to the end of the module list (local state).
    return Material(
      color: MoColors.creamSoft,
      borderRadius: BorderRadius.circular(MoR.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(MoR.md),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.transparent),
            borderRadius: BorderRadius.circular(MoR.md),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MoColors.white,
                  border: Border.all(color: MoColors.border),
                  borderRadius: BorderRadius.circular(MoR.sm),
                ),
                child: Text(block.icon,
                    style: MoType.display(13, weight: FontWeight.w600)
                        .copyWith(color: MoColors.caramelDark)),
              ),
              const SizedBox(height: 6),
              Text(block.label,
                  textAlign: TextAlign.center,
                  style: MoType.ui(11.5, weight: FontWeight.w600)),
              const SizedBox(height: 1),
              Text(block.desc,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MoType.ui(10).copyWith(color: MoColors.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryTip extends StatelessWidget {
  const _LibraryTip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const DskEyebrow('Tip'),
          const SizedBox(height: MoSp.x1),
          Text(
            'Toca cualquier bloque para agregarlo al lienzo. Reordena con el '
            'handle ⋮⋮ a la izquierda de cada bloque.',
            style: MoType.ui(11).copyWith(color: MoColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// CENTER PANE — canvas
// ════════════════════════════════════════════════════════════════════════

class _CanvasPane extends StatelessWidget {
  final List<_Module> modules;
  final String selectedId;
  final bool desktopTarget;
  final ValueChanged<String> onSelect;
  final void Function(int, int) onReorder;
  final ValueChanged<_Module> onDuplicate;
  final ValueChanged<_Module> onRemove;
  final VoidCallback onOpenLibrary;

  const _CanvasPane({
    required this.modules,
    required this.selectedId,
    required this.desktopTarget,
    required this.onSelect,
    required this.onReorder,
    required this.onDuplicate,
    required this.onRemove,
    required this.onOpenLibrary,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kDeskBg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 60),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: MoColors.cream,
                border: Border.all(color: MoColors.border),
                borderRadius: BorderRadius.circular(MoR.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BrowserBar(desktopTarget: desktopTarget),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Reorderable list of module previews. shrinkWrap so it
                        // lives inside the outer scroll view.
                        ReorderableListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          buildDefaultDragHandles: false,
                          itemCount: modules.length,
                          onReorder: onReorder,
                          proxyDecorator: (child, index, animation) => Material(
                            color: Colors.transparent,
                            child: child,
                          ),
                          itemBuilder: (context, i) {
                            final m = modules[i];
                            return Padding(
                              key: ValueKey(m.id),
                              padding: EdgeInsets.only(
                                  bottom: i == modules.length - 1 ? 0 : 12),
                              child: _ModulePreview(
                                module: m,
                                index: i,
                                selected: m.id == selectedId,
                                onSelect: () => onSelect(m.id),
                                onDuplicate: () => onDuplicate(m),
                                onRemove: () => onRemove(m),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        _AddModuleSlot(onTap: onOpenLibrary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrowserBar extends StatelessWidget {
  final bool desktopTarget;
  const _BrowserBar({required this.desktopTarget});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: MoColors.white,
        border: Border(bottom: BorderSide(color: MoColors.borderSoft)),
      ),
      child: Row(
        children: [
          for (final c in const [
            Color(0xFFFF5F57),
            Color(0xFFFEBC2E),
            Color(0xFF28C840),
          ]) ...[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          const SizedBox(width: 3),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: MoColors.creamSoft,
                borderRadius: BorderRadius.circular(MoR.pill),
              ),
              child: Text('myoning.com/vero',
                  textAlign: TextAlign.center,
                  style:
                      MoType.mono(11).copyWith(color: MoColors.inkMuted)),
            ),
          ),
          const SizedBox(width: MoSp.x2),
          Text(desktopTarget ? 'Desktop · 1280' : 'Mobile · 390',
              style: MoType.mono(10).copyWith(color: MoColors.inkMuted)),
        ],
      ),
    );
  }
}

class _ModulePreview extends StatelessWidget {
  final _Module module;
  final int index;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onDuplicate;
  final VoidCallback onRemove;

  const _ModulePreview({
    required this.module,
    required this.index,
    required this.selected,
    required this.onSelect,
    required this.onDuplicate,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? MoColors.caramel : Colors.transparent,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(MoR.md),
        ),
        child: Stack(
          children: [
            // The actual rendered block body.
            _ModuleBody(type: module.type),
            // Drag handle (top-left) — wraps the reorder listener.
            Positioned(
              top: 8,
              left: 8,
              child: ReorderableDragStartListener(
                index: index,
                child: _FloatingChip(
                  child: Text('⋮⋮',
                      style: MoType.ui(11)
                          .copyWith(color: MoColors.inkSoft)),
                ),
              ),
            ),
            // Type tag + (when selected) edit / duplicate / delete actions.
            Positioned(
              top: 8,
              right: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _FloatingChip(
                    child: Text(module.type.toUpperCase(),
                        style: MoType.ui(10, weight: FontWeight.w700).copyWith(
                          color: MoColors.inkSoft,
                          letterSpacing: 1,
                        )),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 4),
                    _IconChip('✎', onTap: onSelect),
                    const SizedBox(width: 4),
                    _IconChip('⎘', onTap: onDuplicate),
                    const SizedBox(width: 4),
                    _IconChip('×', onTap: onRemove, color: MoColors.dangerInk),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frosted white pill used for the overlay chips on a module preview.
class _FloatingChip extends StatelessWidget {
  final Widget child;
  const _FloatingChip({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: MoColors.white.withValues(alpha: 0.92),
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: child,
    );
  }
}

class _IconChip extends StatelessWidget {
  final String glyph;
  final VoidCallback onTap;
  final Color? color;
  const _IconChip(this.glyph, {required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MoColors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(MoR.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(MoR.sm),
        onTap: onTap,
        child: Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: MoColors.border),
            borderRadius: BorderRadius.circular(MoR.sm),
          ),
          child: Text(glyph,
              style: MoType.ui(11)
                  .copyWith(color: color ?? MoColors.inkSoft)),
        ),
      ),
    );
  }
}

class _AddModuleSlot extends StatelessWidget {
  final VoidCallback onTap;
  const _AddModuleSlot({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(MoR.md),
      onTap: onTap,
      child: DottedBorderBox(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: MoColors.caramelSoft,
                  shape: BoxShape.circle,
                ),
                child: Text('+',
                    style: MoType.ui(14, weight: FontWeight.w700)
                        .copyWith(color: MoColors.caramelDark)),
              ),
              const SizedBox(width: MoSp.x2),
              Flexible(
                child: Text(
                  'Toca un bloque de la izquierda o pulsa aquí para abrir la biblioteca',
                  textAlign: TextAlign.center,
                  style:
                      MoType.ui(12.5).copyWith(color: MoColors.inkSoft),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A simple dashed-border container. Flutter has no native dashed border, so
/// we approximate the source's `2px dashed` slot with a solid soft border.
// TODO(design): true dashed stroke would need a CustomPainter; a soft solid
// border reads close enough at this scale.
class DottedBorderBox extends StatelessWidget {
  final Widget child;
  const DottedBorderBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: MoColors.border, width: 1.5),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: child,
    );
  }
}

// ─── Module bodies — the live preview of each block type ───────────────────

class _ModuleBody extends StatelessWidget {
  final String type;
  const _ModuleBody({required this.type});

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case 'hero':
        return const _HeroBlock();
      case 'stories':
      case 'instagram':
        return const _StoriesBlock();
      case 'featured':
        return const _FeaturedBlock();
      case 'products':
      case 'products-list':
      case 'gallery':
        return const _ProductsBlock();
      case 'about':
        return const _AboutBlock();
      case 'reviews':
        return const _ReviewsBlock();
      case 'faq':
      case 'schedule':
        return const _FaqBlock();
      case 'cta':
        return const _CtaBlock();
      case 'text':
        return const _TextBlock();
      default:
        // TODO(design): blocks like 'map' fall back to a labelled placeholder.
        return _PlaceholderBlock(type: type);
    }
  }
}

/// Small uppercase caramel label used inside preview blocks (matches the
/// source's per-block eyebrow style, smaller than [DskEyebrow]).
Widget _blockEyebrow(String text) => Text(
      text.toUpperCase(),
      style: MoType.ui(10, weight: FontWeight.w700)
          .copyWith(color: MoColors.caramel, letterSpacing: 1.4),
    );

class _HeroBlock extends StatelessWidget {
  const _HeroBlock();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MoColors.caramelSoft, MoColors.caramel],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('TIENDA № 47',
              style: MoType.mono(9).copyWith(
                  color: MoColors.caramelDark, letterSpacing: 1.6)),
          const SizedBox(height: MoSp.x2),
          RichText(
            text: TextSpan(
              style: MoType.display(36, weight: FontWeight.w500)
                  .copyWith(color: MoColors.ink, height: 0.95),
              children: [
                const TextSpan(text: 'Las tortas '),
                TextSpan(
                    text: 'de Vero',
                    style: MoType.display(36, weight: FontWeight.w500).copyWith(
                        color: MoColors.ink,
                        height: 0.95,
                        fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          const SizedBox(height: MoSp.x2),
          Text('Pedidos con 48h · Providencia',
              style: MoType.ui(13)
                  .copyWith(color: MoColors.ink.withValues(alpha: 0.7))),
        ],
      ),
    );
  }
}

class _StoriesBlock extends StatelessWidget {
  const _StoriesBlock();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        children: [
          for (var i = 0; i < _stories.length; i++) ...[
            if (i > 0) const SizedBox(width: 14),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_stories[i].from, _stories[i].to],
                    ),
                    border: Border.all(color: MoColors.cream, width: 2),
                  ),
                ),
                const SizedBox(height: 6),
                Text(_stories[i].label,
                    textAlign: TextAlign.center,
                    style: MoType.ui(9.5)
                        .copyWith(color: MoColors.inkSoft, height: 1.2)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FeaturedBlock extends StatelessWidget {
  const _FeaturedBlock();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _blockEyebrow('Esta semana'),
                const SizedBox(height: 4),
                Text('Tres leches de chocolate',
                    style: MoType.display(22, weight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(
                    'Bizcocho de cacao bañado en tres leches y crema chantilly.',
                    style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(clp(18000),
                        style: MoType.display(18, weight: FontWeight.w700)),
                    const SizedBox(width: MoSp.x3),
                    _PreviewPill('Agregar', fill: MoColors.ink),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MoR.md),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF8B5A35), Color(0xFF5C3A20)],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductsBlock extends StatelessWidget {
  const _ProductsBlock();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _blockEyebrow('Catálogo'),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < _products.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _ProductCard(_products[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final _DemoProduct p;
  const _ProductCard(this.p);

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [p.from, p.to],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoType.ui(11, weight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(clp(p.price),
                    style: MoType.display(12.5, weight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutBlock extends StatelessWidget {
  const _AboutBlock();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MoColors.creamSoft,
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 120,
            child: AspectRatio(
              aspectRatio: 4 / 5,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(MoR.md),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [MoColors.caramel, Color(0xFF6B4226)],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _blockEyebrow('Sobre mí'),
                const SizedBox(height: 4),
                Text('Hola, soy Vero.',
                    style: MoType.display(22, weight: FontWeight.w600)),
                const SizedBox(height: MoSp.x2),
                Text(
                  'Empecé haciendo tortas para los cumpleaños del edificio en '
                  '2022. Hoy hago entre 8 y 12 pedidos a la semana...',
                  style: MoType.ui(12.5).copyWith(color: MoColors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewsBlock extends StatelessWidget {
  const _ReviewsBlock();

  @override
  Widget build(BuildContext context) {
    final reviews = _reviews.take(3).toList();
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _blockEyebrow('Reseñas'),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < reviews.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _ReviewCard(reviews[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final _DemoReview r;
  const _ReviewCard(this.r);

  @override
  Widget build(BuildContext context) {
    final excerpt =
        r.text.length > 70 ? '${r.text.substring(0, 70)}...' : r.text;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('★' * r.stars,
              style: MoType.ui(11).copyWith(color: MoColors.starGold)),
          const SizedBox(height: 6),
          Text('"$excerpt"',
              style: MoType.display(11.5, weight: FontWeight.w400)),
          const SizedBox(height: MoSp.x2),
          Text('${r.name} · ${r.when}',
              style: MoType.ui(10).copyWith(color: MoColors.inkMuted)),
        ],
      ),
    );
  }
}

class _FaqBlock extends StatelessWidget {
  const _FaqBlock();

  @override
  Widget build(BuildContext context) {
    final faqs = _faqs.take(3).toList();
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _blockEyebrow('Preguntas'),
          const SizedBox(height: 12),
          for (var i = 0; i < faqs.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: i > 0
                    ? const Border(
                        top: BorderSide(color: MoColors.borderSoft))
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(faqs[i].q,
                        style: MoType.ui(12.5, weight: FontWeight.w600)),
                  ),
                  Text('+',
                      style: MoType.ui(12.5)
                          .copyWith(color: MoColors.inkMuted)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CtaBlock extends StatelessWidget {
  const _CtaBlock();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: MoColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: MoType.display(24, weight: FontWeight.w500)
                  .copyWith(color: MoColors.white),
              children: [
                const TextSpan(text: '¿'),
                TextSpan(
                    text: 'Pedimos algo dulce',
                    style: MoType.display(24, weight: FontWeight.w500).copyWith(
                        color: MoColors.white, fontStyle: FontStyle.italic)),
                const TextSpan(text: '?'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _PreviewPill('Empezar pedido', fill: MoColors.wa),
        ],
      ),
    );
  }
}

class _TextBlock extends StatelessWidget {
  const _TextBlock();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MoColors.cream,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _blockEyebrow('Texto libre'),
          const SizedBox(height: MoSp.x2),
          Text(
            'Escribe aquí lo que quieras contarle a tus vecinos: una promo, '
            'una nota sobre el fin de semana, lo que sea.',
            style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderBlock extends StatelessWidget {
  final String type;
  const _PlaceholderBlock({required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: MoColors.creamSoft,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Bloque "$type"',
              style: MoType.display(16, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Vista previa próximamente',
              style: MoType.ui(11.5).copyWith(color: MoColors.inkMuted)),
        ],
      ),
    );
  }
}

/// Non-interactive pill used inside preview blocks (Agregar / Empezar pedido).
class _PreviewPill extends StatelessWidget {
  final String label;
  final Color fill;
  const _PreviewPill(this.label, {required this.fill});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(MoR.pill),
      ),
      child: Text(label,
          style: MoType.ui(11.5, weight: FontWeight.w700)
              .copyWith(color: MoColors.white)),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// RIGHT PANE — inspector
// ════════════════════════════════════════════════════════════════════════

class _InspectorPane extends StatelessWidget {
  final _Module? module;
  final VoidCallback? onDuplicate;
  final VoidCallback? onToggleMobile;
  final VoidCallback? onRemove;

  const _InspectorPane({
    required this.module,
    required this.onDuplicate,
    required this.onToggleMobile,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: MoColors.white,
        border: Border(left: BorderSide(color: MoColors.border)),
      ),
      child: module == null
          ? _emptyState()
          : _InspectorBody(
              key: ValueKey(module!.id),
              module: module!,
              onDuplicate: onDuplicate,
              onToggleMobile: onToggleMobile,
              onRemove: onRemove,
            ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MoSp.x6),
        child: Text(
          'Selecciona un bloque del lienzo para editar sus ajustes, o agrega '
          'uno desde la biblioteca.',
          textAlign: TextAlign.center,
          style: MoType.ui(12.5).copyWith(color: MoColors.inkMuted),
        ),
      ),
    );
  }
}

class _InspectorBody extends StatefulWidget {
  final _Module module;
  final VoidCallback? onDuplicate;
  final VoidCallback? onToggleMobile;
  final VoidCallback? onRemove;

  const _InspectorBody({
    super.key,
    required this.module,
    required this.onDuplicate,
    required this.onToggleMobile,
    required this.onRemove,
  });

  @override
  State<_InspectorBody> createState() => _InspectorBodyState();
}

class _InspectorBodyState extends State<_InspectorBody> {
  late _InspectorConfig _cfg;

  @override
  void initState() {
    super.initState();
    _cfg = _configFor(widget.module);
  }

  @override
  Widget build(BuildContext context) {
    final def = _blockDefFor(widget.module.type);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: MoColors.creamSoft,
                borderRadius: BorderRadius.circular(MoR.sm),
              ),
              child: Text(def?.icon ?? '?',
                  style: MoType.display(12, weight: FontWeight.w700)
                      .copyWith(color: MoColors.caramelDark)),
            ),
            const SizedBox(width: MoSp.x2),
            const DskEyebrow('Ajustes del bloque', color: MoColors.inkMuted),
          ],
        ),
        const SizedBox(height: 6),
        Text(_cfg.title, style: MoType.display(20, weight: FontWeight.w600)),
        const SizedBox(height: MoSp.x4),
        for (var i = 0; i < _cfg.fields.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _FieldWidget(
            field: _cfg.fields[i],
            onToggle: (v) => setState(() => _cfg.fields[i].boolValue = v),
          ),
        ],
        const SizedBox(height: 22),
        const Divider(height: 1, color: MoColors.borderSoft),
        const SizedBox(height: MoSp.x4),
        _InspectorAction('Duplicar bloque', onTap: widget.onDuplicate),
        const SizedBox(height: MoSp.x2),
        _InspectorAction(
          widget.module.visibleMobile ? 'Ocultar en mobile' : 'Mostrar en mobile',
          onTap: widget.onToggleMobile,
        ),
        const SizedBox(height: MoSp.x2),
        _InspectorAction('Eliminar bloque',
            onTap: widget.onRemove, danger: true),
      ],
    );
  }
}

class _InspectorAction extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool danger;
  const _InspectorAction(this.label, {required this.onTap, this.danger = false});

  @override
  Widget build(BuildContext context) {
    final fg = danger ? MoColors.dangerInk : MoColors.inkSoft;
    final borderColor =
        danger ? const Color(0xFFF0D9D5) : MoColors.border;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(MoR.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(MoR.md),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(MoR.md),
          ),
          child: Text(label,
              style: MoType.ui(12, weight: FontWeight.w500)
                  .copyWith(color: fg)),
        ),
      ),
    );
  }
}

// ─── Inspector field rendering ─────────────────────────────────────────────

class _FieldWidget extends StatelessWidget {
  final _Field field;
  final ValueChanged<bool> onToggle;
  const _FieldWidget({required this.field, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    if (field.type == _FieldType.toggle) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(field.label,
                style: MoType.ui(12).copyWith(color: MoColors.ink)),
          ),
          const SizedBox(width: MoSp.x2),
          _MiniSwitch(value: field.boolValue, onChanged: onToggle),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(field.label,
            style: MoType.ui(11, weight: FontWeight.w600)
                .copyWith(color: MoColors.inkSoft)),
        const SizedBox(height: 6),
        switch (field.type) {
          _FieldType.text => _textInput(field.value, lines: 1),
          _FieldType.textarea => _textInput(field.value, lines: 3),
          _FieldType.image => _imageField(field.value),
          _FieldType.color => _colorField(field.value),
          _FieldType.select => _selectField(field.value),
          _FieldType.toggle => const SizedBox.shrink(),
        },
      ],
    );
  }

  Widget _textInput(String value, {required int lines}) {
    return TextField(
      controller: TextEditingController(text: value),
      maxLines: lines,
      style: MoType.ui(12).copyWith(color: MoColors.ink),
      cursorColor: MoColors.caramel,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: MoColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.sm),
          borderSide: const BorderSide(color: MoColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.sm),
          borderSide: const BorderSide(color: MoColors.caramel),
        ),
      ),
    );
  }

  Widget _imageField(String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MoColors.creamSoft,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MoR.sm),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [MoColors.caramel, Color(0xFF6B4226)],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoType.ui(11).copyWith(color: MoColors.ink)),
                Text('Cambiar foto',
                    style:
                        MoType.ui(10).copyWith(color: MoColors.inkMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _colorField(String hex) {
    final color = _parseHex(hex);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: MoSp.x2),
          Text(hex, style: MoType.mono(11.5).copyWith(color: MoColors.ink)),
        ],
      ),
    );
  }

  Widget _selectField(String value) {
    // TODO(design): a real dropdown menu; here a styled, static select row.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: MoColors.white,
        border: Border.all(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MoType.ui(12).copyWith(color: MoColors.ink)),
          ),
          Text('▾', style: MoType.ui(12).copyWith(color: MoColors.inkMuted)),
        ],
      ),
    );
  }
}

class _MiniSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _MiniSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 36,
        height: 20,
        decoration: BoxDecoration(
          color: value ? MoColors.caramel : MoColors.border,
          borderRadius: BorderRadius.circular(MoR.pill),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 150),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 16,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: const BoxDecoration(
              color: MoColors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// MODELS + DEMO DATA  (mirrors tokens-extended.jsx / store-editor.jsx)
// ════════════════════════════════════════════════════════════════════════

/// A composed module on the canvas. Mutable: order lives in the list, the
/// `visibleMobile` flag flips from the inspector.
class _Module {
  final String id;
  final String type;
  final String title;
  bool visibleMobile;
  _Module({
    required this.id,
    required this.type,
    required this.title,
    this.visibleMobile = true,
  });
}

/// A block type available in the library.
class _BlockDef {
  final String type;
  final String label;
  final String icon;
  final String desc;
  const _BlockDef(this.type, this.label, this.icon, this.desc);
}

const _blockLibrary = <_BlockDef>[
  _BlockDef('hero', 'Hero', '◐', 'Portada con foto + título'),
  _BlockDef('stories', 'Highlights', '○○○', 'Círculos con momentos'),
  _BlockDef('featured', 'Destacado', '★', 'Producto del momento'),
  _BlockDef('products', 'Catálogo', '▦', 'Grid de productos'),
  _BlockDef('products-list', 'Lista', '☰', 'Lista compacta'),
  _BlockDef('about', 'Sobre mí', '◑', 'Foto + bio'),
  _BlockDef('reviews', 'Reseñas', '★★', 'Testimonios'),
  _BlockDef('faq', 'Preguntas', '?', 'FAQ acordeón'),
  _BlockDef('cta', 'CTA', '→', 'Botón grande WhatsApp'),
  _BlockDef('gallery', 'Galería', '▣', 'Fotos en mosaico'),
  _BlockDef('instagram', 'Instagram', '◉', 'Últimos posts'),
  _BlockDef('map', 'Mapa', '◈', 'Dónde encontrarme'),
  _BlockDef('text', 'Texto libre', 'T', 'Bloque de copy'),
  _BlockDef('schedule', 'Horarios', '◷', 'Cuándo entrego'),
];

_BlockDef? _blockDefFor(String type) {
  for (final b in _blockLibrary) {
    if (b.type == type) return b;
  }
  return null;
}

List<_Module> _defaultModules() => [
      _Module(id: 'm1', type: 'hero', title: 'Hero'),
      _Module(id: 'm2', type: 'stories', title: 'Highlights'),
      _Module(id: 'm3', type: 'featured', title: 'Esta semana'),
      _Module(id: 'm4', type: 'products', title: 'Catálogo'),
      _Module(id: 'm5', type: 'about', title: 'Sobre Vero'),
      _Module(id: 'm6', type: 'reviews', title: 'Reseñas'),
      _Module(id: 'm7', type: 'faq', title: 'Preguntas'),
      _Module(id: 'm8', type: 'cta', title: 'CTA WhatsApp'),
    ];

// ─── Preview demo content ───────────────────────────────────────────────

class _DemoStory {
  final String label;
  final Color from;
  final Color to;
  const _DemoStory(this.label, this.from, this.to);
}

const _stories = <_DemoStory>[
  _DemoStory('Pedidos\nde la semana', Color(0xFFC08A4F), Color(0xFF7A5520)),
  _DemoStory('Behind\nthe scenes', Color(0xFF9A6E3F), Color(0xFF3E2615)),
  _DemoStory('Cumple\nde Tomás', Color(0xFFE89BAE), Color(0xFFA93B5E)),
  _DemoStory('Mi cocina', Color(0xFFD8B57A), Color(0xFF6F4A1B)),
  _DemoStory('Vegano', Color(0xFFA8C77E), Color(0xFF3E5524)),
];

class _DemoProduct {
  final String name;
  final int price;
  final Color from;
  final Color to;
  const _DemoProduct(this.name, this.price, this.from, this.to);
}

const _products = <_DemoProduct>[
  _DemoProduct('Tres leches', 18000, Color(0xFF8B5A35), Color(0xFF5C3A20)),
  _DemoProduct('Cheesecake', 22000, Color(0xFFE89BAE), Color(0xFFA93B5E)),
  _DemoProduct('Pan de plátano', 8500, Color(0xFFD8B57A), Color(0xFF6F4A1B)),
  _DemoProduct('Trufas ×12', 14000, Color(0xFF4A2716), Color(0xFF1F0F08)),
];

class _DemoReview {
  final String name;
  final int stars;
  final String text;
  final String when;
  const _DemoReview(this.name, this.stars, this.text, this.when);
}

const _reviews = <_DemoReview>[
  _DemoReview('Camila', 5,
      'La torta de tres leches de Vero es ABSURDA. Mi marido pidió que la próxima sea de cumpleaños.',
      'hace 3 días'),
  _DemoReview('Antonia', 4,
      'Excelente. La nota personalizada en el empaque es un detalle que no esperaba.',
      'hace 2 semanas'),
  _DemoReview('Diego', 5,
      'Red velvet espectacular. La crema de queso justa, ni muy dulce ni muy salada.',
      'hace 3 semanas'),
];

class _DemoFaq {
  final String q;
  const _DemoFaq(this.q);
}

const _faqs = <_DemoFaq>[
  _DemoFaq('¿Cuánto antes tengo que pedir?'),
  _DemoFaq('¿Hacen entrega fuera del edificio?'),
  _DemoFaq('¿Aceptan cambios en el sabor?'),
];

// ─── Inspector config ───────────────────────────────────────────────────

enum _FieldType { text, textarea, image, color, select, toggle }

class _Field {
  final _FieldType type;
  final String label;
  final String value;
  bool boolValue;
  _Field(this.type, this.label, {this.value = '', this.boolValue = false});
}

class _InspectorConfig {
  final String title;
  final List<_Field> fields;
  const _InspectorConfig(this.title, this.fields);
}

/// Per-type inspector field sets — ported from `SettingsPanel.cfgs` in the
/// source. Types without an explicit config fall back to a generic set.
_InspectorConfig _configFor(_Module module) {
  switch (module.type) {
    case 'hero':
      return _InspectorConfig('Hero', [
        _Field(_FieldType.image, 'Imagen de fondo', value: 'cocina-de-vero.jpg'),
        _Field(_FieldType.text, 'Eyebrow', value: 'Tienda № 47'),
        _Field(_FieldType.text, 'Título', value: 'Las tortas de Vero'),
        _Field(_FieldType.textarea, 'Subtítulo',
            value:
                'Tortas y postres caseros hechos en el edificio Los Cuentos. Pedidos con 48h.'),
        _Field(_FieldType.color, 'Color del overlay', value: '#F5E1C8'),
        _Field(_FieldType.select, 'Tamaño', value: 'Grande'),
        _Field(_FieldType.toggle, 'Mostrar tagline de myoning',
            boolValue: true),
      ]);
    case 'featured':
      return _InspectorConfig('Esta semana', [
        _Field(_FieldType.select, 'Producto destacado',
            value: 'Tres leches de chocolate'),
        _Field(_FieldType.text, 'Eyebrow', value: 'Esta semana'),
        _Field(_FieldType.toggle, 'Mostrar stock restante', boolValue: true),
        _Field(_FieldType.select, 'Layout', value: 'Imagen derecha'),
        _Field(_FieldType.toggle, 'Botón "Agregar al pedido"', boolValue: true),
      ]);
    case 'products':
    case 'products-list':
      return _InspectorConfig('Catálogo', [
        _Field(_FieldType.select, 'Columnas (desktop)', value: '3'),
        _Field(_FieldType.select, 'Mostrar', value: 'Todos los productos'),
        _Field(_FieldType.toggle, 'Mostrar filtros', boolValue: false),
        _Field(_FieldType.toggle, 'Mostrar agotados', boolValue: true),
        _Field(_FieldType.toggle, 'Quick add en hover', boolValue: true),
        _Field(_FieldType.select, 'Forma de la imagen', value: 'Cuadrada'),
      ]);
    case 'about':
      return _InspectorConfig('Sobre mí', [
        _Field(_FieldType.image, 'Foto', value: 'vero-cocina.jpg'),
        _Field(_FieldType.text, 'Saludo', value: 'Hola, soy Vero.'),
        _Field(_FieldType.textarea, 'Biografía',
            value:
                'Empecé haciendo tortas para los cumpleaños del edificio en 2022. Hoy hago entre 8 y 12 pedidos a la semana...'),
        _Field(_FieldType.toggle, 'Mostrar horarios', boolValue: true),
        _Field(_FieldType.toggle, 'Mostrar estadísticas (148 pedidos, 4.9★)',
            boolValue: true),
      ]);
    case 'reviews':
      return _InspectorConfig('Reseñas', [
        _Field(_FieldType.select, 'Cuántas mostrar', value: '3 más recientes'),
        _Field(_FieldType.toggle, 'Solo 5 estrellas', boolValue: false),
        _Field(_FieldType.toggle, 'Mostrar producto reseñado', boolValue: true),
      ]);
    default:
      // Generic fallback for stories/faq/cta/gallery/instagram/map/text/schedule.
      return _InspectorConfig(module.title, [
        _Field(_FieldType.text, 'Título', value: module.title),
        _Field(_FieldType.toggle, 'Mostrar en mobile',
            boolValue: module.visibleMobile),
      ]);
  }
}

/// Parse a `#RRGGBB` hex string into a [Color]; falls back to caramel.
Color _parseHex(String hex) {
  var h = hex.replaceAll('#', '').trim();
  if (h.length == 6) h = 'FF$h';
  final v = int.tryParse(h, radix: 16);
  return v == null ? MoColors.caramel : Color(v);
}
