import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/shift.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/shift_baton.dart';
import 'create_view.dart';
import 'join_view.dart';

/// Start (design/screens/01): the tilted handoff card, "Pass the shift. Know it was read.",
/// **Create a business** / **Join with a code**.
class StartView extends StatelessWidget {
  const StartView({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 40),
                      const Center(child: _Illustration()),
                      const Spacer(),
                      const SizedBox(height: 32),
                      const Text('Pass the shift.\nKnow it was read.', style: AppText.display),
                      const SizedBox(height: 12),
                      Text(
                        'Leave your handoff notes. The next person confirms they got them, and your manager '
                        'sees any that nobody did.',
                        style: AppText.bodyMuted.copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 40),
                      PrimaryButton(
                        label: 'Create a business',
                        onPressed: () => Navigator.of(
                          context,
                        ).push(MaterialPageRoute<void>(builder: (_) => CreateView(services: services))),
                      ),
                      const SizedBox(height: 12),
                      OutlineButtonWide(
                        label: 'Join with a code',
                        onPressed: () => Navigator.of(
                          context,
                        ).push(MaterialPageRoute<void>(builder: (_) => JoinView(services: services))),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tilted white card with "● Night → ● Morning", two grey lines and a blue Received pill, between a
/// yellow sun and a purple moon.
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 310,
        height: 250,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 14,
              top: 28,
              child: Transform.rotate(
                angle: -0.06,
                child: Container(
                  width: 280,
                  height: 190,
                  padding: const EdgeInsets.fromLTRB(26, 28, 26, 20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [BoxShadow(color: Color(0x14161B26), offset: Offset(0, 10), blurRadius: 30)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ShiftBaton(from: Shift.night, to: Shift.morning, size: 17),
                      const SizedBox(height: 16),
                      _line(196),
                      const SizedBox(height: 10),
                      _line(150),
                      const Spacer(),
                      Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: const ShapeDecoration(color: AppColors.primary, shape: StadiumBorder()),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_rounded, color: AppColors.surface, size: 20),
                            const SizedBox(width: 8),
                            Text('Received', style: AppText.button.copyWith(fontSize: 16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(right: 0, top: 0, child: _Circle(size: 56, color: AppColors.morning)),
            const Positioned(left: 0, bottom: 4, child: _Circle(size: 40, color: AppColors.night)),
          ],
        ),
      ),
    );
  }

  static Widget _line(double w) => Container(
    width: w,
    height: 10,
    decoration: const ShapeDecoration(color: AppColors.primaryTint, shape: StadiumBorder()),
  );
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
