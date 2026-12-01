import '../../templates/domain/template.dart';

enum EditorMediaKind { image, video }

class CropOffset {
  const CropOffset({this.x = 0, this.y = 0})
    : assert(x >= -1 && x <= 1),
      assert(y >= -1 && y <= 1);

  final double x;
  final double y;

  Map<String, double> toJson() => {'x': x, 'y': y};

  factory CropOffset.fromJson(Map<String, dynamic> json) => CropOffset(
    x: _doubleValue(json['x'], fallback: 0).clamp(-1.0, 1.0).toDouble(),
    y: _doubleValue(json['y'], fallback: 0).clamp(-1.0, 1.0).toDouble(),
  );
}

class EditorMediaAssignment {
  const EditorMediaAssignment({
    required this.path,
    required this.kind,
    this.cropOffset = const CropOffset(),
    this.scale = 1,
    this.rotation = 0,
  });

  final String path;
  final EditorMediaKind kind;
  final CropOffset cropOffset;
  final double scale;
  final double rotation;

  EditorMediaAssignment copyWith({
    String? path,
    EditorMediaKind? kind,
    CropOffset? cropOffset,
    double? scale,
    double? rotation,
  }) => EditorMediaAssignment(
    path: path ?? this.path,
    kind: kind ?? this.kind,
    cropOffset: cropOffset ?? this.cropOffset,
    scale: scale ?? this.scale,
    rotation: rotation ?? this.rotation,
  );

  Map<String, dynamic> toJson() => {
    'path': path,
    'kind': kind.name,
    'crop_offset': cropOffset.toJson(),
    'scale': scale,
    'rotation': rotation,
  };

  factory EditorMediaAssignment.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'];
    final kind = EditorMediaKind.values.firstWhere(
      (value) => value.name == kindName,
      orElse: () =>
          throw FormatException('Unknown editor media kind: $kindName'),
    );
    final crop = json['crop_offset'];
    return EditorMediaAssignment(
      path: _stringValue(json['path'], 'path'),
      kind: kind,
      cropOffset: crop is Map<String, dynamic>
          ? CropOffset.fromJson(crop)
          : const CropOffset(),
      scale: _doubleValue(json['scale'], fallback: 1).clamp(0.5, 4).toDouble(),
      rotation: _doubleValue(json['rotation'], fallback: 0),
    );
  }
}

class EditorAdjustments {
  const EditorAdjustments({this.sharpen = 0, this.contrast = 1, this.brightness = 0, this.saturation = 1});
  final double sharpen;
  final double contrast;
  final double brightness;
  final double saturation;
  EditorAdjustments copyWith({double? sharpen, double? contrast, double? brightness, double? saturation}) => EditorAdjustments(
    sharpen: sharpen ?? this.sharpen, contrast: contrast ?? this.contrast,
    brightness: brightness ?? this.brightness, saturation: saturation ?? this.saturation,
  );
  Map<String, double> toJson() => {'sharpen': sharpen, 'contrast': contrast, 'brightness': brightness, 'saturation': saturation};
}

class EditorAudioTrack {
  const EditorAudioTrack({required this.path, this.startSeconds = 0, this.volume = 0.8});
  final String path;
  final double startSeconds;
  final double volume;
  EditorAudioTrack copyWith({String? path, double? startSeconds, double? volume}) => EditorAudioTrack(
    path: path ?? this.path, startSeconds: startSeconds ?? this.startSeconds, volume: volume ?? this.volume,
  );
  Map<String, dynamic> toJson() => {'path': path, 'start_seconds': startSeconds, 'volume': volume};
}

class EditorTextValue {
  const EditorTextValue({
    required this.text,
    required this.fontFamily,
    required this.colorHex,
    required this.sizePct,
  });

  final String text;
  final String fontFamily;
  final String colorHex;
  final double sizePct;

  EditorTextValue copyWith({
    String? text,
    String? fontFamily,
    String? colorHex,
    double? sizePct,
  }) => EditorTextValue(
    text: text ?? this.text,
    fontFamily: fontFamily ?? this.fontFamily,
    colorHex: colorHex ?? this.colorHex,
    sizePct: sizePct ?? this.sizePct,
  );

  Map<String, dynamic> toJson() => {
    'text': text,
    'font_family': fontFamily,
    'color': colorHex,
    'size_pct': sizePct,
  };

  factory EditorTextValue.fromJson(Map<String, dynamic> json) =>
      EditorTextValue(
        text: _stringValue(json['text'], 'text'),
        fontFamily: _stringValue(json['font_family'], 'font_family'),
        colorHex: _stringValue(json['color'], 'color'),
        sizePct: _doubleValue(json['size_pct']),
      );
}

class EditorState {
  EditorState({
    required this.template,
    Map<int, EditorMediaAssignment> mediaSlots = const {},
    Map<String, EditorTextValue> textValues = const {},
    this.adjustments = const EditorAdjustments(),
    this.audioTrack,
    List<int>? timelineOrder,
  }) : mediaSlots = Map.unmodifiable(mediaSlots),
       textValues = Map.unmodifiable(textValues),
       timelineOrder = List.unmodifiable(timelineOrder ?? mediaSlots.keys.toList()..sort());

