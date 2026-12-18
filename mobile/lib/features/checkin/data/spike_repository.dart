import 'dart:convert';
import 'dart:io';

const localAnon = String.fromEnvironment('LOCAL_ANON_KEY');

Future<String> recordSpike(String gymId, String tagId) async {
  final client = HttpClient();
  try {
    return await _post(
      client,
      gymId,
      tagId,
    ).timeout(const Duration(seconds: 8));
  } finally {
    client.close(force: true);
  }
}

Future<String> _post(HttpClient client, String gymId, String tagId) async {
  final request = await client.postUrl(
    Uri.parse('http://127.0.0.1:54321/functions/v1/spike-check-in'),
  );
  request.followRedirects = false;
  request.headers.contentType = ContentType.json;
  request.headers.set('apikey', localAnon);
  request.headers.set('Authorization', 'Bearer $localAnon');
  request.write(jsonEncode({'gym_id': gymId, 'tag_id': tagId}));
  final response = await request.close();
  if (response.statusCode != 201) {
    throw const HttpException('Local check-in failed');
  }
  final receipt = jsonDecode(
    await utf8.decoder.bind(response).join(),
  )['receipt'];
  if (receipt is! String || receipt.isEmpty) throw const FormatException();
  return receipt;
}
