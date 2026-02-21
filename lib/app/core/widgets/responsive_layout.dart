import 'package:flutter/material.dart';
import '../utils/responsive_helper.dart';

/// Responsive layout wrapper that switches between mobile and desktop layouts
class ResponsiveLayout extends StatelessWidget {
  final Widget sidebar;
  final Widget body;
  final String title;

  const ResponsiveLayout({
    super.key,
    required this.sidebar,
    required this.body,
    this.title = 'DecoyPhrase',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (ResponsiveHelper.isDesktop(context)) {
          // Desktop: Persistent sidebar
          return _buildDesktopLayout(context);
        } else {
          // Mobile: Drawer navigation
          return _buildMobileLayout(context);
        }
      },
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Fixed sidebar
          SizedBox(
            width: ResponsiveHelper.getSidebarWidth(context),
            child: sidebar,
          ),
          // Vertical divider
          const VerticalDivider(width: 1, thickness: 1),
          // Main content
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: Drawer(child: sidebar),
      body: body,
    );
  }
}
