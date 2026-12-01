import 'package:flutter_test/flutter_test.dart';
import 'package:storyclip/features/templates/domain/template.dart';

Map<String, dynamic> sampleTemplate() => {
  'id': 'birthday_01',
  'category': 'birthday',
  'title_fa': 'تولد شاد',
  'is_premium': true,
  'duration_sec': 8,
  'output_profiles': ['story_9x16', 'reel_9x16_safe'],
  'default_profile': 'story_9x16',
  'media_slots': [
    {
      'index': 0,
      'type': 'image',
      'time_start': 0.0,
      'time_end': 8.0,
      'kenburns': 'zoom_in',
    },
  ],
  'text_layers': [
    {
      'id': 'title',
      'default_fa': 'تولدت مبارک',
      'font': 'Lalezar',
      'size_pct': 0.08,
      'pos_pct': {'x': 0.5, 'y': 0.22},
      'align': 'center',
      'color': '#FFFFFF',
      'stroke': '#000000',
      'fade_in': 0.4,
      'fade_out': 0.4,
    },
  ],
  'transition': 'fade',
  'music': null,
  'watermark': 'bottom_right',
};

void main() {
  group('Template.fromJson', () {
    test('parses template fields, slots, text and profile metadata', () {
      final template = Template.fromJson(sampleTemplate());

      expect(template.id, 'birthday_01');
      expect(template.category, TemplateCategory.birthday);
      expect(template.titleFa, 'تولد شاد');
      expect(template.isPremium, isTrue);
      expect(template.durationSec, 8);
      expect(template.mediaSlots.single.timeEnd, 8);
      expect(template.textLayers.single.xPct, 0.5);
      expect(template.defaultProfile, OutputProfileId.story9x16);
      expect(template.outputProfiles.last.profile.safeBottomPx, 420);
    });

    test('rejects a default profile that is not allowed', () {
      final json = sampleTemplate()..['default_profile'] = 'square_1x1';

      expect(() => Template.fromJson(json), throwsFormatException);
    });

    test('rejects unknown categories and malformed time ranges', () {
      final badCategory = sampleTemplate()..['category'] = 'unknown';
      expect(() => Template.fromJson(badCategory), throwsFormatException);

      final badSlot = sampleTemplate();
      (badSlot['media_slots'] as List).single['time_end'] = 0;
      expect(() => Template.fromJson(badSlot), throwsFormatException);
    });
  });
}
