import 'package:flutter/material.dart';

abstract final class OrientColors {
  static const primary = Color(0xFF087F5B);
  static const deepGreen = Color(0xFF075E54);
  static const secondary = Color(0xFF13B8A6);
  static const background = Color(0xFFF6F9F8);
  static const ink = Color(0xFF142B25);
  static const mint = Color(0xFFE9F8F1);
  static const freshGreen = Color(0xFF2DCB83);
  static const navy = Color(0xFF102638);
  static const medical = Color(0xFF0E7490);
  static const muted = Color(0xFF64748B);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFDC2626);
}

abstract final class OrientTheme {
  static ThemeData build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: OrientColors.primary,
      brightness: brightness,
      primary: brightness == Brightness.light
          ? OrientColors.primary
          : const Color(0xFF76D7BF),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: brightness == Brightness.light
          ? OrientColors.background
          : scheme.surface,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class OrientBrand extends StatelessWidget {
  const OrientBrand({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: OrientColors.deepGreen,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.local_pharmacy_outlined, color: Colors.white),
      ),
      if (!compact) ...[
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'Orient Plus Pharmacy',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ],
  );
}

class OrientNavItem {
  const OrientNavItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

class OrientShell extends StatelessWidget {
  const OrientShell({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.child,
    required this.onToggleTheme,
    this.onExit,
  });
  final List<OrientNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Widget child;
  final VoidCallback onToggleTheme;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 850;
      return Scaffold(
        appBar: AppBar(
          title: desktop
              ? Text(items[selectedIndex].label)
              : const OrientBrand(),
          actions: [
            IconButton(
              onPressed: onToggleTheme,
              tooltip: 'Toggle light or dark theme',
              icon: const Icon(Icons.contrast),
            ),
            if (onExit != null)
              IconButton(
                onPressed: onExit,
                tooltip: 'Exit workspace',
                icon: const Icon(Icons.logout),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: Row(
          children: [
            if (desktop) ...[
              NavigationRail(
                extended: constraints.maxWidth >= 1150,
                scrollable: true,
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelect,
                leading: const Padding(
                  padding: EdgeInsets.all(12),
                  child: OrientBrand(compact: true),
                ),
                destinations: [
                  for (final item in items)
                    NavigationRailDestination(
                      icon: Icon(item.icon),
                      label: Text(item.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
            ],
            Expanded(child: child),
          ],
        ),
        bottomNavigationBar: desktop
            ? null
            : NavigationBar(
                selectedIndex: items.length > 5 && selectedIndex >= 4
                    ? 4
                    : selectedIndex,
                onDestinationSelected: (index) {
                  if (items.length > 5 && index == 4) {
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (sheetContext) => SafeArea(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (var i = 4; i < items.length; i++)
                              ListTile(
                                leading: Icon(items[i].icon),
                                title: Text(items[i].label),
                                selected: selectedIndex == i,
                                onTap: () {
                                  Navigator.pop(sheetContext);
                                  onSelect(i);
                                },
                              ),
                          ],
                        ),
                      ),
                    );
                  } else {
                    onSelect(index);
                  }
                },
                destinations: [
                  for (final item in items.take(
                    items.length > 5 ? 4 : items.length,
                  ))
                    NavigationDestination(
                      icon: Icon(item.icon),
                      label: item.label,
                    ),
                  if (items.length > 5)
                    const NavigationDestination(
                      icon: Icon(Icons.more_horiz),
                      label: 'More',
                    ),
                ],
              ),
      );
    },
  );
}

class OrientPage extends StatelessWidget {
  const OrientPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title, subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      Text(subtitle),
      const SizedBox(height: 24),
      ...children,
    ],
  );
}

class OrientPanel extends StatelessWidget {
  const OrientPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

class DemoNotice extends StatelessWidget {
  const DemoNotice({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(bottom: 16),
    child: ListTile(
      leading: Icon(Icons.info_outline),
      title: Text('Development preview'),
      subtitle: Text('Synthetic data only. No live orders or patient records.'),
    ),
  );
}

class OrientEmpty extends StatelessWidget {
  const OrientEmpty({
    super.key,
    required this.label,
    this.icon = Icons.inbox_outlined,
  });
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => OrientPanel(
    child: Column(
      children: [
        Icon(icon, size: 36),
        const SizedBox(height: 12),
        Text(label, textAlign: TextAlign.center),
      ],
    ),
  );
}

class OrientAdaptiveGrid extends StatelessWidget {
  const OrientAdaptiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 220,
  });
  final List<Widget> children;
  final double minTileWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = (constraints.maxWidth / minTileWidth)
          .floor()
          .clamp(1, 4)
          .toInt();
      final width = (constraints.maxWidth - (count - 1) * 12) / count;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class OrientKpi extends StatelessWidget {
  const OrientKpi({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.detail,
  });
  final String label, value;
  final IconData icon;
  final String? detail;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OrientPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
          ),
          const SizedBox(height: 12),
          Text(label, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: 6),
            Text(detail!, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

enum OrientTone { neutral, success, warning, danger }

class OrientStatus extends StatelessWidget {
  const OrientStatus(this.label, {super.key, this.tone = OrientTone.neutral});
  final String label;
  final OrientTone tone;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg, icon) = switch (tone) {
      OrientTone.success => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        Icons.check_circle_outline,
      ),
      OrientTone.warning => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        Icons.warning_amber_outlined,
      ),
      OrientTone.danger => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.error_outline,
      ),
      OrientTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.info_outline,
      ),
    };
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OrientSearch extends StatelessWidget {
  const OrientSearch({
    super.key,
    required this.onChanged,
    this.label = 'Search',
  });
  final ValueChanged<String> onChanged;
  final String label;
  @override
  Widget build(BuildContext context) => TextField(
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.search),
    ),
  );
}

class OrientError extends StatelessWidget {
  const OrientError({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => OrientPanel(
    child: Column(
      children: [
        Icon(
          Icons.error_outline,
          color: Theme.of(context).colorScheme.error,
          size: 32,
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

Future<bool> orientConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

void orientToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}
