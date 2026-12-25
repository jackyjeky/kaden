import 'storage_interface.dart';
import 'storage_factory_web.dart' if (dart.library.io) 'sqlite_storage.dart';

VoltRunStorage createDefaultStorage() => createPlatformStorage();
