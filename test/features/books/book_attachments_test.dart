import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_cadence/features/books/book_attachments.dart';

void main() {
  test('attachmentNameFromUrl valida o esquema e bloqueia path traversal', () {
    expect(attachmentNameFromUrl('cadence-asset://abc.jpg'), 'abc.jpg');
    expect(attachmentNameFromUrl('https://example.com/a.jpg'), isNull);
    expect(attachmentNameFromUrl('cadence-asset://../secret.jpg'), isNull);
    expect(attachmentNameFromUrl('cadence-asset://dir/a.jpg'), isNull);
    expect(attachmentNameFromUrl('cadence-asset://'), isNull);
  });

  test('extractAttachmentNames coleta todas as referências do JSON', () {
    const json =
        '{"document":{"children":[{"type":"image","data":{"url":"cadence-asset://a1.jpg"}},'
        '{"type":"image","data":{"url":"https://site.com/x.png"}},'
        '{"type":"image","data":{"url":"cadence-asset://b2.png"}}]}}';
    expect(extractAttachmentNames(json), {'a1.jpg', 'b2.png'});
  });

  test('AttachmentStore salva, resolve, lista e limpa órfãos', () async {
    final dir = Directory.systemTemp.createTempSync('cadence_attach_unit_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = AttachmentStore(() async => dir);

    final url1 = await store.saveBytes(
      Uint8List.fromList([1, 2, 3]),
      extension: 'png',
    );
    final url2 = await store.saveBytes(
      Uint8List.fromList([4, 5, 6]),
      extension: 'jpeg',
    );
    expect(url1, startsWith('cadence-asset://'));
    expect(url1, endsWith('.png'));
    expect(url2, endsWith('.jpg'));

    final file1 = await store.resolve(url1);
    expect(file1, isNotNull);
    expect(await file1!.readAsBytes(), [1, 2, 3]);

    final name1 = attachmentNameFromUrl(url1)!;
    final name2 = attachmentNameFromUrl(url2)!;
    expect(await store.listLocalNames(), {name1, name2});

    final removed = await store.pruneUnused({name1});
    expect(removed, 1);
    expect(await store.listLocalNames(), {name1});
    expect(await store.resolve(url2), isNull);
  });
}
