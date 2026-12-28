import 'dart:io';

import 'package:aegis_vault/shared/models/catalog.dart';
import 'package:aegis_vault/shared/models/vault_data.dart';
import 'package:aegis_vault/shared/models/credential_item.dart';

void main() {
  final data = VaultData(
    credentials: List.generate(
      10000,
      (i) => CredentialItem(
        id: '$i',
        title: 'Mailbox $i',
        username: 'user$i',
        website: 'example$i.test',
        password: 'fixture$i',
      ),
    ),
  );
  final build = Stopwatch()..start();
  final index = Catalog(data);
  stdout.writeln(
    'Index construction for 10000 records: ${build.elapsedMicroseconds} us',
  );
  List<int> timings(int Function(String) search) {
    final result = <int>[];
    for (var i = 0; i < 130; i++) {
      final q = 'User${9500 + i}';
      final time = Stopwatch()..start();
      final hits = search(q);
      time.stop();
      if (hits != 1) throw StateError('Different search results');
      if (i >= 30) result.add(time.elapsedMicroseconds);
    }
    return result..sort();
  }

  final old = timings(
    (q) => data.credentials
        .where(
          (c) =>
              c.title.toLowerCase().contains(q.toLowerCase()) ||
              c.username.toLowerCase().contains(q.toLowerCase()) ||
              c.website.toLowerCase().contains(q.toLowerCase()),
        )
        .toList()
        .length,
  );
  final current = timings(
    (q) => index.filter(kind: Kind.login, query: q).length,
  );
  stdout.writeln(
    'Median / p95 microseconds. Original ${old[49]} / ${old[94]}, indexed ${current[49]} / ${current[94]}',
  );
}
