import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/app_state.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});
  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  String search = '', status = 'All';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search rooms',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => setState(() => search = v),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: status,
                  items: ['All', 'Available', 'Occupied', 'Maintenance']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => status = v ?? 'All'),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: context.read<AppState>().rooms(
                search: search,
                status: status,
              ),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    for (final r in snapshot.data!)
                      Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(r['room_number'].toString()),
                          ),
                          title: Text(
                            'Room ${r['room_number']} • ${r['room_type']}',
                          ),
                          subtitle: Text(
                            '${r['description'] ?? ''}\n\$${(r['price'] as num).toStringAsFixed(2)} USD',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Chip(
                                label: Text(r['status'].toString()),
                                backgroundColor: r['status'] == 'Available'
                                    ? const Color(0xFFDFF5E5)
                                    : r['status'] == 'Occupied'
                                    ? const Color(0xFFFFE3D2)
                                    : const Color(0xFFFFE9A7),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _edit(r),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => _delete(r),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(Map r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete room'),
        content: Text('Delete room ${r['room_number']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await context.read<AppState>().deleteRoom(r['id'] as int);
      if (mounted) setState(() {});
    }
  }

  Future<void> _edit([Map<String, Object?>? r]) async {
    final number = TextEditingController(text: r?['room_number']?.toString());
    final price = TextEditingController(text: r?['price']?.toString());
    final desc = TextEditingController(text: r?['description']?.toString());
    String type = r?['room_type']?.toString() ?? 'Single';
    String roomStatus = r?['status']?.toString() ?? 'Available';
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(r == null ? 'Add room' : 'Edit room'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: number,
                    decoration: const InputDecoration(labelText: 'Room number'),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    items: ['Single', 'Double', 'Twin', 'Deluxe', 'VIP']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => type = v.toString(),
                  ),
                  TextFormField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nightly price (USD)',
                    ),
                    validator: (v) => double.tryParse(v ?? '') == null
                        ? 'Enter valid price'
                        : null,
                  ),
                  TextFormField(
                    controller: desc,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: roomStatus,
                    items: ['Available', 'Occupied', 'Maintenance']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => roomStatus = v.toString(),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(c, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await context.read<AppState>().saveRoom({
          'room_number': number.text.trim(),
          'room_type': type,
          'price': double.parse(price.text),
          'description': desc.text.trim(),
          'status': roomStatus,
        }, r?['id'] as int?);
        if (mounted) setState(() {});
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.person_add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search customers',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => search = v),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: context.read<AppState>().customers(search),
              builder: (c, s) {
                if (!s.hasData)
                  return const Center(child: CircularProgressIndicator());
                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final r in s.data!)
                      Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              (r['full_name'] as String)
                                  .substring(0, 1)
                                  .toUpperCase(),
                            ),
                          ),
                          title: Text(r['full_name'].toString()),
                          subtitle: Text('${r['phone']} • ${r['email'] ?? ''}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.visibility),
                                onPressed: () => _details(r),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _edit(r),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => _delete(r),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _details(Map r) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(r['full_name'].toString()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Phone: ${r['phone']}'),
            Text('Email: ${r['email'] ?? '-'}'),
            Text('Gender: ${r['gender'] ?? '-'}'),
            Text('Nationality: ${r['nationality'] ?? '-'}'),
            Text('ID: ${r['identification'] ?? '-'}'),
            Text('Address: ${r['address'] ?? '-'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(Map r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete customer'),
        content: Text('Delete ${r['full_name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await context.read<AppState>().deleteCustomer(r['id'] as int);
      if (mounted) setState(() {});
    }
  }

  Future<void> _edit([Map<String, Object?>? r]) async {
    final c = [
      for (final k in [
        'full_name',
        'phone',
        'email',
        'gender',
        'nationality',
        'identification',
        'address',
      ])
        TextEditingController(text: r?[k]?.toString()),
    ];
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(r == null ? 'Register customer' : 'Edit customer'),
        content: SizedBox(
          width: 460,
          child: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < c.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextFormField(
                        controller: c[i],
                        keyboardType: i == 1
                            ? TextInputType.phone
                            : i == 2
                            ? TextInputType.emailAddress
                            : null,
                        decoration: InputDecoration(
                          labelText: [
                            'Full name',
                            'Phone number',
                            'Email',
                            'Gender',
                            'Nationality',
                            'Identification number',
                            'Address',
                          ][i],
                        ),
                        validator: (i == 0 || i == 1)
                            ? (v) => v!.trim().isEmpty ? 'Required' : null
                            : (i == 2 &&
                                  c[i].text.isNotEmpty &&
                                  !c[i].text.contains('@'))
                            ? (v) => 'Invalid email'
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(d, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await context.read<AppState>().saveCustomer({
          'full_name': c[0].text.trim(),
          'phone': c[1].text.trim(),
          'email': c[2].text.trim().isEmpty ? null : c[2].text.trim(),
          'gender': c[3].text.trim(),
          'nationality': c[4].text.trim(),
          'identification': c[5].text.trim().isEmpty ? null : c[5].text.trim(),
          'address': c[6].text.trim(),
        }, r?['id'] as int?);
        if (mounted) setState(() {});
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});
  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  int? customerId, roomId;
  DateTime inDate = DateTime.now(),
      outDate = DateTime.now().add(const Duration(days: 1));
  final advance = TextEditingController(text: '0');
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'New check-in',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              FutureBuilder<List<Map<String, Object?>>>(
                future: state.customers(),
                builder: (c, s) {
                  if (!s.hasData) return const LinearProgressIndicator();
                  return DropdownButtonFormField<int>(
                    initialValue: customerId,
                    decoration: const InputDecoration(labelText: 'Customer'),
                    items: [
                      for (final x in s.data!)
                        DropdownMenuItem(
                          value: x['id'] as int,
                          child: Text(x['full_name'].toString()),
                        ),
                    ],
                    onChanged: (v) => setState(() => customerId = v),
                  );
                },
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<Map<String, Object?>>>(
                future: state.rooms(status: 'Available'),
                builder: (c, s) {
                  if (!s.hasData) return const LinearProgressIndicator();
                  return DropdownButtonFormField<int>(
                    initialValue: roomId,
                    decoration: const InputDecoration(
                      labelText: 'Available room',
                    ),
                    items: [
                      for (final x in s.data!)
                        DropdownMenuItem(
                          value: x['id'] as int,
                          child: Text(
                            'Room ${x['room_number']} • ${x['room_type']} • \$${(x['price'] as num).toStringAsFixed(2)}',
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => roomId = v),
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(true),
                      icon: const Icon(Icons.calendar_month),
                      label: Text(DateFormat.yMMMd().format(inDate)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(false),
                      icon: const Icon(Icons.calendar_month),
                      label: Text(DateFormat.yMMMd().format(outDate)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: advance,
                onChanged: (v) => setState(() {}),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Advance payment (USD)',
                  prefixText: '\$ ',
                ),
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<Map<String, Object?>>>(
                future: state.rooms(),
                builder: (c, s) {
                  if (roomId == null || !s.hasData) return const SizedBox();
                  final r = s.data!.firstWhere((e) => e['id'] == roomId);
                  final nights = outDate
                      .difference(inDate)
                      .inDays
                      .clamp(1, 3650);
                  final total = (r['price'] as num).toDouble() * nights;
                  final pay = double.tryParse(advance.text) ?? 0;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F7FC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text('$nights nights'),
                        Text('Total: \$${total.toStringAsFixed(2)}'),
                        Text(
                          'Remaining: \$${(total - pay).clamp(0, total).toStringAsFixed(2)}',
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('Confirm check-in'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(bool first) async {
    final d = await showDatePicker(
      context: context,
      initialDate: first ? inDate : outDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => first ? inDate = d : outDate = d);
  }

  Future<void> _submit() async {
    if (customerId == null || roomId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a customer and room')),
      );
      return;
    }
    if (!outDate.isAfter(inDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check-out must be after check-in')),
      );
      return;
    }
    try {
      await context.read<AppState>().checkIn(
        customerId: customerId!,
        roomId: roomId!,
        checkIn: inDate,
        checkOut: outDate,
        advance: double.tryParse(advance.text) ?? 0,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Check-in completed successfully')),
        );
        setState(() => roomId = null);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

class CheckOutScreen extends StatefulWidget {
  const CheckOutScreen({super.key});
  @override
  State<CheckOutScreen> createState() => _CheckOutScreenState();
}

class _CheckOutScreenState extends State<CheckOutScreen> {
  String search = '';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search active booking',
            border: OutlineInputBorder(),
          ),
          onChanged: (v) => setState(() => search = v),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Map<String, Object?>>>(
          future: context.read<AppState>().activeBookings(search),
          builder: (c, s) {
            if (!s.hasData)
              return const Center(child: CircularProgressIndicator());
            if (s.data!.isEmpty)
              return const Center(child: Text('No active bookings'));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final b in s.data!)
                  Card(
                    child: ListTile(
                      title: Text(
                        '${b['customer_name']} • Room ${b['room_number']}',
                      ),
                      subtitle: Text(
                        'Checked in ${DateFormat.yMMMd().format(DateTime.parse(b['check_in'].toString()))}\nBalance: \$${(b['balance'] as num).toStringAsFixed(2)}',
                      ),
                      isThreeLine: true,
                      trailing: FilledButton(
                        onPressed: () => _checkout(b),
                        child: const Text('Check out'),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ],
  );
  Future<void> _checkout(Map b) async {
    final pay = TextEditingController(text: '0');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Complete checkout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Customer: ${b['customer_name']}'),
            Text('Room: ${b['room_number']}'),
            TextField(
              controller: pay,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Additional payment (USD)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Complete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await context.read<AppState>().checkOut(
          b['id'] as int,
          double.tryParse(pay.text) ?? 0,
        );
        if (mounted) {
          setState(() {});
          showDialog(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Checkout receipt'),
              content: Text(
                'Customer: ${b['customer_name']}\nRoom: ${b['room_number']}\nStatus: Checked out\nDate: ${DateFormat.yMMMd().format(DateTime.now())}',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('Done'),
                ),
              ],
            ),
          );
        }
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: _record,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: context.read<AppState>().payments(),
        builder: (c, s) {
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          if (s.data!.isEmpty)
            return const Center(child: Text('No payment records'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final p in s.data!)
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.payments)),
                    title: Text(
                      '\$${(p['amount'] as num).toStringAsFixed(2)} • ${p['method']}',
                    ),
                    subtitle: Text(
                      '${p['note'] ?? ''}\n${DateFormat.yMMMd().add_jm().format(DateTime.parse(p['payment_date'].toString()))}',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.receipt_long),
                      onPressed: () => showDialog(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: const Text('Payment receipt'),
                          content: Text(
                            'Amount: \$${(p['amount'] as num).toStringAsFixed(2)}\nMethod: ${p['method']}\nDate: ${DateFormat.yMMMd().format(DateTime.parse(p['payment_date'].toString()))}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(d),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _record() async {
    final amount = TextEditingController();
    String method = 'Cash';
    String note = '';
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Record payment'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (USD)'),
                validator: (v) =>
                    double.tryParse(v ?? '') == null ? 'Required' : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: method,
                items: ['Cash', 'EVC Plus', 'Zaad', 'Sahal', 'Bank Transfer']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => method = v.toString(),
              ),
              TextFormField(
                onChanged: (v) => note = v,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(c, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await context.read<AppState>().recordPayment(
        null,
        null,
        double.parse(amount.text),
        method,
        note,
      );
      if (mounted) setState(() {});
    }
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Map<String, dynamic>? data;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final d = await context.read<AppState>().reportStats();
    if (mounted) setState(() => data = d);
  }

  @override
  Widget build(BuildContext context) {
    if (data == null) return const Center(child: CircularProgressIndicator());
    final occupancy = data!['rooms'] == 0
        ? 0.0
        : (data!['occupied'] as num) / (data!['rooms'] as num);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _card('Daily', '\$${(data!['daily'] as num).toStringAsFixed(2)}'),
            _card('Weekly', '\$${(data!['weekly'] as num).toStringAsFixed(2)}'),
            _card(
              'Monthly',
              '\$${(data!['monthly'] as num).toStringAsFixed(2)}',
            ),
            _card('Bookings', '${data!['bookings']}'),
            _card('Customers', '${data!['customers']}'),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: const Text(
              'Revenue trend charts are available in detailed reporting view.',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Room occupancy',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(value: occupancy, minHeight: 12),
                Text('${(occupancy * 100).toStringAsFixed(1)}% occupied'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(String title, String value) => SizedBox(
    width: 180,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    ),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final hotel = TextEditingController(text: 'BARIGA AFRICA HOTEL');
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) async {
      final savedName = p.getString('hotel_name');
      if (savedName == null || savedName == 'Blue Horizon Hotel') {
        await p.setString('hotel_name', 'BARIGA AFRICA HOTEL');
        if (mounted) setState(() => hotel.text = 'BARIGA AFRICA HOTEL');
      } else {
        if (mounted) setState(() => hotel.text = savedName);
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hotel settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: hotel,
                decoration: const InputDecoration(
                  labelText: 'Hotel name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  final p = await SharedPreferences.getInstance();
                  await p.setString('hotel_name', hotel.text);
                  if (mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Settings saved')),
                    );
                },
                child: const Text('Save settings'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('Logout'),
          onTap: () => context.read<AppState>().logout(),
        ),
      ),
    ],
  );
}
