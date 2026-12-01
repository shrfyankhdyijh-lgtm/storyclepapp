import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/strings_fa.dart';
import '../../core/theme/app_theme.dart';
import '../../features/editor/domain/editor_state.dart';
import '../../features/editor/providers/editor_providers.dart';
import '../../features/templates/domain/template.dart';
import '../export/export_screen.dart';

enum _EditorTab { media, text }

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({required this.template, this.initialProfile, super.key});

  final Template template;
  final OutputProfileId? initialProfile;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  final ImagePicker _picker = ImagePicker();
  _EditorTab _tab = _EditorTab.media;
  int? _selectedSlot;

  @override
  void initState() {
    super.initState();
    if (widget.template.mediaSlots.isNotEmpty) {
      _selectedSlot = widget.template.mediaSlots.first.index;
    }
  }

  Future<void> _continue(EditorState state) async {
    if (!state.canContinue) {
      _showMessage(FaStrings.missingMedia);
      setState(() => _tab = _EditorTab.media);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ExportScreen(
          template: widget.template,
          editor: state,
          initialProfile: widget.initialProfile,
        ),
      ),
    );
  }

  Future<void> _pickMedia(int slotIndex) async {
    setState(() => _selectedSlot = slotIndex);
    final kind = await showModalBottomSheet<EditorMediaKind>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_outlined),
              title: const Text(FaStrings.choosePhoto),
              onTap: () => Navigator.pop(context, EditorMediaKind.image),
            ),
            ListTile(
              leading: const Icon(Icons.video_library_outlined),
              title: const Text(FaStrings.chooseVideo),
              onTap: () => Navigator.pop(context, EditorMediaKind.video),
            ),
          ],
        ),
      ),
    );
    if (!mounted || kind == null) return;

    final XFile? picked = switch (kind) {
      EditorMediaKind.image => await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 92,
      ),
      EditorMediaKind.video => await _picker.pickVideo(
        source: ImageSource.gallery,
      ),
    };
    if (!mounted || picked == null) return;

    ref
        .read(editorProvider(widget.template).notifier)
        .assignMedia(slotIndex: slotIndex, path: picked.path, kind: kind);
  }

  void _removeMedia(int slotIndex) {
    ref.read(editorProvider(widget.template).notifier).removeMedia(slotIndex);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(editorProvider(widget.template));
    final activeSlot =
        _selectedSlot ??
        (widget.template.mediaSlots.isEmpty
            ? null
            : widget.template.mediaSlots.first.index);
    final assignment = activeSlot == null
        ? null
        : editor.mediaSlots[activeSlot];

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(widget.template.titleFa, maxLines: 1),
        actions: [
          TextButton(
            onPressed: () => _continue(editor),
            child: const Text(FaStrings.editorContinue),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 6,
              child: _PreviewCanvas(
                template: widget.template,
                selectedSlot: activeSlot,
                assignment: assignment,
                textValues: editor.textValues,
                onTap: _cycleSlot,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SegmentedButton<_EditorTab>(
                segments: const [
                  ButtonSegment(
                    value: _EditorTab.media,
                    icon: Icon(Icons.photo_library_outlined),
                    label: Text(FaStrings.editorMediaTab),
                  ),
                  ButtonSegment(
                    value: _EditorTab.text,
                    icon: Icon(Icons.text_fields),
                    label: Text(FaStrings.editorTextTab),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (selection) =>
                    setState(() => _tab = selection.first),
              ),
            ),
            Expanded(
              flex: 5,
              child: _tab == _EditorTab.media
                  ? _MediaSlotsPanel(
                      template: widget.template,
                      assignments: editor.mediaSlots,
                      selectedSlot: activeSlot,
                      onPick: _pickMedia,
                      onRemove: _removeMedia,
                    )
                  : _TextLayersPanel(
                      template: widget.template,
                      values: editor.textValues,
                      onTextChanged: (id, value) => ref
                          .read(editorProvider(widget.template).notifier)
                          .updateText(id, value),
                      onColorChanged: (id, value) => ref
                          .read(editorProvider(widget.template).notifier)
                          .updateTextColor(id, value),
                      onFontChanged: (id, value) => ref
                          .read(editorProvider(widget.template).notifier)
                          .updateTextFont(id, value),
                      onSizeChanged: (id, value) => ref
                          .read(editorProvider(widget.template).notifier)
                          .updateTextSize(id, value),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _cycleSlot() {
    final slots = widget.template.mediaSlots;
    if (slots.isEmpty) return;
    final currentIndex = slots.indexWhere(
      (slot) => slot.index == _selectedSlot,
    );
    setState(
      () => _selectedSlot = slots[(currentIndex + 1) % slots.length].index,
    );
  }
}

class _PreviewCanvas extends StatelessWidget {
  const _PreviewCanvas({
    required this.template,
    required this.selectedSlot,
    required this.assignment,
    required this.textValues,
    required this.onTap,
  });

  final Template template;
  final int? selectedSlot;
  final EditorMediaAssignment? assignment;
  final Map<String, EditorTextValue> textValues;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final profile = template.defaultProfile.profile;
    return LayoutBuilder(
      builder: (context, constraints) {
        final frameHeight = constraints.maxHeight;
        final width = frameHeight * profile.aspectRatio;
        return Center(
          child: GestureDetector(
            onTap: onTap,
            child: AspectRatio(
              aspectRatio: profile.aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: LayoutBuilder(
                  builder: (context, frameConstraints) => Stack(
                    fit: StackFit.expand,
                    children: [
                      _MediaPreview(assignment: assignment),
                      for (final layer in template.textLayers)
                        _PreviewTextLayer(
                          layer: layer,
                          value: textValues[layer.id]!,
                          height: frameConstraints.maxHeight,
                        ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _PreviewSlotBadge(
                          slotIndex: selectedSlot,
                          width: width,
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        left: 8,
                        right: 8,
                        child: Text(
                          FaStrings.selectSlotHint,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            shadows: [
                              Shadow(blurRadius: 4, color: Colors.black),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MediaPreview extends StatelessWidget {
  const _MediaPreview({required this.assignment});
  final EditorMediaAssignment? assignment;

  @override
  Widget build(BuildContext context) {
    final current = assignment;
    if (current == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF302342), Color(0xFF765C38)],
          ),
        ),
        child: Center(
          child: Icon(
            Icons.add_photo_alternate_outlined,
            color: Colors.white70,
            size: 40,
          ),
        ),
      );
    }
    if (current.kind == EditorMediaKind.video) {
      return const ColoredBox(
        color: Color(0xFF242424),
        child: Center(
          child: Icon(
            Icons.play_circle_outline,
            color: AppColors.gold,
            size: 48,
          ),
        ),
      );
    }
    return Image.file(
      File(current.path),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: Color(0xFF242424),
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: AppColors.textSecondary,
            size: 40,
          ),
        ),
      ),
    );
  }
}

class _PreviewTextLayer extends StatelessWidget {
  const _PreviewTextLayer({
    required this.layer,
    required this.value,
    required this.height,
  });

  final TextLayer layer;
  final EditorTextValue value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fontSize = value.sizePct * height;
    return Positioned(
      top: layer.yPct * height,
      left: 8,
      right: 8,
      child: Transform.translate(
        offset: Offset(0, -fontSize * 0.5),
        child: Text(
          value.text,
          textDirection: TextDirection.rtl,
          textAlign: layer.align,
          style: TextStyle(
            color: _colorFromHex(value.colorHex),
            fontFamily: value.fontFamily,
            fontSize: fontSize,
            shadows: const [Shadow(blurRadius: 4, color: Colors.black87)],
          ),
        ),
      ),
    );
  }
}

class _PreviewSlotBadge extends StatelessWidget {
  const _PreviewSlotBadge({required this.slotIndex, required this.width});
  final int? slotIndex;
  final double width;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Text(
        slotIndex == null
            ? FaStrings.mediaSlot
            : '${FaStrings.mediaSlot} ${slotIndex! + 1}',
        style: TextStyle(color: Colors.white, fontSize: width < 130 ? 9 : 11),
      ),
    ),
  );
}

class _MediaSlotsPanel extends StatelessWidget {
  const _MediaSlotsPanel({
    required this.template,
    required this.assignments,
    required this.selectedSlot,
    required this.onPick,
    required this.onRemove,
  });

  final Template template;
  final Map<int, EditorMediaAssignment> assignments;
  final int? selectedSlot;
  final ValueChanged<int> onPick;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    itemCount: template.mediaSlots.length,
    itemBuilder: (context, index) {
      final slot = template.mediaSlots[index];
      final assignment = assignments[slot.index];
      return Card(
        color: slot.index == selectedSlot
            ? AppColors.surface.withValues(alpha: 0.9)
            : AppColors.surface,
        child: ListTile(
          onTap: () => onPick(slot.index),
          leading: _MediaThumbnail(assignment: assignment),
          title: Text('${FaStrings.mediaSlot} ${slot.index + 1}'),
          subtitle: Text(
            assignment == null
                ? FaStrings.noMediaSelected
                : assignment.kind == EditorMediaKind.video
                ? FaStrings.chooseVideo
                : FaStrings.choosePhoto,
          ),
          trailing: assignment == null
              ? const Icon(Icons.add_circle_outline, color: AppColors.gold)
              : IconButton(
                  tooltip: FaStrings.removeMedia,
                  onPressed: () => onRemove(slot.index),
                  icon: const Icon(Icons.close),
                ),
        ),
      );
    },
  );
}

class _MediaThumbnail extends StatelessWidget {
  const _MediaThumbnail({required this.assignment});
  final EditorMediaAssignment? assignment;

  @override
  Widget build(BuildContext context) {
    final media = assignment;
    final child = media == null
        ? const Icon(
            Icons.add_photo_alternate_outlined,
            color: AppColors.textSecondary,
          )
        : media.kind == EditorMediaKind.video
        ? const Icon(Icons.videocam_outlined, color: AppColors.gold)
        : Image.file(
            File(media.path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(
              Icons.broken_image_outlined,
              color: AppColors.textSecondary,
            ),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 52,
        height: 62,
        child: ColoredBox(
          color: const Color(0xFF252525),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _TextLayersPanel extends StatelessWidget {
  const _TextLayersPanel({
    required this.template,
    required this.values,
    required this.onTextChanged,
    required this.onColorChanged,
    required this.onFontChanged,
    required this.onSizeChanged,
  });

  final Template template;
  final Map<String, EditorTextValue> values;
  final void Function(String id, String value) onTextChanged;
  final void Function(String id, String value) onColorChanged;
  final void Function(String id, String value) onFontChanged;
  final void Function(String id, double value) onSizeChanged;

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    itemCount: template.textLayers.length,
    itemBuilder: (context, index) {
      final layer = template.textLayers[index];
      return _TextLayerControls(
        layer: layer,
        value: values[layer.id]!,
        onTextChanged: (value) => onTextChanged(layer.id, value),
        onColorChanged: (value) => onColorChanged(layer.id, value),
        onFontChanged: (value) => onFontChanged(layer.id, value),
        onSizeChanged: (value) => onSizeChanged(layer.id, value),
      );
    },
  );
}

class _TextLayerControls extends StatefulWidget {
  const _TextLayerControls({
    required this.layer,
    required this.value,
    required this.onTextChanged,
    required this.onColorChanged,
    required this.onFontChanged,
    required this.onSizeChanged,
  });

  final TextLayer layer;
  final EditorTextValue value;
  final ValueChanged<String> onTextChanged;
  final ValueChanged<String> onColorChanged;
  final ValueChanged<String> onFontChanged;
  final ValueChanged<double> onSizeChanged;

  @override
  State<_TextLayerControls> createState() => _TextLayerControlsState();
}

class _TextLayerControlsState extends State<_TextLayerControls> {
  static const _fonts = [
    'Vazirmatn',
    'Lalezar',
    'Shabnam',
    'IranNastaliq',
    'YekanBakh',
  ];
  static const _colors = [
    '#FFFFFF',
    '#D4AF37',
    '#FF6B6B',
    '#72D6B2',
    '#75B9FF',
  ];

  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value.text);
  }

  @override
  void didUpdateWidget(covariant _TextLayerControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.value.text) {
      _controller.value = TextEditingValue(
        text: widget.value.text,
        selection: TextSelection.collapsed(offset: widget.value.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.layer.id,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            onChanged: widget.onTextChanged,
            decoration: const InputDecoration(
              labelText: FaStrings.editText,
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('${FaStrings.font}  '),
              Expanded(
                child: DropdownButton<String>(
                  value: _fonts.contains(widget.value.fontFamily)
                      ? widget.value.fontFamily
                      : _fonts.first,
                  isExpanded: true,
                  items: [
                    for (final font in _fonts)
                      DropdownMenuItem(value: font, child: Text(font)),
                  ],
                  onChanged: (font) {
                    if (font != null) widget.onFontChanged(font);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(FaStrings.fontSize),
          Slider(
            value: widget.value.sizePct.clamp(EditorSize.min, EditorSize.max),
            min: EditorSize.min,
            max: EditorSize.max,
            onChanged: widget.onSizeChanged,
          ),
          Text(FaStrings.textColor),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            children: [
              for (final hex in _colors)
                IconButton(
                  tooltip: hex,
                  onPressed: () => widget.onColorChanged(hex),
                  icon: Icon(
                    widget.value.colorHex == hex
                        ? Icons.radio_button_checked
                        : Icons.circle,
                    color: _colorFromHex(hex),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

abstract final class EditorSize {
  static const min = 0.03;
  static const max = 0.14;
}

Color _colorFromHex(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
