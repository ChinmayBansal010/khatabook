import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class EditTransactionSheet extends StatefulWidget {
  final String userId;
  final String transactionId;
  final Map<String, dynamic> oldData;

  const EditTransactionSheet({
    super.key,
    required this.userId,
    required this.transactionId,
    required this.oldData,
  });

  @override
  State<EditTransactionSheet> createState() => _EditTransactionSheetState();
}

class _EditTransactionSheetState extends State<EditTransactionSheet> {
  late TextEditingController noteController;
  late TextEditingController amountController;

  @override
  void initState() {
    super.initState();
    noteController = TextEditingController(text: widget.oldData['note']);
    amountController = TextEditingController(
      text: widget.oldData['amount'].abs().toString(),
    );
  }

  @override
  void dispose() {
    noteController.dispose();
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseDatabase.instance.ref(uid);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const Text(
            "Edit Transaction",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: noteController,
            decoration: const InputDecoration(
              labelText: "Note",
              prefixIcon: Icon(Icons.edit_note_rounded),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "Amount",
              prefixIcon: Icon(Icons.currency_rupee_rounded),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () async {
              final newAmountStr = amountController.text.trim();
              final newAmount = int.tryParse(newAmountStr);
              if (newAmount == null || newAmount <= 0) return;

              final wasCredit = widget.oldData['amount'] < 0;
              final signedNewAmount = wasCredit ? -newAmount : newAmount;

              final oldAmount = widget.oldData['amount'];
              final delta = signedNewAmount - oldAmount;

              await db.child('users/${widget.userId}/transactions/${widget.transactionId}').update({
                "note": noteController.text.trim(),
                "amount": signedNewAmount,
              });

              final balSnap = await db.child('users/${widget.userId}/balance').get();
              final bal = int.tryParse(balSnap.value.toString()) ?? 0;
              await db.child('users/${widget.userId}/balance').set(bal + delta);

              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Save Changes"),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => _confirmDelete(context, db),
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            label: const Text("Delete Transaction", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, DatabaseReference db) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Delete Transaction?"),
        content: const Text("This entry will be permanently removed. This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final txAmount = widget.oldData['amount'];
              await db.child('users/${widget.userId}/transactions/${widget.transactionId}').remove();
              
              final balSnap = await db.child('users/${widget.userId}/balance').get();
              final bal = int.tryParse(balSnap.value.toString()) ?? 0;
              await db.child('users/${widget.userId}/balance').set(bal - txAmount);

              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}
