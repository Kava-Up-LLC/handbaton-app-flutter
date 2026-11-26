import 'package:flutter/material.dart';

import '../../../app.dart';
import '../../../app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/code_boxes.dart';
import '../../../core/widgets/labeled_field.dart';
import '../../../core/widgets/nav_bar.dart';
import '../../../core/widgets/role_tiles.dart';
import '../join_controller.dart';

/// Join a business (design/screens/04): six code boxes (auto-advance, paste works); once all six are in,
/// the business card; Your name, Your role (Staff), **Join Corner Café**. Asks for notifications once
/// after joining (HU-02).
class JoinView extends StatefulWidget {
  const JoinView({super.key, required this.services});

  final AppServices services;

  @override
  State<JoinView> createState() => _JoinViewState();
}

class _JoinViewState extends State<JoinView> {
  late final JoinController _c = JoinController(
    businesses: widget.services.businesses,
    session: widget.services.session,
    analytics: widget.services.analytics,
  );
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  final _name = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    _code.dispose();
    _codeFocus.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    FocusScope.of(context).unfocus();
    if (!await _c.join() || !mounted) return;
    await widget.services.askPushOnce();
    if (!mounted) return;
    await Navigator.of(
      context,
    ).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => HomeShell(services: widget.services)), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) => Column(
            children: [
              const NavBar(title: 'Join a business'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    if (_c.failure != null) ...[
                      AlertBanner(failure: _c.failure!, onRetry: _c.peekState == PeekState.found ? _join : _c.lookUp),
                      const SizedBox(height: 16),
                    ],
                    CodeBoxes(controller: _code, focusNode: _codeFocus, onChanged: _c.setCode),
                    const SizedBox(height: 12),
                    _PeekCard(controller: _c),
                    const SizedBox(height: 20),
                    LabeledField(
                      label: 'Your name',
                      controller: _name,
                      fieldKey: const Key('join_name_field'),
                      hint: 'Luis',
                      icon: Icons.person_rounded,
                      maxLength: 20,
                      textInputAction: TextInputAction.done,
                      onChanged: _c.setName,
                      onSubmitted: (_) => _join(),
                    ),
                    const SizedBox(height: 20),
                    RoleTiles(value: _c.role, onChanged: _c.setRole),
                  ],
                ),
              ),
              BottomAction(
                child: PrimaryButton(
                  label: _c.peek == null ? 'Join' : 'Join ${_c.peek!.name}',
                  busy: _c.busy,
                  onPressed: _c.canJoin ? _join : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Corner Café · Created by Marta · 5 people", "Looking…" or "No business with that code."
class _PeekCard extends StatelessWidget {
  const _PeekCard({required this.controller});

  final JoinController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    switch (c.peekState) {
      case PeekState.none:
        return const SizedBox(height: 64);
      case PeekState.looking:
        return const SizedBox(
          height: 64,
          child: Center(
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
            ),
          ),
        );
      case PeekState.notFound:
        return SizedBox(
          height: 64,
          child: Center(
            child: Text('No business with that code.', style: AppText.body.copyWith(color: AppColors.alert)),
          ),
        );
      case PeekState.found:
        final p = c.peek!;
        final people = '${p.members} ${p.members == 1 ? 'person' : 'people'}';
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.shadow,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.storefront_rounded, color: AppColors.primaryText, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      p.createdBy == null ? people : 'Created by ${p.createdBy} · $people',
                      style: AppText.small.copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }
}
