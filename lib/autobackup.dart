import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:serverm/server.dart';

class BackupManager with WidgetsBindingObserver {
  Timer? _backupTimer;

  void startAutoBackup(String dbName) {
    // شروع تایمر هر ۱ ساعت
    _backupTimer = Timer.periodic(Duration(hours: 1), (timer) async {
      await backupDatabaseCustom(dbName);
    });

    WidgetsBinding.instance.addObserver(this);
  }

  void stopAutoBackup() {
    _backupTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.detached) {
      // بکاپ فوری قبل از بسته شدن
      await backupDatabaseCustom("mobile2.db");
    }
  }
}