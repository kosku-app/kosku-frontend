import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('demo profile survives logout and reloads on login', () async {
    final auth = AuthProvider();

    expect(
      await auth.login(username: 'budgetin', password: 'budgetin123'),
      isNull,
    );
    expect(await auth.updateProfile(displayName: 'Demo Baru'), isNull);

    final prefs = await SharedPreferences.getInstance();
    final savedDemoProfile = jsonDecode(
      prefs.getString('kosku_demo_profile')!,
    ) as Map<String, dynamic>;
    expect(savedDemoProfile['displayName'], 'Demo Baru');

    await auth.logout();
    expect(prefs.getString('kosku_demo_profile'), isNotNull);
    expect(prefs.getString('kosku_avatar_path'), isNull);

    final reloadedAuth = AuthProvider();
    expect(
      await reloadedAuth.login(username: 'budgetin', password: 'budgetin123'),
      isNull,
    );
    expect(reloadedAuth.displayName, 'Demo Baru');
  });

  test('registered profiles are isolated by username', () async {
    final auth = AuthProvider();
    expect(await auth.register(username: 'alice', password: 'secret1'), isNull);
    expect(await auth.register(username: 'bob', password: 'secret2'), isNull);

    expect(await auth.login(username: 'alice', password: 'secret1'), isNull);
    expect(await auth.updateProfile(displayName: 'Alice Baru'), isNull);
    await auth.logout();

    expect(await auth.login(username: 'bob', password: 'secret2'), isNull);
    expect(await auth.updateProfile(displayName: 'Bob Baru'), isNull);
    await auth.logout();

    expect(await auth.login(username: 'alice', password: 'secret1'), isNull);
    expect(auth.displayName, 'Alice Baru');
    await auth.logout();

    expect(await auth.login(username: 'bob', password: 'secret2'), isNull);
    expect(auth.displayName, 'Bob Baru');
  });

  test('profile name validation does not mutate the active name', () async {
    final auth = AuthProvider();
    expect(
      await auth.login(username: 'budgetin', password: 'budgetin123'),
      isNull,
    );

    expect(await auth.updateProfile(displayName: '  '), isNotNull);
    expect(
      await auth.updateProfile(displayName: List.filled(31, 'a').join()),
      isNotNull,
    );
    expect(auth.displayName, 'Anak Kos');
  });
}
