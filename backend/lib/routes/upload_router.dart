import 'package:backend/controllers/uploads_controller.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_static/shelf_static.dart';

Router uploadRouter() {
  final router = Router();

  // API upload ảnh
  router.post('/', uploadImage);

  // Serve ảnh từ folder uploads
  final uploadsHandler = createStaticHandler(
    'uploads',
    serveFilesOutsidePath: true,
  );

  router.mount('/uploads/', uploadsHandler);

  return router;
}