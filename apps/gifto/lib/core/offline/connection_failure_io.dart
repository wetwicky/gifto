import 'dart:io';

import 'package:http/http.dart' as http;

bool isConnectionFailure(Object error) {
  return error is SocketException || error is http.ClientException;
}
