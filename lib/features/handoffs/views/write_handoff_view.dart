import 'package:flutter/material.dart';

import '../../../app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/alert_banner.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/labeled_field.dart';
import '../../../core/widgets/nav_bar.dart';
import '../../../core/widgets/pending_row.dart';
import '../../../core/widgets/shift_picker.dart';
import '../data/handoff.dart';
import '../handoff_draft.dart';
import '../write_controller.dart';

/// New handoff (design/screens/06): From / To, Note, Pending (+ Add pending item), Incident,
/// **Send handoff**. Pops with the saved handoff.
class WriteHandoffView extends StatefulWidget {
  const WriteHandoffView({super.key, required this.services});

  final AppServices services;

  @override
  State<WriteHandoffView> createState() => _WriteHandoffViewState();
}

class _WriteHandoffViewState extends State<WriteHandoffView> {
  late final WriteController _c = WriteController(
    repository: widget.services.handoffs,
    store: widget.services.store,
    analytics: widget.services.analytics,
  );
  final _note = TextEditingController();
  final _items = <TextEditingController>[];
  final _itemFocus = <FocusNode>[];

  @override
  void dispose() {
    _c.dispose();
    _note.dispose();
    for (final c in _items) {
      c.dispose();
    }
    for (final f in _itemFocus) {
      f.dispose();
    }
    super.dispose();
  }

  void _addItem() {
    final i = _c.addItem();
    if (i == null) return;
    _items.add(TextEditingController());
    final focus = FocusNode();
    _itemFocus.add(focus);
    WidgetsBinding.instance.addPostFrameCallback((_) => focus.requestFocus());
  }

  void _removeItem(int i) {
    _c.removeItem(i);
    _items.removeAt(i).dispose();
    _itemFocus.removeAt(i).dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final Handoff? h = await _c.send();
    if (h != null && mounted) Navigator.of(context).pop(h);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            final d = _c.draft;
            return Column(
              children: [
                const NavBar(title: 'New handoff'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    children: [
                      if (_c.failure != null) ...[
                        AlertBanner(failure: _c.failure!, onRetry: _c.canSend ? _send : null),
                        const SizedBox(height: 16),
                      ],
                      ShiftPicker(label: 'From', value: d.from, onChanged: _c.setFrom),
                      const SizedBox(height: 14),
                      ShiftPicker(label: 'To', value: d.to, onChanged: _c.setTo),
                      if (!d.shiftsOk) ...[
                        const SizedBox(height: 8),
                        Text(
                          'From and To must be different shifts.',
                          style: AppText.small.copyWith(color: AppColors.alert),
                        ),
                      ],
                      const SizedBox(height: 16),
                      LabeledField(
                        label: 'Note',
                        controller: _note,
                        fieldKey: const Key('note_field'),
                        hint: 'What does the next shift need to know?',
                        maxLength: HandoffDraft.maxNote,
                        minLines: 3,
                        maxLines: 8,
                        capitalization: TextCapitalization.sentences,
                        onChanged: _c.setNote,
                      ),
                      const SizedBox(height: 14),
                      _PendingCard(
                        controllers: _items,
                        focusNodes: _itemFocus,
                        canAdd: d.canAddItem,
                        onChanged: _c.setItem,
                        onRemove: _removeItem,
                        onAdd: _addItem,
                      ),
                      const SizedBox(height: 12),
                      _IncidentSwitch(value: d.incident, onChanged: _c.setIncident),
                    ],
                  ),
                ),
                BottomAction(
                  child: PrimaryButton(
                    key: const Key('send_handoff'),
                    label: 'Send handoff',
                    busy: _c.busy,
                    onPressed: _c.canSend ? _send : null,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.controllers,
    required this.focusNodes,
    required this.canAdd,
    required this.onChanged,
    required this.onRemove,
    required this.onAdd,
  });

  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final bool canAdd;
  final void Function(int, String) onChanged;
  final void Function(int) onRemove;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pending', style: AppText.body.copyWith(fontSize: 15)),
          const SizedBox(height: 4),
          for (var i = 0; i < controllers.length; i++) ...[
            Row(
              children: [
                const PendingBox(done: false),
                const SizedBox(width: 14),
                Expanded(
                  child: TextField(
                    key: Key('item_field_$i'),
                    controller: controllers[i],
                    focusNode: focusNodes[i],
                    maxLength: HandoffDraft.maxItem,
                    style: AppText.note,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onChanged: (v) => onChanged(i, v),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      counterText: '',
                      hintText: 'Pending item',
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  onPressed: () => onRemove(i),
                  icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
                ),
              ],
            ),
            const Divider(height: 1, color: AppColors.line),
          ],
          TextButton(
            key: const Key('add_item'),
            onPressed: canAdd ? onAdd : null,
            style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: AppColors.primary),
            child: Text(
              canAdd ? '+ Add pending item' : 'Up to 10 pending items',
              style: AppText.body.copyWith(color: canAdd ? AppColors.primary : AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// White row: red tinted circle with the warning icon, "Incident" + "Something important happened",
/// the switch (on = `alert`). Tapping anywhere on the row flips it, not only the switch.
class _IncidentSwitch extends StatelessWidget {
  const _IncidentSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.shadow,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(color: AppColors.alertTint, shape: BoxShape.circle),
              child: const Icon(Icons.warning_amber_rounded, color: AppColors.alert, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Incident', style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
                  Text('Something important happened', style: AppText.small.copyWith(fontSize: 14)),
                ],
              ),
            ),
            Switch(key: const Key('incident_switch'), value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
