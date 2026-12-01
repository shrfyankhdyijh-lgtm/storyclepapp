import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/strings_fa.dart';
import '../../core/theme/app_theme.dart';
import '../../features/templates/domain/template.dart';
import '../editor/editor_screen.dart';
import '../../services/ads/ad_providers.dart';

class TemplateDetailScreen extends ConsumerStatefulWidget {
  const TemplateDetailScreen({required this.template, super.key});

  final Template template;

  @override
  ConsumerState<TemplateDetailScreen> createState() =>
      _TemplateDetailScreenState();
}

class _TemplateDetailScreenState extends ConsumerState<TemplateDetailScreen> {
  bool _busy = false;

  Future<void> _selectTemplate() async {
    setState(() => _busy = true);
    try {
      if (widget.template.isPremium) {
        final unlocked = await ref
            .read(adServiceProvider)
            .showRewarded(placement: 'template_unlock_${widget.template.id}');
        if (!mounted) return;
        if (!unlocked) {
          _showMessage(FaStrings.rewardedUnavailable);
          return;
        }
      }
      final editorResult = await Navigator.of(context)
          .push<Map<String, dynamic>>(
            MaterialPageRoute(
              builder: (_) => EditorScreen(template: widget.template),
            ),
          );
      if (editorResult != null) _showMessage(FaStrings.editorBackFromDetail);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final template = widget.template;
    final ratios = template.outputProfiles
        .map((profile) => profile.profile)
        .map((profile) => '${profile.width}:${profile.height}')
        .join('، ');

    return Scaffold(
      appBar: AppBar(title: Text(template.titleFa)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: AspectRatio(
                        aspectRatio: 9 / 16,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0xFF34263F), Color(0xFF745C34)],
                            ),
                        ),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_circle_outline,
                                  size: 54,
                                  color: AppColors.gold,
                                ),
                                SizedBox(height: 10),
                                Text(FaStrings.previewPlaceholder),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    template.titleFa,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  _SpecRow(
                    label: 'مدت',
                    value: '${template.durationSec} ${FaStrings.seconds}',
                  ),
                  _SpecRow(
                    label: FaStrings.slotsNeeded,
                    value: '${template.mediaSlots.length}',
                  ),
                  _SpecRow(label: FaStrings.aspectRatios, value: ratios),
                  _SpecRow(
                    label: FaStrings.premium,
                    value: template.isPremium ? 'بله' : FaStrings.free,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _selectTemplate,
                  icon: _busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: const Text(FaStrings.selectTemplate),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.left,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
