import 'dart:convert';

import 'package:sqlite3/sqlite3.dart';

class DatabaseHelper {
  final Database _db;

  static const int latestVersion = 1;

  DatabaseHelper(String path) : _db = sqlite3.open(path) {
    _init();
  }

  void _migrateToV1() {
    // اضافه کردن ستونfloor به جدول locations اگر هنوز موجود نیست
    _addColumnIfNotExists('mobilePurchess', 'sellprice', 'TEXT');
    _addColumnIfNotExists('accessPurchess', 'sellprice', 'TEXT');
  }

  void _addColumnIfNotExists(String table, String column, String type) {
    final info = _db.select('PRAGMA table_info($table);');
    final cols = info.map((r) => r['name'] as String).toSet();
    if (!cols.contains(column)) {
      _db.execute('ALTER TABLE $table ADD COLUMN $column $type;');
      print('DB: added column $column to $table');
    } else {
      print('DB: column $column already exists in $table');
    }
  }

  void _init() {
    // 1️⃣ خواندن نسخه فعلی دیتابیس
    final row = _db.select('PRAGMA user_version;').first;
    var currentVersion = row.values.first as int;
    print('DB: current user_version = $currentVersion');


    if (currentVersion == 0) {
      createAllTables();
      _db.execute('PRAGMA user_version = 0;'); // صریحاً روی 0 می‌گذاریم
      print('DB: createAllTables executed. user_version left at 0.');
    }


    if (currentVersion < latestVersion) {
      _runMigrations(currentVersion);
    }
  }

  void _runMigrations(int currentVersion) {

    if (currentVersion < 1 && latestVersion >= 1)
    {
      _migrateToV1();
      _db.execute('PRAGMA user_version = 1;');
      print('DB migrated to v1');
    }
    // if (currentVersion < 2)  {
    //   _migrateToV2();
    //   _db.execute('PRAGMA user_version = 2;');
    //   print('DB migrated to v2');
    //   currentVersion = 2;
    // }
  }

  void createAllTables() {
    /// accessinfo
    _db.execute('''
    CREATE TABLE IF NOT EXISTS access (
  accessId INTEGER PRIMARY KEY AUTOINCREMENT,
  accessName TEXT
)
  ''');

    /// accesspurchase
    _db.execute('''
    CREATE TABLE IF NOT EXISTS accessPurchess (
  accessPurchessId INTEGER PRIMARY KEY AUTOINCREMENT,
  companyName TEXT,
  factorNumber TEXT,
  factorDate TEXT,
  companyPhone TEXT,
  accessName TEXT,
  price TEXT,
  quantity,
  paid TEXT,
  paiddate TEXT,
  totalFactor TEXT
)
  ''');
    /// accesssells
    _db.execute('''
    CREATE TABLE IF NOT EXISTS accesssells (
  accesssellsId INTEGER PRIMARY KEY AUTOINCREMENT,
  customerName TEXT,
  phone TEXT,
  accessName TEXT,
  price TEXT,
  quantity TEXT,
  timee TEXT,
  datee TEXT,
  totalbell TEXT,
  payment TEXT,
  unpayment TEXT,
  discount TEXT,
  invoicenumber TEXT,
  paydate TEXT,
  purchase TEXT,
  totalpurchase TEXT
)
  ''');

    /// mobileinfo
    _db.execute('''
    CREATE TABLE IF NOT EXISTS mobileinfo (
  mobileinfoId INTEGER PRIMARY KEY AUTOINCREMENT,
  mobileName TEXT,
  mobileColor TEXT,
  mobileRam TEXT,
  mobileMemory TEXT,
  mobileModel TEXT
)
  ''');
    /// mobilepurchase
    _db.execute('''
    CREATE TABLE IF NOT EXISTS mobilePurchess (
  mobilePurchessId INTEGER PRIMARY KEY AUTOINCREMENT,
  companyName TEXT,
  factorNumber TEXT,
  factorDate TEXT,
  companyPhone TEXT,
  mobileName TEXT,
  mobileIME TEXT,
  mobileColor TEXT,
  mobileRam TEXT,
  mobileMemory TEXT,
  mobileModel TEXT,
  price TEXT,
  quantity,
  paid TEXT,
  paiddate TEXT,
  totalFactor TEXT
)
  ''');
    /// mobilesells
    _db.execute('''
    CREATE TABLE IF NOT EXISTS mobilesells (
  mobilesellsId INTEGER PRIMARY KEY AUTOINCREMENT,
  customerName TEXT,
  phone TEXT,
  mobileName TEXT,
  mobileIME TEXT,
  mobileColor TEXT,
  mobileRam TEXT,
  mobileMemory TEXT,
  mobileModel TEXT,
  price TEXT,
  quantity TEXT,
  timee TEXT,
  datee TEXT,
  totalbell TEXT,
  payment TEXT,
  unpayment TEXT,
  discount TEXT,
  invoicenumber TEXT,
  paydate TEXT,
  purchase TEXT,
  totalpurchase TEXT
)
  ''');

    /// Expenses
    _db.execute('''
    CREATE TABLE IF NOT EXISTS NewExpenses (
  expensesId INTEGER PRIMARY KEY AUTOINCREMENT,
  month TEXT,
  year TEXT,
  description TEXT,
  by TEXT,
  amount TEXT,
  datee TEXT,
  totalFactor TEXT,
  fedollar TEXT,
  totaldollar TEXT
 
)
  ''');
    /// CashFlows
    _db.execute('''
    CREATE TABLE IF NOT EXISTS cashflows (
    cashId INTEGER PRIMARY KEY AUTOINCREMENT,
    description TEXT,
    description2 TEXT,
    catch TEXT,
    payment TEXT,
    datee TEXT,
    totalCatch TEXT,
    totalPayment TEXT, 
    remain TEXT,
    title TEXT
    );
  ''');
    /// trade
    _db.execute('''
    CREATE TABLE IF NOT EXISTS trad (
    tradId INTEGER PRIMARY KEY AUTOINCREMENT,
    personName TEXT,
    address TEXT,
    phone TEXT,
    description TEXT,
    catch TEXT,
    payment TEXT,
    datee TEXT,
    countdate TEXT,
    totalCatch TEXT,
    totalPayment TEXT, 
    remain TEXT,
    balance
    );
  ''');
  }

