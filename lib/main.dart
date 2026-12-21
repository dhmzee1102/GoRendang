import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_settings.dart';
import 'l10n/app_strings.dart';
import 'l10n/languages.dart';
import 'l10n/translation_store.dart';
import 'pages/favorites_page.dart';
import 'pages/home_page.dart';
import 'pages/search_page.dart';
import 'pages/import_recipe_sheet.dart';
import 'pages/settings_page.dart';
import 'theme/dapur_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Future.wait([
    AppSettings.init(),
    Supabase.initialize(
      url: 'https://mfoxuetgpquwxkwqcdcn.supabase.co',
      publishableKey: 'sb_publishable_Ac9Fqo5m-NujC2CrVFSQHA_X4ILxWdG',
    ),
  ]);

  // Only English and the saved language are needed to draw the first frame.
  await TranslationStore.load({kDefaultLanguage, AppSettings.language.value});

  runApp(const GoRendangApp());
}

class GoRendangApp extends StatelessWidget {
  const GoRendangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppSettings.darkMode,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<String>(
          valueListenable: AppSettings.language,
          builder: (context, lang, _) {
            return MaterialApp(
              title: 'GoRendang | Malaysian Home Recipes',
              debugShowCheckedModeBanner: false,
              scrollBehavior: const DapurScrollBehavior(),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              theme: DapurTheme.light(),
              darkTheme: DapurTheme.dark(),
              locale: Locale(lang),
              supportedLocales: [
                for (final l in kSupportedLanguages) l.locale,
              ],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (context, child) {
                return AppLangScope(
                  code: lang,
                  child: ValueListenableBuilder<double>(
                    valueListenable: AppSettings.fontSize,
                    builder: (context, size, _) {
                      return MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: TextScaler.linear(size / 16.0),
                        ),
                        child: child!,
                      );
                    },
                  ),
                );
              },
              home: const ResponsiveShell(),
            );
          },
        );
      },
    );
  }
}

class ResponsiveShell extends StatefulWidget {
  const ResponsiveShell({super.key});

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  int _index = 0;

  void _selectTab(int next) {
    if (_index != next) {
      setState(() => _index = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= DapurBreakpoints.desktop;
    final isTablet =
        width >= DapurBreakpoints.tablet && width < DapurBreakpoints.desktop;

    final pages = [
      HomePage(onOpenSearch: () => _selectTab(1)),
      const SearchPage(),
      FavoritesPage(onBrowse: () => _selectTab(0)),
    ];

    final body = IndexedStack(index: _index, children: pages);

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            _DesktopSidebar(
              selectedIndex: _index,
              onSelect: _selectTab,
            ),
            VerticalDivider(width: 1, thickness: 1, color: context.hairline),
            Expanded(child: body),
          ],
        ),
      );
    }

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            _TabletRail(
              selectedIndex: _index,
              onSelect: _selectTab,
            ),
            VerticalDivider(width: 1, thickness: 1, color: context.hairline),
            Expanded(child: body),
          ],
        ),
      );
    }

    // Mobile (< 640px)
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.surfaceBg,
            border: Border(bottom: BorderSide(color: context.hairline)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Cooked!',
                    style: DapurTheme.display(context, size: 22),
                  ),
                  const Spacer(),
                  const _ThemeToggleButton(),
                  IconButton(
                    tooltip: context.tr('tipDisplaySettings'),
                    onPressed: () => showDapurSettingsSheet(context),
                    icon: Icon(Icons.tune_rounded, color: context.ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: body,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: context.cardBg,
          border: Border(top: BorderSide(color: context.hairline)),
        ),
        child: NavigationBar(
          height: 66,
          backgroundColor: context.cardBg,
          indicatorColor: DapurColors.terracotta.withValues(
            alpha: context.isDark ? 0.28 : 0.14,
          ),
          selectedIndex: _index,
          onDestinationSelected: (index) {
            if (index == 3) {
              showImportRecipeSheet(context);
              return;
            }
            _selectTab(index);
          },
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined, color: context.mutedInk),
              selectedIcon:
                  Icon(Icons.menu_book_rounded, color: context.accentInk),
              label: context.tr('navDiscover'),
            ),
            NavigationDestination(
              icon: Icon(Icons.search_rounded, color: context.mutedInk),
              selectedIcon:
                  Icon(Icons.search_rounded, color: context.accentInk),
              label: context.tr('navCatalog'),
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded, color: context.mutedInk),
              selectedIcon:
                  Icon(Icons.bookmark_rounded, color: context.accentInk),
              label: context.tr('navSaved'),
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined, color: context.mutedInk),
              selectedIcon:
                  Icon(Icons.auto_awesome, color: context.accentInk),
              label: 'Import',
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppSettings.darkMode,
      builder: (context, isDark, _) => IconButton(
        tooltip: context.tr(isDark ? 'tipToLight' : 'tipToDark'),
        onPressed: () => AppSettings.darkMode.value = !isDark,
        icon: Icon(
          isDark ? Icons.wb_sunny_outlined : Icons.nights_stay_outlined,
          color: context.ink,
          size: 21,
        ),
      ),
    );
  }
}

