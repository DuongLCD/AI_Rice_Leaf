import 'package:shelf_router/shelf_router.dart';
import '../controllers/new_paper_controller.dart';

Router newsRouter(NewsController controller) {
  final router = Router();

  router.get('/', controller.getNews);

  return router;
}