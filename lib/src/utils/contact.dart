
// ── Contact Us Footer ────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactUsFooter extends StatefulWidget {
  const ContactUsFooter();

  @override
  State<ContactUsFooter> createState() => ContactUsFooterState();
}

class ContactUsFooterState extends State<ContactUsFooter> {
  Map<String, dynamic> _supportConfig = {};
  bool _isLoading = true;
  String _appVersion = 'v1.0.0';

  @override
  void initState() {
    super.initState();
    _fetchConfig();
  }

  Future<void> _fetchConfig() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _appVersion = 'v${packageInfo.version} (${packageInfo.buildNumber})';

      final doc = await FirebaseFirestore.instance
          .collection('system_settings')
          .doc('platform_support')
          .get();
      if (doc.exists && doc.data() != null) {
        setState(() {
          _supportConfig = doc.data()!;
        });
      }
    } catch (e) {
      debugPrint('Error fetching support config: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: LoadingWidget.small(
            color: AppColors.primary,
            size: 14.0,
          ),
        ),
      );
    }

    final facebook = _supportConfig['facebook'] as String?;
    final whatsapp = _supportConfig['whatsapp'] as String?;
    final email = _supportConfig['email'] as String?;
    final instagram = _supportConfig['instagram'] as String?;
    final tiktok = _supportConfig['tiktok'] as String?;
    final twitter = _supportConfig['twitter'] as String?;
    final version = _appVersion;

    final hasAnyLink = [facebook, whatsapp, email, instagram, tiktok, twitter]
        .any((link) => link != null && link.isNotEmpty);

    return Column(
      children: [
        if (hasAnyLink) ...[
          Text(
            'Contact Support',
            style: AppTextStyles.subtitleRegular.copyWith(color: AppColors.textMuted, letterSpacing: 0.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              if (facebook?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.facebook,
                  color: const Color(0xFF1877F2),
                  onTap: () => launchUrl(Uri.parse(facebook!)),
                ),
              if (instagram?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.instagram,
                  color: const Color(0xFFE4405F),
                  onTap: () => launchUrl(Uri.parse(instagram!)),
                ),
              if (twitter?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.xTwitter,
                  color: const Color(0xFF1DA1F2),
                  onTap: () => launchUrl(Uri.parse(twitter!)),
                ),
              if (tiktok?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.tiktok,
                  color: Colors.black,
                  onTap: () => launchUrl(Uri.parse(tiktok!)),
                ),
              if (whatsapp?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: FontAwesomeIcons.whatsapp,
                  color: const Color(0xFF25D366),
                  onTap: () {
                    String cleanNumber =
                        whatsapp!.replaceAll(RegExp(r'[^\d+]'), '');
                    if (cleanNumber.startsWith('+')) {
                      cleanNumber = cleanNumber.substring(1);
                    } else if (cleanNumber.startsWith('0') &&
                        cleanNumber.length == 11) {
                      cleanNumber = '234${cleanNumber.substring(1)}';
                    }
                    launchUrl(Uri.parse('https://wa.me/$cleanNumber'));
                  },
                ),
              if (email?.isNotEmpty ?? false)
                _SocialIcon(
                  icon: Icons.email_rounded,
                  color: const Color(0xFFEA4335),
                  onTap: () => launchUrl(Uri.parse('mailto:$email')),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        Text(
          version,
          style: AppTextStyles.subtitleRegular.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final dynamic icon;
  final Color color;
  final VoidCallback onTap;

  const _SocialIcon(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: icon is IconData
            ? Icon(icon as IconData, color: color, size: 20)
            : FaIcon(icon, color: color, size: 20),
      ),
    );
  }
}

class ContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final IconData actionIcon;
  final VoidCallback onTap;

  const ContactCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.actionIcon,
    required this.onTap,
    super.key
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Copied "$value" to clipboard'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.teal, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.subtitleRegular,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: AppTextStyles.titleRegular,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Icon(actionIcon, color: AppColors.teal, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
