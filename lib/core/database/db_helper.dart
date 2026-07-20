import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('avm_app.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    const textType = 'TEXT';
    const integerType = 'INTEGER';
    const realType = 'REAL';
    const primaryKeyAutoIncrement = 'INTEGER PRIMARY KEY AUTOINCREMENT';

    // 1. Auth Settings Table
    await db.execute('''
      CREATE TABLE auth_settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    // 2. Personal Finance Categories Table
    await db.execute('''
      CREATE TABLE categories (
        id $primaryKeyAutoIncrement,
        name $textType NOT NULL,
        type $textType NOT NULL, -- 'income' or 'expense'
        icon $textType,
        color $textType,
        is_custom $integerType DEFAULT 0
      )
    ''');

    // 3. Personal Finance Transactions Table
    await db.execute('''
      CREATE TABLE personal_transactions (
        id $primaryKeyAutoIncrement,
        amount $realType NOT NULL,
        type $textType NOT NULL, -- 'income' or 'expense'
        category $textType NOT NULL,
        date $textType NOT NULL,
        notes $textType,
        account $textType NOT NULL -- 'Cash', 'Bank', 'UPI'
      )
    ''');

    // 4. Rental Property Rooms Table
    await db.execute('''
      CREATE TABLE rental_rooms (
        room_number $integerType PRIMARY KEY,
        tenant_name $textType,
        phone $textType,
        aadhaar $textType,
        rent_amount $realType DEFAULT 0,
        advance_amount $realType DEFAULT 0,
        move_in_date $textType,
        agreement_expiry $textType,
        electricity_meter_number $textType,
        previous_reading $realType DEFAULT 0,
        current_reading $realType DEFAULT 0,
        rate_per_unit $realType DEFAULT 10.0,
        water_charges $realType DEFAULT 0,
        other_charges $realType DEFAULT 0,
        total_amount $realType DEFAULT 0,
        payment_status $textType DEFAULT 'Vacant', -- 'Paid', 'Pending', 'Vacant'
        is_occupied $integerType DEFAULT 0
      )
    ''');

    // 5. Room Billing History Table
    await db.execute('''
      CREATE TABLE room_billing_history (
        id $primaryKeyAutoIncrement,
        room_number $integerType,
        billing_month $textType NOT NULL, -- 'YYYY-MM'
        prev_reading $realType,
        curr_reading $realType,
        units $realType,
        rate $realType,
        elec_charges $realType,
        water_charges $realType,
        other_charges $realType,
        total $realType,
        payment_status $textType NOT NULL, -- 'Paid', 'Pending'
        payment_date $textType
      )
    ''');

    // 6. Business Accounting - Chart of Accounts (Maintained for DB compatibility but option hidden in UI)
    await db.execute('''
      CREATE TABLE business_accounts (
        id $primaryKeyAutoIncrement,
        name $textType NOT NULL,
        type $textType NOT NULL, -- 'Asset', 'Liability', 'Equity', 'Revenue', 'Expense'
        code $textType UNIQUE,
        description $textType,
        balance $realType DEFAULT 0.0
      )
    ''');

    // 7. Business Accounting - Journal Vouchers Table
    await db.execute('''
      CREATE TABLE business_journal (
        id $primaryKeyAutoIncrement,
        date $textType NOT NULL,
        voucher_type $textType NOT NULL, -- 'Receipt', 'Payment', 'Journal'
        voucher_number $textType NOT NULL,
        description $textType
      )
    ''');

    // 8. Business Accounting - Journal Voucher Lines
    await db.execute('''
      CREATE TABLE business_journal_lines (
        id $primaryKeyAutoIncrement,
        journal_id $integerType NOT NULL,
        account_id $integerType NOT NULL,
        debit $realType NOT NULL,
        credit $realType NOT NULL,
        FOREIGN KEY (journal_id) REFERENCES business_journal (id) ON DELETE CASCADE,
        FOREIGN KEY (account_id) REFERENCES business_accounts (id)
      )
    ''');

    // 9. Client CRM Table
    await db.execute('''
      CREATE TABLE crm_clients (
        id $primaryKeyAutoIncrement,
        name $textType NOT NULL,
        phone $textType,
        email $textType,
        address $textType,
        service_taken $textType,
        sip_details $textType,
        insurance_details $textType,
        fd_details $textType,
        meeting_notes $textType,
        follow_up_date $textType,
        custom_notes $textType
      )
    ''');

    // 10. Tasks Table
    await db.execute('''
      CREATE TABLE tasks (
        id $primaryKeyAutoIncrement,
        title $textType NOT NULL,
        notes $textType,
        priority $textType DEFAULT 'Medium', -- 'High', 'Medium', 'Low'
        due_date $textType NOT NULL,
        is_completed $integerType DEFAULT 0,
        repeat_interval $textType DEFAULT 'None', -- 'None', 'Daily', 'Weekly', 'Monthly'
        photo_path $textType
      )
    ''');

    // 11. Documents Table
    await db.execute('''
      CREATE TABLE documents (
        id $primaryKeyAutoIncrement,
        name $textType NOT NULL,
        type $textType NOT NULL, -- 'Aadhaar', 'PAN', etc.
        file_path $textType NOT NULL,
        upload_date $textType NOT NULL,
        notes $textType
      )
    ''');

    // 12. Reminders Table
    await db.execute('''
      CREATE TABLE reminders (
        id $primaryKeyAutoIncrement,
        title $textType NOT NULL,
        category $textType NOT NULL, 
        due_date $textType NOT NULL,
        interval_before $integerType DEFAULT 0,
        is_completed $integerType DEFAULT 0,
        repeat_interval $textType DEFAULT 'None'
      )
    ''');

    // 13. Debts Table (Lent & Borrowed money tracker)
    await db.execute('''
      CREATE TABLE debts (
        id $primaryKeyAutoIncrement,
        friend_name $textType NOT NULL,
        phone $textType,
        amount $realType NOT NULL,
        type $textType NOT NULL, -- 'Lent' or 'Borrowed'
        date $textType NOT NULL,
        notes $textType,
        due_date $textType,
        is_settled $integerType DEFAULT 0
      )
    ''');

    // Pre-populate Database
    await _prepopulateDefaultCategories(db);
    await _prepopulateBusinessAccounts(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      await db.execute('DROP TABLE IF EXISTS auth_settings');
      await db.execute('DROP TABLE IF EXISTS categories');
      await db.execute('DROP TABLE IF EXISTS personal_transactions');
      await db.execute('DROP TABLE IF EXISTS rental_rooms');
      await db.execute('DROP TABLE IF EXISTS room_billing_history');
      await db.execute('DROP TABLE IF EXISTS business_accounts');
      await db.execute('DROP TABLE IF EXISTS business_journal');
      await db.execute('DROP TABLE IF EXISTS business_journal_lines');
      await db.execute('DROP TABLE IF EXISTS crm_clients');
      await db.execute('DROP TABLE IF EXISTS tasks');
      await db.execute('DROP TABLE IF EXISTS documents');
      await db.execute('DROP TABLE IF EXISTS reminders');
      await db.execute('DROP TABLE IF EXISTS debts');
      await _createDB(db, newVersion);
    } else if (oldVersion == 3 && newVersion == 4) {
      // Add custom_notes column to existing crm_clients table
      await db.execute('ALTER TABLE crm_clients ADD COLUMN custom_notes TEXT');
    }
  }

  Future<void> _prepopulateDefaultCategories(Database db) async {
    final categories = [
      // Income
      {'name': 'Salary', 'type': 'income', 'icon': 'money', 'color': '0xFF4CAF50'},
      {'name': 'Bonus', 'type': 'income', 'icon': 'star', 'color': '0xFFFFC107'},
      {'name': 'Interest', 'type': 'income', 'icon': 'percent', 'color': '0xFF2196F3'},
      {'name': 'Refund', 'type': 'income', 'icon': 'undo', 'color': '0xFF9C27B0'},
      {'name': 'Other Income', 'type': 'income', 'icon': 'plus', 'color': '0xFF607D8B'},
      // Expenses
      {'name': 'Bus Pass', 'type': 'expense', 'icon': 'bus', 'color': '0xFFFF9800'},
      {'name': 'Fuel', 'type': 'expense', 'icon': 'gas', 'color': '0xFFF44336'},
      {'name': 'Food', 'type': 'expense', 'icon': 'food', 'color': '0xFF8BC34A'},
      {'name': 'Shopping', 'type': 'expense', 'icon': 'shopping', 'color': '0xFFE91E63'},
      {'name': 'Mobile Recharge', 'type': 'expense', 'icon': 'phone', 'color': '0xFF00BCD4'},
      {'name': 'Internet', 'type': 'expense', 'icon': 'wifi', 'color': '0xFF03A9F4'},
      {'name': 'Medical', 'type': 'expense', 'icon': 'heartbeat', 'color': '0xFFE91E63'},
      {'name': 'Entertainment', 'type': 'expense', 'icon': 'gamepad', 'color': '0xFF9C27B0'},
      {'name': 'Donations', 'type': 'expense', 'icon': 'gift', 'color': '0xFF4CAF50'},
      {'name': 'Miscellaneous', 'type': 'expense', 'icon': 'info', 'color': '0xFF9E9E9E'},
    ];

    for (var cat in categories) {
      await db.insert('categories', cat);
    }
  }

  Future<void> _prepopulateBusinessAccounts(Database db) async {
    final accounts = [
      // Assets
      {'name': 'Cash in Hand', 'type': 'Asset', 'code': '1001', 'description': 'Physical cash available', 'balance': 0.0},
      {'name': 'Bank Account', 'type': 'Asset', 'code': '1002', 'description': 'Funds in primary bank account', 'balance': 0.0},
      {'name': 'UPI Wallet', 'type': 'Asset', 'code': '1003', 'description': 'Funds in UPI/Mobile wallets', 'balance': 0.0},
      
      // Liabilities
      {'name': 'Client Advances', 'type': 'Liability', 'code': '2001', 'description': 'Advance payments from clients', 'balance': 0.0},
      
      // Equity
      {'name': 'Owner Capital', 'type': 'Equity', 'code': '3001', 'description': 'Owner investment in business', 'balance': 0.0},
      
      // Revenue
      {'name': 'Business Income', 'type': 'Revenue', 'code': '4001', 'description': 'Direct revenue from services/sales', 'balance': 0.0},
      {'name': 'Rental Income', 'type': 'Revenue', 'code': '4002', 'description': 'Revenue from room rentals', 'balance': 0.0},
      
      // Expenses
      {'name': 'Business Expense', 'type': 'Expense', 'code': '5001', 'description': 'General business expenses', 'balance': 0.0},
      {'name': 'Property Maintenance', 'type': 'Expense', 'code': '5002', 'description': 'Repairs and maintenance of rental property', 'balance': 0.0},
    ];

    for (var acc in accounts) {
      await db.insert('business_accounts', acc);
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
