import 'dart:async';
import 'dart:convert';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/auth/login_screen.dart';
import 'package:cribs_arena/screens/legal/privacy_policy_screen.dart';
import 'package:cribs_arena/screens/legal/terms_of_service_screen.dart';
import 'package:cribs_arena/screens/main_layout.dart';
import 'package:cribs_arena/services/legal_service.dart';
import 'package:cribs_arena/services/nigerian_states_service.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Post-Google-Sign-In completion page collecting manual Phone, Address/Area,
/// and explicit Terms & Privacy Policy consent in one fast step before MainLayout.
class CompleteProfileTermsScreen extends StatefulWidget {
  final UserAuthService? authService;
  final LegalService? legalService;
  final VoidCallback? onCompleted;
  final String? initialEmail;
  final String? initialName;

  const CompleteProfileTermsScreen({
    super.key,
    this.authService,
    this.legalService,
    this.onCompleted,
    this.initialEmail,
    this.initialName,
  });

  @override
  State<CompleteProfileTermsScreen> createState() =>
      _CompleteProfileTermsScreenState();
}

class _CompleteProfileTermsScreenState
    extends State<CompleteProfileTermsScreen> {
  static const String _cachedUserKey = 'cached_user_profile';

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();

  late final UserAuthService _authService;
  late final LegalService _legalService;

  String? _selectedStateArea;
  String _termsVersion = '1.0';
  bool _agreedToTerms = false;
  bool _isSaving = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? UserAuthService();
    _legalService = widget.legalService ?? LegalService();
    _prefillFromProvider();
    _loadTermsVersion();
  }

  void _prefillFromProvider() {
    final user = Provider.of<UserProvider>(context, listen: false).user;
    if (user == null) return;
    final phone = (user['phone'] ?? '').toString().trim();
    if (phone.isNotEmpty) {
      final stripped = phone.replaceFirst('+234', '').replaceFirst(RegExp(r'^0+'), '');
      _phoneController.text = stripped;
    }
    final area = (user['area'] ?? '').toString().trim();
    if (area.isNotEmpty) {
      _selectedStateArea = area;
      _areaController.text = area;
    }
  }

  Future<void> _loadTermsVersion() async {
    try {
      final response =
          await _legalService.fetchLegalDocument('terms_of_service');
      final version = response['data']?['version']?.toString().trim();
      if (mounted && version != null && version.isNotEmpty) {
        setState(() => _termsVersion = version);
      }
    } catch (_) {
      // Retain default '1.0' fallback so temporary offline reads never block onboarding.
    }
  }

  Future<(double?, double?)> _readCachedCoordinatesIfPermitted() async {
    try {
      final perm = await Geolocator.checkPermission()
          .timeout(const Duration(milliseconds: 250));
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getLastKnownPosition()
            .timeout(const Duration(milliseconds: 250));
        if (pos != null) return (pos.latitude, pos.longitude);
      }
    } catch (_) {}
    return (null, null);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _streetController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _handleComplete() async {
    if (_isSaving) return;
    setState(() => _submitError = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      SnackbarHelper.showError(
        context,
        'Please complete your phone number and area.',
        position: FlashPosition.bottom,
      );
      return;
    }

    if (_selectedStateArea == null || _selectedStateArea!.trim().isEmpty) {
      SnackbarHelper.showError(
        context,
        'Please select your city/state.',
        position: FlashPosition.bottom,
      );
      return;
    }

    if (!_agreedToTerms) {
      setState(() {
        _submitError =
            'Please agree to the Terms of Service & Privacy Policy to continue.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      final street = _streetController.text.trim();
      final combinedArea = street.isNotEmpty
          ? '$street, ${_selectedStateArea!.trim()}'
          : _selectedStateArea!.trim();
      final coords = await _readCachedCoordinatesIfPermitted();

      final result = await _authService.completeOnboarding(
        phone: '+234${_phoneController.text.trim()}',
        area: combinedArea,
        latitude: coords.$1,
        longitude: coords.$2,
        termsVersion: _termsVersion,
      );

      if (!mounted) return;

      final rawUser = result['user'];
      if (rawUser is Map<String, dynamic>) {
        final cleanUser = Map<String, dynamic>.from(rawUser)
          ..['needs_onboarding'] = false;
        Provider.of<UserProvider>(context, listen: false).setUser(cleanUser);
        unawaited(
          SharedPreferences.getInstance().then((prefs) async {
            await prefs.setBool('onboarded_user', true);
            await prefs.setString(_cachedUserKey, jsonEncode(cleanUser));
          }).catchError((_) {}),
        );
      }

      if (widget.onCompleted != null) {
        widget.onCompleted!();
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainLayout()),
          (_) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '').trim();
      setState(() => _submitError = msg);
      SnackbarHelper.showError(context, msg, position: FlashPosition.bottom);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<String?> _showAreaSelectionBottomSheet(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.35,
        expand: false,
        builder: (context, scrollController) => _AreaSelectionSheetContent(
          scrollController: scrollController,
          initialSelected: _selectedStateArea,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDimens.horizontalPadding(context);
    final user = Provider.of<UserProvider>(context).user;
    final displayName = (widget.initialName ??
            user?['full_name']?.toString() ??
            '${user?['first_name'] ?? ''} ${user?['last_name'] ?? ''}')
        .trim();
    final email = (widget.initialEmail ?? user?['email']?.toString() ?? '').trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontalPad, 16, horizontalPad, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTopBar(
                  buttonText: 'Switch Account',
                  onButtonPressed: () async {
                    if (_isSaving) return;
                    await _authService.logout();
                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  },
                ),
                const SizedBox(height: 16),
                ContentCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        displayName.isNotEmpty
                            ? 'Finish Setup, ${displayName.split(' ').first}'
                            : 'Finish Account Setup',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.h1,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add your phone number, area/address, and accept our terms to start exploring.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(height: 1.45),
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successLight,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusPill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                FeatherIcons.checkCircle,
                                size: 14,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(AppDimens.radius),
                              ),
                              border: Border.all(
                                color: AppColors.border,
                                width: AppDimens.borderWidth,
                              ),
                            ),
                            child: Text(
                              '+234',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextFormField(
                              controller: _phoneController,
                              enabled: !_isSaving,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              style: AppTextStyles.bodyLarge,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number',
                                hintText: '8012345678',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.horizontal(
                                    right: Radius.circular(AppDimens.radius),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.horizontal(
                                    right: Radius.circular(AppDimens.radius),
                                  ),
                                  borderSide: BorderSide(
                                    color: AppColors.border,
                                    width: AppDimens.borderWidth,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.horizontal(
                                    right: Radius.circular(AppDimens.radius),
                                  ),
                                  borderSide: BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              onChanged: (value) {
                                if (value.startsWith('0')) {
                                  final trimmed = value.substring(1);
                                  _phoneController.value = TextEditingValue(
                                    text: trimmed,
                                    selection: TextSelection.collapsed(
                                      offset: trimmed.length,
                                    ),
                                  );
                                }
                              },
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Phone number is required';
                                }
                                if (v.trim().length != 10) {
                                  return 'Enter 10 digits without leading 0';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _streetController,
                        labelText: 'Street / Area Address',
                        hintText: 'e.g. Admiralty Way, Lekki Phase 1',
                        prefixIcon: FeatherIcons.navigation,
                        enabled: !_isSaving,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please enter your area or street address'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _areaController,
                        labelText: 'State / City',
                        hintText: 'Select your state',
                        readOnly: true,
                        enabled: !_isSaving,
                        prefixIcon: FeatherIcons.mapPin,
                        suffixIcon:
                            const Icon(FeatherIcons.chevronDown, size: 18),
                        filled: _selectedStateArea != null,
                        fillColor: _selectedStateArea != null
                            ? AppColors.primaryLight.withValues(alpha: 0.45)
                            : null,
                        onTap: _isSaving
                            ? null
                            : () async {
                                final area =
                                    await _showAreaSelectionBottomSheet(
                                        context);
                                if (area != null && mounted) {
                                  setState(() {
                                    _selectedStateArea = area;
                                    _areaController.text = area;
                                  });
                                }
                              },
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please select your state'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _isSaving
                            ? null
                            : () => setState(
                                () => _agreedToTerms = !_agreedToTerms),
                        borderRadius: BorderRadius.circular(AppDimens.radius),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _agreedToTerms
                                ? AppColors.primaryLight.withValues(alpha: 0.45)
                                : AppColors.surfaceSubtle,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius),
                            border: Border.all(
                              color: _agreedToTerms
                                  ? AppColors.primary.withValues(alpha: 0.4)
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: Checkbox(
                                  value: _agreedToTerms,
                                  activeColor: AppColors.primary,
                                  onChanged: _isSaving
                                      ? null
                                      : (val) => setState(
                                          () => _agreedToTerms = val ?? false),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    text: 'I have read and agree to the ',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                      height: 1.4,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Terms of Service',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      const TermsOfServiceScreen(),
                                                ),
                                              ),
                                      ),
                                      const TextSpan(text: ' and '),
                                      TextSpan(
                                        text: 'Privacy Policy',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      const PrivacyPolicyScreen(),
                                                ),
                                              ),
                                      ),
                                      const TextSpan(text: '.'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_submitError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.dangerLight,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius),
                          ),
                          child: Text(
                            _submitError!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      PrimaryButton(
                        text: _isSaving ? 'Saving...' : 'Agree & Continue',
                        isLoading: _isSaving,
                        onPressed: _isSaving ? null : _handleComplete,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AreaSelectionSheetContent extends StatefulWidget {
  final ScrollController scrollController;
  final String? initialSelected;

  const _AreaSelectionSheetContent({
    required this.scrollController,
    this.initialSelected,
  });

  @override
  State<_AreaSelectionSheetContent> createState() =>
      _AreaSelectionSheetContentState();
}

class _AreaSelectionSheetContentState
    extends State<_AreaSelectionSheetContent> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, String>> _filteredStates = [];
  String? _currentSelectedArea;

  @override
  void initState() {
    super.initState();
    _currentSelectedArea = widget.initialSelected;
    _filteredStates = NigerianStatesService.searchStates('');
    _searchController.addListener(() {
      setState(() {
        _filteredStates =
            NigerianStatesService.searchStates(_searchController.text);
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.horizontalPadding(context),
        12,
        AppDimens.horizontalPadding(context),
        MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderMedium,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Text('Select State / City', style: AppTextStyles.h2),
          const SizedBox(height: 4),
          Text(
            'Choose the state you want to explore first.',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _searchController,
            hintText: 'Search e.g. Lagos, Abuja, Rivers...',
            prefixIcon: FeatherIcons.search,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              controller: widget.scrollController,
              itemCount: _filteredStates.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 0.5, thickness: 0.5),
              itemBuilder: (context, index) {
                final state = _filteredStates[index];
                final title = state['title']!;
                final selected = _currentSelectedArea == title;
                return ListTile(
                  dense: true,
                  leading: Icon(
                    FeatherIcons.mapPin,
                    size: 16,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                  title: Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    state['subtitle'] ?? '',
                    style: AppTextStyles.caption,
                  ),
                  trailing: selected
                      ? const Icon(
                          FeatherIcons.checkCircle,
                          size: 18,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () => Navigator.pop(context, title),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
