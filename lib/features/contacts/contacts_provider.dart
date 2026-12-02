// lib/features/contacts/contacts_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'contact_model.dart';

class RawContactsNotifier extends Notifier<List<Contact>?> {
  @override
  List<Contact>? build() => null;

  void set(List<Contact>? contacts) => state = contacts;
}

final rawContactsProvider =
    NotifierProvider<RawContactsNotifier, List<Contact>?>(
  RawContactsNotifier.new,
);