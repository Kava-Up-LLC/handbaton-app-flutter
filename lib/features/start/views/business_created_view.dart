import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app.dart';
import '../../../app_services.dart';
import '../../../core/business_code.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/business_header.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/dark_snackbar.dart';
import '../../../core/widgets/nav_bar.dart';

/// Business created (design/screens/03): the big code with Copy / Share, me in the member list,
/// **Go to handoffs** — which asks for notifications once (HU-01).
class BusinessCreatedView extends StatelessWidget {
  const BusinessCreatedView({super.key, required this.services});

  final AppServices services;

  Future<void> _goToHandoffs(BuildContext context) async {
    await services.askPushOnce();
    if (!context.mounted) return;
    await Navigator.of(
      context,
    ).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => HomeShell(services: services)), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final session = services.session;
    final code = session.code;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            NavBar(title: 'New business', onBack: () => _goToHandoffs(context)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppColors.shadow,
                    ),
                    child: Column(
                      children: [
                        Text('Share this code with your team', style: AppText.bodyMuted.copyWith(fontSize: 15)),
                        const SizedBox(height: 10),
                        FittedBox(
                          child: Text(BusinessCode.format(code), key: const Key('business_code'), style: AppText.code),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PillButton(
                              label: 'Copy',
                              icon: Icons.content_copy_rounded,
                              background: AppColors.surface,
                              foreground: AppColors.ink,
                              outline: AppColors.line,
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: BusinessCode.format(code)));
                                showDarkSnackbar(context, bold: 'Code copied.', aboveTabBar: false);
                              },
                            ),
                            const SizedBox(width: 10),
                            PillButton(
                              label: 'Share',
                              icon: Icons.ios_share_rounded,
                              onPressed: () => services.share(
                                'Join ${session.name} on Handbaton with the code ${BusinessCode.format(code)}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppColors.shadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Avatar(name: session.myName, index: 0, size: 40),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(session.myName, style: AppText.body),
                                Text('${session.myRole.label} · you', style: AppText.small.copyWith(fontSize: 14)),
                              ],
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(color: AppColors.line, height: 1),
                        ),
                        Text(
                          'People who join with the code show up here. They pick Staff or Manager when they join.',
                          style: AppText.bodyMuted.copyWith(fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            BottomAction(
              child: PrimaryButton(label: 'Go to handoffs', onPressed: () => _goToHandoffs(context)),
            ),
          ],
        ),
      ),
    );
  }
}