  int insertAccessSell(Map<String, dynamic> accesssell) {
    // مرحله 1: چک کن شماره فاکتور تکراری نباشد
    final checkStmt = _db.prepare('''
    SELECT COUNT(*) FROM accesssells WHERE datee = ? AND invoicenumber = ?
  ''');
    final checkResult = checkStmt.select([accesssell['datee'], accesssell['invoicenumber']]);
    final exists = checkResult.first.values.first as int;

    // مرحله 2: اگر تکراری بود یک شماره جدید بده
    if (exists > 0) {
      final fixStmt = _db.prepare('''
      SELECT MAX(CAST(invoicenumber AS INTEGER)) FROM accesssells WHERE datee = ?
    ''');
      final fixResult = fixStmt.select([accesssell['datee']]);
      final maxNumber = fixResult.first.values.first as int? ?? 0;
      accesssell['invoicenumber'] = (maxNumber + 1).toString();
    }
    final stmt = _db.prepare('''
    INSERT INTO accesssells (
      customerName,phone,accessName,price,quantity,
      totalbell,timee,datee,invoicenumber,payment,unpayment,discount,paydate,purchase,totalpurchase)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,?)
  ''');
    stmt.execute([
      accesssell['customerName'],
      accesssell['phone'],
      jsonEncode(accesssell['accessName']),
      jsonEncode(accesssell['price']),
      jsonEncode(accesssell['quantity']),
      accesssell['totalbell'],
      accesssell['timee'],
      accesssell['datee'],
      accesssell['invoicenumber'],
      accesssell['payment'],
      accesssell['unpayment'],
      accesssell['discount'],
      accesssell["paydate"],
      jsonEncode(accesssell['purchase']),
      accesssell["totalpurchase"],
    ]);
    print(accesssell);
    final lastInsertRowId = _db.lastInsertRowId;
    stmt.dispose(); // آزاد کردن منابع
    return lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllAccessSells() {
    final result =
    _db.select('SELECT * FROM accesssells ORDER BY accesssellsId DESC');

    return result.map((row) {
      return {
        'accesssellsId': row['accesssellsId'],
        'customerName': row['customerName'],
        'phone': row['phone'],
        'accessName': jsonDecode(row['accessName']), // تبدیل JSON به لیست
        'price': jsonDecode(row['price']), // تبدیل JSON به لیست
        'quantity': jsonDecode(row['quantity']), // تبدیل JSON به لیست
        'totalbell': row['totalbell'],
        'timee': row['timee'],
        'datee': row['datee'],
        'payment': row['payment'],
        'unpayment': row['unpayment'],
        'discount': row['discount'],
        'invoicenumber': row['invoicenumber'],
        "paydate":row["paydate"]??"",
        'purchase': jsonDecode(row['purchase']),
        "totalpurchase":row["totalpurchase"]??"",
      };
    }).toList();
  }

  int updateAccessSell(int sellsId, Map<String, dynamic> updatedSell) {
    final stmt = _db.prepare('''
    UPDATE accesssells SET
      customerName = ?,
      phone = ?,
      accessName = ?,
      price = ?,
      quantity = ?,
      totalbell = ?,
      timee = ?,
      datee = ?,
      payment = ?,
      unpayment = ?,
      discount = ?,
      invoicenumber = ?,
      paydate = ?,
      purchase = ?,
      totalpurchase = ?
    WHERE accesssellsId = ?
  ''');

    stmt.execute([
      updatedSell['customerName'],
      updatedSell['phone'],
      jsonEncode(updatedSell['accessName']),
      jsonEncode(updatedSell['price']),
      jsonEncode(updatedSell['quantity']),
      updatedSell['totalbell'],
      updatedSell['timee'],
      updatedSell['datee'],
      updatedSell['payment'],
      updatedSell['unpayment'],
      updatedSell['discount'],
      updatedSell['invoicenumber'],
      updatedSell["paydate"],
      jsonEncode(updatedSell['purchase']),
      updatedSell["totalpurchase"],
      sellsId
    ]);

    final affectedRows = _db.updatedRows;
    stmt.dispose();
    return affectedRows;
  }

  bool deleteAccessselles(int enpurch) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM accesssells WHERE accesssellsId = ?
    ''');
      stmt.execute([enpurch]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting accesssells: $e");
      return false; // خطا در حذف
    }
  }

  bool deleteAllAccessSells() {
    try {
      final stmt = _db.prepare('DELETE FROM accesssells'); // حذف همه رکوردها
      stmt.execute([]);
      return true; // موفقیت‌آمیز
    } catch (e) {
      print("Error deleting all accesssells: $e");
      return false;
    }
  }
  //////////////////////////////////////////////////////////////////////////
  int insertmobileSell(Map<String, dynamic> mobile) {
    // مرحله 1: چک کن شماره فاکتور تکراری نباشد
    final checkStmt = _db.prepare('''
    SELECT COUNT(*) FROM mobilesells WHERE datee = ? AND invoicenumber = ?
  ''');
    final checkResult = checkStmt.select([mobile['datee'], mobile['invoicenumber']]);
    final exists = checkResult.first.values.first as int;

    // مرحله 2: اگر تکراری بود یک شماره جدید بده
    if (exists > 0) {
      final fixStmt = _db.prepare('''
      SELECT MAX(CAST(invoicenumber AS INTEGER)) FROM mobilesells WHERE datee = ?
    ''');
      final fixResult = fixStmt.select([mobile['datee']]);
      final maxNumber = fixResult.first.values.first as int? ?? 0;
      mobile['invoicenumber'] = (maxNumber + 1).toString();
    }
    final stmt = _db.prepare('''
    INSERT INTO mobilesells (
      customerName,phone,mobileName,mobileIME,mobileColor,mobileRam,mobileMemory,mobileModel,price,quantity,
      totalbell,timee,datee,invoicenumber,payment,unpayment,discount,paydate,purchase,totalpurchase)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,?,?,?,?,?,?)
  ''');
    stmt.execute([
      mobile['customerName'],
      mobile['phone'],
      jsonEncode(mobile['mobileName']),
      jsonEncode(mobile['mobileIME']),
      jsonEncode(mobile['mobileColor']),
      jsonEncode(mobile['mobileRam']),
      jsonEncode(mobile['mobileMemory']),
      jsonEncode(mobile['mobileModel']),
      jsonEncode(mobile['price']),
      jsonEncode(mobile['quantity']),
      mobile['totalbell'],
      mobile['timee'],
      mobile['datee'],
      mobile['invoicenumber'],
      mobile['payment'],
      mobile['unpayment'],
      mobile['discount'],
      mobile["paydate"],
      jsonEncode(mobile['purchase']),
      mobile["totalpurchase"],
    ]);
    print(mobile);
    final lastInsertRowId = _db.lastInsertRowId;
    stmt.dispose(); // آزاد کردن منابع
    return lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllmobileSells() {
    final result =
    _db.select('SELECT * FROM mobilesells ORDER BY mobilesellsId DESC');

    return result.map((row) {
      return {
        'mobilesellsId': row['mobilesellsId'],
        'customerName': row['customerName'],
        'phone': row['phone'],
        'mobileName': jsonDecode(row['mobileName']), // تبدیل JSON به لیست
        'mobileIME': jsonDecode(row['mobileIME']), // تبدیل JSON به لیست
        'mobileColor': jsonDecode(row['mobileColor']), // تبدیل JSON به لیست
        'mobileRam': jsonDecode(row['mobileRam']), // تبدیل JSON به لیست
        'mobileMemory': jsonDecode(row['mobileMemory']), // تبدیل JSON به لیست
        'mobileModel': jsonDecode(row['mobileModel']), // تبدیل JSON به لیست
        'price': jsonDecode(row['price']), // تبدیل JSON به لیست
        'quantity': jsonDecode(row['quantity']), // تبدیل JSON به لیست
        'totalbell': row['totalbell'],
        'timee': row['timee'],
        'datee': row['datee'],
        'payment': row['payment'],
        'unpayment': row['unpayment'],
        'discount': row['discount'],
        'invoicenumber': row['invoicenumber'],
        "paydate":row["paydate"]??"",
        'purchase': row['purchase'] != null ? jsonDecode(row['purchase']) : [],
        "totalpurchase":row["totalpurchase"]??"",
      };
    }).toList();
  }

  int updatemobileSell(int sellsId, Map<String, dynamic> updatedSell) {
    final stmt = _db.prepare('''
    UPDATE mobilesells SET
      customerName = ?,
      phone = ?,
      mobileName = ?,
      mobileIME = ?,
      mobileRam = ?,
      mobileColor = ?,
      mobileMemory = ?,
      mobileModel = ?,
      price = ?,
      quantity = ?,
      totalbell = ?,
      timee = ?,
      datee = ?,
      payment = ?,
      unpayment = ?,
      discount = ?,
      invoicenumber = ?,
      paydate = ?
    WHERE mobilesellsId = ?
  ''');

    stmt.execute([
      updatedSell['customerName'],
      updatedSell['phone'],
      jsonEncode(updatedSell['mobileName']),
      jsonEncode(updatedSell['mobileIME']),
      jsonEncode(updatedSell['mobileColor']),
      jsonEncode(updatedSell['mobileRam']),
      jsonEncode(updatedSell['mobileMemory']),
      jsonEncode(updatedSell['mobileModel']),
      jsonEncode(updatedSell['price']),
      jsonEncode(updatedSell['quantity']),
      updatedSell['totalbell'],
      updatedSell['timee'],
      updatedSell['datee'],
      updatedSell['payment'],
      updatedSell['unpayment'],
      updatedSell['discount'],
      updatedSell['invoicenumber'],
      updatedSell["paydate"],
      sellsId
    ]);

    final affectedRows = _db.updatedRows;
    stmt.dispose();
    // print('Received update_sell: $updatedSell, addedFoods: ${updatedSell['addedFoods']}, removedFoods: ${updatedSell['removedFoods']}');

    return affectedRows;
  }

  bool deletemobileselles(int enpurch) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM mobilesells WHERE mobilesellsId = ?
    ''');
      stmt.execute([enpurch]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting mobilesells: $e");
      return false; // خطا در حذف
    }
  }

  bool deleteAllmobileSells() {
    try {
      final stmt = _db.prepare('DELETE FROM mobilesells'); // حذف همه رکوردها
      stmt.execute([]);
      return true; // موفقیت‌آمیز
    } catch (e) {
      print("Error deleting all mobilesells: $e");
      return false;
    }
  }

