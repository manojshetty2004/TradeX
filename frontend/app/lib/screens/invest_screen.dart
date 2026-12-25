import '../widgets/screen_transition.dart';
import '../widgets/animated_primary_button.dart';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/investment.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_ui.dart';

const _background = Color(0xFFF7F9FB);
const _ink = Color(0xFF131C30);
const _muted = Color(0xFF657B98);
const _border = Color(0xFFE5E7EB);
const _green = Color(0xFF1BC45B);
const _colors = [
  _green,
  Color(0xFF3B82F6),
  Color(0xFFF59E0B),
  Color(0xFF8B5CF6),
  Color(0xFFEF4444),
  Color(0xFF14B8A6),
  Color(0xFFEC4899),
  Color(0xFF6366F1),
  Color(0xFF84CC16),
  Color(0xFFF97316),
  Color(0xFF64748B),
];

class InvestScreen extends StatefulWidget {
  const InvestScreen({
    super.key,
    this.apiService,
    this.onInvest,
    this.onViewProfile,
  });

  final ApiService? apiService;
  final ValueChanged<Investment>? onInvest;
  final VoidCallback? onViewProfile;

  @override
  State<InvestScreen> createState() => InvestScreenState();
}

class InvestScreenState extends State<InvestScreen> {
  late final _api = widget.apiService ?? ApiService();
  final _amount = TextEditingController(text: '50,000');
  final _form = GlobalKey<FormState>();
  int _step = 0;
  bool _lowRisk = true;
  int _tenure = 1;
  Map<String, dynamic>? _recommendationData;
  bool _loading = false;
  bool _invested = false;
  static const _tenures = [
    '1 Year',
    '3 Years',
    '5 Years',
    '10 Years',
  ];
  static const _years = [1.0, 3.0, 5.0, 10.0];
  String get _risk => _lowRisk ? 'Low Risk' : 'Medium / High Risk';
  double get _value => double.tryParse(_amount.text.replaceAll(',', '')) ?? 0;

  bool handleBack() {
    if (_step == 0) return false;
    setState(() => _step--);
    return true;
  }

