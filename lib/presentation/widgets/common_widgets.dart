import 'package:material_ui/material_ui.dart';

import 'screen_body.dart';
import '../../app/spacing.dart';
import '../../app/router.dart';
import '../../app/theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 39});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Campus Bites',
    image: true,
    child: ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF994529),
          borderRadius: BorderRadius.circular(size * .29),
        ),
        child: Stack(
          children: [
            Positioned(
              left: size * .15,
              top: size * .13,
              child: Text(
                'C',
                style: TextStyle(
                  color: const Color(0xFFFAF5EB),
                  fontFamily: 'serif',
                  fontSize: size * .62,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Positioned(
              left: size * .48,
              top: size * .38,
              child: Text(
                'B',
                style: TextStyle(
                  color: const Color(0xFFFFD4B5),
                  fontFamily: 'serif',
                  fontSize: size * .40,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.m),
    this.color,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? context.campusColors.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: context.campusColors.lineColor),
    ),
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      width: double.infinity,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.background, this.foreground});
  final String label;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background ?? context.campusColors.sage,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground ?? context.campusColors.olive,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class CampusNav extends StatelessWidget {
  const CampusNav(this.selected, {super.key});
  final int selected;

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selected,
    onDestinationSelected: (index) => goToTab(context, index),
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Profile',
      ),
    ],
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
  });
  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => ScreenBody(
    children: [
      const SizedBox(height: Gap.l * 2),
      CircleAvatar(
        radius: 35,
        backgroundColor: context.campusColors.sage,
        foregroundColor: context.campusColors.olive,
        child: Icon(icon, size: 30),
      ),
      const SizedBox(height: Gap.m),
      Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: Gap.s),
      Text(message, textAlign: TextAlign.center),
      if (actions.isNotEmpty) const SizedBox(height: Gap.l),
      Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: actions,
        ),
      ),
    ],
  );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(label, style: Theme.of(context).textTheme.titleMedium),
  );
}
