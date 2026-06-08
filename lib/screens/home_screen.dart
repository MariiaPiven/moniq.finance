import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'add_transaction_screen.dart';
import '../database_helper.dart';

class Transaction {
  
  final int id;
  final double amount;
  final String category;
  final DateTime date;
  final bool isIncome;
  final String comment;

  Transaction({required this.id, required this.amount, required this.category, required this.date, required this.isIncome,required this.comment});
}

class HomeScreen extends StatefulWidget {
  final int userId;
  const HomeScreen({super.key, required this.userId});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _balance = 0.0;
  final List<Transaction> _history = [];

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  // ОНОВЛЕНА ФУНКЦІЯ: Читаємо правильну колонку type
  Future<void> _loadTransactions() async {
    try {
      final rows = await DatabaseHelper.getTransactions(widget.userId);
      double balance = 0;
      
      final List<Transaction> loaded = rows.map((r) {
        double amount = (r['amount'] as num).toDouble();
        String category = r['category']?.toString() ?? 'Без категорії';
        
        DateTime date;
        if (r['date'] is DateTime) {
          date = r['date'] as DateTime;
        } else {
          date = DateTime.tryParse(r['date']?.toString() ?? '') ?? DateTime.now();
        }
        
        // Робимо розумну перевірку: шукаємо або is_income, або type
        bool isIncome = true;
        if (r.containsKey('is_income') && r['is_income'] != null) {
          var raw = r['is_income'];
          isIncome = raw == true || raw == 1 || raw == '1';
        } else if (r.containsKey('type') && r['type'] != null) {
          isIncome = r['type'] == 'income';
        }

        return Transaction(
          id: r['id'] as int? ?? 0,
          amount: amount,
          category: category,
          date: date,
          isIncome: isIncome,
          comment: r['comment']?.toString() ?? '',
        );
      }).toList();

      for (var t in loaded) {
        balance += t.isIncome ? t.amount : -t.amount;
      }

      setState(() {
        _history.clear();
        _history.addAll(loaded);
        _balance = balance < 0 ? 0 : balance;
      });
      
      debugPrint("Транзакцій успішно завантажено: ${_history.length}, Поточний Баланс: $_balance");
    } catch (e, stackTrace) {
      debugPrint("Помилка в _loadTransactions: $e");
      debugPrint("Стек помилки: $stackTrace");
    }
  }
  void _deleteTransaction(int id) async {
  await DatabaseHelper.deleteTransaction(id);
  _loadTransactions();
}

void _confirmDelete(Transaction item) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Видалити транзакцію?"),
      content: Text('${item.category} — ${item.amount.toStringAsFixed(0)} ₴'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Скасувати")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () {
            Navigator.pop(context);
            _deleteTransaction(item.id);
          },
          child: const Text("Видалити", style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}
  // ОНОВЛЕНА ФУНКЦІЯ: Зберігаємо суму по модулю та передаємо type
// ОНОВЛЕНА ФУНКЦІЯ: Передаємо дані у форматі Map
void _addTransaction(double signedAmount, String category, DateTime date, String comment) async {
    bool isIncome = signedAmount >= 0;
    double finalAmount = signedAmount.abs(); 

    try {
      await DatabaseHelper.insertTransaction(widget.userId, {
        'amount': finalAmount,
        'category': category,
        'date': date, // ПЕРЕДАЄМО DATETIME (це прибере помилку String is not a subtype of DateTime)
        'is_income': isIncome ? 1 : 0, 
        'type': isIncome ? 'income' : 'expense',
        'comment': comment, // ✅ // Про всяк випадок додаємо обидва варіанти, залежно від того, як у вас у базі
      });
      
      _loadTransactions();
    } catch (e) {
      debugPrint("Помилка при виконанні insertTransaction: $e");
    }
  }
  void _showTypeSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Оберіть операцію", textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDialogOption("Надходження", Colors.green, Icons.add, true),
            const Divider(),
            _buildDialogOption("Витрата", Colors.redAccent, Icons.remove, false),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogOption(String title, Color color, IconData icon, bool income) {
    return ListTile(
      leading: CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white)),
      title: Text(title),
      onTap: () async {
        Navigator.pop(context);
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AddTransactionScreen(isIncomeInitial: income, userId: widget.userId)),
        );
        if (result != null && result is Map) {
          _addTransaction(
            result['amount'],
            result['category'],
            result['date'],
            result['comment'] ?? '',
          );
        }
      },
    );
  }

 @override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: const Color(0xFFE8F5E9),
    appBar: AppBar(
      title: Text("Moniq  Finance", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.green[900])),
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
    ),
    body: Column(
      children: [
        const SizedBox(height: 10),
        _buildBalanceCard(),
        const SizedBox(height: 30),
        _buildMainButton(),
        const SizedBox(height: 25),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text("Історія операцій", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green[900]))
          ),
        ),
        Expanded(
          child: _history.isEmpty
            ? Center(child: Text("Історія порожня", style: TextStyle(color: Colors.green[700]?.withOpacity(0.5))))
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                itemCount: _history.length,
                itemBuilder: (context, index) {
                  final item = _history[index];
                  return GestureDetector(
                    onLongPress: () => _confirmDelete(item), // ✅ довгий тап = видалення
                    child: Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        leading: Icon(
                          item.isIncome ? Icons.add_circle : Icons.remove_circle,
                          color: item.isIncome ? Colors.green : Colors.red,
                        ),
                        title: Text(item.category, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('dd.MM.yyyy').format(item.date)),
                            if (item.comment.isNotEmpty) // ✅ коментар тільки якщо є
                              Text(
                                item.comment,
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                        trailing: Text(
                          "${item.isIncome ? '+' : '-'}${item.amount.toStringAsFixed(0)} ₴",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: item.isIncome ? Colors.green[700] : Colors.redAccent,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
        ),
      ],
    ),
  );
}

Widget _buildBalanceCard() {
  return Container(
    width: 320, padding: const EdgeInsets.all(25),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF6B8E61), Color(0xFF4C6B45)]),
      borderRadius: BorderRadius.circular(25)
    ),
    child: Column(children: [
      const Text("Ваш поточний баланс", style: TextStyle(color: Colors.white70)),
      Text("${_balance.toStringAsFixed(0)} ₴", style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
    ]),
  );
}

Widget _buildMainButton() {
  return ElevatedButton(
    onPressed: _showTypeSelectionDialog,
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF3E4E3A),
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))
    ),
    child: const Text("ДОДАТИ ОПЕРАЦІЮ"),
  );
}
}