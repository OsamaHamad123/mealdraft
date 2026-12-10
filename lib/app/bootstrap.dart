import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:mealdraft/app/app.dart';
import 'package:mealdraft/app/di.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Real URLs (/chat instead of /#/chat), so a client can share a screen.
  usePathUrlStrategy();
  _registerFontLicenses();
  await configureDependencies();
  runApp(const MealdraftApp());
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL-Barlow.txt');
    yield LicenseEntryWithLineBreaks(['Barlow'], text);
  });
}
