import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database_helper.dart';

class AddTransactionScreen extends StatefulWidget {
  final bool isIncomeInitial;
    final int userId; // ✅ додати
   const AddTransactionScreen({super.key, required this.isIncomeInitial, required this.userId});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late bool isIncome;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  DateTime selectedDate = DateTime.now();
  String? selectedCategory;

  List<Map<String, dynamic>> incomeCategories = [
    {'name': 'Зарплата', 'icon': Icons.payments, 'color': Colors.blue},
    {'name': 'Подарунок', 'icon': Icons.card_giftcard, 'color': Colors.pink},
    {'name': 'Відсотки', 'icon': Icons.trending_up, 'color': Colors.green},
  ];

  List<Map<String, dynamic>> expenseCategories = [
    {'name': 'Їжа', 'icon': Icons.restaurant, 'color': Colors.orange},
    {'name': 'Транспорт', 'icon': Icons.directions_car, 'color': Colors.blue},
    {'name': 'Покупки', 'icon': Icons.shopping_bag, 'color': Colors.purple},
  ];
List<Map<String, dynamic>> _customExpenseCategories = [];
List<Map<String, dynamic>> _customIncomeCategories = [];
  @override
  void initState() {
    super.initState();
    isIncome = widget.isIncomeInitial;
      _loadCustomCategories();
  }
 Future<void> _loadCustomCategories() async {
  final expense = await DatabaseHelper.getCustomCategories(widget.userId, 'expense');
  final income = await DatabaseHelper.getCustomCategories(widget.userId, 'income');
  setState(() {
    for (var c in expense) {
      expenseCategories.add({
        'name': c['name'],
        'emoji': c['emoji'],
        'icon': null,
        'color': Colors.teal,
        'isCustom': true, // ✅
      });
    }
    for (var c in income) {
      incomeCategories.add({
        'name': c['name'],
        'emoji': c['emoji'],
        'icon': null,
        'color': Colors.teal,
        'isCustom': true, // ✅
      });
    }
  });
}

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != selectedDate) {
      setState(() => selectedDate = picked);
    }
  }
  final List<String> _availableEmojis = [
  '🍕', '🍔', '🚗', '🚌', '🛒', '👗', '💊', '🏥', '🎮', '🎬',
  '✈️', '🏨', '📚', '🎓', '💪', '🐾', '🏠', '💡', '📱', '💻',
  '🎁', '💰', '📈', '🍺', '☕', '🌿', '🧴', '🎵', '⚽', '🌟',
];

 void _addNewCategory() {
  TextEditingController nameController = TextEditingController();
  String selectedEmoji = '🌟'; // емодзі за замовчуванням

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text("Нова категорія"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(hintText: "Назва категорії"),
              ),
              const SizedBox(height: 16),
              const Text("Оберіть емодзі:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableEmojis.map((emoji) {
                  bool isSelected = selectedEmoji == emoji;
                  return GestureDetector(
                    onTap: () => setDialogState(() => selectedEmoji = emoji),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.teal.withOpacity(0.3) : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? Colors.teal : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Скасувати")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                String type = isIncome ? 'income' : 'expense';
                await DatabaseHelper.insertCustomCategory(widget.userId, nameController.text, type, selectedEmoji);
                setState(() {
                  var newCat = {
                    'name': nameController.text,
                    'emoji': selectedEmoji,
                    'icon': null,
                    'color': Colors.teal,
                    'isCustom': true, // ✅ позначаємо що це кастомна
                  };
                  isIncome ? incomeCategories.add(newCat) : expenseCategories.add(newCat);
                });
                Navigator.pop(context);
              }
            },
            child: const Text("Додати"),
          ),
        ],
      ),
    ),
  );
}

// ✅ Діалог видалення категорії (довгий тап на категорію)
void _confirmDeleteCategory(Map<String, dynamic> cat) {
  if (cat['isCustom'] != true) return; // стандартні не видаляємо

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Видалити категорію?"),
      content: Text('Категорія "${cat['name']}" буде видалена.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Скасувати")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () async {
            String type = isIncome ? 'income' : 'expense';
            await DatabaseHelper.deleteCustomCategory(widget.userId, cat['name'], type);
            setState(() {
              if (isIncome) {
                incomeCategories.removeWhere((c) => c['name'] == cat['name']);
              } else {
                expenseCategories.removeWhere((c) => c['name'] == cat['name']);
              }
              if (selectedCategory == cat['name']) selectedCategory = null;
            });
            Navigator.pop(context);
          },
          child: const Text("Видалити", style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> currentCategories = isIncome ? incomeCategories : expenseCategories;

    return Scaffold(
      backgroundColor: const Color(0xFF1B261A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Додати транзакцію", style: TextStyle(color: Colors.white)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTab("ВИТРАТИ", !isIncome),
                const SizedBox(width: 30),
                _buildTab("ДОХІД", isIncome),
              ],
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.only(left: 60),
              child: TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  hintText: "0",
                  hintStyle: TextStyle(color: Colors.white24),
                  suffixText: " UAH",
                  suffixStyle: TextStyle(color: Colors.green, fontSize: 20),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _selectDate(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_month, color: Colors.green, size: 20),
                    const SizedBox(width: 10),
                    Text(DateFormat('dd.MM.yyyy').format(selectedDate), style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 15),
              itemCount: currentCategories.length + 1,
              itemBuilder: (context, index) {
  if (index < currentCategories.length) {
    var cat = currentCategories[index];
    bool isSelected = selectedCategory == cat['name'];
    bool hasEmoji = cat['emoji'] != null;

    return GestureDetector(
      onTap: () => setState(() => selectedCategory = cat['name']),
      onLongPress: () => _confirmDeleteCategory(cat), // ✅ довгий тап = видалення
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: isSelected ? cat['color'] : cat['color'].withOpacity(0.2),
            child: hasEmoji
                ? Text(cat['emoji'], style: const TextStyle(fontSize: 22)) // ✅ емодзі
                : Icon(cat['icon'], color: Colors.white),
          ),
          const SizedBox(height: 5),
          Text(cat['name'], style: const TextStyle(color: Colors.white, fontSize: 11), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  } else {
    // кнопка "Більше" — без змін
    return GestureDetector(
      onTap: _addNewCategory,
      child: Column(
        children: [
          CircleAvatar(radius: 28, backgroundColor: Colors.white10, child: const Icon(Icons.add, color: Colors.white)),
          const SizedBox(height: 5),
          const Text("Більше", style: TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }
},
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _commentController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: "Коментувати...",
                hintStyle: TextStyle(color: Colors.white24),
                prefixIcon: Icon(Icons.edit_note, color: Colors.white38),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B8E61), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: () {
                  double amount = double.tryParse(_amountController.text) ?? 0;
                  // ПЕРЕДАЄМО ДАТУ НАЗАД
                  Navigator.pop(context, {
                    'amount': isIncome ? amount : -amount,
                    'category': selectedCategory ?? (isIncome ? "Дохід" : "Витрата"),
                    'date': selectedDate, 
                    'comment': _commentController.text,
                  });
                },
                child: const Text("ДОДАТИ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String text, bool active) {
    return GestureDetector(
      onTap: () => setState(() { isIncome = (text == "ДОХІД"); selectedCategory = null; }),
      child: Column(
        children: [
          Text(text, style: TextStyle(color: active ? Colors.white : Colors.white38, fontWeight: FontWeight.bold)),
          if (active) Container(height: 2, width: 40, color: Colors.green, margin: const EdgeInsets.only(top: 4)),
        ],
      ),
    );
  }
}