import 'local_ai_interface.dart';
import 'local_ai_stub.dart' if (dart.library.io) 'local_ai_cactus.dart';

export 'local_ai_interface.dart';

LocalAiClient createLocalAiClient() => createLocalAiClientImpl();
