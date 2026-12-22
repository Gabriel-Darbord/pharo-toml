"toml-test's tagged JSON protocol. Only a TOMLParseError is a normal rejection."
| document encode scalar timeString |
document := [ TOMLReader parseUTF8: Stdio stdin binary upToEnd ]
	on: TOMLParseError do: [ :error |
		Stdio stderr nextPutAll: error messageText utf8Encoded; lf.
		Smalltalk exit: 3 ].

timeString := [ :time |
	| text |
	text := time print24.
	time nanoSecond = 0
		ifTrue: [ text ]
		ifFalse: [ text, '.', (time nanoSecond printStringBase: 10 length: 9 padded: true) ] ].

scalar := [ :value |
	| type text |
	text := value asString.
	value isString ifTrue: [ type := 'string' ].
	value isInteger ifTrue: [ type := 'integer' ].
	value isFloat ifTrue: [
		type := 'float'.
		value isNaN ifTrue: [ text := 'nan' ].
		value isInfinite ifTrue: [ text := value negative ifTrue: [ '-inf' ] ifFalse: [ 'inf' ] ] ].
	(value == true or: [ value == false ]) ifTrue: [ type := 'bool' ].
	(value isKindOf: Date) ifTrue: [ type := 'date-local'. text := value yyyymmdd ].
	(value isKindOf: Time) ifTrue: [ type := 'time-local'. text := timeString value: value ].
	(value isKindOf: DateAndTime) ifTrue: [ type := 'datetime' ].
	(value isKindOf: TOMLLocalDateTime) ifTrue: [
		type := 'datetime-local'.
		text := value date yyyymmdd, 'T', (timeString value: value time) ].
	type ifNil: [ Error signal: 'Unsupported value' ].
	Dictionary new at: 'type' put: type; at: 'value' put: text; yourself ].

encode := [ :value |
	value isDictionary
		ifTrue: [ value collect: encode ]
		ifFalse: [
			(value isCollection and: [ value isString not ])
				ifTrue: [ value collect: encode as: Array ]
				ifFalse: [ scalar value: value ] ] ].
Stdio stdout nextPutAll: (STONJSON toString: (encode value: document)) utf8Encoded; lf.
