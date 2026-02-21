class EnvironmentConstant {
  static const keyString = 'KEY-STRING';
  static const ivString = 'IV-STRING';
}

class AppEnvironment {
  static Map<String, String> get env => <String, String>{
    EnvironmentConstant.keyString: const String.fromEnvironment(
      EnvironmentConstant.keyString,
    ),
    EnvironmentConstant.ivString: const String.fromEnvironment(
      EnvironmentConstant.ivString,
    ),
  };

  static String get keyString => env[EnvironmentConstant.keyString] ?? '';
  static String get ivString => env[EnvironmentConstant.ivString] ?? '';
}
