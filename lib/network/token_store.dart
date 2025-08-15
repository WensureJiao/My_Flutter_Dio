abstract class TokenStore {
  String? getAccessToken();
  void setAccessToken(String token);
}

class InMemoryTokenStore implements TokenStore {
  String? _token;

  @override
  String? getAccessToken() => _token;

  @override
  void setAccessToken(String token) {
    _token = token;
  }
}
