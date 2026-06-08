import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database_helper.dart';
// Зміни шлях на свій, якщо треба

class AnalyticsScreen extends StatefulWidget {
  final int userId;
  const AnalyticsScreen({super.key, required this.userId});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _isLoading = true;
  double _totalIncome = 0;
  double _totalExpense = 0;
  Map<String, double> _categoryExpenses = {};

  // Список кольорів для діаграми категорій
  final List<Color> _chartColors = [
    Colors.purple,
    Colors.orange,
    Colors.blue,
    Colors.green,
    Colors.red,
    Colors.amber,
    Colors.teal,
  ];

  @override
void initState() {
  super.initState();
}

@override
void didChangeDependencies() {
  super.didChangeDependencies();
  _loadAnalyticsData();
}

  Future<void> _loadAnalyticsData() async {
    setState(() => _isLoading = true);
    
    // Використовуємо наш виправлений метод
    final txns = await DatabaseHelper.getTransactions(widget.userId);
    
    double income = 0;
    double expense = 0;
    Map<String, double> categories = {};

    for (var t in txns) {
     double amount = (t['amount'] as num).toDouble();
  
  // ✅ Правильна перевірка: враховуємо int (0/1), bool, і рядок
  bool isIncome = false;
  if (t.containsKey('is_income') && t['is_income'] != null) {
    var raw = t['is_income'];
    isIncome = raw == true || raw == 1 || raw == '1';
  } else if (t.containsKey('type') && t['type'] != null) {
    isIncome = t['type'] == 'income';
  }
  
  String category = t['category']?.toString() ?? 'Інше';

  if (isIncome) {
    income += amount;
  } else {
    expense += amount;
    categories[category] = (categories[category] ?? 0) + amount;
  }
    }

    setState(() {
      _totalIncome = income;
      _totalExpense = expense;
      _categoryExpenses = categories;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Аналітика фінансів'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- СУМАРНІ КАРТКИ ---
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          title: 'Прибутки',
                          amount: _totalIncome,
                          color: Colors.green,
                          icon: Icons.arrow_upward,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          title: 'Витрати',
                          amount: _totalExpense,
                          color: Colors.red,
                          icon: Icons.arrow_downward,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // --- БЛОК З ДІАГРАМОЮ ---
                  Text(
                    'Структура витрат по категоріях',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  
                  _categoryExpenses.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Text('Немає даних про витрати для аналітики'),
                          ),
                        )
                      : Column(
                          children: [
                            // Сама кругова діаграма
                            SizedBox(
                              height: 200,
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 2,
                                  centerSpaceRadius: 40,
                                  sections: _getPieChartSections(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            // Список категорій з маркерами кольорів та відсотками
                            _buildCategoryLegend(),
                          ],
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard({required String title, required double amount, required Color color, required IconData icon}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 4),
            Text(
              '${amount.toStringAsFixed(2)} ₴',
              style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _getPieChartSections() {
    int index = 0;
    return _categoryExpenses.entries.map((entry) {
      final color = _chartColors[index % _chartColors.length];
      index++;
      
      // Рахуємо відсоток від загальних витрат
      double percentage = _totalExpense > 0 ? (entry.value / _totalExpense) * 100 : 0;

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '${percentage.toStringAsFixed(0)}%',
        radius: 50,
        titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }

  Widget _buildCategoryLegend() {
    int index = 0;
    return Column(
      children: _categoryExpenses.entries.map((entry) {
        final color = _chartColors[index % _chartColors.length];
        index++;
        
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(entry.key, style: const TextStyle(fontSize: 16)),
              ),
              Text(
                '${entry.value.toStringAsFixed(2)} ₴',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}