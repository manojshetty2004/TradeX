import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/investment.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/animated_primary_button.dart';
import '../widgets/app_ui.dart';

class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key, this.investments = const [], this.onInvest});

  final List<Investment> investments;
  final VoidCallback? onInvest;

  Widget _empty() => AppPanel(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        const CircleAvatar(
          radius: 28,
          backgroundColor: appAccentTintColor,
          child: Icon(
            Icons.pie_chart_outline,
            size: 28,
            color: appAccentTextColor,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'No investments yet',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: appInkColor,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Generate a plan and tap Invest Now to see your allocation and holdings here.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.4, color: appMutedColor),
        ),
        const SizedBox(height: 20),
        AnimatedPrimaryButton(text: 'Create a Plan', onTap: onInvest),
      ],
    ),
  );

  Widget _allocation(num total) {
    final categories = investments.byCategory;
    String share(num amount) => '${(amount * 100 / total).round()}%';
    return AppPanel(
      child: Row(
        children: [
          Semantics(
            label:
                'Asset allocation: ${categories.map((item) => '${item.category} ${share(item.amount)}').join(', ')}',
            image: true,
            child: SizedBox(
              width: 96,
              height: 96,
              child: CustomPaint(
                painter: _PortfolioChart([
                  for (final item in categories)
                    (item.amount / total, categoryColor(item.category)),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (final item in categories)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          Icons.circle,
                          color: categoryColor(item.category),
                          size: 9,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.category,
                            style: const TextStyle(
                              fontSize: 13,
                              color: appInkColor,
                            ),
                          ),
                        ),
                        Text(
                          share(item.amount),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: appInkColor,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _holdings() {
    final holdings = investments.combinedHoldings;
    return AppPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (final (index, holding) in holdings.indexed) ...[
            if (index > 0) const Divider(height: 1, color: appBorderColor),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    color: categoryColor(holding.category),
                    size: 9,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          holding.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: appInkColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          holding.category,
                          style: const TextStyle(
                            fontSize: 12,
                            color: appMutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      alignment: Alignment.centerRight,
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatRupees(holding.amount),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: appInkColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = investments.total;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ScreenTitle(
                    'Portfolio',
                    'Your allocation and holdings',
                  ),
                  const SizedBox(height: 20),
                  AppHero(
                    label: 'INVESTED VALUE',
                    value: formatRupees(total),
                    note: total > 0
                        ? 'Demo amounts. Live prices are not connected, so gains and losses are not shown.'
                        : null,
                    stats: [
                      ('PLANS', '${investments.length}'),
                      ('HOLDINGS', '${investments.combinedHoldings.length}'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (total <= 0)
                    _empty()
                  else ...[
                    const SectionTitle('Asset allocation'),
                    const SizedBox(height: 12),
                    _allocation(total),
                    const SizedBox(height: 24),
                    const SectionTitle('Holdings'),
                    const SizedBox(height: 12),
                    _holdings(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PortfolioChart extends CustomPainter {
  const _PortfolioChart(this.segments);

  final List<(double, Color)> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(8);
    var start = -math.pi / 2;
    for (final segment in segments) {
      final sweep = math.pi * 2 * segment.$1;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = segment.$2
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PortfolioChart oldDelegate) =>
      oldDelegate.segments != segments;
}
