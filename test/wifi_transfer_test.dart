import 'package:flutter_test/flutter_test.dart';
import 'package:media_archive/wifi_transfer_models.dart';
import 'package:media_archive/wifi_transfer_io.dart';

void main() {
  test('push and pull CSV between two services', () async {
    final a = WifiTransferService(
      csvProvider: () => 'title,format\nA,DVD\nB,VHS\n',
      itemCountProvider: () => 2,
      httpPort: 49867,
      udpPort: 49868,
    );
    final b = WifiTransferService(
      csvProvider: () => 'title,format\nC,Blu-ray\n',
      itemCountProvider: () => 1,
      httpPort: 49869,
      udpPort: 49870,
    );
    await a.start();
    await b.start();
    expect(a.running, isTrue);
    expect(b.running, isTrue);

    final err = await a.addByAddress('127.0.0.1:49869');
    expect(err, isNull);
    expect(a.devices, hasLength(1));
    final deviceB = a.devices.single;

    final wrong = await a.push(deviceB, '0000');
    expect(wrong.ok, isFalse);

    final pushed = await a.push(deviceB, b.code);
    expect(pushed.ok, isTrue);
    expect(pushed.titles, 2);
    final receivedByB = b.takePending();
    expect(receivedByB, isNotNull);
    expect(receivedByB!.content, contains('A,DVD'));
    expect(receivedByB.titles, 2);

    final errB = await b.addByAddress('127.0.0.1:49867');
    expect(errB, isNull);
    final pulled = await b.pull(b.devices.single, a.code);
    expect(pulled.ok, isTrue);
    expect(pulled.titles, 2);
    final receivedByBFromPull = b.takePending();
    expect(receivedByBFromPull, isNotNull);
    expect(receivedByBFromPull!.content, contains('B,VHS'));

    final wrongPull = await b.pull(b.devices.single, '9999');
    expect(wrongPull.ok, isFalse);
    final pulledC = await a.pull(
      const WifiTransferDevice(
          id: 'b', name: 'B', host: '127.0.0.1', port: 49869),
      b.code,
    );
    expect(pulledC.ok, isTrue);
    expect(a.takePending()!.content, contains('C,Blu-ray'));

    await a.stop();
    await b.stop();
  });
}
