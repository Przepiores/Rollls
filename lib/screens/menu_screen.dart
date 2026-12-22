import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/category_note.dart';
import '../widgets/common.dart';
import '../widgets/swirl.dart';

class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key});

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  String? _category;
  String? _expanded;

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final categories = ref.watch(categoriesProvider);
    // Kategoria mogła zniknąć z bazy, wtedy wracamy do pierwszej.
    final cat = categories.firstWhere((c) => c.id == _category, orElse: () => categories.first);
    final items = ref.watch(menuItemsProvider).where((i) => i.categoryId == cat.id).toList();

    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final c = categories[i];
                final selected = c.id == cat.id;
                return ChoiceChip(
                  label: Text(c.name.of(locale)),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: c.color,
                  backgroundColor: tint(context, c.color, light: 0.3, dark: 0.3),
                  labelStyle: Theme.of(context).chipTheme.labelStyle
                      ?.copyWith(color: selected ? ink : Theme.of(context).colorScheme.onSurface),
                  side: BorderSide(color: selected ? outlineInk(context) : c.color, width: 2),
                  onSelected: (_) => setState(() {
                    _category = c.id;
                    _expanded = null;
                  }),
                );
              },
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (cat.image != null) _CategoryBanner(category: cat, locale: locale),
                if (cat.note != null) CategoryNote(text: cat.note!.of(locale), color: cat.color),
                for (final entry in _grouped(items))
                  if (entry.$1 == null)
                    for (final item in entry.$2)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _MenuTile(
                          item: item,
                          color: cat.color,
                          locale: locale,
                          expanded: _expanded == item.id,
                          onTap: () => setState(() => _expanded = _expanded == item.id ? null : item.id),
                        ),
                      )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _GroupCard(title: entry.$1!.of(locale), items: entry.$2, color: cat.color, locale: locale),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Splits items into consecutive runs sharing the same group (null = standalone tiles).
List<(LocalizedText?, List<MenuItem>)> _grouped(List<MenuItem> items) {
  final out = <(LocalizedText?, List<MenuItem>)>[];
  for (final item in items) {
    if (out.isNotEmpty && out.last.$1?.pl == item.group?.pl) {
      out.last.$2.add(item);
    } else {
      out.add((item.group, [item]));
    }
  }
  return out;
}

class _CategoryBanner extends StatelessWidget {
  const _CategoryBanner({required this.category, required this.locale});
  final MenuCategory category;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Prawie kwadratowy kadr, żeby zdjęcie było dobrze widać.
      height: (MediaQuery.sizeOf(context).width * 0.8).clamp(200.0, 420.0),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: outlineInk(context), width: 2),
        boxShadow: stickerShadow(category.color, depth: 6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          BrandImage(category.image!, fit: BoxFit.cover, alignment: category.imageAlignment),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xB31C1030)],
                stops: [0.45, 1],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Text(
              category.name.of(locale),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.title, required this.items, required this.color, required this.locale});
  final String title;
  final List<MenuItem> items;
  final Color color;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BrandCard(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kolorowy pasek z nazwą grupy, np. „Oreo”.
          Container(
            decoration: BoxDecoration(
              color: tint(context, color, light: 0.4, dark: 0.4),
              border: Border(bottom: BorderSide(color: outlineInk(context), width: 1.5)),
            ),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Swirl(color: color, size: 22),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: text.titleMedium)),
              ],
            ),
          ),
          for (final (i, item) in items.indexed) ...[
            if (i > 0) Divider(height: 1, indent: 14, endIndent: 14, color: color.withValues(alpha: 0.35)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name.of(locale), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                        if (item.description != null) Text(item.description!.of(locale), style: text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  PricePill(item.priceLabel, color: color),
                ],
              ),
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.item,
    required this.color,
    required this.locale,
    required this.expanded,
    required this.onTap,
  });
  final MenuItem item;
  final Color color;
  final Locale locale;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BrandCard(
      color: color,
      onTap: onTap,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (item.image != null)
                    SizedBox.square(
                      dimension: 48,
                      child: ProductImage(item: item, color: color, radius: 24),
                    )
                  else
                    SwirlAvatar(color: color, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.badges.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Wrap(spacing: 6, children: [for (final b in item.badges) BadgeChip(b)]),
                          ),
                        Text(item.name.of(locale), style: text.titleMedium),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PricePill(item.priceLabel, color: color),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: Icon(Icons.expand_more_rounded, color: accentOn(context, color)),
                  ),
                ],
              ),
              if (expanded) ...[
                const SizedBox(height: 10),
                Divider(height: 1, color: color.withValues(alpha: 0.35)),
                const SizedBox(height: 8),
                if (item.description != null) Text(item.description!.of(locale), style: text.bodyMedium),
                for (final line in item.priceDetails(locale))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(line, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
