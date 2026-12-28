import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/security/auth_service.dart';
import '../../shared/models/catalog.dart';
import '../../shared/models/vault_data.dart';
import '../../shared/widgets/common.dart';
import '../records.dart';
import '../access.dart';
import '../generator/generator_screen.dart';
import '../settings/settings_screen.dart';

enum Section {
  all('All items', Icons.folder_open_outlined),
  favorites('Favorites', Icons.star_outline),
  passwords('Passwords', Icons.key_outlined, Kind.login),
  banks('Banks', Icons.account_balance_outlined, Kind.bank),
  cards('Cards', Icons.credit_card, Kind.card),
  notes('Notes', Icons.sticky_note_2_outlined, Kind.note),
  reused('Reused passwords', Icons.content_copy, Kind.login),
  generator('Generator', Icons.password),
  settings('Settings', Icons.tune);

  const Section(this.label, this.icon, [this.kind]);
  final String label;
  final IconData icon;
  final Kind? kind;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreen();
}

class _DashboardScreen extends State<DashboardScreen> {
  Section section = Section.all;
  final query = TextEditingController();
  final focus = FocusNode();
  String? category, selection;
  bool sort = false;
  VaultData? snapshot;
  late Catalog index;
  Catalog catalogFor(VaultData data) {
    if (data != snapshot) {
      snapshot = data;
      index = Catalog(data);
    }
    return index;
  }

  bool get tool => section == Section.generator || section == Section.settings;
  @override
  void dispose() {
    query.dispose();
    focus.dispose();
    super.dispose();
  }

  void go(Section s) {
    setState(() {
      section = s;
      query.clear();
      category = null;
      selection = null;
    });
    focus.unfocus();
  }

