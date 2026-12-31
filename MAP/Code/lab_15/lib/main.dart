import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'data/locations_api.dart';
import 'data/locations_repository.dart';
import 'state/locations_state.dart';
import 'ui/catalog_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final box = await Hive.openBox<String>('launch_locations');
  runApp(LaunchApp(LocationsRepository(LocationsApi(http.Client()), box)));
}

class LaunchApp extends StatelessWidget {
  const LaunchApp(this.repository, {super.key});
  final LocationsRepository repository;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff60d9c8),
      brightness: Brightness.dark,
      surface: const Color(0xff0a1322),
      primary: const Color(0xff73e4d0),
    );
    return ChangeNotifierProvider(
      create: (_) => CatalogState(repository)..load(),
      child: MaterialApp(
        title: 'Места запуска',
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: colors,
          scaffoldBackgroundColor: colors.surface,
          appBarTheme: AppBarTheme(
            backgroundColor: colors.surface,
            scrolledUnderElevation: 0,
          ),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Color(0xff101e31),
            indicatorColor: Color(0xff214b4e),
            height: 72,
          ),
        ),
        home: const CatalogScreen(),
      ),
    );
  }
}
