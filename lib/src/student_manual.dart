import 'package:material_ui/material_ui.dart';

import 'style.dart';

class StudentManualPage extends StatelessWidget {
  const StudentManualPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: background,
    appBar: AppBar(
      title: const Text('Student Manual'),
      backgroundColor: const Color(0xFF080E1B),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            PortalCard(
              padding: 22,
              glow: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.menu_book_outlined, color: blue, size: 32),
                  const SizedBox(height: 12),
                  const Text(
                    'CVU Student App Guide',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Use this guide to navigate the Character & Values Portal, review your records, and submit community service information.',
                    style: TextStyle(color: muted, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'This guide explains app features. For official university rules or conduct policies, refer to current university publications or contact the appropriate campus office.',
                    style: TextStyle(fontSize: 11, color: muted, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _ManualSection(
              icon: Icons.login_outlined,
              title: '1. Sign in and protect your account',
              paragraphs: [
                'Sign in with the email address or username and password registered to your account. Complete the verification step if the app requests one.',
                'Use the navigation menu to move between Dashboard, Violations, Community Service, Duty Journal, Profile, and Settings. Log out from the menu when using a shared device.',
              ],
            ),
            const _ManualSection(
              icon: Icons.dashboard_outlined,
              title: '2. Dashboard',
              paragraphs: [
                'The Dashboard summarizes your profile and available conduct or service information. Use its shortcuts to open related pages. If information is missing, check your connection and retry the relevant page.',
              ],
            ),
            const _ManualSection(
              icon: Icons.fact_check_outlined,
              title: '3. Violations',
              paragraphs: [
                'Review the records assigned to your account, including status, offense details, assigned service, approved service, and any available feedback.',
                'If a record or status appears incorrect, contact the CVU office for clarification. The app displays information returned for your account.',
              ],
            ),
            const _ManualSection(
              icon: Icons.volunteer_activism_outlined,
              title: '4. Community Service and attendance',
              paragraphs: [
                'Review your assigned service details before recording attendance. Confirm your Student ID when prompted; attendance capture is unavailable until the ID is confirmed.',
                'When you are ready to record time-in or time-out, follow the on-screen capture steps. The app may request camera and location access and submits attendance evidence for review.',
                'Check the result message after submitting. Approved hours are updated from the official service record; hours written in the Duty Journal do not themselves count as approved attendance.',
              ],
            ),
            const _ManualSection(
              icon: Icons.assignment_outlined,
              title: '5. Duty Journal',
              paragraphs: [
                'Open the available journal module and describe the tasks completed, the hours you are reporting, and your reflection. Submit the entry for supervisor verification.',
                'The current form accepts a reported duration greater than zero and up to eight hours. A submitted journal is not the same as approved attendance hours.',
              ],
            ),
            const _ManualSection(
              icon: Icons.account_circle_outlined,
              title: '6. Profile and photo',
              paragraphs: [
                'Review your personal and academic information in Profile. Use Edit Information for fields the app allows you to change; academic information is displayed as read-only.',
                'To change your profile photo, select a JPG, PNG, or WebP image no larger than 2 MB, preview it, and confirm the upload. If the photo is unavailable, the app shows your initials.',
              ],
            ),
            const _ManualSection(
              icon: Icons.settings_outlined,
              title: '7. Settings and security',
              paragraphs: [
                'Use Settings to manage in-app alerts, email alerts, and two-step verification. You can also change your password from the account security section.',
                'Keep your password private. If a security setting or password update fails, check your connection and retry; contact the campus support office if the problem continues.',
              ],
            ),
            const _ManualSection(
              icon: Icons.help_outline,
              title: '8. If something does not load',
              paragraphs: [
                'Check that your device is connected to the internet, then use Retry where it is available or reopen the page. Sign in again if your session has expired.',
                'For attendance, allow the requested camera and location permissions. If account data still looks wrong or a submission remains unresolved, contact the CVU office and include the page name and any error message.',
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ManualSection extends StatelessWidget {
  const _ManualSection({
    required this.icon,
    required this.title,
    required this.paragraphs,
  });

  final IconData icon;
  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: PortalCard(
      padding: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: blue, size: 21),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < paragraphs.length; i++) ...[
            Text(
              paragraphs[i],
              style: const TextStyle(color: muted, height: 1.5),
            ),
            if (i < paragraphs.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    ),
  );
}
