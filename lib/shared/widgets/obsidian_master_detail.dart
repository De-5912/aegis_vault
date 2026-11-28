import 'package:flutter/material.dart';
import '../../app/tokens.dart';
import 'responsive_layout.dart';

class ObsidianMasterDetail<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final Widget Function(BuildContext context, T item, bool isSelected) itemListTile;
  final Widget Function(BuildContext context, T? selectedItem) detailBuilder;
  final Widget? filterHeader;
  final Widget? floatingActionButton;
  final String emptyText;
  final IconData emptyIcon;

  const ObsidianMasterDetail({
    super.key,
    required this.title,
    required this.items,
    required this.itemListTile,
    required this.detailBuilder,
    this.filterHeader,
    this.floatingActionButton,
    this.emptyText = 'No items found',
    this.emptyIcon = Icons.inbox_outlined,
  });

  @override
  State<ObsidianMasterDetail<T>> createState() => _ObsidianMasterDetailState<T>();
}

class _ObsidianMasterDetailState<T> extends State<ObsidianMasterDetail<T>> {
  T? _selectedItem;

  @override
  void initState() {
    super.initState();
    if (widget.items.isNotEmpty) {
      _selectedItem = widget.items.first;
    }
  }

  @override
  void didUpdateWidget(covariant ObsidianMasterDetail<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isNotEmpty) {
      if (_selectedItem == null || !widget.items.contains(_selectedItem)) {
        _selectedItem = widget.items.first;
      }
    } else {
      _selectedItem = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveLayout.isDesktop(context) || ResponsiveLayout.isTablet(context);

    if (!isDesktop) {
      // Mobile Single Panel View
      return Scaffold(
        body: Column(
          children: [
            if (widget.filterHeader != null) widget.filterHeader!,
            Expanded(
              child: widget.items.isEmpty
                  ? _buildEmptyView()
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: widget.items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = widget.items[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: ObsidianTokens.midnight,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                              ),
                              builder: (_) => DraggableScrollableSheet(
                                initialChildSize: 0.85,
                                maxChildSize: 0.95,
                                minChildSize: 0.5,
                                expand: false,
                                builder: (context, scrollController) {
                                  return SingleChildScrollView(
                                    controller: scrollController,
                                    padding: const EdgeInsets.all(24),
                                    child: widget.detailBuilder(context, item),
                                  );
                                },
                              ),
                            );
                          },
                          child: widget.itemListTile(context, item, false),
                        );
                      },
                    ),
            ),
          ],
        ),
        floatingActionButton: widget.floatingActionButton,
      );
    }

    // Desktop Dual-Region Master-Detail Workspace
    return Scaffold(
      body: Row(
        children: [
          // Master Left Content List (Width 360-400px)
          SizedBox(
            width: 380,
            child: Column(
              children: [
                if (widget.filterHeader != null) widget.filterHeader!,
                Expanded(
                  child: widget.items.isEmpty
                      ? _buildEmptyView()
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: widget.items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = widget.items[index];
                            final isSelected = item == _selectedItem;

                            return InkWell(
                              borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
                              onTap: () {
                                setState(() {
                                  _selectedItem = item;
                                });
                              },
                              child: widget.itemListTile(context, item, isSelected),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1, color: ObsidianTokens.slateBorder),

          // Detail Right Content Inspector Panel
          Expanded(
            child: Container(
              color: ObsidianTokens.obsidian,
              child: _selectedItem == null
                  ? _buildEmptySelectionView()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: widget.detailBuilder(context, _selectedItem),
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.floatingActionButton,
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(widget.emptyIcon, size: 64, color: ObsidianTokens.mutedSilver.withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text(widget.emptyText, style: const TextStyle(fontSize: 16, color: ObsidianTokens.mutedSilver)),
        ],
      ),
    );
  }

  Widget _buildEmptySelectionView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.touch_app_outlined, size: 64, color: ObsidianTokens.mutedSilver),
          SizedBox(height: 16),
          Text('Select an item from the left panel to inspect details', style: TextStyle(fontSize: 16, color: ObsidianTokens.mutedSilver)),
        ],
      ),
    );
  }
}
