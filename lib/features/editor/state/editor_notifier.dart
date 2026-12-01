import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../templates/domain/template.dart';
import '../domain/editor_state.dart';

class EditorNotifier extends StateNotifier<EditorState> {
  EditorNotifier(Template template) : super(EditorState.initial(template));

  static const minTextSizePct = 0.03;
  static const maxTextSizePct = 0.14;

  void assignMedia({
    required int slotIndex,
    required String path,
    required EditorMediaKind kind,
  }) {
    _requireSlot(slotIndex);
    if (path.trim().isEmpty) {
      throw ArgumentError.value(path, 'path', 'Media path cannot be empty.');
    }
    final order = [...state.timelineOrder];
    if (!order.contains(slotIndex)) order.add(slotIndex);
    state = state.copyWith(
      mediaSlots: {
        ...state.mediaSlots,
        slotIndex: EditorMediaAssignment(path: path, kind: kind),
      },
      timelineOrder: order,
    );
  }

  int addTimelineMedia({required String path, required EditorMediaKind kind}) {
    if (path.trim().isEmpty) throw ArgumentError.value(path, 'path');
    final nextIndex = state.mediaSlots.keys.isEmpty
        ? 0
        : state.mediaSlots.keys.reduce((a, b) => a > b ? a : b) + 1;
    state = state.copyWith(
      mediaSlots: {...state.mediaSlots, nextIndex: EditorMediaAssignment(path: path, kind: kind)},
      timelineOrder: [...state.timelineOrder, nextIndex],
    );
    return nextIndex;
  }

  void reorderTimeline(int oldIndex, int newIndex) {
    final order = [...state.timelineOrder];
    if (oldIndex < 0 || oldIndex >= order.length) return;
    if (newIndex > oldIndex) newIndex--;
    if (newIndex < 0 || newIndex >= order.length) return;
    final item = order.removeAt(oldIndex)..toString();
    order.insert(newIndex, item);
    state = state.copyWith(timelineOrder: order);
  }

  void removeMedia(int slotIndex) {
    _requireSlot(slotIndex);
    final next = Map<int, EditorMediaAssignment>.from(state.mediaSlots)
      ..remove(slotIndex);
    state = state.copyWith(mediaSlots: next);
    state = state.copyWith(timelineOrder: state.timelineOrder.where((item) => item != slotIndex).toList());
  }

  void setCropOffset(int slotIndex, CropOffset offset) {
    _requireSlot(slotIndex);
    final current = state.mediaSlots[slotIndex];
    if (current == null) {
      throw StateError('Assign media before setting its crop offset.');
    }
    state = state.copyWith(
      mediaSlots: {
        ...state.mediaSlots,
        slotIndex: current.copyWith(cropOffset: offset),
      },
    );
  }

  void setTransform(int slotIndex, {double? scale, double? rotation}) {
    final current = state.mediaSlots[slotIndex];
    if (current == null) return;
    state = state.copyWith(mediaSlots: {
      ...state.mediaSlots,
      slotIndex: current.copyWith(
        scale: (scale ?? current.scale).clamp(.5, 4).toDouble(),
        rotation: rotation ?? current.rotation,
      ),
    });
  }

  void updateAdjustments(EditorAdjustments value) => state = state.copyWith(adjustments: value);
  void setAudioTrack(EditorAudioTrack? value) => state = state.copyWith(audioTrack: value);

  void updateText(String layerId, String text) =>
      _updateText(layerId, (value) => value.copyWith(text: text));

  void updateTextColor(String layerId, String colorHex) {
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(colorHex)) {
      throw ArgumentError.value(colorHex, 'colorHex', 'Expected #RRGGBB.');
    }
    _updateText(layerId, (value) => value.copyWith(colorHex: colorHex));
  }

  void updateTextFont(String layerId, String fontFamily) {
    if (fontFamily.trim().isEmpty) {
      throw ArgumentError.value(fontFamily, 'fontFamily');
    }
    _updateText(layerId, (value) => value.copyWith(fontFamily: fontFamily));
  }

  void updateTextSize(String layerId, double sizePct) {
    if (!sizePct.isFinite) throw ArgumentError.value(sizePct, 'sizePct');
    final clamped = sizePct.clamp(minTextSizePct, maxTextSizePct).toDouble();
    _updateText(layerId, (value) => value.copyWith(sizePct: clamped));
  }

  void _updateText(
    String layerId,
    EditorTextValue Function(EditorTextValue value) update,
  ) {
    final current = state.textValues[layerId];
    if (current == null) {
      throw ArgumentError.value(layerId, 'layerId', 'Unknown text layer.');
    }
    state = state.copyWith(
      textValues: {...state.textValues, layerId: update(current)},
    );
  }

  void _requireSlot(int slotIndex) {
    if (!state.template.mediaSlots.any((slot) => slot.index == slotIndex)) {
      throw ArgumentError.value(slotIndex, 'slotIndex', 'Unknown media slot.');
    }
  }
}
