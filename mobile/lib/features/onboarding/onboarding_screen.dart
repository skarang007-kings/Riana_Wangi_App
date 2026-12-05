import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_strings.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_image.dart';
import '../../state/app_state.dart';
import '../auth/auth_screen.dart';
import '../shell/main_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _skipToHome() async {
    await context.read<AppState>().continueAsGuest();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
    );
  }

  void _openAuth({required bool isRegister}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(initialRegisterMode: isRegister),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final isTablet = Responsive.isTablet(context);

    final slides = [
      _OnboardingSlideData(
        titlePrefix: s.onboardingWelcomePrefix,
        titleHighlight: s.brandName,
        subtitle: s.onboardingSubtitle1,
        imageAsset: 'assets/images/onboarding_hero.jpg',
      ),
      _OnboardingSlideData(
        titlePrefix: '',
        titleHighlight: s.onboardingTitle2,
        subtitle: s.onboardingSubtitle2,
        imageAsset: 'assets/images/gift_set.jpg',
      ),
      _OnboardingSlideData(
        titlePrefix: '',
        titleHighlight: s.onboardingTitle3,
        subtitle: s.onboardingSubtitle3,
        imageAsset: 'assets/images/essential_oil.jpg',
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: Language toggle + Skip
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space8,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _LanguageSwitchPill(
                    current: state.language,
                    onChanged: state.setLanguage,
                  ),
                  TextButton(
                    onPressed: _skipToHome,
                    child: Text(
                      s.skip,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content body (responsive phone vs tablet split)
            Expanded(
              child: isTablet
                  ? _buildTabletBody(slides, s)
                  : _buildPhoneBody(slides, s),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneBody(List<_OnboardingSlideData> slides, AppStrings s) {
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            onPageChanged: (idx) => setState(() => _currentPage = idx),
            itemBuilder: (context, idx) {
              final slide = slides[idx];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    _SlideHeading(slide: slide),
                    const SizedBox(height: 10),
                    Text(
                      slide.subtitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.secondaryText,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: AppImage(
                            source: slide.imageAsset,
                            fit: BoxFit.contain,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusLg),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        _PageDots(count: slides.length, current: _currentPage),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: _AuthCtaStack(
            s: s,
            onCreateAccount: () => _openAuth(isRegister: true),
            onSignIn: () => _openAuth(isRegister: false),
          ),
        ),
      ],
    );
  }

  Widget _buildTabletBody(List<_OnboardingSlideData> slides, AppStrings s) {
    final slide = slides[_currentPage];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemBuilder: (_, idx) => Center(
                    child: AppImage(
                      source: slides[idx].imageAsset,
                      fit: BoxFit.contain,
                      borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SlideHeading(slide: slide, alignLeft: true),
                    const SizedBox(height: 14),
                    Text(
                      slide.subtitle,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.secondaryText,
                          ),
                    ),
                    const SizedBox(height: 24),
                    _PageDots(count: slides.length, current: _currentPage),
                    const SizedBox(height: 28),
                    _AuthCtaStack(
                      s: s,
                      onCreateAccount: () => _openAuth(isRegister: true),
                      onSignIn: () => _openAuth(isRegister: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  final String titlePrefix;
  final String titleHighlight;
  final String subtitle;
  final String imageAsset;

  const _OnboardingSlideData({
    required this.titlePrefix,
    required this.titleHighlight,
    required this.subtitle,
    required this.imageAsset,
  });
}

class _SlideHeading extends StatelessWidget {
  final _OnboardingSlideData slide;
  final bool alignLeft;

  const _SlideHeading({required this.slide, this.alignLeft = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        if (slide.titlePrefix.isNotEmpty)
          Text(
            slide.titlePrefix,
            textAlign: alignLeft ? TextAlign.left : TextAlign.center,
            style: Theme.of(context).textTheme.displayLarge,
          ),
        Text(
          slide.titleHighlight,
          textAlign: alignLeft ? TextAlign.left : TextAlign.center,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}

class _PageDots extends StatelessWidget {
  final int count;
  final int current;

  const _PageDots({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final active = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 22 : 7,
          height: 7,
          decoration: BoxDecoration(
            color: active ? AppColors.primaryGreen : AppColors.border,
            borderRadius: BorderRadius.circular(99),
          ),
        );
      }),
    );
  }
}

class _AuthCtaStack extends StatelessWidget {
  final AppStrings s;
  final VoidCallback onCreateAccount;
  final VoidCallback onSignIn;

  const _AuthCtaStack({
    required this.s,
    required this.onCreateAccount,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ElevatedButton(
          onPressed: onCreateAccount,
          child: Text(s.createAccount),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: onSignIn,
          child: Text(s.signIn),
        ),
      ],
    );
  }
}

class _LanguageSwitchPill extends StatelessWidget {
  final AppLanguage current;
  final ValueChanged<AppLanguage> onChanged;

  const _LanguageSwitchPill({
    required this.current,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pillItem('ID', current == AppLanguage.id, () => onChanged(AppLanguage.id)),
          _pillItem('EN', current == AppLanguage.en, () => onChanged(AppLanguage.en)),
        ],
      ),
    );
  }

  Widget _pillItem(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.secondaryText,
          ),
        ),
      ),
    );
  }
}
