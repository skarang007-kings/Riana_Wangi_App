import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';
import 'state/app_state.dart';

class RianaWangiApp extends StatelessWidget {
  final AppState appState;
  final Widget? homeOverride;

  const RianaWangiApp({
    super.key,
    required this.appState,
    this.homeOverride,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: MaterialApp(
        title: 'RIANA WANGI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: homeOverride ?? const SplashScreen(),
      ),
    );
  }
}
