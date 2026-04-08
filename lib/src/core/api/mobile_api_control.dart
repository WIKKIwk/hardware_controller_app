part of 'mobile_api.dart';

extension MobileApiControl on MobileApi {
  Future<ControlMonitorSnapshot> fetchControlMonitor() async {
    final http.Response response = await _sendAuthorized(
      () => http.get(
        Uri.parse('${MobileApi.baseUrl}/v1/mobile/monitor/state'),
        headers: _headers(requireToken()),
      ),
    );
    if (response.statusCode != 200) {
      throw Exception('Control monitor fetch failed');
    }
    return ControlMonitorSnapshot.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Stream<ControlStreamEvent> controlMonitorStream() {
    final controller = StreamController<ControlStreamEvent>();
    final client = http.Client();

    Future<void> start() async {
      try {
        final request = http.Request(
          'GET',
          Uri.parse('${MobileApi.baseUrl}/v1/mobile/monitor/stream'),
        );
        request.headers.addAll(_headers(requireToken()));
        final streamed = await client.send(request);
        if (streamed.statusCode != 200) {
          throw Exception('Control monitor stream failed');
        }

        String? currentEvent;
        StringBuffer dataBuffer = StringBuffer();
        await for (final String line in streamed.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
          if (line.isEmpty) {
            if (currentEvent != null) {
              final raw = dataBuffer.toString().trim();
              if (raw.isNotEmpty) {
                controller.add(
                  ControlStreamEvent.fromWire(
                    event: currentEvent!,
                    rawJson: raw,
                  ),
                );
              }
            }
            currentEvent = null;
            dataBuffer = StringBuffer();
            continue;
          }
          if (line.startsWith(':')) {
            continue;
          }
          if (line.startsWith('event:')) {
            currentEvent = line.substring('event:'.length).trim();
            continue;
          }
          if (line.startsWith('data:')) {
            if (dataBuffer.isNotEmpty) {
              dataBuffer.write('\n');
            }
            dataBuffer.write(line.substring('data:'.length).trim());
          }
        }
      } catch (error, stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      } finally {
        if (!controller.isClosed) {
          await controller.close();
        }
        client.close();
      }
    }

    controller.onListen = start;
    controller.onCancel = () {
      client.close();
    };
    return controller.stream;
  }
}
