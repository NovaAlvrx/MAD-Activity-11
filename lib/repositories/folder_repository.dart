import 'package:sqflite/sqflite.dart';
import '../data/db_helper.dart';
import '../models/folder.dart';

class FolderRepository {
  final Database _db;
  FolderRepository(this._db);

  static Future<FolderRepository> create() async =>
      FolderRepository(await DB.instance.database);

  Future<List<Folder>> getAllFolders() async {
    final rows = await _db.query('folders', orderBy: 'id ASC');
    return rows.map((r) => Folder.fromMap(r)).toList();
    }

  Future<Folder?> getFolder(int id) async {
    final rows = await _db.query('folders', where: 'id=?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Folder.fromMap(rows.first);
  }

  Future<int> insertFolder(Folder folder) async =>
      await _db.insert('folders', folder.toMap());

  Future<int> updateFolder(Folder folder) async =>
      await _db.update('folders', folder.toMap(), where: 'id=?', whereArgs: [folder.id]);

  Future<int> deleteFolder(int id) async =>
      await _db.delete('folders', where: 'id=?', whereArgs: [id]);

  Future<int> countCardsInFolder(int folderId) async {
    final result = Sqflite.firstIntValue(
      await _db.rawQuery('SELECT COUNT(*) FROM cards WHERE folderId=?', [folderId]),
    );
    return result ?? 0;
  }

  Future<void> updatePreviewFromFirstCard(int folderId) async {
    final rows = await _db.query('cards',
        where: 'folderId=?', whereArgs: [folderId], orderBy: 'id ASC', limit: 1);
    final preview = rows.isEmpty ? null : rows.first['imageUrl'] as String?;
    await _db.update('folders', {'previewImage': preview}, where: 'id=?', whereArgs: [folderId]);
  }
}