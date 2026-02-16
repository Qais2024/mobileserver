import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/io.dart';
import 'autobackup.dart';
import 'database.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:file_picker/file_picker.dart';

Future<String> getDatabasePath(String dbName) async {
  Directory directory;
  if (Platform.isAndroid || Platform.isIOS) {
    directory = await getApplicationDocumentsDirectory();
  } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    directory = await getApplicationDocumentsDirectory();
  } else {
    throw UnsupportedError("پلتفرم پشتیبانی نمی‌شود");
  }
  return path.join(directory.path, dbName);
}

Future<void> copyDatabaseFromAssets(String dbName) async {
  final dbPath = await getDatabasePath(dbName);
  final exists = await File(dbPath).exists();

  if (!exists) {
    final data = await rootBundle.load("database/$dbName");
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    await File(dbPath).writeAsBytes(bytes);
  }
}

Future<void> backupDatabaseCustom(String dbName, {bool forceChoose = false}) async {
  final dbPath = await getDatabasePath(dbName);

  if (!await File(dbPath).exists()) {
    throw Exception("فایل دیتابیس پیدا نشد: $dbPath");
  }

  String? backupDirectory;
  if (forceChoose) {
    // کاربر را مجبور می‌کنیم دوباره مسیر انتخاب کند
    backupDirectory = await FilePicker.platform.getDirectoryPath();
    if (backupDirectory != null) {
      await saveBackupDirectory(backupDirectory);
    }
  } else {
    backupDirectory = await getBackupDirectory();
  }

  if (backupDirectory == null) {
    print("❌ مسیر بکاپ انتخاب نشد.");
    return;
  }

  final formatter = DateFormat('yyyyMMdd_HHmmss');
  final backupFileName = 'mobile2_${formatter.format(DateTime.now())}.db';
  final backupPath = path.join(backupDirectory, backupFileName);

  await File(dbPath).copy(backupPath);
  print("✅ بکاپ در مسیر ذخیره شد: $backupPath");
}

Future<void> restoreDatabaseCustom(String dbName) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['db'],
  );

  if (result == null || result.files.single.path == null) {
    print("❌ فایلی انتخاب نشد.");
    return;
  }

  final selectedBackupPath = result.files.single.path!;
  final dbPath = await getDatabasePath(dbName);

  final dbFile = File(dbPath);

  // اگر فایل اصلی وجود دارد، اول حذف شود
  if (await dbFile.exists()) {
    await dbFile.delete();
  }

  // کپی بکاپ روی دیتابیس اصلی
  await File(selectedBackupPath).copy(dbPath);
  print("✅ بازیابی دیتابیس انجام شد از فایل: $selectedBackupPath");
}

Future<void> saveBackupDirectory(String directoryPath) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString("backup_directory", directoryPath);
}

Future<String?> getBackupDirectory() async {
  final prefs = await SharedPreferences.getInstance();
  String? savedPath = prefs.getString("backup_directory");

  if (savedPath != null) {
    return savedPath; // مسیر قبلی
  } else {
    // اولین بار کاربر باید مسیر انتخاب کند
    String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
    if (selectedDirectory != null) {
      await saveBackupDirectory(selectedDirectory);
      return selectedDirectory;
    }
  }
  return null;
}

Future<void> changeBackupDirectory() async {
  String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
  if (selectedDirectory != null) {
    await saveBackupDirectory(selectedDirectory);
    print("✅ مسیر جدید ذخیره شد: $selectedDirectory");
  } else {
    print("❌ کاربر مسیری انتخاب نکرد.");
  }
}


final backupManager = BackupManager();


