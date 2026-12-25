import '../widgets/animated_primary_button.dart';
import 'package:material_ui/material_ui.dart';

import '../models/investment.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onNavigate,
    this.investments = const [],
  });

  final List<Investment> investments;

  final ValueChanged<int>? onNavigate;

  static const _background = Color(0xFFF7F9FB);
  static const _border = Color(0xFFE5E7EB);
  static const _ink = Color(0xFF131C30);
  static const _muted = Color(0xFF657B98);

  static String get _greeting => switch (DateTime.now().hour) {
    < 12 => 'Good Morning,',
    < 17 => 'Good Afternoon,',
    _ => 'Good Evening,',
  };

  String get _riskLabel {
    final risks = investments.map((item) => item.risk).toSet();
    if (risks.isEmpty) return '—';
    return risks.length == 1 ? risks.single : 'Mixed';
  }

  void _comingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$feature is coming soon.')));
  }

  BoxDecoration _panel(double radius) => BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _border),
    borderRadius: BorderRadius.circular(radius),
    boxShadow: const [],
  );

  BoxDecoration _actionPanel() => BoxDecoration(
    color: Colors.white,
    border: Border.all(color: _border),
    borderRadius: BorderRadius.circular(16),
    boxShadow: const [],
  );

  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFDCFCE7),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Color(0xFF00A83E),
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _investment(
    BuildContext context, {
    required String title,
    required String provider,
    required String returns,
    bool aiChoice = false,
  }) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(15),
      decoration: _panel(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (aiChoice) _badge('AI CHOICE'),
              const Text(
                'Low Risk',
                style: TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          const SizedBox(height: 5),
          Text(provider, style: const TextStyle(fontSize: 12, color: _muted)),
          const SizedBox(height: 8),
          const Divider(color: _border, height: 12),
          const SizedBox(height: 4),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Exp. Returns',
                  style: TextStyle(fontSize: 11, color: _muted),
                ),
              ),
              Text(
                returns,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF00AD49),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRecommendations(BuildContext context) {
    showModalBottomSheet<void>(
      elevation: 0,
      context: context,
      backgroundColor: _background,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Recommended For You',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 20),
              _investment(
                context,
                title: 'Nifty 50 Index Fund',
                provider: 'UTI Mutual Fund',
                returns: '12.8%',
                aiChoice: true,
              ),
              const SizedBox(height: 12),
              _investment(
                context,
                title: 'Sovereign Gold Bond',
                provider: 'RBI Govt',
                returns: '—',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(
    BuildContext context,
    IconData icon,
    String label, {
    bool green = false,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: green
                ? BoxDecoration(
                    color: appAccentTintColor,
                    borderRadius: BorderRadius.circular(16),
                  )
                : _actionPanel(),
            child: AnimatedButtonInteraction(
              child: IconButton(
                tooltip: label,
                onPressed: () {
                  final tab = {
                    'Invest': 1,
                    'Portfolio': 2,
                    'AI Tips': 3,
                  }[label];
                  if (tab != null) {
                    onNavigate?.call(tab);
                  } else {
                    _comingSoon(context, label);
                  }
                },
                icon: Icon(icon, color: green ? appAccentTextColor : _ink, size: 25),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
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
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 20,
                        backgroundColor: appAccentTintColor,
                        child: Text(
                          'AS',
                          style: TextStyle(
                            fontSize: 14,
                            color: appAccentTextColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Alex Sharma',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: _actionPanel(),
                        child: AnimatedButtonInteraction(
                          child: IconButton(
                            tooltip: 'Notifications',
                            padding: EdgeInsets.zero,
                            onPressed: () => showModalBottomSheet<void>(
                              elevation: 0,
                              context: context,
                              showDragHandle: true,
                              builder: (_) => const SafeArea(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: Text(
                                      'You’re all caught up. No new notifications.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.notifications_none_rounded,
                              size: 24,
                              color: _ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppHero(
                    label: 'TOTAL PORTFOLIO VALUE',
                    value: formatRupees(investments.total),
                    note: investments.isEmpty
                        ? 'Create a plan to start your portfolio.'
                        : 'Demo amount invested this session',
                    stats: [
                      ('PLANS', '${investments.length}'),
                      ('HOLDINGS', '${investments.combinedHoldings.length}'),
                      ('RISK', _riskLabel),
                    ],
                    child: investments.isEmpty
                        ? null
                        : AllocationBar(investments),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _action(context, Icons.north_east, 'Invest', green: true),
                      _action(context, Icons.monitor_heart_outlined, 'Trade'),
                      _action(context, Icons.pie_chart_outline, 'Portfolio'),
                      _action(
                        context,
                        Icons.bolt_outlined,
                        'AI Tips',
                        green: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Recommended For You',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                      ),
                      AnimatedButtonInteraction(
                        child: TextButton(
                          onPressed: () => _showRecommendations(context),
                          style: TextButton.styleFrom(
                            foregroundColor: appAccentTextColor,
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(58, 40),
                          ),
                          child: const Text(
                            'View All',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _investment(
                          context,
                          title: 'Nifty 50 Index Fund',
                          provider: 'UTI Mutual Fund',
                          returns: '12.8%',
                          aiChoice: true,
                        ),
                        const SizedBox(width: 12),
                        _investment(
                          context,
                          title: 'Sovereign Gold Bond',
                          provider: 'RBI Govt',
                          returns: '—',
                        ),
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
