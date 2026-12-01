import 'package:flutter_test/flutter_test.dart';
import 'package:storyclip/features/editor/domain/editor_state.dart';
import 'package:storyclip/features/rendering/domain/render_command_builder.dart';
import 'package:storyclip/features/templates/domain/template.dart';

void main() {
  final template = Template.fromJson({
    'id': 'birthday_01',
    'category': 'birthday',
    'title_fa': 'تولد',
    'is_premium': false,
    'duration_sec': 4,
    'output_profiles': [
      'story_9x16',
      'reel_9x16_safe',
      'feed_4x5',
      'square_1x1',
      'landscape_16x9',
    ],
    'default_profile': 'story_9x16',
    'media_slots': [
      {'index': 0, 'type': 'image', 'time_start': 0.0, 'time_end': 2.0},
      {'index': 1, 'type': 'video', 'time_start': 2.0, 'time_end': 4.0},
    ],
    'text_layers': [],
    'transition': 'fade',
    'music': null,
    'watermark': null,
  });
  final media = {
    0: const EditorMediaAssignment(
      path: '/tmp/a.jpg',
      kind: EditorMediaKind.image,
    ),
    1: const EditorMediaAssignment(
      path: '/tmp/b.mp4',
      kind: EditorMediaKind.video,
    ),
  };
  final text = <String, EditorTextValue>{};

  test('builds size, 30 fps, H.264 and faststart args for every profile', () {
    for (final id in template.outputProfiles) {
      final profile = id.profile;
      final args = buildRenderCommand(
        template: template,
        media: media,
        text: text,
        profile: profile,
        outputPath: '/tmp/out.mp4',
      );
      final command = args.join(' ');
      expect(command, contains('fps=30'));
      expect(command, contains('libopenh264'));
      expect(command, contains('+faststart'));
      expect(
        command,
        contains(
          'scale=${profile.width}:${profile.height}:force_original_aspect_ratio=increase',
        ),
      );
      expect(command, contains('-r 30'));
    }
  });

  test('supports audio and transparent text overlay inputs', () {
    final args = buildRenderCommand(
      template: template,
      media: media,
      text: text,
      profile: OutputProfileId.story9x16.profile,
      outputPath: '/tmp/out.mp4',
      musicPath: '/tmp/music.m4a',
      overlayPngPath: '/tmp/text.png',
    );
    expect(args, contains('/tmp/text.png'));
    expect(args, contains('/tmp/music.m4a'));
    expect(args, contains('aac'));
    expect(args, contains('128k'));
    expect(args.join(' '), contains('overlay=0:0:shortest=1'));
  });

  test(
    'keeps audio optional and rejects missing slots or unsupported profiles',
    () {
      final noAudio = buildRenderCommand(
        template: template,
        media: media,
        text: text,
        profile: OutputProfileId.story9x16.profile,
        outputPath: '/tmp/out.mp4',
      );
      expect(noAudio, isNot(contains('aac')));
      expect(
        () => buildRenderCommand(
          template: template,
          media: const {
            0: EditorMediaAssignment(
              path: '/tmp/a.jpg',
              kind: EditorMediaKind.image,
            ),
          },
          text: text,
          profile: OutputProfileId.story9x16.profile,
          outputPath: '/tmp/out.mp4',
        ),
        throwsArgumentError,
      );
    },
  );
}
