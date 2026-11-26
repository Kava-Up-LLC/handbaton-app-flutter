import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/labeled_field.dart';
import '../../../core/widgets/nav_bar.dart';
import '../../../core/widgets/role_tiles.dart';
import '../create_controller.dart';
import 'business_created_view.dart';

/// New business (design/screens/02): Business name, Your name, Your role (Manager), **Create business**.
class CreateView extends StatefulWidget {
  const CreateView({super.key, required this.services});

  final AppServices services;

  @override
  State<CreateView> createState() => _CreateViewState();
}

class _CreateViewState extends State<CreateView> {
  late final CreateController _c = CreateController(
    session: widget.services.session,
    analytics: widget.services.analytics,
  );
  final _business = TextEditingController();
  final _me = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    _business.dispose();
    _me.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    FocusScope.of(context).unfocus();
    if (!await _c.create() || !mounted) return;
    await Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (_) => BusinessCreatedView(services: widget.services)));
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
              const NavBar(title: 'New business'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    if (_c.failure != null) ...[
                      AlertBanner(failure: _c.failure!, onRetry: _c.canCreate ? _create : null),
                      const SizedBox(height: 16),
                    ],
                    LabeledField(
                      label: 'Business name',
                      controller: _business,
                      fieldKey: const Key('business_name_field'),
                      hint: 'Corner Café',
                      icon: Icons.storefront_rounded,
                      maxLength: 40,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      onChanged: _c.setBusinessName,
                    ),
                    const SizedBox(height: 20),
                    LabeledField(
                      label: 'Your name',
                      controller: _me,
                      fieldKey: const Key('my_name_field'),
                      hint: 'Marta',
                      icon: Icons.person_rounded,
                      maxLength: 20,
                      textInputAction: TextInputAction.done,
                      onChanged: _c.setMyName,
                      onSubmitted: (_) => _create(),
                    ),
                    const SizedBox(height: 20),
                    RoleTiles(value: _c.role, onChanged: _c.setRole),
                  ],
                ),
              ),
              BottomAction(
                child: PrimaryButton(label: 'Create business', busy: _c.busy, onPressed: _c.canCreate ? _create : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
