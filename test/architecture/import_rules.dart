/// Returns why [import] is not allowed inside [file], or null if it is fine.
/// Paths are relative to the project, for example `lib/core/theme/x.dart`.
String? importProblem(String file, String import) {
  final source = _Place.parse(file.replaceFirst('lib/', ''));
  final isOurs = import.startsWith('package:mealdraft/');

  if (source.layer == 'domain') {
    const pureDart = ['dart:', 'package:equatable/', 'package:mealdraft/'];
    // dart:ui and dart:io tie the rules of the app to a platform.
    const platform = ['dart:ui', 'dart:io', 'dart:html', 'dart:js_interop'];
    if (!pureDart.any(import.startsWith) || platform.contains(import)) {
      return 'domain must stay pure Dart';
    }
  }
  if (!isOurs) return null;

  final target = _Place.parse(import.replaceFirst('package:mealdraft/', ''));
  if (source.area == 'core' && target.area != 'core') {
    return 'core must not know the app or its features';
  }
  if (source.area != 'features') return null;

  if (target.area == 'app') return 'features must not know the app shell';
  if (target.area != 'features') return null;

  if (source.feature != target.feature && target.layer != 'domain') {
    return 'features may only use the domain of another feature';
  }
  if (source.layer == 'domain' && target.layer != 'domain') {
    return 'domain must not know data or presentation';
  }
  if (source.layer == 'presentation' && target.layer == 'data') {
    return 'presentation must use domain interfaces, not data';
  }
  if (source.layer == 'data' && target.layer == 'presentation') {
    return 'data must not know presentation';
  }
  return null;
}

class _Place {
  const new(this.area, this.feature, this.layer);

  factory parse(String path) {
    final parts = path.split('/');
    final isFeature = parts.first == 'features' && parts.length > 2;
    return _Place(
      parts.first,
      isFeature ? parts[1] : null,
      isFeature ? parts[2] : null,
    );
  }

  final String area;
  final String? feature;
  final String? layer;
}
