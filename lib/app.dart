import 'package:flutter/material.dart';

import 'app_services.dart';
import 'core/appambit/analytics.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/dark_snackbar.dart';
import 'core/widgets/floating_tab_bar.dart';
import 'features/handoffs/data/handoff.dart';
import 'features/handoffs/views/handoff_detail_view.dart';
import 'features/handoffs/views/handoffs_view.dart';
import 'features/handoffs/views/write_handoff_view.dart';
import 'features/items/views/open_items_view.dart';
import 'features/start/views/start_view.dart';

class App extends StatefulWidget {
  const App({super.key, required this.services});

  final AppServices services;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Tapping a notification opens that handoff (F3), also when the tap launched the app.
    widget.services.push.onOpened(_openFromPush);
  }

  void _openFromPush(Map<String, String> data) {
    final id = data['id'];
    if (data['open'] != 'handoff' || id == null || !widget.services.session.hasBusiness) return;
    final navigator = _navigator.currentState;
    if (navigator == null) {
      // A tap that launched the app arrives here from initState, before the navigator exists.
      WidgetsBinding.instance.addPostFrameCallback((_) => _openFromPush(data));
      return;
    }
    widget.services.analytics.track(Events.pushOpened, {'kind': data['kind'] ?? 'new_handoff'});
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => HandoffDetailView(services: widget.services, handoffId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    return MaterialApp(
      title: 'Handbaton',
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // The phone remembers its business (F1): straight back into it.
      home: services.session.hasBusiness ? HomeShell(services: services) : StartView(services: services),
    );
  }
}

/// Handoffs and Open items under the floating tab bar; the `+` opens Write a handoff.
/// Only the tab on screen is built, so only it refreshes every 5 seconds.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.services});

  final AppServices services;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _tab = ValueNotifier(AppTab.handoffs);

  /// Bumped when Write a handoff closes, so the tab on screen reads again right away.
  final _revision = ValueNotifier(0);

  @override
  void dispose() {
    _tab.dispose();
    _revision.dispose();
    super.dispose();
  }

  Future<void> _write() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final sent = await Navigator.of(
      context,
    ).push<Handoff>(MaterialPageRoute(builder: (_) => WriteHandoffView(services: widget.services)));
    if (sent == null || !mounted) return;
    _tab.value = AppTab.handoffs;
    _revision.value++;
    // The cloud counts who is in the business now; the header's list can be 30 s old.
    final n = sent.sentTo ?? widget.services.session.othersCount;
    showDarkSnackbar(
      context,
      bold: 'Sent to $n ${n == 1 ? 'person' : 'people'}.',
      rest: 'Waiting for ${sent.to.label}.',
      icon: Icons.notifications_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListenableBuilder(
        listenable: Listenable.merge([_tab, _revision]),
        builder: (context, _) => Stack(
          children: [
            Positioned.fill(
              child: switch (_tab.value) {
                AppTab.handoffs => HandoffsView(
                  key: ValueKey('handoffs-${_revision.value}'),
                  services: widget.services,
                  onWrite: _write,
                ),
                AppTab.items => OpenItemsView(key: ValueKey('items-${_revision.value}'), services: widget.services),
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingTabBar(
                current: _tab.value,
                onSelect: (t) {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  _tab.value = t;
                },
                onWrite: _write,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
