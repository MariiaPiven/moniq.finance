import 'package:mysql_client/mysql_client.dart';

class DatabaseHelper {
  // Створюємо пул з'єднань (Connection Pool) для одночасної роботи багатьох людей
  static late MySQLConnectionPool pool;

  static void initConnection() {
    pool = MySQLConnectionPool(
      host: '127.0.0.1', 
      port: 3306,
      userName: 'root',
      password: 'root', // ТУТ МАЄ БУТИ ТВІЙ ПАРОЛЬ ВІД MYSQL
      databaseName: 'coursework_db',
      maxConnections: 10, 
    );
  }

  // 1. ФУНКЦІЯ РЕЄСТРАЦІЇ
  static Future<int?> registerUser(String email, String password) async {
    try {
      await pool.execute(
        "INSERT INTO users (email, password_hash) VALUES (:email, :pass)",
        {"email": email, "pass": password},
      );

      var res = await pool.execute("SELECT id FROM users WHERE email = :email LIMIT 1", {"email": email});
      if (res.rows.isNotEmpty) {
        return int.parse(res.rows.first.colAt(0).toString());
      }
      return null;
    } catch (e) {
      print("Помилка реєстрації: $e");
      return null;
    }
  }

  // 2. ФУНКЦІЯ ВХОДУ (ЛОГІНУ)
  static Future<int?> loginUser(String email, String password) async {
    try {
      var result = await pool.execute(
        "SELECT id FROM users WHERE email = :email AND password_hash = :pass LIMIT 1",
        {"email": email, "pass": password},
      );
      if (result.rows.isNotEmpty) {
        return int.parse(result.rows.first.colAt(0).toString());
      }
      return null;
    } catch (e) {
      print("Помилка входу: $e");
      return null;
    }
  }

