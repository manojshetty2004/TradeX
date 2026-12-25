import 'package:material_ui/material_ui.dart';

import '../models/investment.dart';
import '../theme/app_theme.dart';

/// White card used for content on the pale app background.
class AppPanel extends StatelessWidget {
  const AppPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: appBorderColor),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}

/// Dark card for the main figure on a screen.
class AppHero extends StatelessWidget {
  const AppHero({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.stats = const [],
    this.child,
  });

  final String label;
  final String value;
  final String? note;
  final List<(String, String)> stats;
  final Widget? child;

  static const _soft = Color(0xFFB6C3D4);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: appInkColor,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 0.6,
            fontWeight: FontWeight.w600,
            color: _soft,
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 6),
          Text(note!, style: const TextStyle(fontSize: 12, color: _soft)),
        ],
        if (child != null) ...[const SizedBox(height: 16), child!],
        if (stats.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Divider(height: 1, color: Color(0xFF2C3A54)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, stat) in stats.indexed) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stat.$1,
                        style: const TextStyle(fontSize: 10, color: _soft),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stat.$2,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    ),
  );
}

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, this.subtitle, {super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: appInkColor,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(fontSize: 13, color: appMutedColor),
      ),
    ],
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: appInkColor,
    ),
  );
}

Color categoryColor(String category) => switch (category) {
  'Stock' => appAccentColor,
  'Mutual fund' => const Color(0xFF3B82F6),
  'ETF' => const Color(0xFFF59E0B),
  'Debt fund' => const Color(0xFF8B5CF6),
  _ => const Color(0xFF94A3B8),
};

/// Thin stacked bar showing how the invested amount is split.
class AllocationBar extends StatelessWidget {
  const AllocationBar(this.investments, {super.key});

  final List<Investment> investments;

  @override
  Widget build(BuildContext context) {
    final total = investments.total;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 8,
          child: Row(
            children: [
              for (final item in investments.byCategory)
                Expanded(
                  flex: (item.amount * 1000 / total).round().clamp(1, 1000),
                  child: ColoredBox(
                    color: categoryColor(item.category),
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
