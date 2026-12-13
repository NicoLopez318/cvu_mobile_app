import 'package:material_ui/material_ui.dart';

class StudentManualPage extends StatefulWidget {
  const StudentManualPage({super.key});

  @override
  State<StudentManualPage> createState() => _StudentManualPageState();
}

class _StudentManualPageState extends State<StudentManualPage> {
  static const _pageCount = 151;
  static const _assetPrefix =
      'assets/students_manual/1700560866752-275f1799-4597-4428-9fa6-78eb63411fbb_';
  static const _sections = <_ManualSectionAnchor>[
    _ManualSectionAnchor('1. The University: An Overview', 0),
    _ManualSectionAnchor('2. Admission and Retention', 11),
    _ManualSectionAnchor('3. Academic Rules and Regulations', 20),
    _ManualSectionAnchor('4. Students Rights and Privileges', 38),
    _ManualSectionAnchor('5. Student Services', 41),
    _ManualSectionAnchor('6. Student Publication', 53),
    _ManualSectionAnchor('7. Campus Organization', 55),
    _ManualSectionAnchor('8. Code of Discipline', 59),
    _ManualSectionAnchor('9. Learning Continuity Plan', 69),
    _ManualSectionAnchor('10. Appendices', 90),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  _ManualSectionAnchor get _currentSection =>
      _sections.lastWhere((section) => section.pageIndex <= _currentPage);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (page < 0 || page >= _pageCount) return;
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 420;
    return Scaffold(
      backgroundColor: const Color(0xFF101719),
      appBar: AppBar(
        toolbarHeight: 50,
        leadingWidth: 42,
        leading: IconButton(
          tooltip: 'Back to the app',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17),
        ),
        titleSpacing: 0,
        title: _buildToolbar(narrow),
        backgroundColor: const Color(0xFF101719),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: _pageCount,
        onPageChanged: (page) => setState(() => _currentPage = page),
        itemBuilder: (context, index) => _buildPage(context, index, narrow),
      ),
    );
  }

  Widget _buildToolbar(bool narrow) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 410),
      child: Row(
        children: [
          _ReaderButton(
            label: 'Prev',
            icon: Icons.chevron_left_rounded,
            narrow: narrow,
            enabled: _currentPage > 0,
            onPressed: () => _goToPage(_currentPage - 1),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF171E20),
                border: Border.all(color: const Color(0xFF586164), width: 2),
                borderRadius: BorderRadius.circular(7),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _currentSection.pageIndex,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                  dropdownColor: const Color(0xFF171E20),
                  borderRadius: BorderRadius.circular(8),
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                  menuMaxHeight: 480,
                  items: [
                    for (final section in _sections)
                      DropdownMenuItem<int>(
                        value: section.pageIndex,
                        child: Text(
                          section.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (page) {
                    if (page != null) _goToPage(page);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          _ReaderButton(
            label: 'Next',
            icon: Icons.chevron_right_rounded,
            trailingIcon: true,
            narrow: narrow,
            enabled: _currentPage < _pageCount - 1,
            onPressed: () => _goToPage(_currentPage + 1),
          ),
        ],
      ),
    ),
  );

  Widget _buildPage(BuildContext context, int index, bool narrow) {
    final pageNumber = index + 10;
    final assetPath = '$_assetPrefix$pageNumber.jpg';
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: narrow ? 8 : 18),
      child: Center(
        child: AspectRatio(
          aspectRatio: 782 / 1002,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE7E9E9)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black38,
                  blurRadius: 9,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 3.5,
              panEnabled: false,
              child: SizedBox.expand(
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Text(
                      'This page could not be opened.',
                      style: TextStyle(color: Color(0xFF343A3C)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderButton extends StatelessWidget {
  const _ReaderButton({
    required this.label,
    required this.icon,
    required this.narrow,
    required this.enabled,
    required this.onPressed,
    this.trailingIcon = false,
  });

  final String label;
  final IconData icon;
  final bool narrow;
  final bool enabled;
  final bool trailingIcon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 30,
    child: Material(
      color: trailingIcon ? const Color(0xFF10C9D9) : const Color(0xFF078CF2),
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(5),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: narrow ? 4 : 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!trailingIcon) Icon(icon, size: 17),
              if (!narrow) Text(label, style: const TextStyle(fontSize: 11)),
              if (trailingIcon) Icon(icon, size: 17),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ManualSectionAnchor {
  const _ManualSectionAnchor(this.title, this.pageIndex);

  final String title;
  final int pageIndex;
}
