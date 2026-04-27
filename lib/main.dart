import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('debts');
  tz.initializeTimeZones();
  runApp(UltraApp());
}

class UltraApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Debt Reminder ULTRA',
      theme: ThemeData.dark(),
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final box = Hive.box('debts');
  final notifications = FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    initNotifications();
  }

  void initNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await notifications.initialize(settings);
  }

  List get debts => box.values.toList();

  void addDebt(String name, double amount, DateTime date) {
    box.add({
      'name': name,
      'amount': amount,
      'date': date.toString(),
      'paid': false
    });

    scheduleNotification(name, amount, date);
    setState(() {});
  }

  void togglePaid(int index) {
    var item = box.getAt(index);
    item['paid'] = !item['paid'];
    box.putAt(index, item);
    setState(() {});
  }

  Future scheduleNotification(String name, double amount, DateTime date) async {
    await notifications.zonedSchedule(
      date.millisecondsSinceEpoch ~/ 1000,
      "Pago pendiente",
      "$name - \$${amount.toString()}",
      tz.TZDateTime.from(date, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'debt_channel',
          'Pagos',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  void showAddDialog() {
    String name = '';
    String amount = '';
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Nueva deuda'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              onChanged: (v) => name = v,
              decoration: InputDecoration(labelText: 'Nombre'),
            ),
            TextField(
              keyboardType: TextInputType.number,
              onChanged: (v) => amount = v,
              decoration: InputDecoration(labelText: 'Monto'),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                  initialDate: DateTime.now(),
                );
                if (picked != null) selectedDate = picked;
              },
              child: Text("Seleccionar fecha"),
            )
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              addDebt(name, double.parse(amount), selectedDate);
              Navigator.pop(context);
            },
            child: Text('Guardar'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double total =
        debts.fold(0, (sum, d) => sum + (d['amount'] as double));

    return Scaffold(
      appBar: AppBar(title: Text("Debt ULTRA FINAL")),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              "Total a pagar: \$${total.toStringAsFixed(2)}",
              style: TextStyle(fontSize: 22),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: debts.length,
              itemBuilder: (_, i) {
                final d = debts[i];
                return Card(
                  child: ListTile(
                    title: Text(d['name']),
                    subtitle: Text(
                      "\$${d['amount']} - ${DateFormat.yMd().format(DateTime.parse(d['date']))}",
                    ),
                    trailing: IconButton(
                      icon: Icon(
                        d['paid']
                            ? Icons.check
                            : Icons.warning,
                        color:
                            d['paid'] ? Colors.green : Colors.red,
                      ),
                      onPressed: () => togglePaid(i),
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        child: Icon(Icons.add),
      ),
    );
  }
}
