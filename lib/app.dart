import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/auth_models.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/sync/presentation/providers/sync_providers.dart';

/// Root widget của ứng dụng SpendWise kèm quan sát vòng đời cho OAuth và Auto-Sync.
class SpendWiseApp extends ConsumerStatefulWidget {
  const SpendWiseApp({super.key});

  @override
  ConsumerState<SpendWiseApp> createState() => _SpendWiseAppState();
}

class _SpendWiseAppState extends ConsumerState<SpendWiseApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref.read(authSessionProvider.notifier).handleAppResumed();

    // Chỉ kích hoạt sync khi đang đăng nhập thực để không chạm DB/network ở Guest mode.
    final authStatus = ref.read(authSessionProvider).status;
    if (authStatus == AuthStatus.authenticated) {
      ref.read(syncControllerProvider.notifier).onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);
    final authStatus = ref.watch(
      authSessionProvider.select((session) => session.status),
    );
    if (authStatus == AuthStatus.authenticated) {
      ref.watch(syncControllerProvider);
    }

    return MaterialApp.router(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