Future<void> runproject() async {
  await copyDatabaseFromAssets('mobile2.db');

  // ✅ شروع بکاپ خودکار
  backupManager.startAutoBackup('mobile2.db');


  final dbPath = await getDatabasePath('mobile2.db');
  final dbHelper = DatabaseHelper(dbPath);
  dbHelper.createAllTables();

  final SharedPreferences prefs = await SharedPreferences.getInstance();

  final ipAddress = prefs.getString('ip_address') ?? '0.0.0.0'; // پیش‌فرض به همه اینترفیس‌ها

  final portNumber = prefs.getString('port_number') ?? ''; // پیش‌فرض

  final server = await HttpServer.bind(InternetAddress.anyIPv4,8080,);

  print('WebSocket server is running on ws://127.0.0.1:8080');

  final List<IOWebSocketChannel> clients = [];

  await for (HttpRequest request in server) {
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      final webSocket = await WebSocketTransformer.upgrade(request);
      final channel = IOWebSocketChannel(webSocket);

      // افزودن کلاینت جدید به لیست
      clients.add(channel);
      print('Client connected');
      // ارسال مواد ها به کلاینت
      channel.sink.add(jsonEncode({
        'type': 'all_access',
        'data': dbHelper.getAllAccess(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_mobileinfo',
        'data': dbHelper.getAllMobileinfo(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_trad',
        'data': dbHelper.getAllTrade(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_accesspurchess',
        'data': dbHelper.getAllaccessPurches(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_mobilepurchess',
        'data': dbHelper.getAllmobilePurches(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_accesssells',
        'data': dbHelper.getAllAccessSells(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_mobilesells',
        'data': dbHelper.getAllmobileSells(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_nexpenses',
        'data': dbHelper.getAllNewExpenses(),
      }));
      channel.sink.add(jsonEncode({
        'type': 'all_cash',
        'data': dbHelper.getAllCashflows(),
      }));
      ///////////////////////////////////////////////////////////////
      channel.stream.listen((message) async {
        print("📥 Received from server: $message");

        try {
          final data = jsonDecode(message);
          // در قسمت مدیریت WebSocket
          if (data['type'] == 'new_mobileinfo') {
            final lastID = dbHelper.insertMobileinfo(data['mobileinfo']);

            final shoesData = Map<String, dynamic>.from(data['mobileinfo']);
            shoesData.remove('mobileinfoId');
            shoesData['mobileinfoId'] = lastID;

            final response = jsonEncode({
              'type': 'new_mobileinfo',
              'data': shoesData,
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ///////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_mobileinfo') {
            final mobileinfo = data['data']['mobileinfoId'];
            dbHelper.deletemobileinfo(mobileinfo); // حذف از دیتابیس

            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_mobileinfo',
              'data': {'mobileinfoId': mobileinfo}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            //////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_all_mobileinfo') {
            dbHelper.deleteAllmobileinfo(); // حذف همه فروش‌ها از دیتابیس
            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_mobileinfo',
              'data': {}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
          } else if (data['type'] == 'update_mobileinfo') {
            // پردازش درخواست ویرایش
            final mobileinfoId = data['mobileinfoId'];
            final updatemobileinfo = data['mobileinfo'];

            final affectedRows = dbHelper.updateMobileinfo(mobileinfoId, updatemobileinfo);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_mobileinfo',
                'success': true,
                'mobileinfoId': mobileinfoId,
                'data': updatemobileinfo,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_mobileinfo',
                'success': false,
                'error': 'رکورد با mobileinfoId $mobileinfoId یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            /////////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'new_access') {
            final lastID = dbHelper.insertaccess(data['access']);

            final accessData = Map<String, dynamic>.from(data['access']);
            accessData.remove('accessId');
            accessData['accessId'] = lastID;

            final response = jsonEncode({
              'type': 'new_access',
              'data': accessData,
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ///////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_access') {
            final access = data['data']['accessId'];
            dbHelper.deleteAccess(access); // حذف از دیتابیس

            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_access',
              'data': {'accessId': access}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            //////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_all_access') {
            dbHelper.deleteAllAccess(); // حذف همه فروش‌ها از دیتابیس
            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_access',
              'data': {}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
          } else if (data['type'] == 'update_access') {
            // پردازش درخواست ویرایش
            final access = data['accessId'];
            final updateaccess = data['access'];

            final affectedRows = dbHelper.updateAccess(access, updateaccess);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_access',
                'success': true,
                'accessId': access,
                'data': updateaccess,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_access',
                'success': false,
                'error': 'رکورد با accessId $access یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            /////////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'new_accessPurchess') {
            final lastID = dbHelper.insertaccessPurches(data['accessPurchess']);
            final purchessData = Map<String, dynamic>.from(data['accessPurchess']);
            purchessData.remove('accessPurchessId');
            purchessData['accessPurchessId'] = lastID;
            final response = jsonEncode({
              'type': 'new_accessPurchess',
              'data': purchessData,
            });
            for (final client in clients) {
              client.sink.add(response);
            }
            ///////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_accessPurchess') {
            final accessPurchessid = data['data']['accessPurchessId'];
            dbHelper.deleteaccessPurches(accessPurchessid); // حذف از دیتابیس

            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_accessPurchess',
              'data': {'accessPurchessId': accessPurchessid}
            });
            for (final client in clients) {
              client.sink.add(response);
            }
            //////////////////////////////////////////////////////////////////
          } else if (data['type'] == 'update_accessPurchess') {
            // پردازش درخواست ویرایش
            final accessPurchessid = data['accessPurchessId'];
            final updateaccessPurchess = data['accessPurchess'];

            final affectedRows = dbHelper.updateaccessPurches(accessPurchessid, updateaccessPurchess);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_accessPurchess',
                'success': true,
                'accessPurchessId': accessPurchessid,
                'data': updateaccessPurchess,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_accessPurchess',
                'success': false,
                'error': 'رکورد با accessPurchessId $accessPurchessid یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            /////////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_all_accessPurchess') {
            dbHelper.deleteAllaccessPurchase(); // حذف همه فروش‌ها از دیتابیس

            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_accessPurchess',
              'data': {}
            });
            for (final client in clients) {
              client.sink.add(response);
            }
          }else if (data['type'] == 'new_mobilePurchess') {
            final lastID = dbHelper.insertmobilePurches(data['mobilePurchess']);
            final purchessData = Map<String, dynamic>.from(data['mobilePurchess']);
            purchessData.remove('mobilePurchessId');
            purchessData['mobilePurchessId'] = lastID;
            final response = jsonEncode({
              'type': 'new_mobilePurchess',
              'data': purchessData,
            });
            for (final client in clients) {
              client.sink.add(response);
            }
            ///////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_mobilePurchess') {
            final mobilePurchessid = data['data']['mobilePurchessId'];
            dbHelper.deletemobilePurches(mobilePurchessid); // حذف از دیتابیس

            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_mobilePurchess',
              'data': {'mobilePurchessId': mobilePurchessid}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            //////////////////////////////////////////////////////////////////
          } else if (data['type'] == 'update_mobilePurchess') {
            // پردازش درخواست ویرایش
            final mobilePurchessid = data['mobilePurchessId'];
            final updatemobilePurchess = data['mobilePurchess'];

            final affectedRows = dbHelper.updatemobilePurches(mobilePurchessid, updatemobilePurchess);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_mobilePurchess',
                'success': true,
                'mobilePurchessId': mobilePurchessid,
                'data': updatemobilePurchess,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_mobilePurchess',
                'success': false,
                'error': 'رکورد با mobilePurchessId $mobilePurchessid یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            /////////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_all_mobilePurchess') {
            dbHelper.deleteAllmobilePurchase(); // حذف همه فروش‌ها از دیتابیس

            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_mobilePurchess',
              'data': {}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
          }else if (data['type'] == 'new_accesssells') {
            final lastID = dbHelper.insertAccessSell(data['accesssells']); // مقدار واقعی ID
            final sellData = Map<String, dynamic>.from(data['accesssells']);
            sellData.remove('accesssellsId');
            sellData['accesssellsId'] = lastID; // ← این خط خیلی مهمه
            final response = jsonEncode({
              'type': 'new_accesssells',
              'data': sellData,
            });

            for (final client in clients) {
              client.sink.add(response);
            }
          }
          else if (data['type'] == 'update_accesssells') {
            // پردازش درخواست ویرایش
            final sellsId = data['accesssellsId'];
            final updatedSell = data['accesssells'];

            final affectedRows = dbHelper.updateAccessSell(sellsId, updatedSell);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_accesssells',
                'success': true,
                'accesssellsId': sellsId,
                'data': updatedSell,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_accesssells',
                'success': false,
                'error': 'رکورد با accesssellsId $sellsId یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            /////////////////////////////////////////////////////////////////////
          }
            else if (data['type'] == 'delete_accesssells') {
            final energyId = data['data']['accesssellsId'];
            dbHelper.deleteAccessselles(energyId); // حذف از دیتابیس
            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_accesssells',
              'data': {'accesssellsId': energyId}
            });
            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_all_accesssells') {
            dbHelper.deleteAllAccessSells(); // حذف همه فروش‌ها از دیتابیس
            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_accesssells',
              'data': {}
            });
            for (final client in clients) {
              client.sink.add(response);
            }
          }else if (data['type'] == 'new_mobilesells') {
            final lastID = dbHelper.insertmobileSell(data['mobilesells']); // مقدار واقعی ID
            final sellData = Map<String, dynamic>.from(data['mobilesells']);
            sellData.remove('mobilesellsId');
            sellData['mobilesellsId'] = lastID; // ← این خط خیلی مهمه
            final response = jsonEncode({
              'type': 'new_mobilesells',
              'data': sellData,
            });

            for (final client in clients) {
              client.sink.add(response);
            }
          }
          else if (data['type'] == 'update_mobilesells') {
            // پردازش درخواست ویرایش
            final sellsId = data['mobilesellsId'];
            final updatedSell = data['mobilesells'];

            final affectedRows = dbHelper.updatemobileSell(sellsId, updatedSell);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_mobilesells',
                'success': true,
                'mobilesellsId': sellsId,
                'data': updatedSell,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_mobilesells',
                'success': false,
                'error': 'رکورد با mobilesellsId $sellsId یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            /////////////////////////////////////////////////////////////////////
          }
          else if (data['type'] == 'delete_mobilesells') {
            final energyId = data['data']['mobilesellsId'];
            dbHelper.deletemobileselles(energyId); // حذف از دیتابیس
            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_mobilesells',
              'data': {'mobilesellsId': energyId}
            });
            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_all_mobilesells') {
            dbHelper.deleteAllmobileSells(); // حذف همه فروش‌ها از دیتابیس
            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_mobilesells',
              'data': {}
            });
            for (final client in clients) {
              client.sink.add(response);
            }
          }else if (data['type'] == 'new_nexpenses') {
            final lastID = dbHelper.insertNewExpenses(data['NewExpenses']);

            // ساخت یک کپی جدید از داده‌ها بدون sellsId قدیمی
            final sellData = Map<String, dynamic>.from(data['NewExpenses']);
            sellData.remove('expensesId'); // حذف sellsId قدیمی اگر وجود دارد
            sellData['expensesId'] = lastID; // اضافه کردن sellsId جدید

            final response = jsonEncode({
              'type': 'new_nexpenses',
              'data': sellData, // استفاده از نسخه اصلاح‌شده
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_nexpenses') {
            final expensesId = data['data']['expensesId'];
            dbHelper.deleteNewExpenses(expensesId); // حذف از دیتابیس

            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_nexpenses',
              'data': {'expensesId': expensesId}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////////
          }else if (data['type'] == 'update_newexpenses') {
            try {
              print('Server: received update_newexpenses -> $data');

              // تبدیل امن expensesId به int
              final rawId = data['expensesId'];
              final expensesId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
              if (expensesId == null) {
                print('Server: invalid expensesId: $rawId');
                // ارسال خطا به کلاینت‌ها یا فقط به فرستنده
                final resp = jsonEncode({
                  'type': 'update_newexpenses',
                  'success': false,
                  'error': 'invalid expensesId',
                });
                for (final client in clients) client.sink.add(resp);
                return;
              }

              final updateMap = data['NewExpenses'] ?? {};
              final affectedRows = dbHelper.updateNewExpenes(expensesId, updateMap);
              print('Server: update affectedRows = $affectedRows for id=$expensesId');

              final response = affectedRows > 0
                  ? jsonEncode({
                'type': 'update_newexpenses',
                'success': true,
                'expensesId': expensesId,
                'data': updateMap,
              })
                  : jsonEncode({
                'type': 'update_newexpenses',
                'success': false,
                'error': 'رکورد با expensesId $expensesId یافت نشد',
              });

              // broadcast به همه کلاینت‌ها
              for (final client in clients) {
                client.sink.add(response);
              }
            } catch (e, st) {
              print('Server: exception in update_newexpenses: $e\n$st');
            }
          }else if (data['type'] == 'delete_all_expensese') {
            dbHelper.deleteAllNewExpenses(); // حذف همه فروش‌ها از دیتابیس

            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_expensese',
              'data': {}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
          }else if (data['type'] == 'new_cash') {
            final lastID = dbHelper.insertCashflows(data['cashflows']);

            // ساخت یک کپی جدید از داده‌ها بدون sellsId قدیمی
            final sellData = Map<String, dynamic>.from(data['cashflows']);
            sellData.remove('cashId'); // حذف sellsId قدیمی اگر وجود دارد
            sellData['cashId'] = lastID; // اضافه کردن sellsId جدید

            final response = jsonEncode({
              'type': 'new_cash',
              'data': sellData, // استفاده از نسخه اصلاح‌شده
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_cash') {
            final tradId = data['data']['cashId'];
            dbHelper.deleteCashflows(tradId); // حذف از دیتابیس

            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_cash',
              'data': {'cashId': tradId}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////////
          }else if (data['type'] == 'update_cash') {
            // پردازش درخواست ویرایش
            final tradid = data['cashId'];
            final updatetrad = data['cashflows'];

            final affectedRows = dbHelper.updateCashflows(tradid, updatetrad);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_cash',
                'success': true,
                'cashId': tradid,
                'data': updatetrad,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_cash',
                'success': false,
                'error': 'رکورد با cashId $tradid یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            ///////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'get_invoice_number') {
            final date = data['data']['datee'];
            final invoiceNumber = dbHelper.generateInvoiceNumbermobile(date);
            final response = jsonEncode({
              'type': 'get_invoice_number', // 🔁 تغییر دادیم اینجا
              'data': {
                'invoicenumber': invoiceNumber,
              }
            });
            channel.sink.add(response);
          }else if (data['type'] == 'get_invoice_numberaccess') {
            final date = data['data']['datee'];
            final invoiceNumber = dbHelper.generateInvoiceNumberaccess(date);
            final response = jsonEncode({
              'type': 'get_invoice_numberaccess', // 🔁 تغییر دادیم اینجا
              'data': {
                'invoicenumber': invoiceNumber,
              }
            });
            channel.sink.add(response);
          }else if (data['type'] == 'delete_all_expensese') {
            dbHelper.deleteAllNewExpenses(); // حذف همه فروش‌ها از دیتابیس

            // اطلاع‌رسانی به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_all_expensese',
              'data': {}
            });
            for (final client in clients) {
              client.sink.add(response);
            }
          }else if (data['type'] == 'new_trad') {
            final lastID = dbHelper.insertTrade(data['trad']);

            // ساخت یک کپی جدید از داده‌ها بدون sellsId قدیمی
            final sellData = Map<String, dynamic>.from(data['trad']);
            sellData.remove('tradId'); // حذف sellsId قدیمی اگر وجود دارد
            sellData['tradId'] = lastID; // اضافه کردن sellsId جدید

            final response = jsonEncode({
              'type': 'new_trad',
              'data': sellData, // استفاده از نسخه اصلاح‌شده
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////////////////
          }else if (data['type'] == 'delete_trad') {
            final tradId = data['data']['tradId'];
            dbHelper.deleteTrade(tradId); // حذف از دیتابیس

            // ارسال پاسخ به همه کلاینت‌ها
            final response = jsonEncode({
              'type': 'delete_trad',
              'data': {'tradId': tradId}
            });

            for (final client in clients) {
              client.sink.add(response);
            }
            ////////////////////////////////////////////////////////////
          }else if (data['type'] == 'update_trad') {
            // پردازش درخواست ویرایش
            final tradid = data['tradId'];
            final updatetrad = data['trad'];

            final affectedRows = dbHelper.updateTrade(tradid, updatetrad);

            if (affectedRows > 0) {
              // اگر ویرایش موفق بود
              final response = jsonEncode({
                'type': 'update_trad',
                'success': true,
                'tradId': tradid,
                'data': updatetrad,
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            } else {
              // اگر رکوردی یافت نشد
              final response = jsonEncode({
                'type': 'update_trad',
                'success': false,
                'error': 'رکورد با tradId $tradid یافت نشد',
              });
              for (final client in clients) {
                client.sink.add(response);
              }
            }
            /////////////////////////////////////////////////////////////////////
          }

        } catch (error) {
          print('Error parsing message: $error');
        }
      }, onDone: () {
        // حذف کلاینت از لیست هنگام قطع ارتباط
        clients.remove(channel);
      });
    } else {
      request.response.statusCode = HttpStatus.forbidden;
      request.response.close();
    }
  }
}