import 'package:shelf_router/shelf_router.dart';
import '../controllers/field_controller.dart';

Router fieldRouter(FieldController controller) {
  final router = Router();
  router.get('/user/<userId>', controller.getFieldsByUser);
  router.get('/<id>', controller.getById);
  router.post('/', controller.createField);
  router.put('/<id>', controller.updateField);
  router.delete('/<id>', controller.deleteField);

  return router;
}