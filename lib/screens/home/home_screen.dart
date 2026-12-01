import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/strings_fa.dart';
import '../../core/theme/app_theme.dart';
import '../../features/templates/domain/template.dart';
import '../../features/templates/providers/template_providers.dart';
import '../../services/ads/ad_providers.dart';
import '../editor/editor_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  static const _categories = <TemplateCategory?>[
    null,
    TemplateCategory.birthday,
    TemplateCategory.romantic,
    TemplateCategory.religious,
    TemplateCategory.motivational,
    TemplateCategory.business,
    TemplateCategory.mood,
  ];

  static String _categoryName(TemplateCategory? category) => switch (category) {
    null => FaStrings.all,
    TemplateCategory.birthday => FaStrings.birthday,
    TemplateCategory.romantic => FaStrings.romantic,
    TemplateCategory.religious => FaStrings.religious,
    TemplateCategory.motivational => FaStrings.motivational,
    TemplateCategory.business => FaStrings.business,
    TemplateCategory.mood => FaStrings.mood,
    TemplateCategory.occasions => 'مناسبتی',
  };

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _opening = false;

  Future<void> _startFlow(_QuickAction action, List<Template> templates) async {
    if (_opening || templates.isEmpty) return;
    final eligible = templates
        .where((template) => template.outputProfiles.contains(action.profile))
        .toList(growable: false);
    if (eligible.isEmpty) {
      _showMessage('قالب سازگار برای این خروجی پیدا نشد.');
      return;
    }
    final template = await showModalBottomSheet<Template>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .66,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(
                  'انتخاب قالب برای ${action.title}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: eligible.length,
                  itemBuilder: (context, index) {
                    final item = eligible[index];
                    return ListTile(
                      leading: Icon(
                        item.isPremium
                            ? Icons.lock_outline
                            : Icons.auto_awesome_outlined,
                        color: AppColors.gold,
                      ),
                      title: Text(item.titleFa),
                      subtitle: Text(HomeScreen._categoryName(item.category)),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.pop(context, item),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || template == null) return;
    setState(() => _opening = true);
    try {
      if (template.isPremium) {
        final unlocked = await ref
            .read(adServiceProvider)
            .showRewarded(placement: 'home_${action.id}_${template.id}');
        if (!mounted) return;
        if (!unlocked) {
          _showMessage(FaStrings.rewardedUnavailable);
          return;
        }
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              EditorScreen(template: template, initialProfile: action.profile),
        ),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final templates = ref.watch(filteredTemplatesProvider);
    final allTemplates = ref.watch(templatesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(FaStrings.appName)),
      bottomNavigationBar: const _NativeBannerPlaceholder(),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'از کجا شروع کنیم؟',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 9),
                    SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: HomeScreen._categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final category = HomeScreen._categories[index];
                          return ChoiceChip(
                            label: Text(HomeScreen._categoryName(category)),
                            selected: category == selectedCategory,
                            side: BorderSide(
                              color: category == selectedCategory
                                  ? AppColors.gold
                                  : const Color(0xFF393327),
                            ),
                            onSelected: (_) =>
                                ref
                                        .read(selectedCategoryProvider.notifier)
                                        .state =
                                    category,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(23),
                        border: Border.all(color: const Color(0xFF4A3B16)),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF19160E),
                            Color(0xFF121212),
                            Color(0xFF17130B),
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'استودیو خلاقیت شما',
                            style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'ایده‌ات را به تصویر بکش',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'یک قالب انتخاب کن و ساخت محتوای جذاب را شروع کن.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 14),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final compact = constraints.maxWidth < 520;
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _QuickAction.values.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: compact ? 2 : 3,
                                      mainAxisExtent: compact ? 100 : 102,
                                      crossAxisSpacing: 9,
                                      mainAxisSpacing: 9,
                                    ),
                                itemBuilder: (context, index) {
                                  final action = _QuickAction.values[index];
                                  final primary = index < 2;
                                  return _QuickActionCard(
                                    action: action,
                                    primary: primary,
                                    busy: _opening,
                                    onTap: () => allTemplates.when(
                                      data: (items) =>
                                          _startFlow(action, items),
                                      loading: () => _showMessage(
                                        'در حال بارگذاری قالب‌ها…',
                                      ),
                                      error: (_, _) =>
                                          _showMessage(FaStrings.loadingError),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'قالب‌های پیشنهادی',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      selectedCategory == null
                          ? 'همه'
                          : HomeScreen._categoryName(selectedCategory),
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            templates.when(
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) => SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(FaStrings.loadingError),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref.invalidate(templatesProvider),
                        child: const Text(FaStrings.retry),
                      ),
                    ],
                  ),
                ),
              ),
              data: (items) => items.isEmpty
                  ? const SliverFillRemaining(
                      child: Center(child: Text(FaStrings.noTemplates)),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      sliver: SliverGrid.builder(
                        itemCount: items.length,
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 250,
                              mainAxisExtent: 280,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        itemBuilder: (context, index) => _TemplateCard(
                          template: items[index],
                          categoryName: HomeScreen._categoryName(
                            items[index].category,
                          ),
                          onTap: () => Navigator.of(context)
                              .pushNamed('/template', arguments: items[index]),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _QuickAction {
  story(
    'story',
    'ساخت استوری',
    'عمودی، سریع و جذاب',
    Icons.smartphone_outlined,
    OutputProfileId.story9x16,
  ),
  reels(
    'reels',
    'ساخت ریلز',
    'برای دیده‌شدن بیشتر',
    Icons.play_circle_outline,
    OutputProfileId.reel9x16Safe,
  ),
  motion(
    'motion',
    'ساخت موشن گرافی',
    'حرکت به ایده‌ها',
    Icons.auto_awesome_outlined,
    OutputProfileId.story9x16,
  ),
  edit(
    'edit',
    'ویرایش ویدیو',
    'رسانه، متن و موسیقی',
    Icons.tune,
    OutputProfileId.landscape16x9,
  ),
  clip(
    'clip',
    'ساخت کلیپ',
    'لحظه‌ها را کنار هم بچین',
    Icons.movie_creation_outlined,
    OutputProfileId.story9x16,
  );

  const _QuickAction(
    this.id,
    this.title,
    this.subtitle,
    this.icon,
    this.profile,
  );
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final OutputProfileId profile;
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.action,
    required this.primary,
    required this.busy,
    required this.onTap,
  });
  final _QuickAction action;
  final bool primary;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: primary ? AppColors.gold : const Color(0xFF111111),
    borderRadius: BorderRadius.circular(15),
    child: InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: primary ? const Color(0xFFE0C45E) : const Color(0xFF34312A),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              action.icon,
              color: primary ? AppColors.background : AppColors.gold,
              size: 23,
            ),
            const SizedBox(height: 5),
            Text(
              action.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: primary ? AppColors.background : AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
            Text(
              action.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: primary
                    ? AppColors.background.withValues(alpha: .72)
                    : AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.categoryName,
    required this.onTap,
  });
  final Template template;
  final String categoryName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    color: AppColors.surface,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _TemplateArtwork(category: template.category),
                if (template.isPremium)
                  const Positioned(top: 10, left: 10, child: _PremiumBadge()),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.titleFa,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(categoryName),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _TemplateArtwork extends StatelessWidget {
  const _TemplateArtwork({required this.category});
  final TemplateCategory category;
  @override
  Widget build(BuildContext context) {
    final colors = switch (category) {
      TemplateCategory.birthday => const [Color(0xFF6A2856), Color(0xFFC88737)],
      TemplateCategory.business => const [Color(0xFF242424), AppColors.gold],
      TemplateCategory.motivational => const [
        Color(0xFF123C45),
        Color(0xFF25233A),
      ],
      _ => const [Color(0xFF302342), Color(0xFF765C38)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(
          category == TemplateCategory.business
              ? Icons.storefront_outlined
              : category == TemplateCategory.birthday
              ? Icons.celebration_outlined
              : Icons.auto_awesome_outlined,
          color: Colors.white.withValues(alpha: .88),
          size: 48,
        ),
      ),
    );
  }
}

class _PremiumBadge extends StatelessWidget {
  const _PremiumBadge();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.gold,
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock, size: 14, color: AppColors.background),
          SizedBox(width: 4),
          Text(
            FaStrings.premium,
            style: TextStyle(
              color: AppColors.background,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

class _NativeBannerPlaceholder extends StatelessWidget {
  const _NativeBannerPlaceholder();
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      height: 58,
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold.withValues(alpha: .35)),
      ),
      alignment: Alignment.center,
      child: const Text(
        FaStrings.nativeAdPlaceholder,
        style: TextStyle(color: AppColors.textSecondary),
      ),
    ),
  );
}
