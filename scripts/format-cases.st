"Write a file named cases for format-check.go: the valid documents of toml-test and random changes, before and after formatting. Check that every invalid document is refused."
| out record count refused seeds |
record := [ :name :preview :again |
	| parts |
	parts := { preview source. preview contents. again contents } collect: [ :each | each utf8Encoded ].
	out nextPutAll: ('case {1} {2} {3} {4} {5} {6}' format: {
			 name.
			 (preview source first: preview range first - 1) utf8Encoded size.
			 (preview source allButFirst: preview range last) utf8Encoded size.
			 parts first size.
			 parts second size.
			 parts third size }) utf8Encoded; nextPut: 10.
	parts do: [ :each | out nextPutAll: each ] ].
count := 0.
refused := 0.
seeds := 'seeds' asFileReference contents trimBoth asNumber.
out := 'cases' asFileReference binaryWriteStream.
'manifest' asFileReference contents linesDo: [ :name |
	(name endsWith: '.toml') ifTrue: [
		| bytes |
		bytes := ('suite/tests' asFileReference / name) binaryReadStreamDo: [ :in | in upToEnd ].
		(name beginsWith: 'valid/')
			ifTrue: [
				| preview |
				preview := TOMLFormatter new previewUTF8: bytes.
				preview source utf8Encoded = bytes ifFalse: [ Error signal: 'Reading changed ' , name ].
				record value: name value: preview value: (TOMLFormatter new preview: preview contents).
				count := count + 1 ]
			ifFalse: [
				[
				TOMLFormatter new previewUTF8: bytes.
				Error signal: 'Accepted ' , name ]
					on: TOMLParseError
					do: [ :error |
						(error line isInteger and: [ error column isInteger ]) ifFalse: [ Error signal: 'No position for ' , name ].
						refused := refused + 1 ] ] ] ].
1 to: seeds do: [ :seed |
	| change preview |
	change := TOMLRandomChange seed: seed.
	preview := change preview.
	record
		value: ('seed-{1}-{2}-{3}' format: { seed. change edit. change selection })
		value: preview
		value: (change previewAgain: preview) ].
out close.
Stdio stdout print: count; nextPutAll: ' valid documents and '; print: seeds; nextPutAll: ' changes formatted, '; print: refused; nextPutAll: ' invalid documents refused'; lf.
