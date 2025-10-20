import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DB {
  DB._();
  static final DB instance = DB._();

  static const _dbName = 'cards.db';
  static const _dbVersion = 1;
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    // folders
    await db.execute('''
      CREATE TABLE folders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        previewImage TEXT,
        createdAt TEXT NOT NULL
      );
    ''');

    // cards
    await db.execute('''
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        suit TEXT NOT NULL,
        imageUrl TEXT NOT NULL,
        imageBytes TEXT,
        folderId INTEGER,
        createdAt TEXT NOT NULL,
        FOREIGN KEY(folderId) REFERENCES folders(id) ON DELETE SET NULL
      );
    ''');

    // seed the four folders
    final now = DateTime.now().toIso8601String();
    final suits = ['Hearts', 'Spades', 'Diamonds', 'Clubs'];
    for (final s in suits) {
      await db.insert('folders', {
        'name': s,
        'createdAt': now,
        'previewImage': null,
      });
    }

    // Seed a 12-card mini-deck (A, K, Q for each suit) with real image URLs.
    // Using deckofcardsapi static assets: <RANK><SUIT>.png (e.g., AH, KH, QH)
    // Suits: H, S, D, C | Ranks: A, K, Q
    final List<Map<String, String>> entries = [];
    final suitMap = {
      'Hearts': 'H',
      'Spades': 'S',
      'Diamonds': 'D',
      'Clubs': 'C',
    };
    final ranks = [
      {'rank': 'A', 'name': 'Ace'},
      {'rank': 'K', 'name': 'King'},
      {'rank': 'Q', 'name': 'Queen'},
    ];

    for (final suit in suits) {
      for (final r in ranks) {
        final code = '${r['rank']}${suitMap[suit]}';
        final image = 'https://deckofcardsapi.com/static/img/$code.png';
        entries.add({
          'name': '${r['name']} of $suit',
          'suit': suit,
          'imageUrl': image,
        });
      }
    }

    for (final e in entries) {
      await db.insert('cards', {
        'name': e['name'],
        'suit': e['suit'],
        'imageUrl': e['imageUrl'],
        'imageBytes': null,
        'folderId': null, // start unassigned
        'createdAt': now,
      });
    }
  }
}