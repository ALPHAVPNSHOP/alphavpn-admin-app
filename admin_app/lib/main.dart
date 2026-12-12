import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

part 'theme_part.dart';
part 'api_part.dart';
part 'widgets_part.dart';
part 'glow_part.dart';
part 'screens_auth_part.dart';
part 'screens_home_part.dart';
part 'screens_overview_part.dart';
part 'screens_users_part.dart';
part 'screens_subs_part.dart';
part 'screens_orders_part.dart';
part 'screens_support_part.dart';
part 'screens_status_part.dart';

void main() => runApp(const AlphaAdminApp());

class AlphaAdminApp extends StatelessWidget {
  const AlphaAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AlphaVPN Admin',
      debugShowCheckedModeBanner: false,
      theme: buildAdminTheme(),
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          const _AmbientGlow(),
          if (child != null) child,
        ],
      ),
      home: const AppGate(),
    );
  }
}