  final Template template;
  final Map<int, EditorMediaAssignment> mediaSlots;
  final Map<String, EditorTextValue> textValues;
  final EditorAdjustments adjustments;
  final EditorAudioTrack? audioTrack;
  final List<int> timelineOrder;

  String get templateId => template.id;
  List<int> get missingMediaSlotIndices => template.mediaSlots
      .map((slot) => slot.index)
      .where((index) => !mediaSlots.containsKey(index))
      .toList(growable: false);
  bool get canContinue => missingMediaSlotIndices.isEmpty;

  factory EditorState.initial(Template template) => EditorState(
    template: template,
    textValues: {
      for (final layer in template.textLayers)
        layer.id: EditorTextValue(
          text: layer.defaultFa,
          fontFamily: layer.font,
          colorHex: layer.color,
          sizePct: layer.sizePct,
        ),
    },
  );

  EditorState copyWith({
    Map<int, EditorMediaAssignment>? mediaSlots,
    Map<String, EditorTextValue>? textValues,
  }) => EditorState(
    template: template,
    mediaSlots: mediaSlots ?? this.mediaSlots,
    textValues: textValues ?? this.textValues,
    adjustments: adjustments ?? this.adjustments,
    audioTrack: audioTrack,
    timelineOrder: timelineOrder ?? this.timelineOrder,
  );

  Map<String, dynamic> toJson() => {
    'template_id': templateId,
    'media_slots': {
      for (final entry in mediaSlots.entries)
        entry.key.toString(): entry.value.toJson(),
    },
    'text_values': {
      for (final entry in textValues.entries) entry.key: entry.value.toJson(),
    },
    'adjustments': adjustments.toJson(),
    'audio_track': audioTrack?.toJson(),
    'timeline_order': timelineOrder,
  };

  factory EditorState.fromJson(Template template, Map<String, dynamic> json) {
    if (json['template_id'] != template.id) {
      throw const FormatException('Editor state template id does not match.');
    }
    final slotData = json['media_slots'];
    final textData = json['text_values'];
    if (slotData is! Map<String, dynamic> ||
        textData is! Map<String, dynamic>) {
      throw const FormatException('Editor state maps are malformed.');
    }
    final initial = EditorState.initial(template);
    final slots = <int, EditorMediaAssignment>{};
    for (final entry in slotData.entries) {
      final index = int.tryParse(entry.key);
      if (index == null || entry.value is! Map<String, dynamic>) {
        throw const FormatException('Editor media slot entry is malformed.');
      }
      slots[index] = EditorMediaAssignment.fromJson(
        entry.value! as Map<String, dynamic>,
      );
    }
    final texts = Map<String, EditorTextValue>.from(initial.textValues);
    for (final entry in textData.entries) {
      if (entry.value is! Map<String, dynamic> ||
          !texts.containsKey(entry.key)) {
        throw const FormatException('Editor text layer entry is malformed.');
      }
      texts[entry.key] = EditorTextValue.fromJson(
        entry.value! as Map<String, dynamic>,
      );
    }
    return EditorState(
      template: template,
      mediaSlots: slots,
      textValues: texts,
      timelineOrder: json['timeline_order'] is List
          ? (json['timeline_order'] as List).whereType<num>().map((e) => e.toInt()).where(slots.containsKey).toList()
          : slots.keys.toList()..sort(),
      adjustments: json['adjustments'] is Map<String, dynamic>
          ? EditorAdjustments(
              sharpen: _doubleValue((json['adjustments'] as Map<String, dynamic>)['sharpen'], fallback: 0).clamp(0, 2).toDouble(),
              contrast: _doubleValue((json['adjustments'] as Map<String, dynamic>)['contrast'], fallback: 1).clamp(.5, 2).toDouble(),
              brightness: _doubleValue((json['adjustments'] as Map<String, dynamic>)['brightness'], fallback: 0).clamp(-.5, .5).toDouble(),
              saturation: _doubleValue((json['adjustments'] as Map<String, dynamic>)['saturation'], fallback: 1).clamp(0, 2).toDouble(),
            )
          : const EditorAdjustments(),
      audioTrack: json['audio_track'] is Map<String, dynamic>
          ? EditorAudioTrack(path: _stringValue((json['audio_track'] as Map<String, dynamic>)['path'], 'audio path'), startSeconds: _doubleValue((json['audio_track'] as Map<String, dynamic>)['start_seconds'], fallback: 0), volume: _doubleValue((json['audio_track'] as Map<String, dynamic>)['volume'], fallback: .8))
          : null,
    );
  }
}

String _stringValue(Object? value, String key) {
  if (value is! String) throw FormatException('Invalid editor value: $key.');
  return value;
}

double _doubleValue(Object? value, {double? fallback}) {
  if (value == null && fallback != null) return fallback;
  if (value is! num || !value.toDouble().isFinite) {
    throw const FormatException('Invalid editor numeric value.');
  }
  return value.toDouble();
}
