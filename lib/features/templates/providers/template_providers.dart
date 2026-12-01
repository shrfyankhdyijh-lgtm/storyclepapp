import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/template_repository.dart';
import '../domain/template.dart';

final templateRepositoryProvider = Provider<TemplateRepository>(
  (ref) => const TemplateRepository(),
);

final templatesProvider = StreamProvider<List<Template>>(
  (ref) => ref.watch(templateRepositoryProvider).watchTemplates(),
);

final templateCategoriesProvider = Provider<AsyncValue<List<TemplateCategory>>>(
  (ref) {
    return ref
        .watch(templatesProvider)
        .whenData(
          (templates) =>
              templates.map((template) => template.category).toSet().toList()
                ..sort((left, right) => left.name.compareTo(right.name)),
        );
  },
);

final selectedCategoryProvider = StateProvider<TemplateCategory?>(
  (ref) => null,
);

final filteredTemplatesProvider = Provider<AsyncValue<List<Template>>>((ref) {
  final templates = ref.watch(templatesProvider);
  final category = ref.watch(selectedCategoryProvider);
  return templates.whenData(
    (items) => category == null
        ? items
        : items.where((item) => item.category == category).toList(),
  );
});
