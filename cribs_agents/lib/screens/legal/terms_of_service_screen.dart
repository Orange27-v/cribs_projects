import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/legal_document_service.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class TermsOfServiceScreen extends StatefulWidget {
  const TermsOfServiceScreen({super.key});

  @override
  State<TermsOfServiceScreen> createState() => _TermsOfServiceScreenState();
}

class _TermsOfServiceScreenState extends State<TermsOfServiceScreen> {
  late Future<String> _termsOfServiceContent;
  final LegalDocumentService _legalDocumentService = LegalDocumentService();

  @override
  void initState() {
    super.initState();
    _termsOfServiceContent =
        _legalDocumentService.getLegalDocument('terms_of_service');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const PrimaryAppBar(
        title: Text('Terms of Service'),
        elevation: 0.3,
      ),
      body: FutureBuilder<String>(
        future: _termsOfServiceContent,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CustomLoadingIndicator(color: AppColors.primary),
            );
          }

          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          if (snapshot.data == null || snapshot.data!.trim().isEmpty) {
            return _buildEmptyState();
          }

          return _buildContent(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return NetworkErrorWidget(
      errorMessage: getErrorMessage(error),
      onRefresh: () {
        setState(() {
          _termsOfServiceContent =
              _legalDocumentService.getLegalDocument('terms_of_service');
        });
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              FeatherIcons.fileText,
              size: 56,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 16),
            Text(
              'No Content Available',
              style: AppTextStyles.h3.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Please ensure the backend server is running and serving the legal documents correctly.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(String data) {
    if (data.isEmpty) {
      return _buildEmptyState();
    }
    return Scrollbar(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Markdown(
              data: data,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),
              styleSheet: MarkdownStyleSheet(
                p: AppTextStyles.bodyMedium.copyWith(
                  fontSize: 15,
                  height: 1.55,
                  color: AppColors.textPrimary,
                ),
                h1: AppTextStyles.h1.copyWith(
                  fontSize: 24,
                  height: 1.8,
                  color: AppColors.primary,
                ),
                h2: AppTextStyles.h2.copyWith(
                  fontSize: 20,
                  height: 1.8,
                  color: AppColors.textPrimary,
                ),
                h3: AppTextStyles.h3.copyWith(
                  fontSize: 18,
                  height: 1.6,
                  color: AppColors.textPrimary,
                ),
                listBullet: AppTextStyles.bodyMedium.copyWith(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
