import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'bloc/auth_bloc.dart';
import 'bloc/config_bloc.dart';
import 'bloc/messaging_bloc.dart';
import 'bloc/presence_bloc.dart';
import 'bloc/shop_bloc.dart';
import 'data/auth_repository.dart';
import 'data/config_repository.dart';
import 'data/messaging_repository.dart';
import 'data/presence_repository.dart';
import 'data/shop_repository.dart';
import 'models/product.dart';
import 'screens/auth_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/checkout_screen.dart';
import 'services/analytics_service.dart';
import 'services/camera_service.dart';
import 'theme.dart';
import 'firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);

  Object? initializationError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
    FirebaseDatabase.instance.setPersistenceEnabled(true);
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await GoogleSignIn.instance.initialize();
    await CameraService.recoverLostPhoto();
  } catch (error) {
    initializationError = error;
  }

  runApp(
    initializationError == null
        ? const ShoeShopApp()
        : FirebaseSetupError(error: initializationError),
  );
}

class ShoeShopApp extends StatefulWidget {
  const ShoeShopApp({
    super.key,
    this.authRepository,
    this.shopRepository,
    this.configRepository,
    this.presenceRepository,
    this.messagingRepository,
    this.analyticsService,
  });

  final AuthRepository? authRepository;
  final ShopRepository? shopRepository;
  final ConfigRepository? configRepository;
  final PresenceRepository? presenceRepository;
  final MessagingRepository? messagingRepository;
  final AnalyticsService? analyticsService;

  @override
  State<ShoeShopApp> createState() => _ShoeShopAppState();
}

class _ShoeShopAppState extends State<ShoeShopApp> {
  late final AuthRepository _authRepository;
  late final ShopRepository _shopRepository;
  late final ConfigRepository _configRepository;
  late final PresenceRepository _presenceRepository;
  late final MessagingRepository _messagingRepository;
  late final AnalyticsService _analytics;
  late final AuthBloc _authBloc;
  late final ConfigBloc _configBloc;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? FirebaseAuthRepository();
    _shopRepository = widget.shopRepository ?? FirestoreShopRepository();
    _configRepository = widget.configRepository ?? FirebaseConfigRepository();
    _presenceRepository =
        widget.presenceRepository ?? FirebasePresenceRepository();
    _messagingRepository =
        widget.messagingRepository ?? FirebaseMessagingRepository();
    _analytics = widget.analyticsService ?? FirebaseAnalyticsService();
    _authBloc = AuthBloc(
      repository: _authRepository,
      analytics: _analytics,
      beforeSignOut: _presenceRepository.stop,
    )..add(const AuthStarted());
    _configBloc = ConfigBloc(repository: _configRepository)
      ..add(const ConfigStarted());
  }

  @override
  void dispose() {
    _authBloc.close();
    _configBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: _authBloc),
        BlocProvider<ConfigBloc>.value(value: _configBloc),
      ],
      child: MaterialApp(
        title: 'Shoe Shop',
        debugShowCheckedModeBanner: false,
        theme: shopTheme,
        builder: (context, child) => ColoredBox(
          color: const Color(0xFFECEEEF),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: child!,
            ),
          ),
        ),
        home: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) => switch (state) {
            AuthInitial() || AuthLoadInProgress() => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            AuthUnauthenticated(:final message) => AuthScreen(message: message),
            AuthFailure(:final message) => AuthScreen(message: message),
            AuthAuthenticated(:final account) => _AuthenticatedShop(
              key: ValueKey(account.id),
              account: account,
              shopRepository: _shopRepository,
              presenceRepository: _presenceRepository,
              messagingRepository: _messagingRepository,
              analytics: _analytics,
            ),
          },
        ),
        onGenerateRoute: (settings) {
          if (settings.name == CheckoutScreen.routeName) {
            final arguments = settings.arguments;
            if (arguments is! PurchaseSelection) {
              throw FlutterError(
                '${CheckoutScreen.routeName} requires PurchaseSelection.',
              );
            }
            return MaterialPageRoute<bool>(
              settings: settings,
              builder: (_) => CheckoutScreen(selection: arguments),
            );
          }
          return null;
        },
      ),
    );
  }
}

class _AuthenticatedShop extends StatefulWidget {
  const _AuthenticatedShop({
    super.key,
    required this.account,
    required this.shopRepository,
    required this.presenceRepository,
    required this.messagingRepository,
    required this.analytics,
  });

  final AuthAccount account;
  final ShopRepository shopRepository;
  final PresenceRepository presenceRepository;
  final MessagingRepository messagingRepository;
  final AnalyticsService analytics;

  @override
  State<_AuthenticatedShop> createState() => _AuthenticatedShopState();
}

class _AuthenticatedShopState extends State<_AuthenticatedShop>
    with WidgetsBindingObserver {
  late final ShopBloc _shopBloc;
  late final PresenceBloc _presenceBloc;
  late final MessagingBloc _messagingBloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shopBloc = ShopBloc(
      repository: widget.shopRepository,
      userId: widget.account.id,
      analytics: widget.analytics,
    )..add(const ShopStarted());
    _presenceBloc = PresenceBloc(
      repository: widget.presenceRepository,
      userId: widget.account.id,
    )..add(const PresenceStarted());
    _messagingBloc = MessagingBloc(
      repository: widget.messagingRepository,
      analytics: widget.analytics,
    )..add(const MessagingStarted());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _presenceBloc.add(
      PresenceLifecycleChanged(state == AppLifecycleState.resumed),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shopBloc.close();
    _presenceBloc.close();
    _messagingBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ShopBloc>.value(value: _shopBloc),
        BlocProvider<PresenceBloc>.value(value: _presenceBloc),
        BlocProvider<MessagingBloc>.value(value: _messagingBloc),
      ],
      child: Navigator(
        onGenerateRoute: (settings) {
          if (settings.name == Navigator.defaultRouteName) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const _ShopHome(),
            );
          }
          if (settings.name == CheckoutScreen.routeName) {
            final arguments = settings.arguments;
            if (arguments is! PurchaseSelection) {
              throw FlutterError(
                '${CheckoutScreen.routeName} requires PurchaseSelection.',
              );
            }
            return MaterialPageRoute<bool>(
              settings: settings,
              builder: (_) => CheckoutScreen(selection: arguments),
            );
          }
          return null;
        },
      ),
    );
  }
}

class _ShopHome extends StatelessWidget {
  const _ShopHome();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShopBloc, ShopState>(
      builder: (context, state) => switch (state) {
        ShopInitial() || ShopLoadInProgress() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        ShopLoadFailure(:final message) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () =>
                        context.read<ShopBloc>().add(const ShopStarted()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
        ShopLoadSuccess() => const CatalogScreen(),
      },
    );
  }
}

class FirebaseSetupError extends StatelessWidget {
  const FirebaseSetupError({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 56),
                const SizedBox(height: 16),
                const Text(
                  'Firebase is not configured',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Run `flutterfire configure` for this project and rebuild the app.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
