import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_service.dart';

class AppState extends ChangeNotifier {
  final db = DatabaseService.instance;
  Map<String, Object?>? currentUser;
  bool loading = false;
  String? error;
  Map<String, dynamic> stats = {};

  Future<void> init() async {
    await refresh();
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('session_email');
    if (email != null) {
      final rows = await db.query(
        'users',
        where: 'email = ?',
        whereArgs: [email],
      );
      if (rows.isNotEmpty) currentUser = rows.first;
    }
  }

  String _hash(String value) => sha256.convert(utf8.encode(value)).toString();

  Future<bool> login(String email, String password, bool remember) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final rows = await db.query(
        'users',
        where: 'email = ?',
        whereArgs: [email.trim().toLowerCase()],
      );
      if (rows.isEmpty || rows.first['password_hash'] != _hash(password))
        throw Exception('Invalid email or password');
      currentUser = rows.first;
      final prefs = await SharedPreferences.getInstance();
      if (remember)
        await prefs.setString('session_email', email.trim().toLowerCase());
      else
        await prefs.remove('session_email');
      return true;
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> register(
    String name,
    String email,
    String phone,
    String password,
  ) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await db.insert('users', {
        'full_name': name.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'password_hash': _hash(password),
        'role': 'admin',
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (_) {
      error = 'An account with this email already exists.';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    currentUser = null;
    (await SharedPreferences.getInstance()).remove('session_email');
    notifyListeners();
  }

  Future<void> refresh() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final counts = await db.rawQuery(
      '''SELECT
      (SELECT COUNT(*) FROM rooms) total_rooms,
      (SELECT COUNT(*) FROM rooms WHERE status='Available') available_rooms,
      (SELECT COUNT(*) FROM rooms WHERE status='Occupied') occupied_rooms,
      (SELECT COUNT(*) FROM customers) total_customers,
      (SELECT COUNT(*) FROM bookings WHERE substr(check_in,1,10)=?) checkins,
      (SELECT COUNT(*) FROM bookings WHERE status='Checked Out' AND substr(check_out,1,10)=?) checkouts,
      (SELECT COALESCE(SUM(amount),0) FROM payments) revenue''',
      [today, today],
    );
    stats = counts.first;
    notifyListeners();
  }

  Future<List<Map<String, Object?>>> rooms({
    String? search,
    String? status,
  }) async {
    String where = '1=1';
    final args = <Object?>[];
    if (search != null && search.isNotEmpty) {
      where += ' AND (room_number LIKE ? OR room_type LIKE ?)';
      args.addAll(['%$search%', '%$search%']);
    }
    if (status != null && status != 'All') {
      where += ' AND status=?';
      args.add(status);
    }
    return db.query(
      'rooms',
      where: where,
      whereArgs: args,
      orderBy: 'room_number',
    );
  }

  Future<void> saveRoom(Map<String, Object?> values, [int? id]) async {
    id == null
        ? await db.insert('rooms', values)
        : await db.update('rooms', values, 'id=?', [id]);
    await refresh();
  }

  Future<void> deleteRoom(int id) async {
    await db.delete('rooms', 'id=?', [id]);
    await refresh();
  }

  Future<List<Map<String, Object?>>> customers([String search = '']) async =>
      search.isEmpty
      ? db.query('customers', orderBy: 'full_name')
      : db.query(
          'customers',
          where: 'full_name LIKE ? OR phone LIKE ? OR email LIKE ?',
          whereArgs: ['%$search%', '%$search%', '%$search%'],
          orderBy: 'full_name',
        );
  Future<void> saveCustomer(Map<String, Object?> values, [int? id]) async {
    id == null
        ? await db.insert('customers', values)
        : await db.update('customers', values, 'id=?', [id]);
    await refresh();
  }

  Future<void> deleteCustomer(int id) async {
    await db.delete('customers', 'id=?', [id]);
    await refresh();
  }

  Future<List<Map<String, Object?>>> activeBookings([
    String search = '',
  ]) async => db.rawQuery(
    '''SELECT b.*, c.full_name customer_name, c.phone, c.email, r.room_number, r.room_type
    FROM bookings b JOIN customers c ON c.id=b.customer_id JOIN rooms r ON r.id=b.room_id
    WHERE b.status='Active' ${search.isEmpty ? '' : "AND (c.full_name LIKE '%$search%' OR r.room_number LIKE '%$search%')"}
    ORDER BY b.check_in DESC''',
  );

  Future<void> checkIn({
    required int customerId,
    required int roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required double advance,
  }) async {
    final roomRows = await db.query(
      'rooms',
      where: 'id=?',
      whereArgs: [roomId],
    );
    if (roomRows.isEmpty || roomRows.first['status'] != 'Available')
      throw Exception('This room is no longer available');
    final price = (roomRows.first['price'] as num).toDouble();
    final nights = checkOut.difference(checkIn).inDays.clamp(1, 3650);
    final total = price * nights;
    await db.transaction((tx) async {
      final bookingId = await tx.insert('bookings', {
        'customer_id': customerId,
        'room_id': roomId,
        'check_in': checkIn.toIso8601String(),
        'planned_check_out': checkOut.toIso8601String(),
        'nights': nights,
        'room_price': price,
        'total': total,
        'advance': advance,
        'balance': total - advance,
        'status': 'Active',
      });
      await tx.update(
        'rooms',
        {'status': 'Occupied'},
        where: 'id=?',
        whereArgs: [roomId],
      );
      if (advance > 0)
        await tx.insert('payments', {
          'booking_id': bookingId,
          'customer_id': customerId,
          'amount': advance,
          'method': 'Cash',
          'payment_date': checkIn.toIso8601String(),
          'note': 'Advance payment',
        });
    });
    await refresh();
  }

  Future<void> checkOut(int bookingId, double extraPayment) async {
    await db.transaction((tx) async {
      final rows = await tx.query(
        'bookings',
        where: 'id=?',
        whereArgs: [bookingId],
      );
      if (rows.isEmpty) throw Exception('Booking not found');
      final b = rows.first;
      final now = DateTime.now();
      final checkIn = DateTime.parse(b['check_in'] as String);
      final nights = now.difference(checkIn).inDays.clamp(1, 3650);
      final total = (b['room_price'] as num).toDouble() * nights;
      final advance = (b['advance'] as num).toDouble();
      await tx.update(
        'bookings',
        {
          'check_out': now.toIso8601String(),
          'nights': nights,
          'total': total,
          'balance': total - advance - extraPayment,
          'status': 'Checked Out',
        },
        where: 'id=?',
        whereArgs: [bookingId],
      );
      await tx.update(
        'rooms',
        {'status': 'Available'},
        where: 'id=?',
        whereArgs: [b['room_id']],
      );
      if (extraPayment > 0)
        await tx.insert('payments', {
          'booking_id': bookingId,
          'customer_id': b['customer_id'],
          'amount': extraPayment,
          'method': 'Cash',
          'payment_date': now.toIso8601String(),
          'note': 'Checkout payment',
        });
    });
    await refresh();
  }

  Future<List<Map<String, Object?>>> payments([int? bookingId]) async =>
      db.query(
        'payments',
        where: bookingId == null ? null : 'booking_id=?',
        whereArgs: bookingId == null ? null : [bookingId],
        orderBy: 'payment_date DESC',
      );
  Future<void> recordPayment(
    int? bookingId,
    int? customerId,
    double amount,
    String method,
    String note,
  ) async {
    await db.insert('payments', {
      'booking_id': bookingId,
      'customer_id': customerId,
      'amount': amount,
      'method': method,
      'payment_date': DateTime.now().toIso8601String(),
      'note': note,
    });
    if (bookingId != null) {
      final rows = await db.query(
        'bookings',
        where: 'id=?',
        whereArgs: [bookingId],
      );
      if (rows.isNotEmpty) {
        final advance = (rows.first['advance'] as num).toDouble();
        await db.update(
          'bookings',
          {
            'advance': advance + amount,
            'balance':
                (rows.first['total'] as num).toDouble() - advance - amount,
          },
          'id=?',
          [bookingId],
        );
      }
    }
    await refresh();
  }

  Future<Map<String, dynamic>> reportStats() async {
    final now = DateTime.now();
    final today = now.toIso8601String().substring(0, 10);
    final week = now.subtract(const Duration(days: 7)).toIso8601String();
    final month = now.subtract(const Duration(days: 30)).toIso8601String();
    Future<double> sum(String sql, [List<Object?>? args]) async {
      final r = await db.rawQuery(sql, args);
      return ((r.first.values.first ?? 0) as num).toDouble();
    }

    final daily = await sum(
      "SELECT COALESCE(SUM(amount),0) FROM payments WHERE substr(payment_date,1,10)=?",
      [today],
    );
    final weekly = await sum(
      "SELECT COALESCE(SUM(amount),0) FROM payments WHERE payment_date>=?",
      [week],
    );
    final monthly = await sum(
      "SELECT COALESCE(SUM(amount),0) FROM payments WHERE payment_date>=?",
      [month],
    );
    final bookings = await db.rawQuery('SELECT COUNT(*) c FROM bookings');
    final occupancy = await db.rawQuery(
      "SELECT COUNT(*) c FROM rooms WHERE status='Occupied'",
    );
    final roomCount = await db.rawQuery('SELECT COUNT(*) c FROM rooms');
    final customerCount = await db.rawQuery('SELECT COUNT(*) c FROM customers');
    return {
      'daily': daily,
      'weekly': weekly,
      'monthly': monthly,
      'bookings': bookings.first['c'],
      'occupied': occupancy.first['c'],
      'rooms': roomCount.first['c'],
      'customers': customerCount.first['c'],
    };
  }
}
