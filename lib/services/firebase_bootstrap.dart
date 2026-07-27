import 'package:firebase_core/firebase_core.dart';

import '../config/app_config.dart';
import '../data/demo_repository.dart';
import '../firebase_options.dart';
import 'firebase_backend.dart';

class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static Future<void> initialize() async {
    if (!AppConfig.firebaseRequested) {
      AppConfig.activateDemoMode();
      DemoRepository.instance.ensureSeeded();
      return;
    }

    final app = AppConfig.useFirebaseEmulators
        ? await Firebase.initializeApp(
            demoProjectId: AppConfig.firebaseDemoProjectId,
          )
        : await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
    FirebaseBackend.configure(app);

    if (AppConfig.useFirebaseEmulators) {
      final host = AppConfig.firebaseEmulatorHost;
      FirebaseBackend.firestore.useFirestoreEmulator(host, 8080);
      await FirebaseBackend.auth.useAuthEmulator(host, 9099);
      FirebaseBackend.functions.useFunctionsEmulator(host, 5001);
    }

    AppConfig.activateFirebaseMode();
  }
}
