import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/offline/connectivity_monitor.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/offline_cache_interceptor.dart';
import 'package:riffhouse/services/subsonic_service.dart';

/// Answers requests from a script: a status and a raw body, or throws.
class _FakeServer implements HttpClientAdapter {
  (int, String) Function(Uri uri) respond;
  final requests = <RequestOptions>[];

  _FakeServer(this.respond);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = respond(options.uri);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [
          body.startsWith('<') ? 'text/html' : Headers.jsonContentType,
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

JellyfinService _jellyfin(_FakeServer server) => JellyfinService(
    serverUrl: 'server:1',
    accessToken: 'a',
    userId: 'u',
    httpClientAdapter: server);

ConnectivityMonitor _monitor(
  Future<bool> Function() probe, {
  Stream<bool>? internet,
}) =>
    ConnectivityMonitor(
      probeServer: probe,
      checkInternet: () async => true,
      internetChanges: internet ?? const Stream.empty(),
    );

void main() {
  group('isReachable', () {
    test('jellyfin isReachable is true only for a real System/Info/Public answer',
        () async {
      final server = _FakeServer((_) => (200, '{"Id":"abc"}'));
      final service = _jellyfin(server);
      expect(await service.isReachable(), isTrue);
      expect(server.requests.single.uri.path, endsWith('System/Info/Public'));

      server.respond = (_) => (502, '<html>Bad Gateway</html>');
      expect(await service.isReachable(), isFalse);

      server.respond = (_) => (200, '<html>login</html>');
      expect(await service.isReachable(), isFalse);

      server.respond = (_) => (200, '{"Id":""}');
      expect(await service.isReachable(), isFalse);

      server.respond = (o) => throw DioException.connectionError(
          requestOptions: RequestOptions(path: ''), reason: 'down');
      expect(await service.isReachable(), isFalse);
    });

    test('subsonic isReachable accepts any subsonic-response', () async {
      final server = _FakeServer((_) =>
          (200, jsonEncode({'subsonic-response': {'status': 'failed'}})));
      final service = SubsonicService(
          serverUrl: 'server:1',
          accessToken: 'a:b',
          userId: 'u',
          httpClientAdapter: server);
      expect(await service.isReachable(), isTrue);

      server.respond = (_) => (503, '<html>unavailable</html>');
      expect(await service.isReachable(), isFalse);
    });
  });

  group('ConnectivityMonitor', () {
    test('one failed probe does not go offline; two consecutive do', () {
      fakeAsync((async) {
        var calls = 0;
        final answers = [false, true];
        final m2 = _monitor(() async {
          calls++;
          return answers.removeAt(0);
        });
        m2.probeNow();
        async.flushMicrotasks();
        expect(calls, 1);
        expect(m2.serverReachable.value, isTrue);
        async.elapse(m2.confirmDelay);
        expect(calls, 2);
        expect(m2.serverReachable.value, isTrue);

        var failures = 0;
        final m3 = _monitor(() async {
          failures++;
          return false;
        });
        m3.probeNow();
        async.flushMicrotasks();
        expect(m3.serverReachable.value, isTrue);
        async.elapse(m3.confirmDelay);
        expect(failures, 2);
        expect(m3.serverReachable.value, isFalse);

        m2.dispose();
        m3.dispose();
      });
    });

    test('one success comes back online', () {
      fakeAsync((async) {
        var up = false;
        final m = _monitor(() async => up);
        m.serverReachable.value = false;
        up = true;
        m.probeNow();
        async.flushMicrotasks();
        expect(m.serverReachable.value, isTrue);
        m.dispose();
      });
    });

    test('initial probe sets state directly', () {
      fakeAsync((async) {
        final m = _monitor(() async => false);
        m.start();
        async.flushMicrotasks();
        expect(m.serverReachable.value, isFalse);
        m.dispose();
      });
    });

    test('a startup probe slower than the bound starts offline; '
        'its later success comes back online', () {
      fakeAsync((async) {
        final answer = Completer<bool>();
        final m = _monitor(() => answer.future);
        var started = false;
        m.start().then((_) => started = true);
        async.elapse(ConnectivityMonitor.startupProbeBound);
        expect(started, isTrue);
        expect(m.serverReachable.value, isFalse);

        answer.complete(true);
        async.flushMicrotasks();
        expect(m.serverReachable.value, isTrue);
        m.dispose();
      });
    });

    test('a startup internet check that hangs does not hold start up', () {
      fakeAsync((async) {
        final m = ConnectivityMonitor(
          probeServer: () async => true,
          checkInternet: () => Completer<bool>().future,
          internetChanges: const Stream.empty(),
        );
        var started = false;
        m.start().then((_) => started = true);
        async.elapse(ConnectivityMonitor.startupProbeBound);
        expect(started, isTrue);
        expect(m.serverReachable.value, isTrue);
        m.dispose();
      });
    });

    test('internet changes update internetAvailable and trigger a probe', () {
      fakeAsync((async) {
        final controller = StreamController<bool>();
        var probes = 0;
        final m = _monitor(() async {
          probes++;
          return true;
        }, internet: controller.stream);
        m.start();
        async.flushMicrotasks();
        final before = probes;

        controller.add(false);
        async.flushMicrotasks();
        expect(m.internetAvailable.value, isFalse);
        expect(probes, before + 1);
        m.dispose();
        controller.close();
      });
    });
  });

  group('reconnecting', () {
    test('retries soon after going offline, then settles at the interval', () {
      fakeAsync((async) {
        var probes = 0;
        final m = _monitor(() async {
          probes++;
          return false;
        });
        m.start();
        async.flushMicrotasks();
        expect(probes, 1);
        async.elapse(const Duration(seconds: 2));
        expect(probes, 2);
        async.elapse(const Duration(seconds: 4));
        expect(probes, 3);
        async.elapse(const Duration(minutes: 5));
        final settled = probes;
        async.elapse(const Duration(minutes: 1));
        expect(probes - settled, 4);
        m.dispose();
      });
    });

    test('a network change during a failing probe probes again', () {
      fakeAsync((async) {
        final network = StreamController<bool>();
        final slow = Completer<bool>();
        final answers = [Future.value(false), slow.future, Future.value(true)];
        final m = _monitor(() => answers.removeAt(0), internet: network.stream);
        m.start();
        async.elapse(const Duration(seconds: 2)); // The slow probe is running.
        network.add(true);
        async.flushMicrotasks();
        slow.complete(false);
        async.flushMicrotasks();
        expect(m.serverReachable.value, isTrue);
        m.dispose();
        network.close();
      });
    });

    test('any answer from the server ends offline mode', () async {
      final temp = Directory.systemTemp.createTempSync('offline_conn');
      addTearDown(() => temp.deleteSync(recursive: true));
      final monitor = _monitor(() async => true)..serverReachable.value = false;
      ConnectivityMonitor.instance = monitor;
      addTearDown(() {
        ConnectivityMonitor.instance = null;
        monitor.dispose();
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://server.test/'))
        ..httpClientAdapter = _FakeServer((_) => (200, '{"Items":[]}'))
        ..interceptors.add(OfflineCacheInterceptor('user', directory: temp));
      await dio.get('Users/user/Items');
      await pumpEventQueue();
      expect(monitor.serverReachable.value, isTrue);
    });
  });

  group('OfflineCacheInterceptor', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('offline_conn'));
    tearDown(() {
      ConnectivityMonitor.instance = null;
      temp.deleteSync(recursive: true);
    });

    test('interceptor falls back to cache on 503 and reports failure',
        () async {
      OfflineCacheInterceptor.resetReachability();
      final reports = <int>[];
      final monitor = _RecordingMonitor(() => reports.add(1));
      ConnectivityMonitor.instance = monitor;

      final server = _FakeServer((_) => (200, '{"Items":[{"Id":"a1"}]}'));
      final dio = Dio(BaseOptions(baseUrl: 'http://server.test/'))
        ..httpClientAdapter = server
        ..interceptors.add(OfflineCacheInterceptor('user', directory: temp));
      await dio.get('Users/user/Items');
      expect(reports, isEmpty);

      server.respond = (_) => (503, '<html>unavailable</html>');
      final response = await dio.get('Users/user/Items');
      expect(response.data['Items'][0]['Id'], 'a1');
      expect(reports, isNotEmpty);
    });
  });
}

class _RecordingMonitor extends ConnectivityMonitor {
  final void Function() onReport;

  _RecordingMonitor(this.onReport)
      : super(
          probeServer: () async => true,
          checkInternet: () async => true,
          internetChanges: const Stream.empty(),
        );

  @override
  void reportRequestFailure() => onReport();
}
