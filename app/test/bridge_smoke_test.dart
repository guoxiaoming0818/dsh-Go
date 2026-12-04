import "package:dsh_app/bridge/bridge_carrier.dart";
import "package:dsh_client/dsh_client.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("web bridge carrier reaches connected", () async {
    final client = await DshClient.connectCarrier(
      BridgeCarrier(),
      startMux: true,
      readyTimeout: const Duration(seconds: 5),
    );
    // ignore: avoid_print
    print("READY OK");
    await client.close();
  });
}