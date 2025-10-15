import 'package:dart_backend_framework/framework.dart';

void main() async {
  final app = Application();

  // Basic middleware
  app.use(CommonMiddleware.jsonParser());
  app.use(CommonMiddleware.errorHandler());

  // Routes
  app.get('/', (ctx) async {
    ctx.ok({
      'message': 'Welcome to my_test_app!',
      'timestamp': DateTime.now().toIso8601String(),
    });
  });

  app.get('/health', (ctx) async {
    ctx.ok({'status': 'healthy'});
  });

  final port = int.parse(Platform.environment['PORT'] ?? '3000');
  await app.listen(port);
  print('🚀 my_test_app server running on port $port');
}
