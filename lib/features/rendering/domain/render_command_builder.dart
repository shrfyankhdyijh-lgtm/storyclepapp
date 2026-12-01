import '../../editor/domain/editor_state.dart';
import '../../templates/domain/template.dart';

/// Builds FFmpeg arguments without shell quoting; paths remain individual args.
List<String> buildRenderCommand({
  required Template template,
  required Map<int, EditorMediaAssignment> media,
  required Map<String, EditorTextValue> text,
  required OutputProfile profile,
  required String outputPath,
  String? musicPath,
  String? overlayPngPath,
  List<int>? timelineOrder,
  EditorAdjustments adjustments = const EditorAdjustments(),
  EditorAudioTrack? audioTrack,
}) {
  if (!template.outputProfiles.contains(profile.id)) {
    throw ArgumentError('قالب از این نسبت تصویر پشتیبانی نمی‌کند.');
  }
  for (final slot in template.mediaSlots) {
    if (media[slot.index] == null || media[slot.index]!.path.trim().isEmpty) {
      throw ArgumentError('رسانهٔ جایگاه ${slot.index + 1} انتخاب نشده است.');
    }
  }
  final order = (timelineOrder ?? template.mediaSlots.map((e) => e.index).toList())
      .where(media.containsKey).toList();
  if (order.isEmpty) throw ArgumentError('هیچ رسانه‌ای برای خط زمان انتخاب نشده است.');
  final clipDuration = template.durationSec / order.length;
  final args = <String>['-y'];
  for (final index in order) {
    final assignment = media[index]!;
    if (assignment.kind == EditorMediaKind.image) {
      args.addAll([
        '-loop',
        '1',
        '-t',
        _n(clipDuration),
        '-i',
        assignment.path,
      ]);
    } else {
      args.addAll([
        '-stream_loop',
        '-1',
        '-t',
        _n(clipDuration),
        '-i',
        assignment.path,
      ]);
    }
  }
  final overlayIndex = order.length;
  if (overlayPngPath != null) {
    args.addAll([
      '-loop',
      '1',
      '-t',
      '${template.durationSec}',
      '-i',
      overlayPngPath,
    ]);
  }
  final selectedAudio = audioTrack?.path ?? musicPath;
  final musicIndex = overlayIndex + (overlayPngPath == null ? 0 : 1);
  if (selectedAudio != null) args.addAll(['-stream_loop', '-1', '-i', selectedAudio]);

  final filters = <String>[];
  for (var i = 0; i < order.length; i++) {
    final assignment = media[order[i]]!;
    final duration = clipDuration;
    final offsetX = assignment.cropOffset.x;
    final offsetY = assignment.cropOffset.y;
    final cropX = '(in_w-out_w)/2+${_n(offsetX)}*(in_w-out_w)/2';
    final cropY = '(in_h-out_h)/2+${_n(offsetY)}*(in_h-out_h)/2';
    final effects = [
      if (adjustments.sharpen > 0) 'unsharp=5:5:${_n(adjustments.sharpen)}:5:5:0',
      'eq=contrast=${_n(adjustments.contrast)}:brightness=${_n(adjustments.brightness)}:saturation=${_n(adjustments.saturation)}',
    ].join(',');
    filters.add(
      '[$i:v]scale=${profile.width}:${profile.height}:force_original_aspect_ratio=increase,crop=${profile.width}:${profile.height}:x=$cropX:y=$cropY,setsar=1,$effects,fps=30,trim=duration=${_n(duration)},setpts=PTS-STARTPTS,fade=t=in:st=0:d=0.25,fade=t=out:st=${_n((duration - 0.25).clamp(0.0, duration))}:d=0.25[v$i]',
    );
  }
  final concatInputs = List.generate(order.length, (i) => '[v$i]').join();
  filters.add(
    '$concatInputs concat=n=${order.length}:v=1:a=0[base]',
  );
  var video = 'base';
  if (overlayPngPath != null) {
    final fadeIn = template.textLayers.isEmpty
        ? 0.0
        : template.textLayers
              .map((layer) => layer.fadeIn)
              .reduce((a, b) => a > b ? a : b);
    final fadeOut = template.textLayers.isEmpty
        ? 0.0
        : template.textLayers
              .map((layer) => layer.fadeOut)
              .reduce((a, b) => a > b ? a : b);
    final alphaFades = [
      if (fadeIn > 0) 'fade=t=in:st=0:d=${_n(fadeIn)}:alpha=1',
      if (fadeOut > 0)
        'fade=t=out:st=${_n((template.durationSec - fadeOut).clamp(0.0, template.durationSec.toDouble()))}:d=${_n(fadeOut)}:alpha=1',
    ];
    final alphaFilter = alphaFades.isEmpty ? '' : ',${alphaFades.join(',')}';
    filters.add(
      '[$overlayIndex:v]scale=${profile.width}:${profile.height},format=rgba$alphaFilter[ovr]',
    );
    filters.add('[base][ovr]overlay=0:0:shortest=1[outv]');
    video = 'outv';
  }
  if (selectedAudio != null) {
    final start = audioTrack?.startSeconds ?? 0;
    final volume = audioTrack?.volume ?? .8;
    filters.add(
      '[$musicIndex:a]atrim=start=${_n(start)}:duration=${template.durationSec},asetpts=PTS-STARTPTS,volume=${_n(volume)}[aout]',
    );
  }
  args.addAll(['-filter_complex', filters.join(';'), '-map', '[$video]']);
  if (selectedAudio != null) args.addAll(['-map', '[aout]']);
  args.addAll([
    '-t',
    '${template.durationSec}',
    '-r',
    '30',
    '-c:v',
    'libopenh264',
    '-b:v',
    '5M',
  ]);
  if (selectedAudio != null) args.addAll(['-c:a', 'aac', '-b:a', '128k', '-shortest']);
  args.addAll(['-pix_fmt', 'yuv420p', '-movflags', '+faststart', outputPath]);
  return args;
}

String _n(double value) => value.toStringAsFixed(3);
