import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

final ValueNotifier<ThemeMode> primaryThemeModeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.system);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LugopPrimaryApp());
}

class LugopPrimaryApp extends StatelessWidget {
  const LugopPrimaryApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: primaryThemeModeNotifier,
      builder: (context, currentThemeMode, _) {
        return MaterialApp(
          title: 'LUGOP Primary RMS',
          debugShowCheckedModeBanner: false,
          themeMode: currentThemeMode,
          theme: ThemeData(
            primarySwatch: Colors.blue,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF003366),
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            primarySwatch: Colors.blue,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF003366),
              brightness: Brightness.dark,
            ),
          ),
          home: const PrimaryWebViewScreen(),
        );
      },
    );
  }
}

class PrimaryWebViewScreen extends StatefulWidget {
  const PrimaryWebViewScreen({Key? key}) : super(key: key);

  @override
  State<PrimaryWebViewScreen> createState() => _PrimaryWebViewScreenState();
}

class _PrimaryWebViewScreenState extends State<PrimaryWebViewScreen>
    with WidgetsBindingObserver {
  late final WebViewController controller;

  // ============ LOCKED SCHOOL ID - SET AT BUILD TIME ============
  static const String schoolId = String.fromEnvironment('SCHOOL_ID', defaultValue: 'naluso l.e.a');
  static const String schoolName = String.fromEnvironment('SCHOOL_NAME', defaultValue: 'Naluso L.E.A.');
  // =============================================================

  // 1. YOUR PRIMARY SCHOOL ENTRY PORTAL LINK
  String get entryPortalUrl =>
      'https://lugopvisionaryrms.github.io/primary-portal/?school=${Uri.encodeComponent(schoolId)}';

  // 2. YOUR SOCIAL / CONTACT LINKS
  // For WhatsApp, use international format without '+' (e.g., 265888123456)
  final Uri whatsappUrl = Uri.parse('https://wa.me/265882192585');
  final Uri facebookUrl = Uri.parse('https://www.facebook.com/john.liwinya');
  static const String developerEmail = 'livingundergodofpossiblities@gmail.com';

  // ============ SETTINGS KEYS & STATE ==========================
  static const String _prefThemeModeKey = 'lugop_pri_theme_mode';
  static const String _prefFontSizeKey = 'lugop_pri_font_size';
  static const String _prefZoomEnabledKey = 'lugop_pri_zoom_enabled';
  static const String _appVersion = '1.0.0';

  String _themeModePref = 'system'; // 'system', 'light', 'dark'
  String _fontSizePref = 'normal'; // 'small', 'normal', 'large', 'extra_large'
  bool _zoomEnabledPref = true;
  bool _prefsLoaded = false;
  // =============================================================

  bool isLoading = true;
  bool hasConnectionError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(_zoomEnabledPref)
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
          onPageFinished: (String url) async {
            if (mounted) {
              setState(() {
                isLoading = false;
              });
            }
            if (!hasConnectionError) {
              await _applyWebViewSettings();
            }
          },
          onWebResourceError: (WebResourceError error) {
            final bool isMainFrame = error.isForMainFrame ?? true;
            if (isMainFrame && mounted) {
              setState(() {
                isLoading = false;
                hasConnectionError = true;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(entryPortalUrl));

    _loadSavedSettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (_themeModePref == 'system') {
      _syncFlutterThemeMode('system');
      if (!hasConnectionError) {
        _applyWebViewSettings();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _themeModePref == 'system') {
      _syncFlutterThemeMode('system');
      if (!hasConnectionError) {
        _applyWebViewSettings();
      }
    }
  }

  bool _isEffectiveDarkMode() {
    if (_themeModePref == 'dark') return true;
    if (_themeModePref == 'light') return false;
    final Brightness systemBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return systemBrightness == Brightness.dark;
  }

  void _syncFlutterThemeMode(String mode) {
    if (mode == 'light') {
      primaryThemeModeNotifier.value = ThemeMode.light;
    } else if (mode == 'dark') {
      primaryThemeModeNotifier.value = ThemeMode.dark;
    } else {
      primaryThemeModeNotifier.value = ThemeMode.system;
    }
  }

  Future<void> _loadSavedSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_prefThemeModeKey) ?? 'system';
      final savedFont = prefs.getString(_prefFontSizeKey) ?? 'normal';
      final savedZoom = prefs.getBool(_prefZoomEnabledKey) ?? true;

      if (!mounted) return;
      setState(() {
        _themeModePref = savedTheme;
        _fontSizePref = savedFont;
        _zoomEnabledPref = savedZoom;
        _prefsLoaded = true;
      });

      _syncFlutterThemeMode(savedTheme);
      if (!hasConnectionError) {
        await _applyWebViewSettings();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _prefsLoaded = true);
      }
    }
  }

  int _fontSizePercent(String key) {
    switch (key) {
      case 'small':
        return 85;
      case 'large':
        return 115;
      case 'extra_large':
        return 130;
      case 'normal':
      default:
        return 100;
    }
  }

  String _fontSizeLabel(String key) {
    switch (key) {
      case 'small':
        return 'Small (85%)';
      case 'large':
        return 'Large (115%)';
      case 'extra_large':
        return 'Extra Large (130%)';
      case 'normal':
      default:
        return 'Normal (100%)';
    }
  }

  String _themeModeLabel(String key) {
    switch (key) {
      case 'light':
        return 'Light Mode';
      case 'dark':
        return 'Dark Mode';
      case 'system':
      default:
        return 'System Default';
    }
  }

  Future<void> _applyWebViewSettings() async {
    try {
      await controller.enableZoom(_zoomEnabledPref);

      final int zoomPercent = _fontSizePercent(_fontSizePref);
      final double scaleFactor = zoomPercent / 100.0;
      final bool useDark = _isEffectiveDarkMode();
      final String targetTheme = useDark ? 'dark' : 'light';
      final String allowZoomJs = _zoomEnabledPref ? 'true' : 'false';

      final String jsCode = '''
        (function applyLugopThemeAndDisplay() {
          try {
            var root = document.documentElement;
            var body = document.body;
            if (root) {
              root.setAttribute('data-theme', '$targetTheme');
              root.style.colorScheme = '$targetTheme';
              root.style.fontSize = '${zoomPercent}%';
              if ('zoom' in root.style) {
                root.style.zoom = '${scaleFactor}';
              }
            }
            if (body) {
              body.setAttribute('data-theme', '$targetTheme');
              body.style.fontSize = '${scaleFactor.toStringAsFixed(2)}rem';
            }
            if (typeof window.lugopSetTheme === 'function') {
              window.lugopSetTheme('$targetTheme');
            }
            window.postMessage({ type: 'LUGOP_SET_THEME', theme: '$targetTheme' }, '*');

            var metaViewport = document.querySelector('meta[name="viewport"]');
            if (metaViewport) {
              var content = metaViewport.getAttribute('content') || '';
              content = content.replace(/user-scalable=(no|yes)/gi, '');
              content = content.replace(/maximum-scale=[0-9.]+/gi, '');
              if ($allowZoomJs) {
                content = content + ', user-scalable=yes, maximum-scale=4.0';
              } else {
                content = content + ', user-scalable=no, maximum-scale=1.0';
              }
              metaViewport.setAttribute('content', content.replace(/^,\\s*/, ''));
            }
          } catch (e) {}
        })();
      ''';

      await controller.runJavaScript(jsCode);
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted && !hasConnectionError) {
        await controller.runJavaScript(jsCode);
      }
    } catch (_) {}
  }

  Future<void> _setThemeMode(String mode) async {
    setState(() => _themeModePref = mode);
    _syncFlutterThemeMode(mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefThemeModeKey, mode);
    if (!hasConnectionError) {
      await _applyWebViewSettings();
    }
  }

  Future<void> _setFontSize(String sizeKey) async {
    setState(() => _fontSizePref = sizeKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefFontSizeKey, sizeKey);
    if (!hasConnectionError) {
      await _applyWebViewSettings();
    }
  }

  Future<void> _setZoomEnabled(bool enabled) async {
    setState(() => _zoomEnabledPref = enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefZoomEnabledKey, enabled);
    if (!hasConnectionError) {
      await _applyWebViewSettings();
    }
  }

  Future<void> _confirmAndResetSettings(BuildContext sheetContext) async {
    final bool? confirmed = await showDialog<bool>(
      context: sheetContext,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: const [
              Icon(Icons.restore, color: Color(0xFF003366)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Reset Settings?',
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
            'Restore Theme Mode to System Default, Portal Font Size to Normal (100%), and Portal Zoom to Enabled?\n\nYour marks, student records, reports, and school data will not be changed.',
            style: TextStyle(fontSize: 14, height: 1.35),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: const Color(0xFF003366)),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF003366),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('RESET'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      setState(() {
        _themeModePref = 'system';
        _fontSizePref = 'normal';
        _zoomEnabledPref = true;
      });
      _syncFlutterThemeMode('system');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefThemeModeKey, 'system');
      await prefs.setString(_prefFontSizeKey, 'normal');
      await prefs.setBool(_prefZoomEnabledKey, true);
      if (!hasConnectionError) {
        await _applyWebViewSettings();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings reset to default.'),
            backgroundColor: Color(0xFF003366),
          ),
        );
      }
    }
  }

  void _openSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final bool isDark = Theme.of(context).brightness == Brightness.dark;
            final Color cardColor =
                isDark ? const Color(0xFF1C232B) : const Color(0xFFF3F6FA);

            return SafeArea(
              child: DraggableScrollableSheet(
                initialChildSize: 0.82,
                minChildSize: 0.5,
                maxChildSize: 0.94,
                expand: false,
                builder: (context, scrollController) {
                  return Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        decoration: const BoxDecoration(
                          color: Color(0xFF003366),
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.settings, color: Colors.white),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Settings',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () => Navigator.of(sheetContext).pop(),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (!_prefsLoaded)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: LinearProgressIndicator(color: Color(0xFF003366)),
                              ),

                            // A. Theme Mode
                            _buildSettingsHeading('A. Theme Mode'),
                            Container(
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  RadioListTile<String>(
                                    title: const Text('System Default'),
                                    subtitle: const Text('Follows Android light/dark mode live'),
                                    activeColor: const Color(0xFF003366),
                                    value: 'system',
                                    groupValue: _themeModePref,
                                    onChanged: (val) async {
                                      if (val == null) return;
                                      setModalState(() {});
                                      await _setThemeMode(val);
                                    },
                                  ),
                                  RadioListTile<String>(
                                    title: const Text('Light Mode'),
                                    subtitle: const Text('Overrides system with light appearance'),
                                    activeColor: const Color(0xFF003366),
                                    value: 'light',
                                    groupValue: _themeModePref,
                                    onChanged: (val) async {
                                      if (val == null) return;
                                      setModalState(() {});
                                      await _setThemeMode(val);
                                    },
                                  ),
                                  RadioListTile<String>(
                                    title: const Text('Dark Mode'),
                                    subtitle: const Text('Overrides system with dark appearance'),
                                    activeColor: const Color(0xFF003366),
                                    value: 'dark',
                                    groupValue: _themeModePref,
                                    onChanged: (val) async {
                                      if (val == null) return;
                                      setModalState(() {});
                                      await _setThemeMode(val);
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // B. Portal Font Size
                            _buildSettingsHeading('B. Portal Font Size'),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: DropdownButtonFormField<String>(
                                value: _fontSizePref,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  prefixIcon: Icon(Icons.format_size, color: Color(0xFF003366)),
                                  labelText: 'Font Scale',
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'small', child: Text('Small (85%)')),
                                  DropdownMenuItem(value: 'normal', child: Text('Normal (100%)')),
                                  DropdownMenuItem(value: 'large', child: Text('Large (115%)')),
                                  DropdownMenuItem(value: 'extra_large', child: Text('Extra Large (130%)')),
                                ],
                                onChanged: (val) async {
                                  if (val == null) return;
                                  setModalState(() {});
                                  await _setFontSize(val);
                                },
                              ),
                            ),
                            const SizedBox(height: 18),

                            // C. Portal Zoom
                            _buildSettingsHeading('C. Portal Zoom'),
                            Container(
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: SwitchListTile(
                                secondary: const Icon(Icons.zoom_in, color: Color(0xFF003366)),
                                title: const Text('Enable Portal Zoom'),
                                subtitle: Text(
                                  _zoomEnabledPref ? 'Zoom enabled' : 'Zoom disabled',
                                ),
                                activeColor: const Color(0xFF003366),
                                value: _zoomEnabledPref,
                                onChanged: (val) async {
                                  setModalState(() {});
                                  await _setZoomEnabled(val);
                                },
                              ),
                            ),
                            const SizedBox(height: 18),

                            // D. Reset Settings
                            _buildSettingsHeading('D. Reset Settings'),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Current: ${_themeModeLabel(_themeModePref)} • ${_fontSizeLabel(_fontSizePref)} • Zoom ${_zoomEnabledPref ? "Enabled" : "Disabled"}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF003366),
                                        side: const BorderSide(color: Color(0xFF003366)),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(Icons.restart_alt),
                                      label: const Text(
                                        'Reset Settings',
                                        style: TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      onPressed: () async {
                                        await _confirmAndResetSettings(sheetContext);
                                        setModalState(() {});
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // E. About
                            _buildSettingsHeading('E. About'),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF003366).withOpacity(0.25),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'LUGOP Primary RMS',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF003366),
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Version $_appVersion',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Primary school portal companion for mark entry and report management.',
                                    style: TextStyle(fontSize: 13, height: 1.35),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSettingsHeading(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Color(0xFF003366),
        ),
      ),
    );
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? const Color(0xFF101418) : Colors.white;
    final Color bodyTextColor = isDark ? const Color(0xFFE8EAED) : Colors.black87;
    final Color hintTextColor = isDark ? const Color(0xFF9AA0A6) : Colors.grey;

    return Container(
      color: bgColor,
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF003366).withOpacity(isDark ? 0.28 : 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.wifi_off,
              size: 56,
              color: isDark ? const Color(0xFF8AB4F8) : const Color(0xFF003366),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Unable to Connect',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFF8AB4F8) : const Color(0xFF003366),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "We couldn't load the school portal. Please check your internet connection and try again.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: bodyTextColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Please ensure your mobile data or Wi-Fi is switched on and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: hintTextColor,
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
                if (value == 'settings') {
                  _openSettingsSheet();
                } else if (value == 'whatsapp') {
                  _launchExternalUrl(whatsappUrl);
                } else if (value == 'facebook') {
                  _launchExternalUrl(facebookUrl);
                } else if (value == 'suggestions') {
                  _showFeedbackDialog();
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.settings, color: Color(0xFF003366)),
                      SizedBox(width: 8),
                      Text('Settings'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF101418)
                    : Colors.white,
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