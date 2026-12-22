"Translate toml-test tagged JSON into the same objects the reader returns."
| convert scalar input |
scalar := [ :type :text |
	type = 'string' ifTrue: [ text ] ifFalse: [
		| literal |
		literal := text.
		(type = 'float' and: [ text last isDigit and: [
			(text includesAnyOf: '.eE') not ] ]) ifTrue: [ literal := text, '.0' ].
		(TOMLReader parse: 'v=', literal) at: 'v' ] ].
convert := [ :node |
	node isDictionary
		ifTrue: [
			(node at: 'type' ifAbsent: [ nil ]) isString
				ifTrue: [ scalar value: (node at: 'type') value: (node at: 'value') ]
				ifFalse: [ node collect: convert ] ]
		ifFalse: [ node collect: convert as: Array ] ].
input := STONJSON fromString: Stdio stdin binary upToEnd utf8Decoded.
Stdio stdout nextPutAll: (TOMLWriter write: (convert value: input)) utf8Encoded.
