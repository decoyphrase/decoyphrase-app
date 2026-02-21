// ignore_for_file: constant_identifier_names

part of 'app_pages.dart';

/// Route names
abstract class Routes {
  Routes._();
  static const AUTH_SETUP = _Paths.AUTH_SETUP;
  static const LOCK_SCREEN = _Paths.LOCK_SCREEN;
  static const HOME = _Paths.HOME;
  static const MAPPING_MAKER = _Paths.MAPPING_MAKER;
  static const TEXT_GENERATOR = _Paths.TEXT_GENERATOR;
}

/// Route paths
abstract class _Paths {
  _Paths._();
  static const AUTH_SETUP = '/auth-setup';
  static const LOCK_SCREEN = '/lock-screen';
  static const HOME = '/home';
  static const MAPPING_MAKER = '/mapping-maker';
  static const TEXT_GENERATOR = '/text-generator';
}