  void search() {
    if (tool) go(Section.all);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        focus.requestFocus();
        query.selection = TextSelection(
          baseOffset: 0,
          extentOffset: query.text.length,
        );
      }
    });
    setState(() {});
  }

  Future<void> create() async {
    final kind =
        section.kind ??
        await showModalBottomSheet<Kind>(
          context: context,
          showDragHandle: true,
          useSafeArea: true,
          builder: (ctx) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final k in Kind.values)
                  ListTile(
                    leading: Icon(k.icon, color: k.tint),
                    title: Text(k.label),
                    onTap: () => Navigator.pop(ctx, k),
                  ),
              ],
            ),
          ),
        );
    if (kind == null || !mounted) return;
    final key = await editRecord(context, kind);
    if (key != null && mounted) {
      go(Section.all);
      setState(() => selection = key);
      message(context, 'Record saved');
    }
  }

  Widget sidebar() {
    return Material(
      color: ink,
      child: SizedBox(
        width: 214,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 18,
                ),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(10, 4, 0, 24),
                    child: Row(
                      children: [
                        CustomPaint(painter: Dial(), size: Size.square(34)),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Aegis Vault',
                            style: TextStyle(
                              fontSize: 18,
                              color: paper,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final s in Section.values) ...[
                    if (s == Section.passwords || s == Section.reused)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 24, 0, 8),
                        child: Text(
                          s == Section.passwords ? 'COLLECTIONS' : 'TOOLS',
                          style: eyebrow.copyWith(
                            color: const Color(0xff9bc4ba),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ListTile(
                      dense: true,
                      minTileHeight: 46,
                      shape: shape,
                      minLeadingWidth: 20,
                      horizontalTitleGap: 10,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                      leading: Icon(s.icon, size: 20),
                      title: Text(
                        s.label,
                        style: const TextStyle(fontSize: 14),
                      ),
                      textColor: paper,
                      iconColor: mint,
                      selectedTileColor: mint,
                      selectedColor: ink,
                      selected: s == section,
                      onTap: () => go(s),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(color: Color(0xff40615c)),
            ListTile(
              textColor: paper,
              iconColor: mint,
              leading: const Icon(Icons.lock_outline),
              title: const Text('Lock vault'),
              trailing: const Text(
                'Ctrl L',
                style: TextStyle(color: mint, fontSize: 12),
              ),
              onTap: context.read<AuthService>().lockVault,
            ),
          ],
        ),
      ),
    );
  }

  void showRecord(Record r, bool wide) {
    if (wide) {
      setState(() => selection = r.key);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) {
          final data = ctx.watch<AuthService>().vaultData;
          if (data == null) return const SizedBox();
          final catalog = catalogFor(data);
          final current = catalog.byKey[r.key];
          return Scaffold(
            appBar: AppBar(
              title: Text(r.kind.label),
              actions: const [LockButton()],
            ),
            body: SafeArea(
              child: current == null
                  ? const SizedBox()
                  : Inspector(
                      current,
                      key: ValueKey(r.key),
                      reused:
                          r.kind == Kind.login && catalog.reused.contains(r.id),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget records(bool wide) {
    final filtered = index.filter(
      query: query.text,
      kind: section.kind,
      favorites: section == Section.favorites,
      category: category,
      alphabetical: sort,
      duplicates: section == Section.reused,
    );
    final current = selection == null
        ? filtered.firstOrNull
        : filtered.where((r) => r.key == selection).firstOrNull ??
              filtered.firstOrNull;
    final categories = index.categories[section.kind] ?? <String>{};
    final list = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: query,
            focusNode: focus,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              hintText: wide ? 'Search  ·  Ctrl F' : 'Search vault',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () => setState(query.clear),
                      icon: const Icon(Icons.close),
                    ),
            ),
            onChanged: (_) => setState(() => selection = null),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${filtered.length} ${filtered.length == 1 ? 'item' : 'items'}',
                  style: caption,
                ),
              ),
              if (categories.isNotEmpty)
                Flexible(
                  flex: 2,
                  child: PopupMenuButton<String>(
                    tooltip: 'Category or network',
                    onSelected: (s) =>
                        setState(() => category = s.isEmpty ? null : s),
                    itemBuilder: (_) => [
                      for (final c in ['', ...categories])
                        PopupMenuItem(
                          value: c,
                          child: Text(c.isEmpty ? 'All categories' : c),
                        ),
                    ],
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              category ?? 'Filter',
                              overflow: TextOverflow.ellipsis,
                              style: caption,
                            ),
                          ),
                          const Icon(Icons.expand_more, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: sort ? 'Sort by recent' : 'Sort by name',
                onPressed: () => setState(() => sort = !sort),
                icon: Icon(
                  sort ? Icons.sort_by_alpha : Icons.schedule,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Icon(section.icon, color: muted, size: 34),
                        const SizedBox(height: 12),
                        Text(
                          query.text.isNotEmpty || category != null
                              ? 'No matches'
                              : switch (section) {
                                  Section.favorites =>
                                    'Star records to find them here',
                                  Section.reused =>
                                    'No repeated login passwords',
                                  _ => 'No items here yet',
                                },
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (query.text.isNotEmpty || category != null)
                          TextButton(
                            onPressed: () => go(section),
                            child: const Text('Clear filters'),
                          ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  key: ValueKey(section),
                  padding: const EdgeInsets.only(bottom: 94),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(indent: 66),
                  itemBuilder: (context, i) {
                    final r = filtered[i];
                    final selected = wide && current?.key == r.key;
                    return Material(
                      color: selected ? mint : Colors.transparent,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 3,
                        ),
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            color: r.kind.tint.withValues(alpha: .09),
                          ),
                          child: Icon(
                            r.kind.icon,
                            size: 21,
                            color: r.kind.tint,
                          ),
                        ),
                        title: Text(
                          r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          r.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: caption,
                        ),
                        trailing: r.favorite
                            ? const Icon(Icons.star, color: brass, size: 18)
                            : r.protected
                            ? const Icon(Icons.lock_outline, size: 18)
                            : null,
                        selected: selected,
                        onTap: () => showRecord(r, wide),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
    if (!wide) return list;
    return Row(
      children: [
        SizedBox(width: 348, child: list),
        const VerticalDivider(width: 1),
        Expanded(
          child: ColoredBox(
            color: Colors.white,
            child: current == null
                ? const Center(child: Text('Select a record', style: caption))
                : Inspector(
                    current,
                    key: ValueKey(current.key),
                    reused:
                        current.kind == Kind.login &&
                        index.reused.contains(current.id),
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AuthService>().vaultData;
    if (data == null) return const SizedBox();
    catalogFor(data);
    final wide =
        MediaQuery.sizeOf(context).width >= 940 &&
        MediaQuery.textScalerOf(context).scale(14) < 19;
    const tabs = [
      Section.all,
      Section.favorites,
      Section.generator,
      Section.settings,
    ];
    final tab = tabs.contains(section) ? tabs.indexOf(section) : 0;
    final main = Column(
      children: [
        if (!wide &&
            !tool &&
            section != Section.favorites &&
            MediaQuery.viewInsetsOf(context).bottom == 0)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                for (final s in [
                  Section.all,
                  Section.passwords,
                  Section.banks,
                  Section.cards,
                  Section.notes,
                  Section.reused,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(s.label),
                      selected: s == section,
                      onSelected: (_) => go(s),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: switch (section) {
            Section.generator => const GeneratorScreen(),
            Section.settings => const SettingsScreen(),
            _ => records(wide),
          },
        ),
      ],
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): search,
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            create(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: wide
              ? null
              : AppBar(
                  title: Text(
                    section == Section.all ? 'Aegis Vault' : section.label,
                  ),
                  actions: const [LockButton()],
                ),
          body: SafeArea(
            child: wide
                ? Row(
                    children: [
                      sidebar(),
                      Expanded(
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(section.label, style: heading),
                                  ),
                                  if (!tool)
                                    FilledButton.icon(
                                      onPressed: () => create(),
                                      icon: const Icon(Icons.add),
                                      label: const Text('New item'),
                                    ),
                                  const SizedBox(width: 12),
                                  const LockButton(),
                                ],
                              ),
                            ),
                            const Divider(),
                            Expanded(child: main),
                          ],
                        ),
                      ),
                    ],
                  )
                : main,
          ),
          floatingActionButton:
              wide || tool || MediaQuery.viewInsetsOf(context).bottom > 0
              ? null
              : FloatingActionButton(
                  tooltip: 'New item',
                  backgroundColor: pine,
                  foregroundColor: Colors.white,
                  onPressed: () => create(),
                  child: const Icon(Icons.add),
                ),
          bottomNavigationBar:
              wide || MediaQuery.viewInsetsOf(context).bottom > 0
              ? null
              : NavigationBar(
                  selectedIndex: tab,
                  onDestinationSelected: (i) => go(tabs[i]),
                  destinations: [
                    for (final s in tabs)
                      NavigationDestination(
                        icon: Icon(s.icon),
                        label: s == Section.all ? 'Vault' : s.label,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
