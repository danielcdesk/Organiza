import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/core/app_constants.dart';

void main() {
  test('versão exibida no app acompanha o pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match =
        RegExp(r'^version:\s*([0-9.]+)', multiLine: true).firstMatch(pubspec);

    expect(match, isNotNull);
    expect(AppConstants.appVersion, match!.group(1));
  });
}
