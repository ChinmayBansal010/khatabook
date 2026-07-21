import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

import '../services/group_service.dart';
import '../widgets/move_to_group_sheet.dart';

class UserActionsSheet extends StatelessWidget {
  final String userId;
  final String currentName;
  final bool isPinned;
  final String? groupId;

  const UserActionsSheet({
    super.key,
    required this.userId,
    required this.currentName,
    this.isPinned = false,
    this.groupId,
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseDatabase.instance.ref(uid);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    child: Text(currentName[0].toUpperCase(), style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      currentName,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            _buildActionItem(
              context,
              icon: Icons.edit_outlined,
              label: "Rename User",
              onTap: () => _showRenameDialog(context, db),
            ),
            _buildActionItem(
              context,
              icon: isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              label: isPinned ? "Unpin from Top" : "Pin to Top",
              onTap: () async {
                await db.child('users/$userId/pinned').set(!isPinned);
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (groupId != null) ...[
              _buildActionItem(
                context,
                icon: Icons.group_off_outlined,
                label: "Remove from Group",
                onTap: () => _showRemoveFromGroupDialog(context, uid),
              ),
              _buildActionItem(
                context,
                icon: Icons.swap_horiz_rounded,
                label: "Move to Another Group",
                onTap: () {
                  Navigator.pop(context);
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (_) => MoveToGroupSheet(
                      userId: userId,
                      currentGroupId: groupId!,
                    ),
                  );
                },
              ),
            ],
            _buildActionItem(
              context,
              icon: Icons.delete_outline_rounded,
              label: "Delete User",
              color: Colors.redAccent,
              onTap: () => _showDeleteDialog(context, db),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap, Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.grey[700]),
      title: Text(
        label,
        style: TextStyle(
          color: color ?? const Color(0xFF1A1A1A),
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
    );
  }

  void _showRenameDialog(BuildContext context, DatabaseReference db) {
    Navigator.pop(context);
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Rename User"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: "New Name"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await db.child('users/$userId/name').set(newName);
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showRemoveFromGroupDialog(BuildContext context, String uid) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Remove from group?"),
        content: const Text("This user will be moved back to your main contact list. Transactions will be kept."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final db = FirebaseDatabase.instance.ref(uid);
              await db.child('groups/$groupId/members/$userId').remove();
              await db.child('users/$userId/groupId').remove();
              updateGroupTotalBalance(groupId!);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Remove"),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, DatabaseReference db) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Delete User?"),
        content: const Text("This will permanently delete the user and all their history. This cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              if (groupId != null) {
                await db.child('groups/$groupId/members/$userId').remove();
                updateGroupTotalBalance(groupId!);
              }
              await db.child('users/$userId').remove();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}
