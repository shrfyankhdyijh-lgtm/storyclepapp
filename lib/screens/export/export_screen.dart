import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/editor/domain/editor_state.dart';
import '../../features/rendering/data/render_service.dart';
import '../../features/templates/domain/template.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({
    required this.template,
    required this.editor,
    this.initialProfile,
    super.key,
  });
  final Template template;
  final EditorState editor;
  final OutputProfileId? initialProfile;
  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  final _renderer = RenderService();
  late OutputProfileId _profileId;
  double _progress = 0;
  bool _busy = false;
  bool _saving = false;
  bool _sharing = false;
  bool _savedToGallery = false;
  String? _message;
  File? _result;

  @override
  void initState() {
    super.initState();
    final requested = widget.initialProfile;
    _profileId =
        requested != null && widget.template.outputProfiles.contains(requested)
        ? requested
        : widget.template.defaultProfile;
  }

  Future<void> _saveToGallery() async {
    final file = _result;
    if (file == null || _saving) return;
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await Gal.putVideo(file.path, album: 'StoryClip');
      if (mounted) {
        setState(() {
          _savedToGallery = true;
          _message = 'ویدیو در گالری و پوشه StoryClip ذخیره شد.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'ذخیره در گالری انجام نشد: $error');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _shareVideo() async {
    final file = _result;
    if (file == null || _sharing) return;
    setState(() {
      _sharing = true;
      _message = null;
    });
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'video/mp4')],
          text: 'ویدیوی ساخته‌شده با StoryClip',
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _message = 'اشتراک‌گذاری انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _render() async {
    setState(() {
      _busy = true;
      _progress = 0;
      _message = null;
      _result = null;
    });
    try {
      final file = await _renderer.render(
        template: widget.template,
        editor: widget.editor,
        profile: _profileId.profile,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      if (mounted) {
        setState(() {
          _result = file;
          _message = 'ویدیو با موفقیت ساخته شد.';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ids = widget.template.outputProfiles;
    return Scaffold(
      appBar: AppBar(title: const Text('خروجی ویدیو')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AspectRatio(
              aspectRatio: _profileId.profile.aspectRatio,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF29252C),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD4AF37)),
                ),
                child: const Center(
                  child: Icon(
                    Icons.movie_creation_outlined,
                    size: 52,
                    color: Color(0xFFD4AF37),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('اندازهٔ خروجی'),
            const SizedBox(height: 8),
            DropdownButtonFormField<OutputProfileId>(
              initialValue: _profileId,
              items: [
                for (final id in ids)
                  DropdownMenuItem(value: id, child: Text(_profileLabel(id))),
              ],
              onChanged: _busy
                  ? null
                  : (value) {
                      if (value != null) setState(() => _profileId = value);
                    },
            ),
            const SizedBox(height: 18),
            if (_busy) ...[
              LinearProgressIndicator(value: _progress == 0 ? null : _progress),
              const SizedBox(height: 8),
              Text(
                'در حال ساخت ویدیو… ${(_progress * 100).round()}٪',
                textAlign: TextAlign.center,
              ),
            ],
            if (_message != null)
              SelectableText(_message!, textDirection: TextDirection.rtl),
            if (_result != null)
              SelectableText(
                'ذخیره شد در:\n${_result!.path}',
                textDirection: TextDirection.ltr,
              ),
            if (_result != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving || _savedToGallery || kIsWeb
                          ? null
                          : _saveToGallery,
                      icon: _saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _savedToGallery
                                  ? Icons.check_circle_outline
                                  : Icons.save_alt,
                            ),
                      label: Text(
                        _saving
                            ? 'در حال ذخیره…'
                            : _savedToGallery
                            ? 'ذخیره شد'
                            : 'ذخیره در گالری',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _sharing || kIsWeb ? null : _shareVideo,
                      icon: _sharing
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.share_outlined),
                      label: Text(
                        _sharing ? 'در حال آماده‌سازی…' : 'اشتراک‌گذاری',
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (kIsWeb)
              const Text(
                'نسخهٔ مرورگر پیش‌نمایش تعاملی دارد؛ رندر ویدیو را در Android انجام دهید.',
                textDirection: TextDirection.rtl,
              ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy || kIsWeb ? null : _render,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.movie_filter_outlined),
              label: Text(_busy ? 'در حال خروجی…' : 'ساخت ویدیو'),
            ),
            if (_busy)
              TextButton(
                onPressed: _renderer.cancel,
                child: const Text('لغو رندر'),
              ),
          ],
        ),
      ),
    );
  }
}

String _profileLabel(OutputProfileId id) => switch (id) {
  OutputProfileId.story9x16 => 'استوری عمودی ۹:۱۶',
  OutputProfileId.reel9x16Safe => 'ریلز امن ۹:۱۶',
  OutputProfileId.feed4x5 => 'فید ۴:۵',
  OutputProfileId.square1x1 => 'مربع ۱:۱',
  OutputProfileId.landscape16x9 => 'افقی ۱۶:۹',
};
