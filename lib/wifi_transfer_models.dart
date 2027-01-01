/// Device and result models shared by the Wi-Fi CSV transfer implementation
/// and its web stub.
class WifiTransferDevice {
  final String id;
  final String name;
  final String host;
  final int port;
  final String platform;

  const WifiTransferDevice({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    this.platform = '',
  });

  Uri uri(String path) => Uri.parse('http://$host:$port$path');
}

class WifiTransferResult {
  final bool ok;
  final String message;
  final int titles;

  const WifiTransferResult(this.ok, this.message, {this.titles = 0});
}

class WifiReceivedCsv {
  final String fileName;
  final String content;
  final String from;
  final int titles;

  const WifiReceivedCsv({
    required this.fileName,
    required this.content,
    required this.from,
    this.titles = 0,
  });
}
