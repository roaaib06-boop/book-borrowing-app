part of '../connected_library.dart';

// Shared loading, retry, and error state for server screens.
class _Load<T> extends StatelessWidget {
  const _Load({
    required this.future,
    required this.retry,
    required this.show,
    this.pendingPageTitle,
  });
  final Future<T> future;
  final VoidCallback retry;
  final Widget Function(T) show;
  final String? pendingPageTitle;

  Widget _pending(Widget child) {
    final title = pendingPageTitle;
    if (title == null) return child;
    return Directionality(
      textDirection: readingDirection,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return _pending(Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return _pending(
          Center(
            child: TextButton(
              onPressed: retry,
              child: Text(
                t(
                  t(
                    '${_errorText(snapshot.error!)} إعادة المحاولة',
                    '${_errorText(snapshot.error!)} Retry',
                  ),
                  '${_errorText(snapshot.error!)} Retry',
                ),
              ),
            ),
          ),
        );
      }
      return show(snapshot.requireData);
    },
  );
}
