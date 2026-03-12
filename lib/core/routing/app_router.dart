// lib/core/routing/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:marketplace_ops/features/auth/presentation/splash_screen.dart';
import 'package:marketplace_ops/features/auth/presentation/login_screen.dart';
import 'package:marketplace_ops/features/auth/presentation/register_screen.dart';
import 'package:marketplace_ops/features/shell/presentation/main_shell.dart';
import 'package:marketplace_ops/features/shipping/presentation/shipping_center_screen.dart';
import 'package:marketplace_ops/features/shipping/presentation/shipment_detail_screen.dart';
import 'package:marketplace_ops/features/shipping/infrastructure/models/shipment.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    routes: <RouteBase>[
      // Splash ekranı
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (BuildContext context, GoRouterState state) {
          return const SplashScreen();
        },
      ),

      // Login ekranı
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (BuildContext context, GoRouterState state) {
          return const LoginScreen();
        },
      ),

      GoRoute(
        path: '/register',
        name: 'register',
        builder: (BuildContext context, GoRouterState state) {
          return const RegisterScreen();
        },
      ),

      // Ana uygulama (MainShell)
      GoRoute(
        path: '/app',
        name: 'app',
        builder: (BuildContext context, GoRouterState state) {
          return const MainShell();
        },
      ),

      // Kargo Merkezi 👈 YENİ
      GoRoute(
        path: '/shipping',
        name: 'shipping',
        builder: (BuildContext context, GoRouterState state) {
          return const ShippingCenterScreen();
        },
      ),

      // Kargo Detay 👈 YENİ
      GoRoute(
        path: '/shipping/:id',
        name: 'shipment-detail',
        builder: (BuildContext context, GoRouterState state) {
          final shipment = state.extra as Shipment;
          return ShipmentDetailScreen(shipment: shipment);
        },
      ),
    ],
  );
}
