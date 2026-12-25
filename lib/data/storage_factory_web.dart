import 'storage_interface.dart';
import 'web_memory_storage.dart';

VoltRunStorage createPlatformStorage() => WebMemoryStorage();
