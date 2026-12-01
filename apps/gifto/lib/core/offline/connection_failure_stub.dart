import 'package:http/http.dart' as http;

bool isConnectionFailure(Object error) => error is http.ClientException;
