"Every valid fixture must survive both a no-op and one insertion."
| count |
count := 0.
'manifest' asFileReference contents linesDo: [ :name |
	((name beginsWith: 'valid/') and: [ name endsWith: '.toml' ]) ifTrue: [
		| file bytes document prefix offset expected newline |
		file := 'suite/tests' asFileReference / name.
		bytes := file binaryReadStreamDo: [ :in | in upToEnd ].
		document := TOMLDocument fromUTF8: bytes.
		document utf8Contents = bytes ifFalse: [ Error signal: 'Round trip changed ', name ].
		document at: #( 'added_for_test' ) put: true.
		newline := (bytes includes: 13) ifTrue: [ String crlf ] ifFalse: [ String lf ].
		prefix := ('added_for_test = true', newline) utf8Encoded.
		offset := (bytes beginsWith: #[239 187 191]) ifTrue: [ 3 ] ifFalse: [ 0 ].
		expected := bytes copyReplaceFrom: offset + 1 to: offset with: prefix.
		document utf8Contents = expected ifFalse: [ Error signal: 'Unrelated edit in ', name ].
		count := count + 1 ] ].
Stdio stdout print: count; nextPutAll: ' byte-identical round trips and isolated edits'; lf.
