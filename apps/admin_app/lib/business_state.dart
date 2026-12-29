import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orient_core/business.dart';

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => DemoCustomerRepository(),
);
final customersProvider =
    StateNotifierProvider<CustomerController, List<CustomerRecord>>(
      (ref) => CustomerController(ref.watch(customerRepositoryProvider)),
    );

class CustomerController extends StateNotifier<List<CustomerRecord>> {
  CustomerController(this.repository) : super(repository.customers);
  final CustomerRepository repository;
  void save(CustomerRecord c) {
    repository.save(c);
    state = repository.customers;
  }

  void feedback(CustomerFeedback f) {
    repository.recordFeedback(f);
    state = repository.customers;
  }
}
