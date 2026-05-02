import 'package:url_launcher/url_launcher.dart';

/// Opens WhatsApp on the user's device with a pre-built message.
/// Works without WhatsApp Business API — pure `wa.me` URL scheme.
Future<bool> openWhatsApp({
  required String phone,
  required String message,
}) async {
  final cleaned = phone.replaceAll(RegExp(r'\D'), '');
  final encoded = Uri.encodeComponent(message);
  final uri = Uri.parse('https://wa.me/$cleaned?text=$encoded');
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
