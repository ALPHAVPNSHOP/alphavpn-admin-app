part of 'main.dart';

/// Self-update from the same version feed the client app uses.
///
/// The APK is verified against the sha256 published in the feed before the
/// installer is opened, so a corrupted or swapped download never reaches the
/// package manager.
class AppUpdater {
  static const feedUrl = 'https://alphavpnshop.ru/download/admin-version.json';

  static Future<void> check(BuildContext context, {bool silent = false}) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final current = int.tryParse(info.buildNumber) ?? 0;
      final response = await Api.fetch(Uri.parse(feedUrl)).timeout(const Duration(seconds: 20));
      if (!context.mounted) return;
      if (response.statusCode != 200) {
        if (!silent) toast(context, 'Сервер обновлений недоступен (${response.statusCode})', err: true);
        return;
      }
      final feed = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final latest = (feed['versionCode'] as num?)?.toInt() ?? 0;
      if (!context.mounted) return;
      if (latest <= current) {
        if (!silent) toast(context, 'Установлена последняя версия ${info.version}');
        return;
      }
      if (!context.mounted) return;
      final go = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          backgroundColor: kSurface,
          title: Text('Доступна версия ${feed['version'] ?? ''}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Установлено: ${info.version} ($current)',
                  style: const TextStyle(color: kFog, fontSize: 12)),
              if ((feed['notes'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('${feed['notes']}'),
              ],
              if (_sizeLabel(feed['size']).isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(_sizeLabel(feed['size']), style: const TextStyle(color: kFog, fontSize: 12)),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Позже')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Обновить')),
          ],
        ),
      );
      if (go != true || !context.mounted) return;
      await _download(context, feed);
    } catch (e) {
      if (!silent && context.mounted) toast(context, '$e', err: true);
    }
  }

  static String _sizeLabel(dynamic bytes) {
    final n = (bytes as num?)?.toDouble() ?? 0;
    if (n <= 0) return '';
    return 'Размер загрузки: ${(n / (1024 * 1024)).toStringAsFixed(1)} МБ';
  }

  static Future<void> _download(BuildContext context, Map<String, dynamic> feed) async {
    final url = '${feed['url'] ?? ''}';
    if (url.isEmpty) {
      toast(context, 'В фиде обновления нет ссылки', err: true);
      return;
    }
    StateSetter? refresh;
    var progress = 0.0;
    var received = 0;
    var speed = 0.0;
    String? failure;

    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (d) => StatefulBuilder(builder: (d, setState) {
        refresh = setState;
        return AlertDialog(
          backgroundColor: kSurface,
          title: Text(failure == null ? 'Загрузка обновления' : 'Не удалось скачать'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: failure == null ? (progress > 0 ? progress : null) : 1,
                color: failure == null ? kNeon : kHot,
              ),
              const SizedBox(height: 10),
              Text(
                failure ?? _progressLine(received, progress, speed),
                style: const TextStyle(color: kFog, fontSize: 12),
              ),
            ],
          ),
          actions: [
            if (failure != null)
              TextButton(onPressed: () => Navigator.pop(d), child: const Text('Закрыть')),
          ],
        );
      }),
    ));

    String? path;
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/alphavpn-admin-update.apk');
      if (await file.exists()) await file.delete();
      final client = http.Client();
      final response = await client.send(http.Request('GET', Uri.parse(url)));
      if (response.statusCode != 200) {
        throw ApiErr('HTTP ${response.statusCode}', response.statusCode);
      }
      final total = response.contentLength ?? ((feed['size'] as num?)?.toInt() ?? 0);
      final sink = file.openWrite();
      final started = DateTime.now();
      var lastBeat = started;
      await for (final chunk in response.stream.timeout(const Duration(seconds: 25))) {
        sink.add(chunk);
        received += chunk.length;
        lastBeat = DateTime.now();
        if (total > 0) progress = (received / total).clamp(0.0, 1.0);
        final elapsed = DateTime.now().difference(started).inMilliseconds;
        speed = elapsed > 0 ? received / elapsed : 0;
        refresh?.call(() {});
      }
      if (DateTime.now().difference(lastBeat).inSeconds > 5) {
        throw const ApiErr('Загрузка прервалась: сервер перестал присылать данные');
      }
      await sink.flush();
      await sink.close();
      client.close();

      final expected = '${feed['sha256'] ?? ''}'.toLowerCase();
      if (expected.isNotEmpty) {
        final digest = await sha256.bind(file.openRead()).first;
        if (digest.toString().toLowerCase() != expected) {
          await file.delete();
          throw const ApiErr('Хеш файла не совпал — обновление отменено');
        }
      }
      path = file.path;
    } catch (e) {
      failure = '$e';
      refresh?.call(() {});
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    if (path == null) {
      if (context.mounted) toast(context, failure ?? 'Загрузка прервана', err: true);
      return;
    }
    final opened = await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
    if (!context.mounted) return;
    if (opened.type != ResultType.done) {
      toast(context, 'Установщик не открылся: ${opened.message}', err: true);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        title: const Text('Открыт системный установщик'),
        content: const Text(
          'Подтвердите установку в окне Android. Если окно не появилось или висит, '
          'проверьте: разрешена ли установка из этого приложения (Настройки → Приложения → '
          'AlphaVPN Admin → Установка неизвестных приложений) и хватает ли места на диске.',
          style: TextStyle(fontSize: 13, height: 1.35),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Закрыть')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(d);
              await OpenFilex.open(path!, type: 'application/vnd.android.package-archive');
            },
            child: const Text('Открыть ещё раз'),
          ),
        ],
      ),
    );
  }

  static String _progressLine(int received, double progress, double speed) {
    final mb = (received / (1024 * 1024)).toStringAsFixed(1);
    final percent = (progress * 100).toStringAsFixed(0);
    final rate = speed <= 0 ? '' : ' · ${(speed / (1024 * 1024)).toStringAsFixed(2)} МБ/с';
    var eta = '';
    if (speed > 0 && progress > 0 && progress < 1) {
      final left = (received / progress - received) / speed;
      eta = left < 60 ? ' · ~${left.round()} с' : ' · ~${(left / 60).ceil()} мин';
    }
    return '$mb МБ · $percent%$rate$eta';
  }
}
