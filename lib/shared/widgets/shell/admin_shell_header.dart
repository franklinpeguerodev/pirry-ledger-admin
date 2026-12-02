import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AdminShellHeaderData {
  const AdminShellHeaderData({
    required this.title,
    this.leading,
    this.actions = const [],
  });

  final String title;
  final Widget? leading;
  final List<Widget> actions;
}

class AdminShellHeaderController extends ChangeNotifier {
  AdminShellHeaderController(this.location);

  String location;
  AdminShellHeaderData? _header;
  Object? _owner;

  AdminShellHeaderData? get header => _header;

  void updateLocation(String value) {
    if (location == value) return;
    location = value;
    _header = null;
    _owner = null;
    notifyListeners();
  }

  void publish(Object owner, AdminShellHeaderData header) {
    if (identical(_owner, owner) && identical(_header, header)) {
      return;
    }
    _owner = owner;
    _header = header;
    notifyListeners();
  }

  void clear(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _header = null;
    notifyListeners();
  }
}

class AdminShellHeaderScope extends InheritedWidget {
  const AdminShellHeaderScope({
    required this.controller,
    required this.onBack,
    required super.child,
    super.key,
  });

  final AdminShellHeaderController controller;
  final VoidCallback onBack;

  static AdminShellHeaderController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AdminShellHeaderScope>()
      ?.controller;

  static VoidCallback? backActionOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AdminShellHeaderScope>()
      ?.onBack;

  @override
  bool updateShouldNotify(AdminShellHeaderScope oldWidget) =>
      controller != oldWidget.controller || onBack != oldWidget.onBack;
}

class AdminShellPage extends StatefulWidget {
  const AdminShellPage({
    required this.title,
    required this.body,
    this.leading,
    this.actions = const [],
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.resizeToAvoidBottomInset,
    super.key,
  });

  final String title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final bool? resizeToAvoidBottomInset;

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  AdminShellHeaderController? _controller;
  String? _location;
  bool _isCurrentRoute = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller = AdminShellHeaderScope.maybeOf(context);
    if (_controller != null) {
      _location = GoRouterState.of(context).uri.path;
      _isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    }
    _schedulePublish();
  }

  @override
  void didUpdateWidget(AdminShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedulePublish();
  }

  void _schedulePublish() {
    final controller = _controller;
    if (controller == null) return;
    final location = _location;
    final isCurrentRoute = _isCurrentRoute;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_controller, controller)) return;
      if (location != controller.location || !isCurrentRoute) return;
      controller.publish(
        this,
        AdminShellHeaderData(
          title: widget.title,
          leading: widget.leading,
          actions: widget.actions,
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller?.clear(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _controller == null
        ? AppBar(
            leading: widget.leading,
            title: Text(widget.title),
            actions: widget.actions,
          )
        : null,
    body: widget.body,
    floatingActionButton: widget.floatingActionButton,
    floatingActionButtonLocation: widget.floatingActionButtonLocation,
    resizeToAvoidBottomInset: _controller == null
        ? widget.resizeToAvoidBottomInset
        : false,
  );
}
