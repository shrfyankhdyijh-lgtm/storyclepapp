import 'dart:ui' show TextAlign;

enum TemplateCategory {
  birthday,
  romantic,
  religious,
  motivational,
  business,
  mood,
  occasions;

  static TemplateCategory parse(Object? value) {
    return TemplateCategory.values.firstWhere(
      (category) => category.name == value,
      orElse: () => throw FormatException('Unknown template category: $value'),
    );
  }
}

enum OutputProfileId {
  story9x16,
  reel9x16Safe,
  feed4x5,
  square1x1,
  landscape16x9;

  static OutputProfileId parse(String value) => switch (value) {
    'story_9x16' => story9x16,
    'reel_9x16_safe' => reel9x16Safe,
    'feed_4x5' => feed4x5,
    'square_1x1' => square1x1,
    'landscape_16x9' => landscape16x9,
    _ => throw FormatException('Unknown output profile: $value'),
  };

  String get jsonId => switch (this) {
    story9x16 => 'story_9x16',
    reel9x16Safe => 'reel_9x16_safe',
    feed4x5 => 'feed_4x5',
    square1x1 => 'square_1x1',
    landscape16x9 => 'landscape_16x9',
  };

  OutputProfile get profile => switch (this) {
    story9x16 => OutputProfile(this, 1080, 1920),
    reel9x16Safe => OutputProfile(
      this,
      1080,
      1920,
      safeTopPx: 250,
      safeBottomPx: 420,
    ),
    feed4x5 => OutputProfile(this, 1080, 1350),
    square1x1 => OutputProfile(this, 1080, 1080),
    landscape16x9 => OutputProfile(this, 1920, 1080),
  };
}

class OutputProfile {
  const OutputProfile(
    this.id,
    this.width,
    this.height, {
    this.safeTopPx = 0,
    this.safeBottomPx = 0,
  });

  final OutputProfileId id;
  final int width;
  final int height;
  final int safeTopPx;
  final int safeBottomPx;

  double get aspectRatio => width / height;

  factory OutputProfile.fromId(String value) =>
      OutputProfileId.parse(value).profile;
}

class MediaSlot {
  const MediaSlot({
    required this.index,
    required this.type,
    required this.timeStart,
    required this.timeEnd,
    this.kenburns,
  });

  final int index;
  final String type;
  final double timeStart;
  final double timeEnd;
  final String? kenburns;

  factory MediaSlot.fromJson(Map<String, dynamic> json) {
    final slot = MediaSlot(
      index: _required<int>(json, 'index'),
      type: _required<String>(json, 'type'),
      timeStart: _number(json, 'time_start'),
      timeEnd: _number(json, 'time_end'),
      kenburns: json['kenburns'] as String?,
    );
    if (slot.timeStart < 0 || slot.timeEnd <= slot.timeStart) {
      throw const FormatException('Media slot time range is invalid.');
    }
    return slot;
  }
}

class TextLayer {
  const TextLayer({
    required this.id,
    required this.defaultFa,
    required this.font,
    required this.sizePct,
    required this.xPct,
    required this.yPct,
    required this.align,
    required this.color,
    required this.stroke,
    required this.fadeIn,
    required this.fadeOut,
  });

  final String id;
  final String defaultFa;
  final String font;
  final double sizePct;
  final double xPct;
  final double yPct;
  final TextAlign align;
  final String color;
  final String stroke;
  final double fadeIn;
  final double fadeOut;

  factory TextLayer.fromJson(Map<String, dynamic> json) {
    final position = json['pos_pct'];
    if (position is! Map<String, dynamic>) {
      throw const FormatException('Text layer pos_pct must be an object.');
    }
    final alignment = switch (json['align']) {
      'left' => TextAlign.left,
      'right' => TextAlign.right,
      'center' => TextAlign.center,
      _ => throw FormatException('Unknown text alignment: ${json['align']}'),
    };
    return TextLayer(
      id: _required<String>(json, 'id'),
      defaultFa: _required<String>(json, 'default_fa'),
      font: _required<String>(json, 'font'),
      sizePct: _number(json, 'size_pct'),
      xPct: _number(position, 'x'),
      yPct: _number(position, 'y'),
      align: alignment,
      color: _required<String>(json, 'color'),
      stroke: _required<String>(json, 'stroke'),
      fadeIn: _number(json, 'fade_in'),
      fadeOut: _number(json, 'fade_out'),
    );
  }
}

class Template {
  const Template({
    required this.id,
    required this.category,
    required this.titleFa,
    required this.isPremium,
    required this.durationSec,
    required this.outputProfiles,
    required this.defaultProfile,
    required this.mediaSlots,
    required this.textLayers,
    required this.transition,
    required this.music,
    required this.watermark,
    required this.thumbnailAsset,
    required this.previewAsset,
  });

  final String id;
  final TemplateCategory category;
  final String titleFa;
  final bool isPremium;
  final int durationSec;
  final List<OutputProfileId> outputProfiles;
  final OutputProfileId defaultProfile;
  final List<MediaSlot> mediaSlots;
  final List<TextLayer> textLayers;
  final String transition;
  final String? music;
  final String? watermark;
  final String thumbnailAsset;
  final String previewAsset;

  factory Template.fromJson(Map<String, dynamic> json) {
    final folder = 'assets/templates/${_required<String>(json, 'id')}';
    final profiles = _stringList(
      json,
      'output_profiles',
    ).map(OutputProfileId.parse).toList(growable: false);
    final defaultProfile = OutputProfileId.parse(
      _required<String>(json, 'default_profile'),
    );
    if (!profiles.contains(defaultProfile)) {
      throw const FormatException(
        'default_profile must be included in output_profiles.',
      );
    }
    final slots = _objectList(
      json,
      'media_slots',
    ).map(MediaSlot.fromJson).toList(growable: false);
    final layers = _objectList(
      json,
      'text_layers',
    ).map(TextLayer.fromJson).toList(growable: false);
    final duration = _required<int>(json, 'duration_sec');
    if (duration <= 0 || slots.any((slot) => slot.timeEnd > duration)) {
      throw const FormatException(
        'Template duration or media slot is invalid.',
      );
    }
    return Template(
      id: _required<String>(json, 'id'),
      category: TemplateCategory.parse(json['category']),
      titleFa: _required<String>(json, 'title_fa'),
      isPremium: _required<bool>(json, 'is_premium'),
      durationSec: duration,
      outputProfiles: profiles,
      defaultProfile: defaultProfile,
      mediaSlots: slots,
      textLayers: layers,
      transition: _required<String>(json, 'transition'),
      music: json['music'] as String?,
      watermark: json['watermark'] as String?,
      thumbnailAsset: '$folder/thumbnail.svg',
      previewAsset: '$folder/preview.svg',
    );
  }
}

T _required<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! T) throw FormatException('Missing or invalid "$key".');
  return value;
}

double _number(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! num) throw FormatException('Missing or invalid "$key".');
  return value.toDouble();
}

List<String> _stringList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException('Missing or invalid "$key".');
  }
  return value.cast<String>();
}

List<Map<String, dynamic>> _objectList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List || value.any((item) => item is! Map<String, dynamic>)) {
    throw FormatException('Missing or invalid "$key".');
  }
  return value.cast<Map<String, dynamic>>();
}
