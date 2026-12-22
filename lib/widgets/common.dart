import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import 'checker.dart';
import 'swirl.dart';

/// Zdjęcie z zasobów aplikacji (`assets/...`) albo z internetu (https),
/// gdy właściciel wgra je przez panel sklepu.
class BrandImage extends StatelessWidget {
  const BrandImage(this.source, {super.key, this.fit, this.alignment = Alignment.center});
  final String source;
  final BoxFit? fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('https://')) {
      return Image.network(
        source,
        fit: fit,
        alignment: alignment,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0x22000000)),
      );
    }
    return Image.asset(source, fit: fit, alignment: alignment);
  }
}

class BadgeChip extends StatelessWidget {
  const BadgeChip(this.badge, {super.key});
  final MenuBadge badge;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (label, color) = switch (badge) {
      MenuBadge.isNew => (l.badgeNew, RollColors.lime),
      MenuBadge.bestseller => (l.badgeBestseller, RollColors.yellow),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
      child: Text(
        label,
        style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 11),
      ),
    );
  }
}

/// Zdjęcie produktu albo kolorowa spiralka, gdy zdjęcia jeszcze nie ma.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.item, required this.color, this.radius = 16});
  final MenuItem item;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: item.image != null
          ? BrandImage(item.image!, fit: BoxFit.cover)
          : ColoredBox(
              color: color.withValues(alpha: 0.18),
              child: LayoutBuilder(
                builder: (_, c) => Center(
                  child: Swirl(color: color, size: c.biggest.shortestSide * 0.55),
                ),
              ),
            ),
    );
  }
}

/// Tęczowy pasek w kolorach sześciu rolek z logo.
class RainbowStripe extends StatelessWidget {
  const RainbowStripe({super.key, this.height = 6});
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: const BoxDecoration(gradient: rainbow),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.color = RollColors.pink});
  final String text;
  final Widget? trailing;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 12, 10),
    child: Row(
      children: [
        Swirl(color: color, size: 22),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
        ?trailing,
      ],
    ),
  );
}

/// Ramka kart z treścią, ta sama na wszystkich ekranach (kolor rolki, 2 px, promień 20).
/// Zdjęcia (banery, promocje) mają grubszą ramkę 3 px z neonową poświatą i promień 24.
/// Nowe karty używają [BrandCard], który dodaje do tej ramki cień-naklejkę.
RoundedRectangleBorder outlinedCard(Color color) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(20),
  side: BorderSide(color: color, width: 2),
);

/// Jasne (białe) albo nocne tło karty, żeby treść odcinała się od lawendowego tła.
Color cardSurface(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? nightCard : paper;

/// Ciemniejszy (w trybie ciemnym jaśniejszy) odcień koloru rolki na ikonki i strzałki.
Color accentOn(BuildContext context, Color color) => Theme.of(context).brightness == Brightness.dark
    ? Color.lerp(color, Colors.white, 0.3)!
    : Color.lerp(color, ink, 0.35)!;

/// Szkicowy obrys jak w logo, ale delikatny: grafitowo-fioletowy, w trybie ciemnym jasna lawenda.
Color outlineInk(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFFB9A9CC) : const Color(0xFF7A6B8C);

/// Twardy cień przesunięty w prawo i w dół jak naklejka: pełny kolor rolki, bez rozmycia.
List<BoxShadow> stickerShadow(Color color, {double depth = 5}) => [
  BoxShadow(color: color, offset: Offset(depth * 0.8, depth)),
];

/// Karta w stylu naklejki: jasne wnętrze, grafitowy szkicowy obrys (1,5 px, promień 20)
/// i twardy cień w kolorze rolki. Wspólna dla menu, nowości, notatek i panelu.
class BrandCard extends StatelessWidget {
  const BrandCard({
    super.key,
    required this.color,
    required this.child,
    this.onTap,
    this.fill,
    this.padding = EdgeInsets.zero,
    this.depth = 5,
    this.radius = 20,
  });

  final Color color;
  final Widget child;
  final VoidCallback? onTap;

  /// Tło karty. Domyślnie białe (w trybie ciemnym nocny fiolet).
  final Color? fill;
  final EdgeInsetsGeometry padding;

  /// Wysokość cienia-naklejki w pikselach; 0 wyłącza cień.
  final double depth;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        color: fill ?? cardSurface(context),
        borderRadius: shape,
        border: Border.all(color: outlineInk(context), width: 1.5),
        boxShadow: depth > 0 ? stickerShadow(color, depth: depth) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          splashColor: color.withValues(alpha: 0.18),
          highlightColor: color.withValues(alpha: 0.08),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Cena w kolorowej pigułce, np. „20 zł”, wyrównana w kartach menu i nowości.
class PricePill extends StatelessWidget {
  const PricePill(this.label, {super.key, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tint(context, color, light: 0.55, dark: 0.5),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: outlineInk(context), width: 1.2),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
      ),
    );
  }
}

/// Okrągła ikonka pozycji: zdjęcie produktu albo spiralka w kolorze kategorii.
class SwirlAvatar extends StatelessWidget {
  const SwirlAvatar({super.key, required this.color, this.size = 44});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: tint(context, color, light: 0.3, dark: 0.35),
      border: Border.all(color: outlineInk(context), width: 1.5),
    ),
    alignment: Alignment.center,
    child: Swirl(color: color, size: size * 0.6),
  );
}

/// Pasek tytułu z kolorową spiralką i tęczowym paskiem pod spodem.
PreferredSizeWidget brandAppBar(BuildContext context, String title, {Color color = RollColors.pink}) => AppBar(
  title: Row(
    children: [
      Swirl(color: color, size: 26),
      const SizedBox(width: 10),
      Flexible(child: Text(title)),
    ],
  ),
  bottom: const PreferredSize(preferredSize: Size.fromHeight(4), child: RainbowStripe(height: 4)),
);

/// Wspólny nagłówek zakładek: szachownica, tytuł z kolorową spiralką i logo,
/// tęczowy pasek. Stoi nad treścią zakładek, więc przy przełączaniu nic nie skacze,
/// zmienia się tylko tytuł i kolor spiralki.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, required this.title, required this.color});
  final String title;
  final Color color;

  static const _duration = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CheckerBand(height: 12, cell: 12),
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: color),
                      duration: _duration,
                      builder: (_, c, _) => Swirl(color: c ?? color, size: 26),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: _duration,
                        // Stary tytuł znika, zanim pojawi się nowy, żeby się nie nakładały.
                        switchInCurve: const Interval(0.4, 1, curve: Curves.easeOut),
                        switchOutCurve: const Interval(0.6, 1, curve: Curves.easeIn),
                        layoutBuilder: (current, previous) =>
                            Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
                        child: Text(
                          title,
                          key: ValueKey(title),
                          style: theme.appBarTheme.titleTextStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      padding: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: neonGlow(color, blur: 8),
                      ),
                      child: Image.asset('assets/images/logo_emblem.png', semanticLabel: 'Ice Rolls'),
                    ),
                  ],
                ),
              ),
            ),
            const RainbowStripe(height: 4),
          ],
        ),
      ),
    );
  }
}
