// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../models/score_models.dart';
import '../../theme/theme.dart';

class PageManagerSheet extends StatefulWidget {
  final ScoreItem score;
  final int currentPageIndex;
  final bool cropMargins;
  final ValueChanged<List<int>> onUpdatePageOrder;
  final VoidCallback onToggleCrop;
  final ValueChanged<int> onJumpToPage;
  final ValueChanged<String> onAddBookmark;

  const PageManagerSheet({
    super.key,
    required this.score,
    required this.currentPageIndex,
    required this.cropMargins,
    required this.onUpdatePageOrder,
    required this.onToggleCrop,
    required this.onJumpToPage,
    required this.onAddBookmark,
  });

  @override
  State<PageManagerSheet> createState() => _PageManagerSheetState();
}

class _PageManagerSheetState extends State<PageManagerSheet> {
  late List<int> _order = List<int>.from(widget.score.pageOrder);
  final TextEditingController _bmController = TextEditingController();

  @override
  void dispose() {
    _bmController.dispose();
    super.dispose();
  }

  void _moveUp(int index) {
    if (index <= 0) return;
    setState(() {
      final item = _order.removeAt(index);
      _order.insert(index - 1, item);
    });
    widget.onUpdatePageOrder(_order);
  }

  void _duplicate(int index) {
    setState(() {
      _order.insert(index + 1, _order[index]);
    });
    widget.onUpdatePageOrder(_order);
  }

  void _remove(int index) {
    if (_order.length <= 1) return;
    setState(() {
      _order.removeAt(index);
    });
    widget.onUpdatePageOrder(_order);
  }

  void _resetOrder() {
    final fresh = List<int>.generate(
      widget.score.totalSourcePages,
      (i) => i,
    );
    setState(() => _order = fresh);
    widget.onUpdatePageOrder(fresh);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTheme.spacingMd,
        AppTheme.spacingMd,
        AppTheme.spacingMd,
        AppTheme.spacingMd + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pages, Crop & Bookmarks',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: _resetOrder,
                child: const Text('Reset Order'),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto-Crop Page Margins'),
            subtitle: const Text('Trim excess white borders around staves'),
            value: widget.cropMargins,
            onChanged: (_) => widget.onToggleCrop(),
          ),
          const Divider(),
          const SizedBox(height: AppTheme.spacingSm),
          Text('Bookmarks', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppTheme.spacingXs),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bmController,
                  decoration: InputDecoration(
                    hintText:
                        'Add bookmark on p.${widget.currentPageIndex + 1}...',
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingSm),
              FilledButton(
                onPressed: () {
                  final text = _bmController.text.trim();
                  if (text.isEmpty) return;
                  widget.onAddBookmark(text);
                  _bmController.clear();
                },
                child: const Text('Add'),
              ),
            ],
          ),
          if (widget.score.bookmarks.isNotEmpty) ...[
            const SizedBox(height: AppTheme.spacingSm),
            Wrap(
              spacing: AppTheme.spacingXs,
              runSpacing: AppTheme.spacingXs,
              children: widget.score.bookmarks.map((bm) {
                return ActionChip(
                  avatar: const Icon(
                    Icons.bookmark_rounded,
                    size: AppTheme.iconXs,
                  ),
                  label: Text('${bm.label} (p.${bm.pageIndex + 1})'),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onJumpToPage(bm.pageIndex);
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            'Custom Page Sequence (${_order.length} pages)',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: AppTheme.spacingXs),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _order.length,
              itemBuilder: (context, index) {
                final sourcePage = _order[index];
                final isCurrent = index == widget.currentPageIndex;
                return ListTile(
                  dense: true,
                  selected: isCurrent,
                  selectedTileColor: colors.primaryContainer,
                  leading: Text(
                    '#${index + 1}',
                    style: theme.textTheme.labelMedium,
                  ),
                  title: Text('Source Page ${sourcePage + 1}'),
                  onTap: () {
                    Navigator.pop(context);
                    widget.onJumpToPage(index);
                  },
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_upward_rounded),
                        tooltip: 'Move page earlier',
                        onPressed: index > 0 ? () => _moveUp(index) : null,
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded),
                        tooltip: 'Repeat this page',
                        onPressed: () => _duplicate(index),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        tooltip: 'Cut page from sequence',
                        onPressed: _order.length > 1
                            ? () => _remove(index)
                            : null,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
