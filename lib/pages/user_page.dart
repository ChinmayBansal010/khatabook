import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../services/group_service.dart';
import '../widgets/edit_transaction_sheet.dart';
import '../widgets/skeleton.dart';

class UserPage extends StatefulWidget {
  final String userId;
  const UserPage({super.key, required this.userId});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> with SingleTickerProviderStateMixin {
  late DatabaseReference userRef;
  final TextEditingController noteController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  final FocusNode noteFocus = FocusNode();
  final FocusNode amountFocus = FocusNode();

  late AnimationController shakeController;
  late Animation<double> shakeAnimation;

  bool isAmountValid = false;

  @override
  void initState() {
    super.initState();
    shakeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -10), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10, end: 10), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 10, end: -10), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -10, end: 10), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 10, end: 0), weight: 1),
    ]).animate(shakeController);

    final uid = FirebaseAuth.instance.currentUser!.uid;
    userRef = FirebaseDatabase.instance.ref('$uid/users/${widget.userId}');
  }

  @override
  void dispose() {
    shakeController.dispose();
    noteFocus.dispose();
    amountFocus.dispose();
    noteController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> addTransaction(bool isCredit) async {
    if (!isAmountValid) {
      shakeController.forward(from: 0);
      HapticFeedback.vibrate();
      return;
    }

    int amount = int.tryParse(amountController.text) ?? 0;
    if (amount <= 0) return;

    if (isCredit) amount = -amount;

    final transRef = userRef.child('transactions').push();

    await transRef.set({
      "note": noteController.text.trim(),
      "amount": amount,
      "time": DateTime.now().toIso8601String(),
    });

    final balSnap = await userRef.child('balance').get();
    final currentBal = int.tryParse(balSnap.value.toString()) ?? 0;
    final newBalance = currentBal + amount;
    await userRef.child('balance').set(newBalance);
    
    final groupSnap = await userRef.child('groupId').get();
    if (groupSnap.value != null) {
      final groupId = groupSnap.value.toString();
      await updateGroupTotalBalance(groupId);
    }

    noteController.clear();
    amountController.clear();
    setState(() => isAmountValid = false);
    if(mounted) FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: StreamBuilder<DatabaseEvent>(
          stream: userRef.child('name').onValue,
          builder: (context, snapshot) {
            return Text(snapshot.data?.snapshot.value?.toString() ?? "Loading...");
          },
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: userRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildSkeletonLoading();
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final balance = data['balance'] ?? 0;
          Map<String, dynamic> transactions = {};

          final rawTransactions = data['transactions'];
          if (rawTransactions is Map) {
            transactions = Map<String, dynamic>.from(rawTransactions);
          } else if (rawTransactions is List) {
            for (int i = 0; i < rawTransactions.length; i++) {
              if (rawTransactions[i] != null) {
                transactions[i.toString()] = Map<String, dynamic>.from(rawTransactions[i]);
              }
            }
          }
          
          final transList = transactions.entries.toList()
            ..sort((a, b) {
              final ta = DateTime.parse(a.value['time']);
              final tb = DateTime.parse(b.value['time']);
              return tb.compareTo(ta);
            });

          return Column(
            children: [
              _buildBalanceHeader(balance),
              Expanded(
                child: transList.isEmpty 
                  ? _buildEmptyTransactions()
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: transList.length,
                      itemBuilder: (context, index) {
                        final entry = transList[index];
                        return _buildTransactionItem(entry.key, entry.value);
                      },
                    ),
              ),
              _buildInputArea(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Skeleton(height: 120, borderRadius: 24),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 5,
            itemBuilder: (context, index) {
              final isLeft = index % 2 == 0;
              return Align(
                alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Skeleton(
                    height: 60, 
                    width: MediaQuery.of(context).size.width * 0.6,
                    borderRadius: 16,
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          child: const Column(
            children: [
              Skeleton(height: 50, borderRadius: 12),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Skeleton(height: 50, borderRadius: 12)),
                  SizedBox(width: 12),
                  Expanded(child: Skeleton(height: 50, borderRadius: 12)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceHeader(int balance) {
    final bool owesYou = balance >= 0;
    final Color color = owesYou ? const Color(0xFFFF4D4D) : const Color(0xFF00C853);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Text(
            owesYou ? "THEY OWE YOU" : "YOU OWE THEM",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "₹${balance.abs()}",
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(String id, Map<dynamic, dynamic> tx) {
    final int amount = tx['amount'] ?? 0;
    final bool isCredit = amount < 0; // Negative amount means "Taken" (Green)
    final time = DateTime.parse(tx['time']);
    final formattedTime = DateFormat('MMM dd, hh:mm a').format(time);

    return Align(
      alignment: isCredit ? Alignment.centerLeft : Alignment.centerRight,
      child: GestureDetector(
        onLongPress: () {
          HapticFeedback.mediumImpact();
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (_) => EditTransactionSheet(
              userId: widget.userId,
              transactionId: id,
              oldData: Map<String, dynamic>.from(tx),
            ),
          );
        },
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isCredit ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: isCredit ? Radius.zero : const Radius.circular(16),
              bottomRight: isCredit ? const Radius.circular(16) : Radius.zero,
            ),
          ),
          child: Column(
            crossAxisAlignment: isCredit ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Text(
                "₹${amount.abs()}",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: isCredit ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                ),
              ),
              if (tx['note'] != null && tx['note'].toString().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  tx['note'],
                  style: TextStyle(
                    fontSize: 14,
                    color: isCredit ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                formattedTime,
                style: TextStyle(
                  fontSize: 10,
                  color: (isCredit ? const Color(0xFF2E7D32) : const Color(0xFFC62828)).withValues(alpha: 0.5),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: noteController,
                  focusNode: noteFocus,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => FocusScope.of(context).requestFocus(amountFocus),
                  decoration: InputDecoration(
                    hintText: "What's this for?",
                    hintStyle: TextStyle(fontSize: 14, color: Colors.grey[400]),
                    prefixIcon: const Icon(Icons.edit_note_rounded, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 1,
                child: AnimatedBuilder(
                  animation: shakeAnimation,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(shakeAnimation.value, 0),
                    child: child,
                  ),
                  child: TextField(
                    controller: amountController,
                    focusNode: amountFocus,
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      setState(() {
                        isAmountValid = int.tryParse(value) != null && int.parse(value) > 0;
                      });
                    },
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      hintText: "₹ 0",
                      hintStyle: TextStyle(fontSize: 14, color: Colors.grey[400]),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => addTransaction(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text("I RECEIVED"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => addTransaction(false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF4D4D),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text("I GAVE"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactions() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded, size: 64, color: Colors.grey[200]),
          const SizedBox(height: 16),
          Text(
            "No transactions yet",
            style: TextStyle(color: Colors.grey[400], fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