class _TabletRail extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _TabletRail({
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.cardBg,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: DapurColors.terracotta,
                borderRadius: BorderRadius.circular(DapurRadii.control),
              ),
              alignment: Alignment.center,
              child: Text(
                'GR',
                style: DapurTheme.display(
                  context,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: NavigationRail(
                backgroundColor: context.cardBg,
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  if (index == 3) {
                    showImportRecipeSheet(context);
                    return;
                  }
                  onSelect(index);
                },
                labelType: NavigationRailLabelType.all,
                indicatorColor: DapurColors.terracotta.withValues(
                  alpha: context.isDark ? 0.28 : 0.14,
                ),
                selectedLabelTextStyle: TextStyle(
                  color: context.accentInk,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                unselectedLabelTextStyle: TextStyle(
                  color: context.mutedInk,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
                destinations: [
                  NavigationRailDestination(
                    icon: Icon(Icons.menu_book_outlined, color: context.mutedInk),
                    selectedIcon:
                        Icon(Icons.menu_book_rounded, color: context.accentInk),
                    label: Text(context.tr('navDiscover')),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.search_rounded, color: context.mutedInk),
                    selectedIcon:
                        Icon(Icons.search_rounded, color: context.accentInk),
                    label: Text(context.tr('navCatalog')),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.bookmark_border_rounded,
                        color: context.mutedInk),
                    selectedIcon:
                        Icon(Icons.bookmark_rounded, color: context.accentInk),
                    label: Text(context.tr('navSaved')),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.auto_awesome_outlined,
                        color: context.mutedInk),
                    selectedIcon:
                        Icon(Icons.auto_awesome, color: context.accentInk),
                    label: const Text('Import'),
                  ),
                ],
              ),
            ),
            const _ThemeToggleButton(),
            const SizedBox(height: 4),
            IconButton(
              tooltip: context.tr('tipDisplaySettings'),
              onPressed: () => showDapurSettingsSheet(context),
              icon: Icon(Icons.tune_rounded, color: context.ink),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _DesktopSidebar({
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final items = const [
      (Icons.menu_book_outlined, Icons.menu_book_rounded, 'navDiscover'),
      (Icons.search_rounded, Icons.search_rounded, 'navRecipeCatalog'),
      (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'navSavedRecipes'),
    ];

    return Container(
      width: 240,
      color: context.cardBg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Cooked!',
                  maxLines: 1,
                  style: DapurTheme.display(context, size: 26),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('appTagline'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: context.mutedInk,
                ),
              ),
              const SizedBox(height: 28),
              for (var i = 0; i < items.length; i++) ...[
                _SidebarNavButton(
                  icon: selectedIndex == i ? items[i].$2 : items[i].$1,
                  label: context.tr(items[i].$3),
                  selected: selectedIndex == i,
                  onTap: () => onSelect(i),
                ),
                const SizedBox(height: 6),
              ],
              _SidebarNavButton(
                icon: Icons.auto_awesome_outlined,
                label: 'Import Recipe',
                selected: false,
                onTap: () => showImportRecipeSheet(context),
              ),
              const Spacer(),
              Divider(color: context.hairline, height: 24),
              ValueListenableBuilder<bool>(
                valueListenable: AppSettings.darkMode,
                builder: (context, isDark, _) => _SidebarNavButton(
                  icon: isDark
                      ? Icons.wb_sunny_outlined
                      : Icons.nights_stay_outlined,
                  label: context.tr(isDark ? 'themeLight' : 'themeDark'),
                  selected: false,
                  onTap: () => AppSettings.darkMode.value = !isDark,
                ),
              ),
              const SizedBox(height: 6),
              _SidebarNavButton(
                icon: Icons.tune_rounded,
                label: context.tr('displaySettings'),
                selected: false,
                onTap: () => showDapurSettingsSheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? DapurColors.terracotta.withValues(alpha: context.isDark ? 0.25 : 0.12)
        : Colors.transparent;
    final fg = selected ? context.accentInk : context.ink;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(DapurRadii.control),
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(DapurRadii.control),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
