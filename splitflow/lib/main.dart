import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'cubits/auth_cubit.dart';
import 'cubits/groups_cubit.dart';
import 'screens/auth_screen.dart';
import 'screens/groups_screen.dart';
import 'services/api_client.dart';

void main() {
  final apiClient = ApiClient();
  runApp(SplitFlowApp(apiClient: apiClient));
}

class SplitFlowApp extends StatelessWidget {
  final ApiClient apiClient;
  const SplitFlowApp({super.key, required this.apiClient});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF10B981),
        brightness: Brightness.dark,
        primary: const Color(0xFF10B981),
        secondary: const Color(0xFF8B5CF6),
      ),
      scaffoldBackgroundColor: const Color(0xFF070B14),
    );

    return RepositoryProvider.value(
      value: apiClient,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit(apiClient)..restoreSession()),
          BlocProvider(create: (_) => GroupsCubit(apiClient)),
        ],
        child: MaterialApp(
          title: 'SplitFlow',
          debugShowCheckedModeBanner: false,
          theme: baseTheme.copyWith(
            textTheme: GoogleFonts.plusJakartaSansTextTheme(baseTheme.textTheme),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF0F172A).withOpacity(0.75),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
            ),
          ),
          home: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              if (state.status == AuthStatus.initial || state.status == AuthStatus.loading) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (state.status == AuthStatus.authenticated) {
                return const GroupsScreen();
              }
              return const AuthScreen();
            },
          ),
        ),
      ),
    );
  }
}
