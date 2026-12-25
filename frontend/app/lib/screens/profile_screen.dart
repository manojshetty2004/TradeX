import '../widgets/screen_transition.dart';
import '../widgets/animated_primary_button.dart';
import 'package:material_ui/material_ui.dart';

import '../models/investment.dart';
import '../utils/format.dart';
import '../widgets/app_ui.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.investments = const []});

  final List<Investment> investments;

  static const _background = Color(0xFFF7F9FB);
  static const _surface = Colors.white;
  static const _border = Color(0xFFE5E7EB);
  static const _ink = Color(0xFF131C30);
  static const _muted = Color(0xFF657B98);
  static const _green = Color(0xFF00C853);

  void _showDetails(BuildContext context, String title, String message) {
    showModalBottomSheet<void>(
      elevation: 0,
      context: context,
      backgroundColor: _background,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, Color color, Color background) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
    ),
  );

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    String details, {
    Widget? trailing,
  }) => AnimatedButtonInteraction(
    child: InkWell(
      onTap: () => _showDetails(context, label, details),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 49),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 20, color: _muted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 12), trailing],
            ],
          ),
        ),
      ),
    ),
  );

  String _investmentDetails(Investment investment) => [
    '${formatRupees(investment.amount)} • ${investment.risk} • ${investment.tenure}',
    '${investment.strategy} strategy, ${investment.expectedReturn} illustrative p.a.',
    '',
    for (final holding in investment.holdings)
      '${holding.name}: ${holding.percentage}% (${formatRupees(holding.amount)})',
    '',
    'Demo only. No real money has been invested.',
  ].join('\n');

  Widget _investmentRow(BuildContext context, Investment investment) =>
      AnimatedButtonInteraction(
        child: InkWell(
          onTap: () => _showDetails(
            context,
            '${investment.strategy} plan',
            _investmentDetails(investment),
          ),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${investment.strategy} plan',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${investment.risk} · ${investment.tenure} · ${investment.holdings.length} holdings',
                        style: const TextStyle(fontSize: 12, color: _muted),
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
                      formatRupees(investment.amount),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20, color: _muted),
              ],
            ),
          ),
        ),
      );

  Widget _investmentPanel(BuildContext context) => Material(
    elevation: 0,
    color: _surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: _border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'My Investments',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                investments.isEmpty
                    ? 'No investments yet. Choose a plan in Invest to see it here.'
                    : 'Total ${formatRupees(investments.total)} · Demo only, cleared when you log out',
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
            ],
          ),
        ),
        for (final investment in investments) ...[
          const Divider(height: 1, thickness: 1, color: _border),
          _investmentRow(context, investment),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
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
                const ScreenTitle('Profile', 'Your account and investments'),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: _surface,
                    border: Border.all(color: _border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          shape: BoxShape.circle,
                          border: Border.all(color: _green),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'AS',
                          style: TextStyle(
                            fontSize: 18,
                            color: Color(0xFF00AF45),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alex Sharma',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'alex.sharma@terminal.com',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF485B77),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _investmentPanel(context),
                const SizedBox(height: 20),
                Material(
                  elevation: 0,
                  color: _surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: _border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _row(
                        context,
                        Icons.person_outline,
                        'Personal Information',
                        'Alex Sharma\nalex.sharma@terminal.com\n\nThis is a demo profile. Account editing is not connected yet.',
                      ),
                      const Divider(height: 1, thickness: 1, color: _border),
                      _row(
                        context,
                        Icons.speed_outlined,
                        'Risk Profile',
                        'Low Risk\n\nThis is the sample account risk profile. You can choose a strategy for each investment from Invest.',
                        trailing: _badge(
                          'Low Risk',
                          const Color(0xFF00AF45),
                          const Color(0xFFDCFCE7),
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: _border),
                      _row(
                        context,
                        Icons.account_balance_outlined,
                        'Linked Demat Account',
                        'The demo account displays an Active status. Live demat account linking is not connected yet.',
                        trailing: _badge(
                          'Active',
                          const Color(0xFF2563EB),
                          const Color(0xFFDBEAFE),
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: _border),
                      _row(
                        context,
                        Icons.lock_outline,
                        'Security Settings',
                        'Password and account security settings will be available when account services are connected.',
                      ),
                      const Divider(height: 1, thickness: 1, color: _border),
                      _row(
                        context,
                        Icons.notifications_none,
                        'Notifications',
                        'Notifications are shown as Enabled for this demo profile. Device notification preferences are not connected yet.',
                        trailing: const Text(
                          'Enabled',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF485B77),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedPrimaryButton.outlined(
                  text: 'Logout Account',
                  foregroundColor: const Color(0xFFFF2020),
                  onTap: () => Navigator.of(context).pushAndRemoveUntil(
                    SmoothPageRoute<void>(builder: (_) => const LoginScreen()),
                    (_) => false,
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