  // ================= GOALS SECTION =================
  static Future<int?> insertGoal(int userId, Map<String, dynamic> goal) async {
    try {
      await pool.execute(
        "INSERT INTO goals (user_id, name, category, emoji, target_amount, currency, current_amount, displayed_emoji_count) VALUES (:user_id, :name, :category, :emoji, :target, :currency, :current, :displayed)",
        {
          "user_id": userId,
          "name": goal['name'],
          "category": goal['category'],
          "emoji": goal['emoji'],
          "target": goal['target_amount'],
          "currency": goal['currency'],
          "current": goal['current_amount'] ?? 0,
          "displayed": goal['displayed_emoji_count'] ?? 0,
          
        },
      );
      
      var sel = await pool.execute("SELECT id FROM goals WHERE user_id = :uid AND name = :name ORDER BY id DESC LIMIT 1", {"uid": userId, "name": goal['name']});
      if (sel.rows.isNotEmpty) {
         return int.parse(sel.rows.first.colAt(0).toString());
      }
      return null;
    } catch (e) {
      print('insertGoal error: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getGoals(int userId) async {
    try {
      var res = await pool.execute("SELECT id, name, category, emoji, target_amount, currency, current_amount, displayed_emoji_count FROM goals WHERE user_id = :uid ORDER BY id DESC", {"uid": userId});
      return res.rows.map((r) {
        return {
          'id': int.parse(r.colAt(0).toString()),
          'name': r.colAt(1),
          'category': r.colAt(2),
          'emoji': r.colAt(3),
          'target_amount': double.parse(r.colAt(4).toString()),
          'currency': r.colAt(5),
          'current_amount': double.parse(r.colAt(6).toString()),
          'displayed_emoji_count': int.parse(r.colAt(7).toString()),
         
        };
      }).toList();
    } catch (e) {
      print('getGoals error: $e');
      return [];
    }
  }

  static Future<int> updateGoal(int id, Map<String, dynamic> values) async {
    try {
      var params = <String, dynamic>{};
      var sets = <String>[];
      if (values.containsKey('current_amount')) {
        sets.add('current_amount = :current_amount');
        params['current_amount'] = values['current_amount'];
      }
      if (values.containsKey('displayed_emoji_count')) {
        sets.add('displayed_emoji_count = :displayed_emoji_count');
        params['displayed_emoji_count'] = values['displayed_emoji_count'];
      }
      if (sets.isEmpty) return 0;
      params['id'] = id;
      var sql = 'UPDATE goals SET ${sets.join(', ')} WHERE id = :id';
      var res = await pool.execute(sql, params);
      return int.parse(res.affectedRows.toString());
    } catch (e) {
      print('updateGoal error: $e');
      return 0;
    }
  }

  static Future<int> deleteGoal(int id) async {
    try {
      var res = await pool.execute('DELETE FROM goals WHERE id = :id', {'id': id});
      return int.parse(res.affectedRows.toString());
    } catch (e) {
      print('deleteGoal error: $e');
      return 0;
    }
  }

  // ================= TRANSACTIONS SECTION =================
  static Future<void> insertCustomCategory(int userId, String name, String type, String emoji) async {
  try {
    await pool.execute(
      'INSERT INTO custom_categories (user_id, name, type, emoji) VALUES (:uid, :name, :type, :emoji)',
      {'uid': userId, 'name': name, 'type': type, 'emoji': emoji}
    );
  } catch (e) {
    print('insertCustomCategory error: $e');
  }
}
  static Future<int> insertTransaction(int userId, Map<String, dynamic> txn) async {
    try {
      // 1. Безпечно дістаємо дату та форматуємо в MySQL DATETIME (Рядок "YYYY-MM-DD HH:mm:ss")
      DateTime rawDate;
      if (txn['date'] is DateTime) {
        rawDate = txn['date'] as DateTime;
      } else {
        rawDate = DateTime.tryParse(txn['date']?.toString() ?? '') ?? DateTime.now();
      }

      String formattedDate = 
          "${rawDate.year}-${rawDate.month.toString().padLeft(2, '0')}-${rawDate.day.toString().padLeft(2, '0')} "
          "${rawDate.hour.toString().padLeft(2, '0')}:${rawDate.minute.toString().padLeft(2, '0')}:${rawDate.second.toString().padLeft(2, '0')}";

      // 2. Розумно визначаємо текстовий тип транзакції ('income' або 'expense')
      String typeValue = 'expense';
      if (txn.containsKey('type') && txn['type'] != null) {
        typeValue = txn['type'].toString();
      } else if (txn.containsKey('is_income')) {
        typeValue = (txn['is_income'] == true || txn['is_income'] == 1 || txn['is_income'] == '1') ? 'income' : 'expense';
      } else if (txn['amount'] != null) {
        typeValue = (txn['amount'] as num) >= 0 ? 'income' : 'expense';
      }

      await pool.execute(
        'INSERT INTO transactions (user_id, amount, category, date, type, comment) VALUES (:uid, :amount, :category, :date, :type, :comment)',
        {
          'uid': userId,
          'amount': txn['amount'],
          'category': txn['category'],
          'date': formattedDate, 
          'type': typeValue,     
          'comment': txn['comment'] ?? '', // ✅
       
        },
      );
      return 1;
    } catch (e) {
      print('insertTransaction error: $e');
      return 0;
    }
  }
  // Отримати кастомні категорії

static Future<void> deleteCustomCategory(int userId, String name, String type) async {
  try {
    await pool.execute(
      'DELETE FROM custom_categories WHERE user_id = :uid AND name = :name AND type = :type',
      {'uid': userId, 'name': name, 'type': type}
    );
  } catch (e) {
    print('deleteCustomCategory error: $e');
  }
}

// Оновити getCustomCategories щоб читав emoji
static Future<List<Map<String, dynamic>>> getCustomCategories(int userId, String type) async {
  try {
    var res = await pool.execute(
      'SELECT id, name, emoji FROM custom_categories WHERE user_id = :uid AND type = :type',
      {'uid': userId, 'type': type}
    );
    return res.rows.map((r) => {
      'id': int.tryParse(r.colAt(0).toString()) ?? 0,
      'name': r.colAt(1)?.toString() ?? '',
      'emoji': r.colAt(2)?.toString() ?? '🌟',
    }).toList();
  } catch (e) {
    print('getCustomCategories error: $e');
    return [];
  }
}


static Future<Map<String, String>?> getUserInfo(int userId) async {
  try {
    var res = await pool.execute(
      "SELECT email, username, avatar_path FROM users WHERE id = :id LIMIT 1",
      {"id": userId},
    );
    if (res.rows.isNotEmpty) {
      final row = res.rows.first;
      return {
        "email": row.colAt(0)?.toString() ?? "Не вказано",
        "username": row.colAt(1)?.toString() ?? "Користувач",
        "avatar_path": row.colAt(2)?.toString() ?? "",
      };
    }
    return null;
  } catch (e) {
    print("Помилка отримання даних користувача: $e");
    return null;
  }
}
static Future<bool> updateUsername(int userId, String newName) async {
    try {
      await pool.execute(
        "UPDATE users SET username = :username WHERE id = :id",
        {"username": newName, "id": userId},
      );
      return true;
    } catch (e) {
      print("Помилка оновлення імені: $e");
      return false;
    }
  }
  static Future<List<Map<String, dynamic>>> getTransactions(int userId) async {
  try {
    var res = await pool.execute(
      'SELECT id, amount, category, date, type, comment FROM transactions WHERE user_id = :uid ORDER BY date DESC',
      {'uid': userId}
    );

    return res.rows.map((r) {
      
      double amount = 0.0;
      try {
        String? rawAmount = r.colAt(1)?.toString();
        if (rawAmount != null && rawAmount != 'null' && rawAmount.isNotEmpty) {
          amount = double.parse(rawAmount);
        }
      } catch (_) {}

      // Парсимо дату
      String rawDateStr = r.colAt(3)?.toString() ?? '';
      DateTime parsedDate = DateTime.tryParse(rawDateStr) ?? DateTime.now();

      // Тип транзакції
      String rawType = r.colAt(4)?.toString() ?? 'expense';
      if (rawType == 'null' || rawType.isEmpty) rawType = 'expense';

      return {
        'id': int.tryParse(r.colAt(0)?.toString() ?? '0') ?? 0,
        'amount': amount,
        'category': (r.colAt(2)?.toString() ?? 'Без категорії').replaceAll('null', 'Без категорії'),
        'date': parsedDate,
        'type': rawType,
        'is_income': rawType == 'income',
        'comment': r.colAt(5)?.toString() ?? '',
      };
    }).toList();
  } catch (e) {
    print('getTransactions error: $e');
    return [];
  }
}
static Future<void> deleteTransaction(int transactionId) async {
  try {
    await pool.execute(
      'DELETE FROM transactions WHERE id = :id',
      {'id': transactionId}
    );
  } catch (e) {
    print('deleteTransaction error: $e');
  }
}
  // Метод для одночасного збереження імені та шляху до фотографії
  static Future<bool> updateProfile(int userId, String newName, String? avatarPath) async {
    try {
      await pool.execute(
        "UPDATE users SET username = :username, avatar_path = :avatar_path WHERE id = :id",
        {
          "username": newName,
          "avatar_path": avatarPath,
          "id": userId
        },
      );
      return true;
    } catch (e) {
      print("Помилка оновлення профілю: $e");
      return false;
    }
  }
}

