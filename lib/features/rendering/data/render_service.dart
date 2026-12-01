import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../editor/domain/editor_state.dart';
import '../../templates/domain/template.dart';
import '../domain/render_command_builder.dart';

class RenderService {
  int? _sessionId;
  bool get isRendering => _sessionId != null;

  static Future<Directory?> cleanTemporaryFiles() async {
    try {
      final cache = await getTemporaryDirectory();
      final dir = Directory('${cache.path}/render_tmp');
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      await dir.create(recursive: true);
      return dir;
    } catch (_) {
      // Startup remains usable when temporary storage is unavailable.
      return null;
    }
  }

  Future<File> render({
    required Template template,
    required EditorState editor,
    required OutputProfile profile,
    String? musicPath,
    void Function(double progress)? onProgress,
  }) async {
    if (kIsWeb) {
      throw const RenderException('خروجی ویدیو در نسخه مرورگر فعال نیست.');
    }
    await _validateMedia(editor.mediaSlots, musicPath);
    final temp = await cleanTemporaryFiles();
    if (temp == null) throw const RenderException('فضای موقت در دسترس نیست.');
    final overlay = await _makeTextOverlay(
      template,
      editor.textValues,
      profile,
      temp,
    );
    final docs = await getApplicationDocumentsDirectory();
    final output =
        '${docs.path}/${template.id}_${profile.id.jsonId}_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final args = buildRenderCommand(
      template: template,
      media: editor.mediaSlots,
      text: editor.textValues,
      profile: profile,
      outputPath: output,
      musicPath: musicPath,
      overlayPngPath: overlay.path,
      timelineOrder: editor.timelineOrder,
      adjustments: editor.adjustments,
      audioTrack: editor.audioTrack,
    );
    final done = Completer<File>();
    try {
      final session = await FFmpegKit.executeWithArgumentsAsync(
        args,
        (session) async {
          _sessionId = null;
          final code = await session.getReturnCode();
          if (ReturnCode.isSuccess(code)) {
            done.complete(File(output));
          } else {
            final logs = await session.getAllLogsAsString() ?? '';
            if (ReturnCode.isCancel(code)) {
              done.completeError(const RenderException('رندر لغو شد.'));
            } else if (logs.toLowerCase().contains('no space left')) {
              done.completeError(
                const RenderException('فضای ذخیره‌سازی کافی نیست.'),
              );
            } else if (logs.toLowerCase().contains('permission')) {
              done.completeError(
                const RenderException('اجازهٔ دسترسی به رسانه داده نشد.'),
              );
            } else {
              done.completeError(
                RenderException(
                  'ساخت ویدیو ناموفق بود: ${_friendlyFailure(logs)}',
                ),
              );
            }
          }
        },
        null,
        (statistics) {
          final value = statistics.getTime() / (template.durationSec * 1000);
          onProgress?.call(value.clamp(0, 1).toDouble());
        },
      );
      _sessionId = session.getSessionId();
      return await done.future;
    } catch (e) {
      _sessionId = null;
      if (e is RenderException) rethrow;
      throw RenderException('آماده‌سازی رندر انجام نشد: $e');
    } finally {
      _sessionId = null;
      await temp.delete(recursive: true).catchError((_) => temp);
    }
  }

  Future<void> cancel() async {
    final id = _sessionId;
    if (id != null) await FFmpegKit.cancel(id);
  }

  Future<void> _validateMedia(
    Map<int, EditorMediaAssignment> media,
    String? musicPath,
  ) async {
    if (musicPath != null && !await File(musicPath).exists()) {
      throw const RenderException(
        'فایل موسیقی پیدا نشد یا اجازهٔ خواندن آن وجود ندارد.',
      );
    }
    for (final entry in media.entries) {
      final file = File(entry.value.path);
      try {
        if (!await file.exists()) {
          throw const RenderException(
            'فایل رسانه پیدا نشد یا اجازهٔ خواندن آن وجود ندارد.',
          );
        }
      } on RenderException {
        rethrow;
      } catch (_) {
        throw const RenderException('اجازهٔ دسترسی به فایل رسانه داده نشد.');
      }
      if (entry.value.kind == EditorMediaKind.video) {
        try {
          final session = await FFprobeKit.getMediaInformation(
            entry.value.path,
            10000,
          );
          final duration = double.tryParse(
            session.getMediaInformation()?.getDuration() ?? '',
          );
          if (duration == null || !duration.isFinite || duration <= 0) {
            throw const RenderException(
              'فایل ویدیو خراب یا پشتیبانی‌نشده است.',
            );
          }
          if (duration > 120) {
            throw const RenderException(
              'مدت ویدیو نباید بیشتر از ۱۲۰ ثانیه باشد.',
            );
          }
        } on RenderException {
          rethrow;
        } catch (_) {
          throw const RenderException(
            'بررسی ویدیو ناموفق بود؛ فایل را دوباره انتخاب کنید.',
          );
        }
      }
    }
  }

  Future<File> _makeTextOverlay(
    Template template,
    Map<String, EditorTextValue> values,
    OutputProfile profile,
    Directory directory,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final layer in template.textLayers) {
      final value = values[layer.id]!;
      final fontSize = value.sizePct * profile.height;
      final painter = TextPainter(
        text: TextSpan(
          text: value.text,
          style: TextStyle(
            fontFamily: value.fontFamily,
            fontSize: fontSize,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = fontSize * .07
              ..color = _color(layer.stroke),
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: layer.align,
        maxLines: 4,
      )..layout(maxWidth: profile.width * .9);
      final fillPainter = TextPainter(
        text: TextSpan(
          text: value.text,
          style: TextStyle(
            fontFamily: value.fontFamily,
            fontSize: fontSize,
            color: _color(value.colorHex),
            shadows: const [Shadow(blurRadius: 7, color: Colors.black87)],
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: layer.align,
        maxLines: 4,
      )..layout(maxWidth: profile.width * .9);
      final x = (layer.xPct * profile.width - painter.width / 2).clamp(
        0.0,
        profile.width - painter.width,
      );
      final y = (layer.yPct * profile.height - painter.height / 2).clamp(
        0.0,
        profile.height - painter.height,
      );
      painter.paint(canvas, Offset(x, y));
      fillPainter.paint(canvas, Offset(x, y));
    }
    final image = await recorder.endRecording().toImage(
      profile.width,
      profile.height,
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) {
      throw const RenderException('ساخت لایهٔ متن ناموفق بود.');
    }
    final file = File('${directory.path}/text_overlay.png');
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    image.dispose();
    return file;
  }
}

Color _color(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

String _friendlyFailure(String logs) {
  if (logs.toLowerCase().contains('invalid data') ||
      logs.toLowerCase().contains('decode')) {
    return 'فایل تصویر یا ویدیو خراب یا پشتیبانی‌نشده است.';
  }
  return 'فایل رسانه یا تنظیمات خروجی را بررسی کنید.';
}

class RenderException implements Exception {
  const RenderException(this.message);
  final String message;
  @override
  String toString() => message;
}
