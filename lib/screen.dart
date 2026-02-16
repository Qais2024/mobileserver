import 'dart:async';
import 'package:flutter/material.dart';
import 'package:serverm/server.dart';
import 'package:shared_preferences/shared_preferences.dart';
class Screen extends StatefulWidget {
  const Screen({super.key});

  @override
  State<Screen> createState() => _ScreenState();
}

class _ScreenState extends State<Screen> {
  bool isConnecting = false;
  int? demoDaysLeft; // تعداد روز باقی‌مانده از دمو
  final TextEditingController IPNumber = TextEditingController();
  final TextEditingController PortNumber = TextEditingController();
  final TextEditingController demoDaysController = TextEditingController();
  Timer? _demoTimer;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController pinController = TextEditingController();

  final String correctPin = "23jn34jg45nf"; // رمز صحیح

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _checkDemoDays();
    _checkDemoDays().then((_) {
      _startDemoTimer();
    });
  }
  @override
  void dispose() {
    _demoTimer?.cancel();
    super.dispose();
  }

  void _openDrawer() async {
    final result = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("ورود رمز"),
          content: TextField(
            controller: pinController,
            obscureText: true,
            decoration: InputDecoration(
              hintText: "رمز را وارد کنید",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (pinController.text.trim() == correctPin) {
                  Navigator.pop(context, true); // رمز درست
                } else {
                  Navigator.pop(context, false); // غلط
                }
              },
              child: Text("تأیید"),
            )
          ],
        );
      },
    );

    if (result == true) {
      _scaffoldKey.currentState?.openDrawer(); // فقط رمز صحیح → باز شود
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("رمز اشتباه است")),
      );
    }

    pinController.clear();
  }

  Future<void> _loadSettings() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      IPNumber.text = prefs.getString('ip_address') ?? '';
      PortNumber.text = prefs.getString('port_number') ?? '';
    });
  }
  Future<void> _saveSettings() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('ip_address', IPNumber.text);
    await prefs.setString('port_number', PortNumber.text);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تنظیمات ذخیره شد!')),
    );
  }
  Future<void> _activateDemo(int days) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final expiryDate = now.add(Duration(days: days));
    await prefs.setString('demo_expiry', expiryDate.toIso8601String());
    setState(() {
      demoDaysLeft = days;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('نسخه دمو به مدت $days روز فعال شد')),
    );
  }
  Future<void> _checkDemoDays() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryString = prefs.getString('demo_expiry');
    if (expiryString != null) {
      final expiryDate = DateTime.parse(expiryString);
      final now = DateTime.now();
      final remaining = expiryDate.difference(now).inDays;
      setState(() {
        demoDaysLeft = remaining > 0 ? remaining : 0;
      });
    }
  }
  void _startDemoTimer() {
    Timer.periodic(const Duration(days: 1), (timer) async {
      await _checkDemoDays();
      if (demoDaysLeft == 0) {
        timer.cancel();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: ListView(
          children: [
            const Divider(color: Colors.white70),
            const Text("فعال‌سازی نسخه دمو:",
                style: TextStyle(color: Colors.white)),
            TextFormField(
              controller: demoDaysController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "مثلاً 365",
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                final days =
                int.tryParse(demoDaysController.text.trim());
                if (days != null && days > 0) {
                  _activateDemo(days);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('عدد معتبر وارد کنید')),
                  );
                }
              },
              child: const Text("فعال‌سازی دمو"),
            ),
          ],
        ),
      ),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.menu),
          onPressed: _openDrawer,  // ❗ اینجا رمز را می‌گیری
        ),
        title: Text(
          demoDaysLeft == null
              ? 'Server Setting' : ' روز باقی مانده: ${demoDaysLeft!}',
        ),
        backgroundColor: Colors.blue,
      ),
      body: Center(
        child: Container(
          width: 300,
          height: 500,
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(8),),
          child:ListView(
              children:[
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.settings,color: Colors.white,),
                            Text("Server Setting"),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text("IP Address:",style: TextStyle(color: Colors.white),),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(2.0),
                        child: TextFormField(
                          controller: IPNumber,
                          decoration: InputDecoration(
                            suffixIcon: Icon(Icons.network_check,color: Colors.white,),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text("Port Number:",style: TextStyle(color: Colors.white),),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(2.0),
                        child: TextFormField(
                          controller: PortNumber,
                          decoration: InputDecoration(
                            suffixIcon: Icon(Icons.important_devices_rounded,color: Colors.white,),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            minimumSize: Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _saveSettings,
                          icon: Icon(Icons.save),
                          label: Text('ذخیره تنظیمات'),
                        ),
                      ),
                      SizedBox(height: 10),
                      /// دکمه اتصال (در صورت تمام شدن دمو غیرفعال)
                      ElevatedButton.icon(
                        onPressed: (demoDaysLeft == null || demoDaysLeft! > 0)
                            ? (isConnecting
                            ? null
                            : () async {
                          setState(() => isConnecting = true);
                          try {
                            await runproject();
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('خطا در اجرا: $e')),
                            );
                          } finally {
                            setState(() => isConnecting = false);
                          }
                        })
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: isConnecting
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.blue,
                            strokeWidth: 2,
                          ),
                        )
                            : const Icon(Icons.play_arrow),
                        label: Text(
                          demoDaysLeft == 0
                              ? "نسخه دمو منقضی شده"
                              : (isConnecting ? "متصل شد" : "اتصال"),
                        ),
                      ),

                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          minimumSize: Size(double.infinity, 50),
                          side: BorderSide(color: Colors.white),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          try {
                            await backupDatabaseCustom('mobile2.db');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('✅ بکاپ با موفقیت گرفته شد')),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('❌ خطا در بکاپ: $e')),
                            );
                          }
                        },
                        icon: Icon(Icons.backup),
                        label: Text("بکاپ‌گیری دستی"),
                      ),

                      SizedBox(height: 10),

                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size(double.infinity, 50),
                          side: BorderSide(color: Colors.white),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          try {
                            await restoreDatabaseCustom('mobile2.db');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('✅ بازگردانی بکاپ با موفقیت انجام شد')),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('❌ خطا در بازگردانی: $e')),
                            );
                          }
                        },
                        icon: Icon(Icons.restore),
                        label: Text("بازگردانی آخرین بکاپ"),
                      ),

                      SizedBox(height: 10),

                      OutlinedButton.icon(
                        onPressed: () async {
                          await backupDatabaseCustom('mobile2.db', forceChoose: true); // مسیر جدید
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('✅ بکاپ در مسیر جدید ذخیره شد')),
                          );
                        },
                        icon: Icon(Icons.create_new_folder),
                        label: Text("بکاپ‌گیری با انتخاب مسیر جدید"),
                      ),
                    ],
                  ),
                ),
              ] ),
        ),
      ),
    );
  }
}
