import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/errors/error_mapper.dart';
import 'core/supabase/supabase_gateway.dart';
import 'core/theme/app_spacing.dart';

Future<void> main() async {
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      Intl.defaultLocale = 'vi_VN';
      await initializeDateFormatting('vi_VN', null);

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        debugPrint(
          'SpendWise FlutterError: ${ErrorMapper.toUserMessage(details.exception)}',
        );
      };

      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        debugPrint(
          'SpendWise PlatformError: ${ErrorMapper.toUserMessage(error)}',
        );
        return true;
      };

      ErrorWidget.builder = (FlutterErrorDetails details) {
        return Material(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                ErrorMapper.toUserMessage(details.exception),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      };

      if (AppConfig.isSupabaseConfigured) {
        try {
          await Supabase.initialize(
            url: AppConfig.supabaseUrl,
            publishableKey: AppConfig.supabaseAnonKey,
            authOptions: const FlutterAuthClientOptions(
              authFlowType: AuthFlowType.pkce,
            ),
          ).timeout(const Duration(seconds: 5));
          SupabaseRuntimeState.isInitialized = true;
        } catch (error) {
          SupabaseRuntimeState.isInitialized = false;
          debugPrint(
            'SpendWise SupabaseInitError: ${ErrorMapper.toUserMessage(error)}',
          );
        }
      } else {
        SupabaseRuntimeState.isInitialized = false;
      }

      runApp(const ProviderScope(child: SpendWiseApp()));
    },
    (Object error, StackTrace stack) {
      debugPrint('SpendWise UncaughtError: ${ErrorMapper.toUserMessage(error)}');
    },
  );
}
