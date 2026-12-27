import 'package:sqflite/sqflite.dart';

DatabaseFactory localFactory() =>
    throw UnsupportedError('Offline Practice is not supported on web');
Future<String> localPath(DatabaseFactory factory) async =>
    throw UnsupportedError('Offline Practice is not supported on web');
