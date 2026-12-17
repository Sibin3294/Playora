/// Play Store / support links and legal URLs.
class AppLegal {
  /// Change this to an inbox you monitor before Play Store launch.
  static const supportEmail = 'srjtechsupport@gmail.com';
  static const privacyUrl = 'https://playora-api.onrender.com/privacy';
  static const termsUrl = 'https://playora-api.onrender.com/terms';
  static const playStoreId = 'com.srj.playora';
  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=$playStoreId';

  static const developerName = 'Playora';
  static const copyright = '© Playora. All rights reserved.';

  static Uri get supportMailto => Uri(
        scheme: 'mailto',
        path: supportEmail,
        queryParameters: const {
          'subject': 'Playora support',
        },
      );
}
