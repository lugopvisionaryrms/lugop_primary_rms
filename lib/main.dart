  import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LugopPrimaryApp());
}

class LugopPrimaryApp extends StatelessWidget {
  const LugopPrimaryApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LUGOP Primary RMS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const PrimaryWebViewScreen(),
    );
  }
}

class PrimaryWebViewScreen extends StatefulWidget {
  const PrimaryWebViewScreen({Key? key}) : super(key: key);

  @override
  State<PrimaryWebViewScreen> createState() => _PrimaryWebViewScreenState();
}

class _PrimaryWebViewScreenState extends State<PrimaryWebViewScreen> {
  late final WebViewController controller;

  // ============ LOCKED SCHOOL ID - SET AT BUILD TIME ============
  static const String schoolId = String.fromEnvironment('SCHOOL_ID', defaultValue: 'mlambala fp');
  static const String schoolName = String.fromEnvironment('SCHOOL_NAME', defaultValue: 'Mlambala Primary');
  // =============================================================

  // 1. YOUR PRIMARY SCHOOL ENTRY PORTAL LINK
  String get entryPortalUrl =>
      'https://lugopvisionaryrms.github.io/primary-portal/?school=${Uri.encodeComponent(schoolId)}';

  // 2. YOUR SOCIAL / CONTACT LINKS
  // For WhatsApp, use international format without '+' (e.g., 265888123456)
  final Uri whatsappUrl = Uri.parse('https://wa.me/265882192585');
  final Uri facebookUrl = Uri.parse('https://www.facebook.com/john.liwinya');
  static const String developerEmail = 'livingundergodofpossibilities@gmail.com';
  bool isLoading = true;
  bool hasConnectionError = false;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                isLoading = true;
                hasConnectionError = false;
              });
            }
          },
          onPageFinished: (String url) {
            if (mounted) {
              setState(() {
                isLoading = false;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            // Ignore minor sub-resource failures (images, fonts, scripts) so
            // only main-frame or primary portal load failures trigger the error screen.
            final bool isMainFrame = error.isForMainFrame ?? true;
            final String failingUrl = error.url ?? '';
            final bool isPortalUrl =
                failingUrl.isEmpty || failingUrl.startsWith(entryPortalUrl) || failingUrl.contains('primary-portal');

            if (isMainFrame && isPortalUrl && mounted) {
              setState(() {
                isLoading = false;
                hasConnectionError = true;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(entryPortalUrl));
  }

  void _retryPortalLoad() {
    if (!mounted) return;
    setState(() {
      hasConnectionError = false;
      isLoading = true;
    });
    controller.loadRequest(Uri.parse(entryPortalUrl));
  }

  // Function to open external links safely
  Future<void> _launchExternalUrl(Uri url) async {
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link.')),
        );
      }
    }
  }

  // Show themed confirmation dialog before exiting LUGOP Primary RMS
  Future<void> _showExitConfirmationDialog() async {
    if (!mounted) return;

    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          title: Row(
            children: const [
              Icon(Icons.exit_to_app, color: Color(0xFF003366), size: 24),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Exit LUGOP Primary RMS?',
                  style: TextStyle(
                    color: Color(0xFF003366),
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Are you sure you want to exit the application?',
            style: TextStyle(
              fontSize: 15,
              color: Colors.black87,
              height: 1.35,
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF003366),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'CANCEL',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF003366),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'EXIT',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    if (shouldExit == true && mounted) {
      await SystemNavigator.pop();
    }
  }

  // Show dialog box for Suggestions & Feedback
  void _showFeedbackDialog() {
    final TextEditingController feedbackController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        title: Row(
          children: const [
            Icon(Icons.feedback, color: Color(0xFF003366), size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Suggestions & Feedback',
                style: TextStyle(
                  color: Color(0xFF003366),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Have a suggestion or facing an issue? Send it directly to the developer!',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feedbackController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Type your feedback here...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: const Color(0xFF003366)),
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF003366),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final feedback = feedbackController.text.trim();
              if (feedback.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please type your feedback before submitting.'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }

              final Uri emailUri = Uri(
                scheme: 'mailto',
                path: developerEmail,
                query:
                    'subject=${Uri.encodeComponent('LUGOP Primary RMS Feedback from $schoolName ($schoolId)')}&body=${Uri.encodeComponent(feedback)}',
              );

              Navigator.pop(context);

              if (await canLaunchUrl(emailUri)) {
                final launched = await launchUrl(
                  emailUri,
                  mode: LaunchMode.externalApplication,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        launched
                            ? 'Feedback ready to send to $developerEmail. Please tap Send in your email app to confirm delivery.'
                            : 'Could not open email app. Please check your email setup.',
                      ),
                      backgroundColor: launched ? Colors.green : Colors.red,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No email app found on this device to send feedback.'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Submit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionErrorScreen() {
    return Container(
      color: Colors.white,
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF003366).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off,
              size: 56,
              color: Color(0xFF003366),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Unable to Connect',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF003366),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            "We couldn't load the school portal. Please check your internet connection and try again.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Colors.black87,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Please ensure your mobile data or Wi-Fi is switched on and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF003366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _retryPortalLoad,
            icon: const Icon(Icons.refresh, color: Colors.white),
            label: const Text(
              'RETRY',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await controller.canGoBack()) {
          await controller.goBack();
        } else {
          await _showExitConfirmationDialog();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF003366),
          elevation: 0,
          title: Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(4),
                child: Image.asset(
                  'assets/logo.png',
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.school, color: Color(0xFF003366)),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'LUGOP Primary RMS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'Mark Entry Portal',
                    style: TextStyle(
                      color: Colors.yellowAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu, color: Colors.white),
              onSelected: (String value) {
                if (value == 'whatsapp') {
                  _launchExternalUrl(whatsappUrl);
                } else if (value == 'facebook') {
                  _launchExternalUrl(facebookUrl);
                } else if (value == 'suggestions') {
                  _showFeedbackDialog();
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'whatsapp',
                  child: Row(
                    children: [
                      Icon(Icons.chat, color: Colors.green),
                      SizedBox(width: 8),
                      Text('WhatsApp Support'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'facebook',
                  child: Row(
                    children: [
                      Icon(Icons.facebook, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Facebook Page'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'suggestions',
                  child: Row(
                    children: [
                      Icon(Icons.feedback, color: Colors.orange),
                      SizedBox(width: 8),
                      Text('Suggestions & Feedback'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: controller),
            if (hasConnectionError) _buildConnectionErrorScreen(),
            if (isLoading)
              Container(
                color: Colors.white,
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF003366)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}                                                                  