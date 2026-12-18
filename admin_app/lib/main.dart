import 'dart:async';
import 'dart:convert';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

part 'theme.dart';
part 'api.dart';
part 'ui.dart';
part 'auth.dart';
part 'shell.dart';
part 'dash.dart';
part 'analytics.dart';
part 'users.dart';
part 'ops.dart';
part 'netdiag.dart';
part 'subs.dart';
part 'money.dart';
part 'help.dart';
part 'misc.dart';
part 'alerts.dart';
part 'plans.dart';
part 'trials.dart';
part 'security.dart';
part 'ecosystem.dart';
part 'agent.dart';
part 'update.dart';
part 'local_tools.dart';

void main() => runApp(const AlphaAdminRoot());

class AlphaAdminRoot extends StatelessWidget {
  const AlphaAdminRoot({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AlphaVPN Admin Command Center',
      debugShowCheckedModeBanner: false,
      theme: neonTheme(),
      home: const SessionGate(),
    );
  }
}
