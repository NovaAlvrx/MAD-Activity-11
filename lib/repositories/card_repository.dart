import 'package:sqflite/sqflite.dart';
import '../data/db_helper.dart';
import '../models/playing_card.dart';

class CardRepository {
  final Database _db;
  CardRepository(this._db);

  static Future<CardRepository> create() async =>
      CardRepository(await DB.instance.database);

  Future<List<PlayingCard>> getAllCards() async {
    final rows = await _db.query('cards', orderBy: 'id ASC');
    return rows.map((r) => PlayingCard.fromMap(r)).toList();
  }

  Future<List<PlayingCard>> getCardsByFolder(int folderId) async {
    final rows = await _db.query('cards', where: 'folderId=?', whereArgs: [folderId], orderBy: 'id ASC');
    return rows.map((r) => PlayingCard.fromMap(r)).toList();
  }

  Future<List<PlayingCard>> getUnassignedCards() async {
    final rows = await _db.query('cards', where: 'folderId IS NULL', orderBy: 'suit ASC, id ASC');
    return rows.map((r) => PlayingCard.fromMap(r)).toList();
  }

  Future<PlayingCard?> getCard(int id) async {
    final rows = await _db.query('cards', where: 'id=?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return PlayingCard.fromMap(rows.first);
  }

  Future<int> insertCard(PlayingCard c) async => await _db.insert('cards', c.toMap());

  Future<int> updateCard(PlayingCard c) async =>
      await _db.update('cards', c.toMap(), where: 'id=?', whereArgs: [c.id]);

  Future<int> deleteCard(int id) async =>
      await _db.delete('cards', where: 'id=?', whereArgs: [id]);

  /// Business rule: 3–6 cards per folder
  Future<int> countInFolder(int folderId) async {
    final result = Sqflite.firstIntValue(
      await _db.rawQuery('SELECT COUNT(*) FROM cards WHERE folderId=?', [folderId]),
    );
    return result ?? 0;
  }

  /// Adds an existing card to a folder if under limit (<=5 before adding).
  /// Returns true if added, false if limit reached.
  Future<bool> addCardToFolder({required int cardId, required int folderId}) async {
    final count = await countInFolder(folderId);
    if (count >= 6) return false; // guard: max 6
    await _db.update('cards', {'folderId': folderId}, where: 'id=?', whereArgs: [cardId]);
    return true;
  }

  /// Remove from folder (sets folderId = NULL)
  Future<void> removeFromFolder(int cardId) async {
    await _db.update('cards', {'folderId': null}, where: 'id=?', whereArgs: [cardId]);
  }
}