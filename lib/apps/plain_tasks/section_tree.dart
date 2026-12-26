import 'package:flutter/material.dart';
import 'document.dart';
import '../../theme.dart' show accent, roseWash;
import '../../l10n/l10n.dart';

class CategoryNode {
  CategoryNode(this.title, this.list, this.address, this.level);
  final String title, list, address;
  final int level;
  TaskGroup? group;
  final List<CategoryNode> children = [];
}

List<CategoryNode> categoryTree(TodoDocument document) {
  final roots = <CategoryNode>[];
  final nodes = <String, CategoryNode>{};
  for (final group in document.displayGroups) {
    var node = nodes[group.list];
    if (node == null) {
      node = CategoryNode(group.list, group.list, group.list, 0);
      roots.add(node);
      nodes[group.list] = node;
    }
    final path = group.address
        .substring(group.list.length)
        .split('/')
        .where((s) => s.isNotEmpty)
        .toList();
    var address = group.list;
    for (var i = 0; i < group.headings.length; i++) {
      address = '$address/${path[i]}';
      var child = nodes[address];
      if (child == null) {
        child = CategoryNode(group.headings[i], group.list, address, i + 1);
        node!.children.add(child);
        nodes[address] = child;
      }
      node = child;
    }
    node!.group = group;
  }
  return roots;
}

class SectionTree extends StatefulWidget {
  const SectionTree({
    super.key,
    required this.document,
    required this.onSelected,
    this.selected,
    this.onAdd,
    this.onRename,
    this.onDelete,
    this.onlyList,
  });
  final TodoDocument document;
  final String? selected, onlyList;
  final ValueChanged<CategoryNode> onSelected;
  final ValueChanged<CategoryNode>? onAdd;

  /// Renaming and deleting are offered from a ⋮ menu on each row.
  final ValueChanged<CategoryNode>? onRename, onDelete;
  @override
  State<SectionTree> createState() => _SectionTreeState();
}

class _SectionTreeState extends State<SectionTree> {
  final folded = <String>{};
  @override
  Widget build(BuildContext context) {
    final nodes = <CategoryNode>[];
    void walk(CategoryNode node) {
      nodes.add(node);
      if (!folded.contains(node.address)) {
        for (final child in node.children) {
          walk(child);
        }
      }
    }

    for (final root in categoryTree(widget.document)) {
      if (widget.onlyList == null || root.list == widget.onlyList) walk(root);
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: nodes.length,
      itemBuilder: (context, i) {
        final node = nodes[i];
        return Padding(
          padding: EdgeInsets.only(left: node.level * 10.0),
          child: Material(
            color: node.address == widget.selected
                ? roseWash
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                if (node.children.isNotEmpty)
                  IconButton(
                    tooltip: folded.contains(node.address)
                        ? tr.moveTreeExpand(name: node.title)
                        : tr.moveTreeCollapse(name: node.title),
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 38,
                    ),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      folded.contains(node.address)
                          ? Icons.chevron_right
                          : Icons.expand_more,
                      size: 18,
                    ),
                    onPressed: () => setState(() {
                      if (!folded.add(node.address)) {
                        folded.remove(node.address);
                      }
                    }),
                  )
                else
                  const SizedBox(width: 28),
                Expanded(
                  child: InkWell(
                    onTap: node.group == null
                        ? null
                        : () => widget.onSelected(node),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Icon(
                            node.level == 0
                                ? Icons.list_alt_rounded
                                : Icons.segment,
                            size: 15,
                            color: accent,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Tooltip(
                              message: node.title,
                              child: Text(
                                node.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: node.level == 0
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (widget.onAdd != null &&
                    node.level < 3 &&
                    node.group != null)
                  IconButton(
                    tooltip: node.level == 0
                        ? tr.folderAdd(name: node.title)
                        : tr.subfolderAdd(name: node.title),
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 38,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => widget.onAdd!(node),
                    icon: const Icon(Icons.add, size: 16),
                  ),
                if ((widget.onRename != null || widget.onDelete != null) &&
                    node.group != null)
                  PopupMenuButton<String>(
                    tooltip: tr.tasksOptionsFor(name: node.title),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 170),
                    icon: const Icon(Icons.more_vert_rounded, size: 17),
                    onSelected: (action) => action == 'rename'
                        ? widget.onRename?.call(node)
                        : widget.onDelete?.call(node),
                    itemBuilder: (_) => [
                      if (widget.onRename != null)
                        PopupMenuItem(
                          value: 'rename',
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.edit_rounded),
                            title: Text(tr.commonRename),
                          ),
                        ),
                      if (widget.onDelete != null)
                        PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.delete_outline_rounded),
                            title: Text(
                              node.level == 0
                                  ? tr.tasksDeleteList
                                  : tr.tasksDeleteFolder,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
