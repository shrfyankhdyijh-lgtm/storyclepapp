import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/template.dart';

class TemplateRepository {
  const TemplateRepository({this.bundle});

  final AssetBundle? bundle;
  AssetBundle get _assets => bundle ?? rootBundle;

  Future<List<Template>> loadTemplates() async {
    final index = jsonDecode(
      await _assets.loadString('assets/templates/index.json'),
    );
    if (index is! List || index.any((id) => id is! String)) {
      throw const FormatException('Template index must be a list of ids.');
    }
    final templates = <Template>[];
    for (final id in index.cast<String>()) {
      final asset = 'assets/templates/$id/template.json';
      final decoded = jsonDecode(await _assets.loadString(asset));
      if (decoded is! Map<String, dynamic>) {
        throw FormatException('Template JSON must be an object: $asset');
      }
      templates.add(Template.fromJson(decoded));
    }
    return List.unmodifiable(templates);
  }

  Stream<List<Template>> watchTemplates() async* {
    yield await loadTemplates();
  }

  Future<List<Template>> loadByCategory(TemplateCategory category) async =>
      (await loadTemplates())
          .where((template) => template.category == category)
          .toList(growable: false);
}
