import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  runApp(const MyApp());
}

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Job Reminder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const JobPage(),
    );
  }
}

class JobPage extends StatefulWidget {
  const JobPage({super.key});

  @override
  State<JobPage> createState() => _JobPageState();
}

class _JobPageState extends State<JobPage> {
  List<String> jobs = [];
  int interval = 5;

  @override
  void initState() {
    super.initState();
    initNotification();
    loadJobs();
  }

  /* ================= NOTIFICATION INIT ================= */
  void initNotification() async {
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    await notificationsPlugin.initialize(settings);
  }

  /* ================= SHARED PREFERENCES ================= */
  Future<void> saveJobs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('jobs', jobs);
  }

  Future<void> loadJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final savedJobs = prefs.getStringList('jobs');
    if (savedJobs != null) {
      setState(() {
        jobs = savedJobs;
      });
    }
  }

  /* ================= SCHEDULE REMINDER ================= */
  Future<void> scheduleJobNotifications() async {
    await notificationsPlugin.cancelAll();

    final now = tz.TZDateTime.now(tz.local);

    for (int i = 0; i < jobs.length; i++) {
      final scheduleTime = now.add(Duration(seconds: interval * i));

      await notificationsPlugin.zonedSchedule(
        i,
        'Urutan Kerja #${i + 1}',
        jobs[i],
        scheduleTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'job_channel',
            'Job Reminder',
            channelDescription: 'Reminder urutan kerja',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  /* ================= ADD JOB ================= */
  void addJob() {
    TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Tambah Job"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: "Nama pekerjaan"),
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                setState(() {
                  jobs.add(controller.text);
                });
                saveJobs();
              }
              Navigator.pop(context);
            },
            child: const Text("Simpan"),
          )
        ],
      ),
    );
  }

  /* ================= DELETE JOB ================= */
  void deleteJob(int index) {
    setState(() {
      jobs.removeAt(index);
    });
    saveJobs();
  }

  /* ================= UI ================= */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Job Reminder")),
      floatingActionButton: FloatingActionButton(
        onPressed: addJob,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Expanded(
            child: ReorderableListView(
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final item = jobs.removeAt(oldIndex);
                  jobs.insert(newIndex, item);
                });
                saveJobs();
              },
              children: [
                for (int i = 0; i < jobs.length; i++)
                  ListTile(
                    key: ValueKey(jobs[i]),
                    title: Text("${i + 1}. ${jobs[i]}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => deleteJob(i),
                        ),
                        const Icon(Icons.drag_handle),
                      ],
                    ),
                  )
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text("Interval antar job: $interval detik"),
                Slider(
                  value: interval.toDouble(),
                  min: 1,
                  max: 60,
                  divisions: 59,
                  label: interval.toString(),
                  onChanged: (v) {
                    setState(() {
                      interval = v.toInt();
                    });
                  },
                ),
                ElevatedButton.icon(
                  onPressed: scheduleJobNotifications,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text("Mulai Reminder"),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
