import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/terms/controller/terms_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class TermsOfServiceScreen extends ConsumerStatefulWidget {
  final bool isReadOnly;
  final VoidCallback? onAccepted;

  const TermsOfServiceScreen({
    super.key,
    this.isReadOnly = false,
    this.onAccepted,
  });

  @override
  ConsumerState<TermsOfServiceScreen> createState() =>
      _TermsOfServiceScreenState();
}

class _TermsOfServiceScreenState extends ConsumerState<TermsOfServiceScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _privacySectionKey = GlobalKey();
  bool _agreedToTerms = false;
  int _selectedSegment = 0; // 0 = Terms of Service, 1 = Privacy Policy

  void _scrollToPrivacyPolicy() {
    setState(() {
      _selectedSegment = 1;
    });
    final context = _privacySectionKey.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _scrollToTop() {
    setState(() {
      _selectedSegment = 0;
    });
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _shareTerms(BuildContext context) {
    Clipboard.setData(
      const ClipboardData(
        text: 'FILTER TERMS OF SERVICE & PRIVACY POLICY\nLast updated: 11 August 2026\n\nFull terms available at www.filter.com.ng',
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('FILTER Terms & Privacy reference copied to clipboard!'),
        backgroundColor: Color(0xFF059669),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(termsControllerProvider);
    final user = ref.watch(userProvider).user.value;

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      // Only show the full CustomAppBar when accessed from Settings
      // (isReadOnly). During the welcome flow the user isn't in the
      // app yet — no back button, no app bar chrome.
      appBar: widget.isReadOnly
          ? CustomAppBar(
              title: 'TERMS & PRIVACY',
              subtitle: 'FILTER Legal Agreements',
              onBackPressed: () => Navigator.pop(context),
              action: [
                IconButton(
                  icon: const Icon(Icons.share_outlined, color: Colors.white),
                  onPressed: () => _shareTerms(context),
                  tooltip: 'Share Terms',
                ),
              ],
            )
          : null,
      body: SafeArea(
        top: !widget.isReadOnly, // manage safe area ourselves in welcome flow
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // ── Inline header for welcome flow ───────────────────────
                if (!widget.isReadOnly) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Text(
                          'TERMS & PRIVACY',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5.rf,
                            color: AppColors.textPrimary,
                            letterSpacing: 2.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Please review before you continue',
                          style: TextStyle(
                            fontSize: 8.5.rf,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ] else
                  const SizedBox(height: 8),

            _buildTabRow(),

            // ── Scrollable Document Body ─────────────────────────────────
            // A single full-bleed sheet, not a floating card — this is a
            // document to read, so it gets the whole width and a clear
            // edge (rounded top + hairline border) rather than margins.
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 24, 12, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FILTER TERMS OF SERVICE',
                          style: AppTextStyles.onboardingTitle.copyWith(
                            fontSize: 18.rf,
                            color: AppColors.navy,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Last updated: 11 August 2026',
                          style: AppTextStyles.estateInfoCardText.copyWith(
                            fontSize: 12.rf,
                            color: AppColors.greyText,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        Divider(height: 24, color: AppColors.border),

                        _buildSectionHeader('Overview'),
                        _buildParagraph(
                            'These Terms of Service (the "Terms") are a legal agreement between TOYUQ Concept Engineering LTD ("we", "us", "our", "FILTER", or the "Company") and the users ("you", "your", or "Users") of the FILTER platform (the "Platform"). You and FILTER are individually a "Party" and together the "Parties".'),
                        _buildParagraph(
                            'These Terms govern your access to and use of FILTER, including our mobile application, gate-side hardware and terminals, web dashboard, and any related services (collectively, the "Services") used to manage visitor access, gate operations, and emergency alerts within a residential estate.'),
                        _buildParagraph(
                            'By creating a FILTER profile, scanning a FILTER QR code, being registered as a visitor, resident, or gate officer on the Platform, or otherwise using the Services, you agree to be bound by these Terms. If you do not accept these Terms, you must not use the Platform.'),

                        _buildSectionHeader('1. Consent'),
                        _buildParagraph(
                            'By clicking "Accept", registering an account, or using the Platform, you confirm that:'),
                        _buildBulletPoint(
                            'You have read, understood, and agree to these Terms and our Privacy Policy, available at www.filter.com.ng'),
                        _buildBulletPoint(
                            'You consent to FILTER collecting and processing information reasonably necessary to operate visitor management, gate access, live dashboards, and the panic alarm feature.'),
                        _buildBulletPoint(
                            'You consent to FILTER sharing information with your estate management, appointed gate security personnel, and, where relevant, emergency responders or partner security firms, strictly to the extent required to deliver the Services.'),
                        _buildBulletPoint(
                            'You agree to comply with the rules, by-laws, or resident handbook of the estate that has adopted FILTER, in addition to these Terms.'),
                        _buildParagraph(
                            'Where FILTER processes personal data on the instruction of an estate management company (acting as Data Controller), FILTER acts as a Data Processor. Questions about how a specific estate uses your data should be directed to that estate\'s management in the first instance.'),

                        _buildSectionHeader('2. Platform Services'),
                        _buildParagraph(
                            'FILTER provides the following core Services to residents, visitors, gate officers, and estate management:'),
                        _buildBulletPoint(
                            'Visitor pre-authorization and check-in, including QR-code and link-based passes.'),
                        _buildBulletPoint(
                            'Gate access logging and control at estate entry points.'),
                        _buildBulletPoint(
                            'A live dashboard for residents and estate management to view visitor activity and gate events.'),
                        _buildBulletPoint(
                            'The Panic Alarm feature: a dual-trigger emergency alert that can be raised via a physical device and/or the FILTER app, notifying designated responders.'),
                        _buildBulletPoint(
                            'Integration with third-party messaging providers (such as WhatsApp Business Platform, via our processor Termii or successor providers) for visitor notifications and pre-authorization.'),

                        _buildSectionHeader('3. Eligibility'),
                        _buildParagraph(
                            'To use the Platform as a resident, gate officer, or estate administrator, you must complete the registration process, be at least 18 years of age (or registered by a parent/guardian), provide accurate identity info, and comply with Nigerian law.'),

                        _buildSectionHeader('4. Account Registration'),
                        _buildParagraph(
                            'You must provide a valid phone number and accurate information. You are responsible for keeping your credentials confidential. FILTER staff will never ask for your password or PIN.'),

                        // Privacy Section Key Anchor
                        Container(key: _privacySectionKey),

                        _buildSectionHeader('5. Visitor & Resident Data'),
                        _buildParagraph(
                            'FILTER collects information necessary to operate gate access and visitor logging (names, phone numbers, vehicle registration, gate photos, timestamps, unit associations). This info is used to verify visitor identity, maintain auditable logs, power dashboards, and support panic alarm responses.'),
                        _buildParagraph(
                            'Gate-side devices may capture images or video for security purposes. FILTER does not sell visitor or resident personal data to third parties.'),

                        _buildSectionHeader('6. Identity Verification'),
                        _buildParagraph(
                            'You authorize FILTER directly or through third-party verification providers to take reasonable steps to verify identity for gate access control integrity.'),

                        _buildSectionHeader('7. Advertising, Banner Content & Click-Through Features'),
                        _buildParagraph(
                            '7.1 Ad Content may be supplied by FILTER or third-party advertisers. Display does not constitute endorsement.'),
                        _buildParagraph(
                            '7.2 FILTER is not liable for advertiser content or offers.'),
                        _buildParagraph(
                            '7.3 Limited technical data may be recorded for click attribution.'),
                        _buildParagraph(
                            '7.4 Ad Content will NOT be displayed on safety-critical screens (Panic Alarm, active emergency, access denial).'),
                        _buildParagraph(
                            '7.5 Deceptive, minor-targeted, or prohibited ad categories are strictly forbidden.'),
                        _buildParagraph(
                            '7.6 Practices conform to the Nigeria Data Protection Act 2023 (NDPA).'),
                        _buildParagraph(
                            '7.7 You may opt out of promotional messages at any time in settings.'),

                        _buildSectionHeader('8. Panic Alarm & Emergency Response — Disclaimer'),
                        _buildParagraph(
                            'The Panic Alarm notifies designated responders (gate security, security firms, nominated residents). It is a notification tool and does NOT replace direct contact with the Nigeria Police, fire, or ambulance services.'),

                        _buildSectionHeader('9. Third-Party Integrations & Messaging'),
                        _buildParagraph(
                            'Messaging delivery via third-party infrastructure (such as WhatsApp/SMS via Termii) is subject to underlying platform policies.'),

                        _buildSectionHeader('10. Fees & Payments'),
                        _buildParagraph(
                            'Applicable plan or hardware fees will be disclosed in advance and processed via licensed payment processors.'),

                        _buildSectionHeader('11. Acceptable Use'),
                        _buildParagraph(
                            'You must not misuse the platform, submit false visitor info, attempt to bypass gate access controls, or raise non-genuine panic alerts.'),

                        _buildSectionHeader('12. Your Obligations'),
                        _buildParagraph(
                            'Keep your device functional, account secure, and report suspected unauthorized use promptly.'),

                        _buildSectionHeader('13. Intellectual Property'),
                        _buildParagraph(
                            'The Platform, software, interface, and branding are owned by FILTER or its licensors.'),

                        _buildSectionHeader('14. Service Modifications, Suspension & Termination'),
                        _buildParagraph(
                            'FILTER may modify or restrict access for technical, safety, or legal reasons with advance notice where reasonably possible.'),

                        _buildSectionHeader('15. Limitation of Liability'),
                        _buildParagraph(
                            'To the fullest extent permitted by Nigerian law, FILTER\'s liability is limited as specified herein.'),

                        _buildSectionHeader('16. Indemnity'),
                        _buildParagraph(
                            'You agree to indemnify FILTER against claims arising from breach of terms or account misuse.'),

                        _buildSectionHeader('17. Data Protection (NDPA Compliance)'),
                        _buildParagraph(
                            'FILTER processes personal data in accordance with our Privacy Policy and the Nigeria Data Protection Act 2023.'),

                        _buildSectionHeader('18. Entire Agreement & Severance'),
                        _buildParagraph(
                            'These Terms constitute the entire agreement between you and FILTER.'),

                        _buildSectionHeader('19. Force Majeure'),
                        _buildParagraph(
                            'FILTER is not liable for delay caused by events beyond reasonable control.'),

                        _buildSectionHeader('20. Communications & Complaints'),
                        _buildParagraph(
                            'Contact us at info@filter.com.ng or +2349127069160 for complaints or grievances.'),

                        _buildSectionHeader('21. Changes to These Terms'),
                        _buildParagraph(
                            'FILTER may update terms from time to time with advance notice of material changes.'),

                        _buildSectionHeader('22. Governing Law'),
                        _buildParagraph(
                            'Governed by the laws of the Federal Republic of Nigeria, subject to exclusive jurisdiction of Nigerian courts.'),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Bottom Action Bar ───────────────────────────────────────
            // A sticky bar anchored to the sheet, separated by a hairline
            // border only — not a floating colored box.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: widget.isReadOnly
                    ? Row(
                        children: [
                          Icon(Icons.verified_rounded,
                              color: AppColors.primary, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              user?.acceptedTermsAt != null
                                  ? 'Accepted ${DateFormat('dd MMM yyyy, HH:mm').format(user!.acceptedTermsAt!)}'
                                  : 'Agreement accepted on record',
                              style: AppTextStyles.estateInfoCardText.copyWith(
                                fontSize: 12.5.rf,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setState(() {
                                _agreedToTerms = !_agreedToTerms;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Checkbox(
                                    value: _agreedToTerms,
                                    activeColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (val) {
                                      setState(() {
                                        _agreedToTerms = val ?? false;
                                      });
                                    },
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(
                                        'I have read, understood, and agree to the FILTER Terms of Service and Privacy Policy.',
                                        style: AppTextStyles.estateInfoCardText
                                            .copyWith(
                                          fontSize: 12.rf,
                                          color: AppColors.navy,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: (_agreedToTerms && !isLoading)
                                  ? () async {
                                      final controller = ref.read(
                                          termsControllerProvider.notifier);
                                      final success =
                                          await controller.acceptTerms();
                                      if (success) {
                                        widget.onAccepted?.call();
                                      } else if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Failed to record acceptance. Please check your network and try again.'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                disabledBackgroundColor: AppColors.greyStroke,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor: AlwaysStoppedAnimation<
                                            Color>(Colors.white),
                                      ),
                                    )
                                  : Text(
                                      'Accept & Continue',
                                      style: AppTextStyles.cardTitle.copyWith(
                                        fontSize: 16.rf,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _buildTab('Terms of Service', 0, _scrollToTop),
          ),
          Expanded(
            child: _buildTab('Privacy Policy', 1, _scrollToPrivacyPolicy),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, int index, VoidCallback onTap) {
    final isActive = _selectedSegment == index;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? AppColors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 13.rf,
            color: isActive ? AppColors.navy : AppColors.textSecondary,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(
        title,
        style: AppTextStyles.cardTitle.copyWith(
          fontSize: 15.rf,
          color: AppColors.navy,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTextStyles.estateInfoCardText.copyWith(
          fontSize: 13.rf,
          color: AppColors.textColor,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ',
              style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14.rf)),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.estateInfoCardText.copyWith(
                fontSize: 13.rf,
                color: AppColors.textColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
