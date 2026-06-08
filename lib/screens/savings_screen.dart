import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../database_helper.dart';

class SavingGoal {
  int? id;
  final String name;
  final String category;
  final String emoji;
  final double targetAmount;
  final String currency;
  double currentAmount;
  int displayedEmojiCount; 

  SavingGoal({
    this.id,
    required this.name,
    required this.category,
    required this.emoji,
    required this.targetAmount,
    required this.currency,
    this.currentAmount = 0,
    this.displayedEmojiCount = 0,
  });

  double get progress => (currentAmount / targetAmount).clamp(0.0, 1.0);
}

class SavingsScreen extends StatefulWidget {
  final VoidCallback onBackToHome; 
  final int userId;

  const SavingsScreen({super.key, required this.onBackToHome, required this.userId}); 

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  final List<SavingGoal> _goals = [];
  final int _maxEmojisPerJar = 40; 
  int? _activeGoalIndex;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    final rows = await DatabaseHelper.getGoals(widget.userId);
    setState(() {
      _goals.clear();
      _goals.addAll(rows.map((r) {
        double target = (r['target_amount'] as num).toDouble();
        double current = (r['current_amount'] as num).toDouble();
        
        // Вираховуємо правильну кількість емодзі миттєво на основі поточного балансу
        double progress = (current / target).clamp(0.0, 1.0);
        int correctEmojiCount = (progress * _maxEmojisPerJar).toInt();

        return SavingGoal(
          id: r['id'] as int?,
          name: r['name'] as String,
          category: r['category'] as String,
          emoji: r['emoji'] as String,
          targetAmount: target,
          currency: r['currency'] as String,
          currentAmount: current,
          // Замість старого значення з бази, підставляємо щойно розраховане
          displayedEmojiCount: correctEmojiCount, 
        );
      }));
    });
  }

  void _showCreateGoalDialog() {
    showDialog(
      context: context,
      builder: (context) => const CreateGoalDialog(),
    ).then((newGoal) async { 
      if (newGoal != null && newGoal is SavingGoal) {
        int? newId = await DatabaseHelper.insertGoal(widget.userId, {
          'name': newGoal.name,
          'category': newGoal.category,
          'emoji': newGoal.emoji,
          'target_amount': newGoal.targetAmount,
          'currency': newGoal.currency,
          'current_amount': newGoal.currentAmount,
          'displayed_emoji_count': newGoal.displayedEmojiCount,
        });

        if (newId != null) {
          _loadGoals(); 
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Помилка збереження! Перевірте підключення до бази.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  void _addMoney(int index) {
    TextEditingController amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Поповнити банку", textAlign: TextAlign.center),
        content: TextField(
          controller: amountController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: "Сума (${_goals[index].currency})",
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("СКАСУВАТИ", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green[800]),
            onPressed: () {
              // Замінюємо кому на крапку і тут теж, щоб не було помилок
              String amountText = amountController.text.replaceAll(',', '.');
              final amount = double.tryParse(amountText) ?? 0;
              
              if (amount > 0) {
                Navigator.pop(context); 
                
                setState(() {
                  _goals[index].currentAmount += amount;
                });

                final g = _goals[index];
                if (g.id != null) {
                  DatabaseHelper.updateGoal(g.id!, {
                    'current_amount': g.currentAmount,
                    'displayed_emoji_count': g.displayedEmojiCount,
                  });
                }

                _animateFallingEmojis(index);
              }
            },
            child: const Text("ПОПОВНИТИ", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _animateFallingEmojis(int goalIndex) async {
    int targetEmojis = (_goals[goalIndex].progress * _maxEmojisPerJar).toInt();
    
    while (_goals[goalIndex].displayedEmojiCount < targetEmojis) {
      await Future.delayed(const Duration(milliseconds: 150)); 
      if (!mounted) return;
      
      setState(() {
        _goals[goalIndex].displayedEmojiCount++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.green[900]),
          onPressed: () {
            if (_activeGoalIndex != null) {
              setState(() {
                _activeGoalIndex = null;
              });
            } else {
              widget.onBackToHome();
            }
          },
        ),
        title: Text(_activeGoalIndex != null ? _goals[_activeGoalIndex!].name : "Мої цілі", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.green[900])),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: _goals.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("🏺", style: TextStyle(fontSize: 80)),
                  const SizedBox(height: 10),
                  Text("У вас ще немає скарбничок", style: TextStyle(color: Colors.green[700], fontSize: 18)),
                ],
              ),
            )
          : (_activeGoalIndex != null ? _buildGoalDetail(_goals[_activeGoalIndex!], _activeGoalIndex!) : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _goals.length,
              itemBuilder: (context, index) {
                final goal = _goals[index];
                return _buildJarCard(goal, index);
              },
            )),
      floatingActionButton: _activeGoalIndex == null ? FloatingActionButton.extended(
        onPressed: _showCreateGoalDialog,
        backgroundColor: const Color(0xFF3E4E3A),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("СТВОРИТИ ЦІЛЬ", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ) : null,
    );
  }

  Widget _buildJarCard(SavingGoal goal, int index) {
    return Card(
      elevation: 4,
      shadowColor: Colors.green.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      margin: const EdgeInsets.only(bottom: 25),
      child: InkWell(
        borderRadius: BorderRadius.circular(25),
        onTap: () => setState(() => _activeGoalIndex = index),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(goal.name, style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                        Text(goal.category, style: TextStyle(color: Colors.grey[600])),
                      ],
                    ),
                  ),
                  Text("${(goal.progress * 100).toStringAsFixed(1)}%", style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green[800])),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                height: 200,
                width: 140,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.blueGrey.withOpacity(0.3), width: 4),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                    topLeft: Radius.circular(10),
                    topRight: Radius.circular(10),
                  ),
                  color: Colors.white,
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(36), bottomRight: Radius.circular(36)),
                  child: Stack(
                    children: [
                      Container(color: Colors.green.withOpacity(0.05)),
                      GridView.builder(
                        reverse: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(8),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5),
                        itemCount: goal.displayedEmojiCount,
                        itemBuilder: (context, idx) => FallingItem(emoji: goal.emoji),
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        bottom: 20,
                        child: Container(
                          width: 15,
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.5), borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text("${goal.currentAmount.toStringAsFixed(0)} ${goal.currency} / ${goal.targetAmount.toStringAsFixed(0)} ${goal.currency}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 15),
              ElevatedButton.icon(
                onPressed: goal.progress >= 1.0 ? null : () => _addMoney(index),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[100],
                  foregroundColor: Colors.green[900],
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                icon: const Icon(Icons.add_circle_outline),
                label: Text(goal.progress >= 1.0 ? "ЗІБРАНО!" : "ПОПОВНИТИ"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalDetail(SavingGoal goal, int index) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(goal.name, style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(goal.category, style: TextStyle(color: Colors.grey[600])),
                  const SizedBox(height: 20),
                  Center(child: Text(goal.emoji, style: const TextStyle(fontSize: 60))),
                  const SizedBox(height: 20),
                  Text("${goal.currentAmount.toStringAsFixed(0)} ${goal.currency} / ${goal.targetAmount.toStringAsFixed(0)} ${goal.currency}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(value: goal.progress, backgroundColor: Colors.grey[200], valueColor: AlwaysStoppedAnimation(Colors.green[700])),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: goal.progress >= 1.0 ? null : () => _addMoney(index),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green[800]),
                          child: Text(goal.progress >= 1.0 ? "ЗІБРАНО!" : "ПОПОВНИТИ", style: const TextStyle(color: Colors.white)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text("Видалити ціль?"),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c), child: const Text("СКАСУВАТИ")),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red[600]),
                                  onPressed: () {
                                    Navigator.pop(c);
                                    setState(() {
                                      final id = _goals[index].id;
                                      if (id != null) DatabaseHelper.deleteGoal(id);
                                      _goals.removeAt(index);
                                      _activeGoalIndex = null;
                                    });
                                  },
                                  child: const Text("ВИДАЛИТИ", style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                        },
                        child: const Text("ВИДАЛИТИ"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FallingItem extends StatelessWidget {
  final String emoji;
  const FallingItem({super.key, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: -200, end: 0), 
      duration: const Duration(milliseconds: 600),
      curve: Curves.bounceOut, 
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, value),
          child: child,
        );
      },
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
    );
  }
}

class CreateGoalDialog extends StatefulWidget {
  const CreateGoalDialog({super.key});

  @override
  State<CreateGoalDialog> createState() => _CreateGoalDialogState();
}

class _CreateGoalDialogState extends State<CreateGoalDialog> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _customCategoryController = TextEditingController();
  final _customEmojiController = TextEditingController(text: "✨");
  
  String _selectedCategory = "Машина";
  String _selectedCurrency = "₴"; 
  
  final Map<String, String> _categories = {
    "Машина": "🚗",
    "Будинок": "🧱",
    "Подорож": "✈️",
    "Техніка": "💻",
    "Своя категорія": "✏️",
  };

  final List<String> _currencies = ["₴", "\$", "€"];

  @override
  Widget build(BuildContext context) {
    bool isCustom = _selectedCategory == "Своя категорія";

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Нова скарбничка", textAlign: TextAlign.center),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Назва цілі", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Скільки потрібно?", border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 1,
                  child: DropdownButtonFormField<String>(
                    value: _selectedCurrency,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    items: _currencies.map((String cur) {
                      return DropdownMenuItem<String>(
                        value: cur,
                        child: Text(cur, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCurrency = value!;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(labelText: "Категорія", border: OutlineInputBorder()),
              items: _categories.keys.map((String key) {
                return DropdownMenuItem<String>(
                  value: key,
                  child: Text("${_categories[key]} $key"),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value!;
                });
              },
            ),
            if (isCustom) ...[
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: _customEmojiController,
                      decoration: const InputDecoration(labelText: "Емодзі", border: OutlineInputBorder()),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _customCategoryController,
                      decoration: const InputDecoration(labelText: "Назва категорії", border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
            ]
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("СКАСУВАТИ")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3E4E3A)),
          onPressed: () {
            if (_nameController.text.isNotEmpty && _amountController.text.isNotEmpty) {
              
              String amountText = _amountController.text.replaceAll(',', '.');
              double? parsedAmount = double.tryParse(amountText);

              if (parsedAmount == null || parsedAmount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Будь ласка, введіть коректну суму!')),
                );
                return;
              }

              final goal = SavingGoal(
                name: _nameController.text,
                category: isCustom ? _customCategoryController.text : _selectedCategory,
                emoji: isCustom ? _customEmojiController.text : _categories[_selectedCategory]!,
                targetAmount: parsedAmount,
                currency: _selectedCurrency, 
              );
              Navigator.pop(context, goal);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Будь ласка, заповніть назву та суму!')),
              );
            }
          },
          child: const Text("СТВОРИТИ", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}