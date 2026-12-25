import 'package:material_ui/material_ui.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = VoltRunState();
  await state.init();
  runApp(VoltRunApp(state: state));
}

class VoltRunApp extends StatelessWidget {
  final VoltRunState state;
  final Widget? homeOverride;

  const VoltRunApp({
    super.key,
    required this.state,
    this.homeOverride,
  });

  @override
  Widget build(BuildContext context) {
    return VoltRunScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return MaterialApp(
            title: 'VoltRun',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: state.flutterThemeMode,
            home: homeOverride ?? const SplashScreen(),
          );
        },
      ),
    );
  }
}