/////////////////////////////////////////////////////////////////////////////
  int insertMobileinfo(Map<String, dynamic> mobileinfo) {
    final stmt = _db.prepare('''
    INSERT INTO mobileinfo (
      mobileName,mobileColor,mobileRam,mobileMemory,mobileModel) 
      VALUES (?, ?, ?, ?,?)
  ''');
    stmt.execute([
      mobileinfo['mobileName'],
      mobileinfo['mobileColor'],
      mobileinfo['mobileRam'],
      mobileinfo['mobileMemory'],
      mobileinfo['mobileModel'],
    ]);
    final lastInsertRowId = _db.lastInsertRowId;
    stmt.dispose(); // آزاد کردن منابع
    return lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllMobileinfo() {
    final result =
    _db.select('SELECT * FROM mobileinfo ORDER BY mobileinfoId DESC');

    return result.map((row) {
      return {
        'mobileinfoId': row['mobileinfoId'],
        'mobileName':row['mobileName'], // تبدیل JSON به لیست
        'mobileColor':row['mobileColor'], // تبدیل JSON به لیست
        'mobileRam':row['mobileRam'], // تبدیل JSON به لیست
        'mobileMemory':row['mobileMemory'], // تبدیل JSON به لیست
        'mobileModel':row['mobileModel'], // تبدیل JSON به لیست
      };
    }).toList();
  }

  int updateMobileinfo(int shoesId, Map<String, dynamic> updatedSell) {
    final stmt = _db.prepare('''
    UPDATE mobileinfo SET
    mobileName = ?,
    mobileModel = ?
    WHERE mobileinfoId = ?
  ''');

    stmt.execute([
      updatedSell['mobileName'],
      updatedSell['mobileModel'],
      shoesId,
    ]);
    final affectedRows = _db.updatedRows;
    stmt.dispose(); // آزاد کردن منابع
    return affectedRows; // تعداد ردیف‌های به‌روز شده
  }

  bool deletemobileinfo(int shoes) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM mobileinfo WHERE mobileinfoId = ?
    ''');
      stmt.execute([shoes]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting mobileinfo: $e");
      return false; // خطا در حذف
    }
  }

  bool deleteAllmobileinfo() {
    try {
      final stmt = _db.prepare('DELETE FROM mobileinfo'); // حذف همه رکوردها
      stmt.execute([]);
      return true; // موفقیت‌آمیز
    } catch (e) {
      print("Error deleting all mobileinfo: $e");
      return false;
    }
  }
  // ////////////////////////////////////////////////////////////////////////
  int insertaccess(Map<String, dynamic> access) {
    final stmt = _db.prepare('''
    INSERT INTO access (
      accessName) 
      VALUES (?)
  ''');

    stmt.execute([
      access['accessName'],

    ]);
    final lastInsertRowId = _db.lastInsertRowId;
    stmt.dispose(); // آزاد کردن منابع
    return lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllAccess() {
    final result =
    _db.select('SELECT * FROM access ORDER BY accessId DESC');

    return result.map((row) {
      return {
        'accessId': row['accessId'],
        'accessName': row['accessName'],
      };
    }).toList();
  }

  int updateAccess(int accessId, Map<String, dynamic> updatedAccess) {
    final stmt = _db.prepare('''
    UPDATE shoes SET
    accessName = ?
    WHERE accessId = ?
  ''');

    stmt.execute([
      updatedAccess['accessName'],
      accessId,
    ]);
    final affectedRows = _db.updatedRows;
    stmt.dispose(); // آزاد کردن منابع
    return affectedRows; // تعداد ردیف‌های به‌روز شده
  }

  bool deleteAccess(int shoes) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM access WHERE accessId = ?
    ''');
      stmt.execute([shoes]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting access: $e");
      return false; // خطا در حذف
    }
  }

  bool deleteAllAccess() {
    try {
      final stmt = _db.prepare('DELETE FROM access'); // حذف همه رکوردها
      stmt.execute([]);
      return true; // موفقیت‌آمیز
    } catch (e) {
      print("Error deleting all access: $e");
      return false;
    }
  }
  // ////////////////////////////////////////////////////////////////////////
  int insertaccessPurches(Map<String, dynamic> purches) {
    final stmt = _db.prepare('''
    INSERT INTO accessPurchess (
      companyName, factorNumber, factorDate, companyPhone, accessName,price,quantity,paid,paiddate, totalFactor,sellprice)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?,?,?)
  ''');

    stmt.execute([
      purches['companyName'],
      purches['factorNumber'],
      purches['factorDate'],
      purches['companyPhone'],
      jsonEncode(purches['accessName']),
      jsonEncode(purches['price']),
      jsonEncode(purches['quantity']),
      jsonEncode(purches['paid']),
      jsonEncode(purches['paiddate']),
      purches['totalFactor'],
      jsonEncode(purches['sellprice']),
    ]);

    final lastInsertRowId = _db.lastInsertRowId;
    stmt.dispose(); // آزاد کردن منابع
    return lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllaccessPurches() {
    final result =
    _db.select('SELECT * FROM accessPurchess ORDER BY accessPurchessId DESC');

    return result.map((row) {
      return {
        'accessPurchessId': row['accessPurchessId'],
        'companyName': row['companyName'],
        'factorNumber': row['factorNumber'],
        'factorDate': row['factorDate'],
        'companyPhone': row['companyPhone'],
        'accessName': jsonDecode(row['accessName']), // تبدیل JSON به لیست
        'price': jsonDecode(row['price']), // تبدیل JSON به لیست
        'quantity': jsonDecode(row['quantity']), // تبدیل JSON به لیست
        'paid': row['paid'] != null ? jsonDecode(row['paid']) : [],
        'paiddate': row['paiddate'] != null ? jsonDecode(row['paiddate']) : [],
        'totalFactor': row['totalFactor'],
        'sellprice': row['sellprice'] != null ? jsonDecode(row['sellprice']) : [],
      };
    }).toList();
  }

  int updateaccessPurches(int purchesId, Map<String, dynamic> updatedPurchess) {
    final stmt = _db.prepare('''
    UPDATE accessPurchess SET
      companyName = ?,
      factorNumber = ?,
      factorDate = ?,
      companyPhone = ?,
      accessName = ?,
      price = ?,
      quantity = ?,
      paid = ?,
      paiddate = ?,
      totalFactor = ?,
      sellprice = ?
    WHERE accessPurchessId = ?
  ''');

    stmt.execute([
      updatedPurchess['companyName'],
      updatedPurchess['factorNumber'],
      updatedPurchess['factorDate'],
      updatedPurchess['companyPhone'],
      jsonEncode(updatedPurchess['accessName']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['price']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['quantity']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['paid']),    // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['paiddate']),
      updatedPurchess['totalFactor'],
      jsonEncode(updatedPurchess['sellprice']),
      purchesId // شرط WHERE
    ]);
    final affectedRows = _db.updatedRows;
    stmt.dispose(); // آزاد کردن منابع
    return affectedRows; // تعداد ردیف‌های به‌روز شده
  }

  bool deleteaccessPurches(int enpurch) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM accessPurchess WHERE accessPurchessId = ?
    ''');
      stmt.execute([enpurch]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting accessPurchess: $e");
      return false; // خطا در حذف
    }
  }

  bool deleteAllaccessPurchase() {
    try {
      final stmt = _db.prepare('DELETE FROM accessPurchess'); // حذف همه رکوردها
      stmt.execute([]);
      return true; // موفقیت‌آمیز
    } catch (e) {
      print("Error deleting all accessPurchess: $e");
      return false;
    }
  }
  //////////////////////////////////////////////////////////////
  int insertmobilePurches(Map<String, dynamic> purches) {
    final stmt = _db.prepare('''
    INSERT INTO mobilePurchess (
      companyName, factorNumber, factorDate, companyPhone,mobileName,mobileIME,mobileColor,mobileRam,mobileMemory,mobileModel,price,quantity,paid,paiddate, totalFactor,sellprice)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?,?,?,?,?,?,?,?)
  ''');

    stmt.execute([
      purches['companyName'],
      purches['factorNumber'],
      purches['factorDate'],
      purches['companyPhone'],
      jsonEncode(purches['mobileName']),
      jsonEncode(purches['mobileIME']),
      jsonEncode(purches['mobileColor']),
      jsonEncode(purches['mobileRam']),
      jsonEncode(purches['mobileMemory']),
      jsonEncode(purches['mobileModel']),
      jsonEncode(purches['price']),
      jsonEncode(purches['quantity']),
      jsonEncode(purches['paid']),
      jsonEncode(purches['paiddate']),
      purches['totalFactor'],
      jsonEncode(purches['sellprice']),
    ]);

    final lastInsertRowId = _db.lastInsertRowId;
    stmt.dispose(); // آزاد کردن منابع
    return lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllmobilePurches() {
    final result =
    _db.select('SELECT * FROM mobilePurchess ORDER BY mobilePurchessId DESC');

    return result.map((row) {
      return {
        'mobilePurchessId': row['mobilePurchessId'],
        'companyName': row['companyName'],
        'factorNumber': row['factorNumber'],
        'factorDate': row['factorDate'],
        'companyPhone': row['companyPhone'],
        'mobileName': jsonDecode(row['mobileName']), // تبدیل JSON به لیست
        'mobileIME': jsonDecode(row['mobileIME']), // تبدیل JSON به لیست
        'mobileColor': jsonDecode(row['mobileColor']), // تبدیل JSON به لیست
        'mobileRam': jsonDecode(row['mobileRam']), // تبدیل JSON به لیست
        'mobileMemory': jsonDecode(row['mobileMemory']), // تبدیل JSON به لیست
        'mobileModel': jsonDecode(row['mobileModel']), // تبدیل JSON به لیست
        'price': jsonDecode(row['price']), // تبدیل JSON به لیست
        'quantity': jsonDecode(row['quantity']), // تبدیل JSON به لیست
        'paid': row['paid'] != null ? jsonDecode(row['paid']) : [],
        'paiddate': row['paiddate'] != null ? jsonDecode(row['paiddate']) : [],
        'totalFactor': row['totalFactor'],
        'sellprice': row['sellprice'] != null ? jsonDecode(row['sellprice']) : [],
      };
    }).toList();
  }

  int updatemobilePurches(int purchesId, Map<String, dynamic> updatedPurchess) {
    final stmt = _db.prepare('''
    UPDATE mobilePurchess SET
      companyName = ?,
      factorNumber = ?,
      factorDate = ?,
      companyPhone = ?,
      mobileName = ?,
      mobileIME = ?,
      mobileColor = ?,
      mobileRam = ?,
      mobileMemory = ?,
      mobileModel = ?,
      price = ?,
      quantity = ?,
      paid = ?,
      paiddate = ?,
      totalFactor = ?,
      sellprice = ?
    WHERE mobilePurchessId = ?
  ''');

    stmt.execute([
      updatedPurchess['companyName'],
      updatedPurchess['factorNumber'],
      updatedPurchess['factorDate'],
      updatedPurchess['companyPhone'],
      jsonEncode(updatedPurchess['mobileName']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['mobileIME']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['mobileColor']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['mobileRam']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['mobileMemory']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['mobileModel']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['price']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['quantity']), // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['paid']),    // تبدیل لیست به JSON
      jsonEncode(updatedPurchess['paiddate']),
      updatedPurchess['totalFactor'],
      jsonEncode(updatedPurchess['sellprice']),
      purchesId // شرط WHERE
    ]);
    final affectedRows = _db.updatedRows;
    stmt.dispose(); // آزاد کردن منابع
    return affectedRows; // تعداد ردیف‌های به‌روز شده
  }

  bool deletemobilePurches(int enpurch) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM mobilePurchess WHERE mobilePurchessId = ?
    ''');
      stmt.execute([enpurch]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting mobilePurchess: $e");
      return false; // خطا در حذف
    }
  }

  bool deleteAllmobilePurchase() {
    try {
      final stmt = _db.prepare('DELETE FROM mobilePurchess'); // حذف همه رکوردها
      stmt.execute([]);
      return true; // موفقیت‌آمیز
    } catch (e) {
      print("Error deleting all mobilePurchess: $e");
      return false;
    }
  }
  //////////////////////////////////////////////////////////////
  int insertNewExpenses(Map<String, dynamic> purches) {
    final stmt = _db.prepare('''
    INSERT INTO NewExpenses (
      month, year, description, by, amount, datee,totalFactor,fedollar,totaldollar)
      VALUES (?, ?, ?, ?, ?, ?, ?,?,?)
  ''');

    stmt.execute([
      purches['month'],
      purches['year'],
      jsonEncode(purches['description']),
      jsonEncode(purches['by']),
      jsonEncode(purches['amount']),
      jsonEncode(purches['datee']),
      purches['totalFactor'],
      jsonEncode(purches['fedollar']),
      jsonEncode(purches['totaldollar']),
    ]);

    final lastInsertRowId = _db.lastInsertRowId;
    stmt.dispose(); // آزاد کردن منابع
    return lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllNewExpenses() {
    final result =
    _db.select('SELECT * FROM NewExpenses ORDER BY expensesId DESC');

    return result.map((row) {
      return {
        'expensesId': row['expensesId'],
        'month': row['month'],
        'year': row['year'],
        'description': row['description'] != null ? jsonDecode(row['description']) : [],
        'by': row['by'] != null ? jsonDecode(row['by']) :[],
        'amount': row['amount'] != null ? jsonDecode(row['amount']) :[],
        'datee': row['datee'] != null ? jsonDecode(row['datee']) :[],
        'totalFactor': row['totalFactor'],
        'fedollar': row['fedollar'] != null ? jsonDecode(row['fedollar']) :[],
        'totaldollar': row['totaldollar'] != null ? jsonDecode(row['totaldollar']) :[],
      };
    }).toList();
  }

  int updateNewExpenes(int expensesId, Map<String, dynamic> updatedPurchess) {
    try {
      final stmt = _db.prepare('''
      UPDATE NewExpenses SET
        month = ?,
        year = ?,
        description = ?,
        by = ?,
        amount = ?,
        datee = ?,
        totalFactor = ?,
        fedollar = ?,
        totaldollar = ?
      WHERE expensesId = ?
    ''');

      stmt.execute([
        updatedPurchess['month'],
        updatedPurchess['year'],
        jsonEncode(updatedPurchess['description']), // اگر لیست است
        jsonEncode(updatedPurchess['by']),          // اگر لیست است
        jsonEncode(updatedPurchess['amount']),      // اگر لیست است
        jsonEncode(updatedPurchess['datee']),       // اگر لیست است
        updatedPurchess['totalFactor'],
        jsonEncode(updatedPurchess['fedollar']),      // اگر لیست است
        jsonEncode(updatedPurchess['totaldollar']),
        expensesId,
      ]);

      final affectedRows = _db.updatedRows;
      stmt.dispose();
      print('DB: updateNewExpenes affectedRows = $affectedRows for id=$expensesId');
      return affectedRows;
    } catch (e, st) {
      print('DB: updateNewExpenes error: $e\n$st');
      return 0;
    }
  }

  bool deleteNewExpenses(int enpurch) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM NewExpenses WHERE expensesId = ?
    ''');
      stmt.execute([enpurch]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting NewExpenses: $e");
      return false; // خطا در حذف
    }
  }

  bool deleteAllNewExpenses() {
    try {
      final stmt = _db.prepare('DELETE FROM NewExpenses'); // حذف همه رکوردها
      stmt.execute([]);
      return true; // موفقیت‌آمیز
    } catch (e) {
      print("Error deleting all NewExpenses: $e");
      return false;
    }
  }
  // //////////////////////////////////////////////////////////////
  int insertCashflows(Map<String, dynamic> trade) {
    final stmt = _db.prepare('''
  INSERT INTO cashflows (description,description2,catch,payment,datee,totalCatch,totalPayment,remain,title)
  VALUES (?, ?, ?, ?,?,?,?,?,?)
  ''');
    stmt.execute([
      jsonEncode(trade['description']),
      jsonEncode(trade['description2']),
      jsonEncode(trade['catch']),
      jsonEncode(trade['payment']),
      jsonEncode(trade['datee']),
      trade['totalCatch'],
      trade['totalPayment'],
      trade['remain'],
      trade['title'],
    ]);
    return _db.lastInsertRowId;
  }

  List<Map<String, dynamic>> getAllCashflows() {
    final result = _db.select('SELECT * FROM cashflows ORDER BY cashId DESC');
    return result.map((row) {
      return {
        'cashId': row['cashId'],
        'description': row['description'] != null ? jsonDecode(row['description']) : [],
        'description2': row['description2'] != null ? jsonDecode(row['description2']) : [],
        'catch': row['catch'] != null ? jsonDecode(row['catch']) : [],
        'payment': row['payment'] != null ? jsonDecode(row['payment']) : [],
        'datee': row['datee'] != null ? jsonDecode(row['datee']) : [],
        'totalCatch': row['totalCatch'],
        'totalPayment': row['totalPayment'],
        'remain': row['remain'],
        'title': row['title'],
      };
    }).toList();
  }

  int updateCashflows(int tradid, Map<String, dynamic> updatetrad) {
    final stmt = _db.prepare('''
    UPDATE cashflows SET
      description = ?,
      description2 = ?,
      catch = ?,
      payment = ?,
      datee = ?,
      totalCatch = ?,
      totalPayment = ?,
      remain = ?,
      title = ?
    WHERE cashId = ?
  ''');
    stmt.execute([
      jsonEncode(updatetrad['description']),
      jsonEncode(updatetrad['description2']),
      jsonEncode(updatetrad['catch']),
      jsonEncode(updatetrad['payment']),
      jsonEncode(updatetrad['datee']),
      updatetrad['totalCatch'],
      updatetrad['totalPayment'],
      updatetrad['remain'],
      updatetrad['title'],
      tradid // شرط WHERE
    ]);

    final affectedRows = _db.updatedRows;
    stmt.dispose(); // آزاد کردن منابع
    return affectedRows; // تعداد ردیف‌های به‌روز شده
  }

  bool deleteCashflows(int trad) {
    try {
      final stmt = _db.prepare('''
      DELETE FROM cashflows WHERE cashId = ?
    ''');
      stmt.execute([trad]);
      return true; // عملیات موفقیت‌آمیز بود
    } catch (e) {
      print("Error deleting cash: $e");
      return false; // خطا در حذف
    }
  }
  // /////////////////////////////////////////////////////////////
   int insertTrade(Map<String, dynamic> trade) {
      final stmt = _db.prepare('''
    INSERT INTO trad (personName, address, phone,description,catch,payment,datee,balance,totalCatch,totalPayment,remain,countdate)
    VALUES (?, ?, ?, ?,?,?,?,?,?,?,?,?)
    ''');
      stmt.execute([
        trade['personName'],
        trade['address'],
        trade['phone'],
        jsonEncode(trade['description']),
        jsonEncode(trade['catch']),
        jsonEncode(trade['payment']),
        jsonEncode(trade['datee']),
        jsonEncode(trade['balance']),
        trade['totalCatch'],
        trade['totalPayment'],
        trade['remain'],
        trade['countdate'],

      ]);
      return _db.lastInsertRowId;
    }

    List<Map<String, dynamic>> getAllTrade() {
      final result = _db.select('SELECT * FROM trad ORDER BY tradId DESC');
      return result.map((row) {
        return {
          'tradId': row['tradId'],
          'personName': row['personName'],
          'address': row['address'],
          'phone': row['phone'],
          'description': row['description'] != null ? jsonDecode(row['description']) : [],
          'catch': row['catch'] != null ? jsonDecode(row['catch']) : [],
          'payment': row['payment'] != null ? jsonDecode(row['payment']) : [],
          'datee': row['datee'] != null ? jsonDecode(row['datee']) : [],
          'balance': row['balance'] != null ? jsonDecode(row['balance']) : [],
          'countdate': row['countdate'],
          'totalCatch': row['totalCatch'],
          'totalPayment': row['totalPayment'],
          'remain': row['remain'],
        };
      }).toList();
    }

    int updateTrade(int tradid, Map<String, dynamic> updatetrad) {
      final stmt = _db.prepare('''
      UPDATE trad SET
        personName = ?,
        address = ?,
        phone = ?,
        description = ?,
        catch = ?,
        payment = ?,
        datee = ?,
        balance = ?,
        countdate = ?,
        totalCatch = ?,
        totalPayment = ?,
        remain = ?
      WHERE tradId = ?
    ''');
      stmt.execute([
        updatetrad['personName'],
        updatetrad['address'],
        updatetrad['phone'],
        jsonEncode(updatetrad['description']),
        jsonEncode(updatetrad['catch']),
        jsonEncode(updatetrad['payment']),
        jsonEncode(updatetrad['datee']),
        jsonEncode(updatetrad['balance']),
        updatetrad['countdate'],
        updatetrad['totalCatch'],
        updatetrad['totalPayment'],
        updatetrad['remain'],
        tradid
      ]);

      final affectedRows = _db.getUpdatedRows();
      stmt.dispose(); // آزاد کردن منابع
      return affectedRows; // تعداد ردیف‌های به‌روز شده
    }

    bool deleteTrade(int trad) {
      try {
        final stmt = _db.prepare('''
        DELETE FROM trad WHERE tradId = ?
      ''');
        stmt.execute([trad]);
        return true; // عملیات موفقیت‌آمیز بود
      } catch (e) {
        print("Error deleting trad: $e");
        return false; // خطا در حذف
      }
    }
  /////////////////////////////////////////////////////////////
  String generateInvoiceNumbermobile(String date) {
    final stmt = _db.prepare('''
    SELECT MAX(CAST(invoicenumber AS INTEGER)) FROM mobilesells WHERE datee = ?
  ''');

    final result = stmt.select([date]);
    final maxNumber = result.first.values.first as int? ?? 0;

    final newInvoiceNumber = '${maxNumber + 1}';
    return newInvoiceNumber;
  }
  ////////////////////////////////////////////////////////////
  String generateInvoiceNumberaccess(String date) {
    final stmt = _db.prepare('''
    SELECT MAX(CAST(invoicenumber AS INTEGER)) FROM accesssells WHERE datee = ?
  ''');

    final result = stmt.select([date]);
    final maxNumber = result.first.values.first as int? ?? 0;

    final newInvoiceNumber = '${maxNumber + 1}';
    return newInvoiceNumber;
  }
}
