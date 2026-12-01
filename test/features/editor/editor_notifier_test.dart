import 'dart:ui' show TextAlign;

import 'package:flutter_test/flutter_test.dart';
import 'package:storyclip/features/editor/domain/editor_state.dart';
import 'package:storyclip/features/editor/state/editor_notifier.dart';
import 'package:storyclip/features/templates/domain/template.dart';

const _template = Template(
  id: 'editor_test',
  category: TemplateCategory.birthday,
  titleFa: 'قالب آزمایشی',
  isPremium: false,
  durationSec: 8,
  outputProfiles: [OutputProfileId.story9x16],
  defaultProfile: OutputProfileId.story9x16,
  mediaSlots: [
    MediaSlot(index: 0, type: 'image', timeStart: 0, timeEnd: 4),
    MediaSlot(index: 1, type: 'image', timeStart: 4, timeEnd: 8),
  ],
  textLayers: [
    TextLayer(
      id: 'title',
      defaultFa: 'سلام',
      font: 'Vazirmatn',
      sizePct: 0.08,
      xPct: 0.5,
      yPct: 0.25,
      align: TextAlign.center,
      color: '#FFFFFF',
      stroke: '#000000',
      fadeIn: 0.2,
      fadeOut: 0.2,
    ),
  ],
  transition: 'fade',
  music: null,
  watermark: null,
  thumbnailAsset: '',
  previewAsset: '',
);

void main() {
  group('EditorNotifier', () {
    late EditorNotifier notifier;

    setUp(() => notifier = EditorNotifier(_template));
    tearDown(() => notifier.dispose());

    test('tracks assigned slots and reports required media validation', () {
      expect(notifier.state.canContinue, isFalse);
      expect(notifier.state.missingMediaSlotIndices, [0, 1]);

      notifier.assignMedia(
        slotIndex: 0,
        path: '/media/first.jpg',
        kind: EditorMediaKind.image,
      );
      expect(notifier.state.missingMediaSlotIndices, [1]);

      notifier.assignMedia(
        slotIndex: 1,
        path: '/media/second.mp4',
        kind: EditorMediaKind.video,
      );
      expect(notifier.state.canContinue, isTrue);
      expect(notifier.state.mediaSlots[1]?.kind, EditorMediaKind.video);
    });

    test('slot updates are immutable and preserve crop offsets', () {
      final before = notifier.state;
      notifier.assignMedia(
        slotIndex: 0,
        path: '/media/photo.jpg',
        kind: EditorMediaKind.image,
      );
      notifier.setCropOffset(0, const CropOffset(x: 0.3, y: -0.2));

      expect(before.mediaSlots, isEmpty);
      expect(notifier.state.mediaSlots[0]?.cropOffset.x, 0.3);
      expect(notifier.state.mediaSlots[0]?.cropOffset.y, -0.2);
      expect(
        () => notifier.assignMedia(
          slotIndex: 9,
          path: '/media/other.jpg',
          kind: EditorMediaKind.image,
        ),
        throwsArgumentError,
      );
    });

    test('text editing updates content, font, color and bounded size', () {
      notifier.updateText('title', 'سلام دنیا');
      notifier.updateTextFont('title', 'Lalezar');
      notifier.updateTextColor('title', '#D4AF37');
      notifier.updateTextSize('title', 0.5);

      final value = notifier.state.textValues['title']!;
      expect(value.text, 'سلام دنیا');
      expect(value.fontFamily, 'Lalezar');
      expect(value.colorHex, '#D4AF37');
      expect(value.sizePct, EditorNotifier.maxTextSizePct);
      expect(() => notifier.updateText('missing', 'x'), throwsArgumentError);
      expect(
        () => notifier.updateTextColor('title', 'gold'),
        throwsArgumentError,
      );
    });

    test('serializes and restores the editor state for later rendering', () {
      notifier.assignMedia(
        slotIndex: 0,
        path: '/media/photo.jpg',
        kind: EditorMediaKind.image,
      );
      notifier.setCropOffset(0, const CropOffset(x: 0.25, y: -0.1));
      notifier.updateText('title', 'عنوان جدید');

      final restored = EditorState.fromJson(_template, notifier.state.toJson());
      expect(restored.templateId, _template.id);
      expect(restored.mediaSlots[0]?.path, '/media/photo.jpg');
      expect(restored.mediaSlots[0]?.cropOffset.x, 0.25);
      expect(restored.textValues['title']?.text, 'عنوان جدید');
      expect(restored.canContinue, isFalse);
    });
  });
}
