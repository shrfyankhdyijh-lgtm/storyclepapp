import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../templates/domain/template.dart';
import '../domain/editor_state.dart';
import '../state/editor_notifier.dart';

final editorProvider = StateNotifierProvider.autoDispose
    .family<EditorNotifier, EditorState, Template>(
      (ref, template) => EditorNotifier(template),
    );