  @override
  void dispose() {
    if (widget.apiService == null) _api.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _generatePlan() async {
    if (_loading || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final data = await _api.getRecommendation(
        riskType: _lowRisk ? 'Low' : 'MediumHigh',
        investmentAmount: _value,
        investmentTenure: _years[_tenure].toInt(),
      );
      if (!mounted) return;
      setState(() {
        _recommendationData = data;
        _invested = false;
        _step = 2;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Adds the plan to the profile once, however often the button is tapped.
  void _invest() {
    if (!_invested) {
      final data = _recommendationData!;
      widget.onInvest?.call(
        Investment(
          amount: _value,
          risk: _risk,
          tenure: _tenures[_tenure],
          strategy: data['risk_analysis']['strategy'].toString(),
          expectedReturn: data['expected_return'].toString(),
          holdings: [
            for (final item in data['portfolio_allocation'] as List<dynamic>)
              (
                name: (item['instrument'] ?? item['stock']).toString(),
                category:
                    (item['category'] ??
                            (item['stock'] != null ? 'Stock' : 'Other'))
                        .toString(),
                percentage: (item['allocation_percentage'] as num).toInt(),
                amount: item['allocation_amount'] as num,
              ),
          ],
        ),
      );
      _invested = true;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        elevation: 0,
        title: const Text('Added to your profile'),
        content: Text(
          '${formatRupees(_value)} • $_risk • ${_tenures[_tenure]}\n\nThis is a demo. No real money has been invested, and this is removed when you log out.',
        ),
        actions: [
          AnimatedButtonInteraction(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ),
          AnimatedButtonInteraction(
            child: TextButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onViewProfile?.call();
              },
              child: const Text('View Profile'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _text(
    String text, {
    double size = 14,
    Color color = _ink,
    bool bold = false,
  }) => Text(
    text,
    style: TextStyle(
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    ),
  );

  Widget _button(String title, VoidCallback onPressed, {bool primary = true}) =>
      primary
      ? AnimatedPrimaryButton(text: title, onTap: onPressed)
      : AnimatedPrimaryButton.outlined(text: title, onTap: onPressed);

  Widget _panel(
    Widget child, {
    Color color = Colors.white,
    double padding = 18,
  }) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: _border),
      boxShadow: const [],
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );

  Widget _riskCard(bool low) {
    final selected = _lowRisk == low;
    final accent = low ? _green : const Color(0xFFF59E0B);
    final points = low
        ? [
            ('Mutual Funds & ETFs', 'Fund types matched to your tenure'),
            ('Debt Funds', 'A larger cushion for shorter plans'),
            ('Lower Risk', 'Smaller swings, though values can still fall'),
          ]
        : [
            ('Stocks', 'A spread of companies matched to your tenure'),
            ('ETFs & Cash', 'A cushion against market swings'),
            ('Higher Risk', 'More growth potential, with larger falls'),
          ];
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _text(
                      low ? 'Low Risk' : 'Medium / High Risk',
                      size: 18,
                      bold: true,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: low
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: _text(
                        low ? 'STEADIER' : 'GROWTH',
                        size: 10,
                        color: accent,
                        bold: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 18,
                backgroundColor: low
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEF3C7),
                child: Icon(
                  low ? Icons.verified_user_outlined : Icons.trending_up,
                  color: accent,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (final point in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7, right: 9),
                    child: Icon(Icons.circle, size: 6, color: accent),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: point.$1,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          TextSpan(text: ' - ${point.$2}'),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        color: Color(0xFF485B77),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          _button(
            low ? 'Select Low Risk' : 'Select Medium / High Risk',
            () => setState(() {
              _lowRisk = low;
              _step = 1;
            }),
            primary: selected,
          ),
        ],
      ),
      color: selected ? const Color(0xFFF0FDF4) : Colors.white,
    );
  }

  Widget _selection() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ScreenTitle('Invest', 'Choose Your Risk Level'),
      const SizedBox(height: 20),
      _riskCard(true),
      const SizedBox(height: 16),
      _riskCard(false),
    ],
  );

  Widget _details() => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _text('Risk Strategy:', color: const Color(0xFF485B77)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                border: Border.all(color: _green),
                borderRadius: BorderRadius.circular(20),
              ),
              child: _text(
                '$_risk Strategy',
                size: 12,
                color: appAccentTextColor,
                bold: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        _text('Investment Amount', bold: true),
        const SizedBox(height: 10),
        TextFormField(
          controller: _amount,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
            LengthLimitingTextInputFormatter(12),
          ],
          style: const TextStyle(fontSize: 18, color: _ink),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.currency_rupee, color: _ink, size: 21),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _green),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _green, width: 2),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          validator: (_) => _value < 500
              ? 'Enter an investment amount of at least ₹500'
              : null,
        ),
        const SizedBox(height: 10),
        _text(
          'Minimum initial investment amount is ₹500',
          size: 12,
          color: _muted,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final amount in const [10000, 50000, 100000, 500000])
              AnimatedButtonInteraction(
                child: ActionChip(
                  label: Text(formatRupees(amount)),
                  labelStyle: const TextStyle(fontSize: 12, color: _ink),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onPressed: () => setState(
                    () => _amount.text = formatRupees(amount).substring(1),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        _text('Investment Tenure', bold: true),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            _tenures.length,
            (index) => AnimatedButtonInteraction(
              child: ChoiceChip(
                elevation: 0,
                pressElevation: 0,
                label: Text(_tenures[index]),
                selected: _tenure == index,
                showCheckmark: false,
                onSelected: (_) => setState(() => _tenure = index),
                selectedColor: appAccentTintColor,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  fontSize: 13,
                  color: _tenure == index ? appAccentTextColor : _ink,
                  fontWeight: _tenure == index
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
                side: BorderSide(
                  color: _tenure == index ? primaryButtonColor : _border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        AnimatedPrimaryButton(
          text: _loading ? 'Generating Plan...' : 'Generate Plan',
          loading: _loading,
          onTap: _generatePlan,
        ),
      ],
    ),
  );

  /// One holding or stock idea, with optional share and amount on the right.
  Widget _holding({
    required String title,
    String subtitle = '',
    String reason = '',
    Color? color,
    int? weight,
    num? amount,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (color != null) ...[
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Icon(Icons.circle, size: 10, color: color),
        ),
        const SizedBox(width: 10),
      ],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _text(title, size: 13, bold: true),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 2),
              _text(subtitle, size: 11, color: const Color(0xFF485B77)),
            ],
            if (reason.isNotEmpty) ...[
              const SizedBox(height: 3),
              _text(reason, size: 11, color: _muted),
            ],
          ],
        ),
      ),
      if (weight != null && amount != null) ...[
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _text('$weight%', size: 13, bold: true),
            const SizedBox(height: 2),
            _text(formatRupees(amount), size: 11, color: _muted),
          ],
        ),
      ],
    ],
  );

  Widget _recommendation() {
    final data = _recommendationData!;
    final risk = data['risk_analysis'] as Map<String, dynamic>;
    final research = data['research_results'] as Map<String, dynamic>?;
    final positions = (data['portfolio_allocation'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    List<Map<String, dynamic>> stockList(String key) =>
        ((research?[key] as List<dynamic>?) ?? const [])
            .cast<Map<String, dynamic>>();
    String describe(Map<String, dynamic> stock) =>
        '${stock['name']} · ${stock['sector']}';
    final details = {
      for (final stock in stockList('stock_details')) stock['symbol']: stock,
    };
    final alternatives = stockList('alternatives');
    final portfolio = data['portfolio'] as Map<String, dynamic>?;
    final suggestions =
        ((portfolio?['suggestions'] as List<dynamic>?) ?? const []);
    final weights = positions.map((item) => (item['allocation_percentage'] as num).toInt()).toList();
    final expectedReturn = data['expected_return'].toString();
    final finalRecommendation = data['final_recommendation'].toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppHero(
          label: 'AMOUNT',
          value: formatRupees(_value),
          stats: [
            ('RISK LEVEL', _risk),
            ('TENURE', _tenures[_tenure]),
            ('EXP. RETURN P.A.', expectedReturn),
          ],
        ),
        const SizedBox(height: 26),
        const SectionTitle('Your plan'),
        const SizedBox(height: 16),
        _panel(
          Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final chart = SizedBox(
                    width: 130,
                    height: 130,
                    child: CustomPaint(
                      painter: _AllocationPainter(weights),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _text(
                              'AI MODEL',
                              size: 10,
                              color: _muted,
                              bold: true,
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 80,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: _text(
                                  risk['strategy'].toString(),
                                  size: 16,
                                  color: appAccentTextColor,
                                  bold: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                  final description = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _text('Why this mix', bold: true),
                      const SizedBox(height: 8),
                      _text(
                        [
                          risk['risk_summary'],
                          ?research?['summary'],
                          if (research != null)
                            'Market sentiment: ${research['market_sentiment'] ?? 'Not assessed'}',
                        ].join('\n'),
                        size: 12,
                        color: const Color(0xFF485B77),
                      ),
                    ],
                  );
                  return constraints.maxWidth < 290
                      ? Column(
                          children: [
                            chart,
                            const SizedBox(height: 16),
                            description,
                          ],
                        )
                      : Row(
                          children: [
                            chart,
                            const SizedBox(width: 20),
                            Expanded(child: description),
                          ],
                        );
                },
              ),
              const SizedBox(height: 20),
              for (final (i, item) in positions.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i == positions.length - 1 ? 0 : 16,
                  ),
                  child: _holding(
                    title: (item['instrument'] ?? item['stock']).toString(),
                    subtitle: details[item['stock']] != null
                        ? describe(details[item['stock']]!)
                        : (item['category'] ?? '').toString(),
                    reason:
                        (item['reason'] ??
                                details[item['stock']]?['reason'] ??
                                '')
                            .toString(),
                    color: _colors[i % _colors.length],
                    weight: weights[i],
                    amount: item['allocation_amount'] as num,
                  ),
                ),
            ],
          ),
          padding: 15,
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 24),
          const SectionTitle('Suggestions for you'),
          const SizedBox(height: 12),
          _panel(
            Column(
              children: [
                for (final (i, suggestion) in suggestions.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == suggestions.length - 1 ? 0 : 12,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_outline,
                          size: 18,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _text(suggestion.toString(), size: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            padding: 15,
          ),
        ],
        if (alternatives.isNotEmpty) ...[
          const SizedBox(height: 24),
          const SectionTitle('Other stocks to explore'),
          const SizedBox(height: 12),
          _panel(
            Column(
              children: [
                for (final (i, stock) in alternatives.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == alternatives.length - 1 ? 0 : 16,
                    ),
                    child: _holding(
                      title: stock['symbol'].toString(),
                      subtitle: describe(stock),
                      reason: (stock['reason'] ?? '').toString(),
                    ),
                  ),
              ],
            ),
            padding: 15,
          ),
        ],
        const SizedBox(height: 24),
        _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _text(
                'FINAL RECOMMENDATION',
                size: 11,
                color: appAccentTextColor,
                bold: true,
              ),
              const SizedBox(height: 6),
              _text(finalRecommendation, size: 13, bold: true),
            ],
          ),
          color: appAccentTintColor,
          padding: 16,
        ),
        const SizedBox(height: 12),
        _text(
          'Agent-generated allocation. Expected returns are illustrative, not guaranteed.',
          size: 11,
          color: _muted,
        ),
        const SizedBox(height: 20),
        _button('Invest Now', _invest),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: AnimatedScreenContent(
            step: _step,
            child: SingleChildScrollView(
              key: ValueKey(_step),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_step > 0) ...[
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                            border: Border.all(color: _border),
                          ),
                          child: AnimatedButtonInteraction(
                            child: IconButton(
                              tooltip: 'Back',
                              onPressed: () => setState(() => _step--),
                              icon: const Icon(Icons.chevron_left, color: _ink),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _text(
                            _step == 1
                                ? 'Investment Details'
                                : 'AI Recommendation',
                            size: 18,
                            bold: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                  ],
                  if (_step == 0)
                    _selection()
                  else if (_step == 1)
                    _details()
                  else
                    _recommendation(),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _AllocationPainter extends CustomPainter {
  const _AllocationPainter(this.weights);
  final List<int> weights;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
    var start = -math.pi / 2;
    for (var i = 0; i < weights.length; i++) {
      final sweep = 2 * math.pi * weights[i] / 100;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = _colors[i % _colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _AllocationPainter oldDelegate) =>
      oldDelegate.weights != weights;
}
