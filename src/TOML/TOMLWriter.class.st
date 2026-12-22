"
Write a dictionary as a TOML document. Strings use basic string escapes.

TOMLWriter write: (Dictionary new at: 'port' put: 8080; yourself).
"
Class {
	#name : 'TOMLWriter',
	#superclass : 'Object',
	#instVars : [
		'out',
		'active',
		'path'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'writing' }
TOMLWriter class >> write: table [

	^ String streamContents: [ :stream |
		  self new on: stream; writeTable: table ]
]

{ #category : 'writing' }
TOMLWriter class >> valueString: value [

	^ String streamContents: [ :stream |
		  self new on: stream; writeValue: value ]
]

{ #category : 'writing' }
TOMLWriter class >> keyString: key [

	(key notEmpty and: [ key allSatisfy: [ :char | TOMLReader isBareKeyCharacter: char ] ])
		ifTrue: [ ^ key ].
	^ STONJSON toString: key asString
]

{ #category : 'initialization' }
TOMLWriter >> on: stream [

	out := stream.
	active := IdentitySet new.
	path := OrderedCollection new
]

{ #category : 'private' }
TOMLWriter >> at: component do: block [

	path add: component.
	block value.
	path removeLast
]

{ #category : 'private' }
TOMLWriter >> visit: container do: block [

	"Only ancestors are cycles. Siblings may share the same collection."
	(active includes: container) ifTrue: [ self fail: 'Cycle' ].
	active add: container.
	block value.
	active remove: container
]

{ #category : 'private' }
TOMLWriter >> fail: reason [

	| location |
	location := String streamContents: [ :s |
		s nextPut: $$.
		path do: [ :part |
			part isString
				ifTrue: [ s nextPut: $.; nextPutAll: (self class keyString: part) ]
				ifFalse: [ s nextPut: $[; print: part; nextPut: $] ] ] ].
	TOMLWriteError signal: reason, ' at ', location
]

{ #category : 'private' }
TOMLWriter >> keysOf: table [

	table isDictionary ifFalse: [ self fail: 'Expected a dictionary' ].
	table keysDo: [ :key |
		key isString ifFalse: [ self fail: 'Non-string key ', key printString ] ].
	^ table keys sorted
]

{ #category : 'private' }
TOMLWriter >> isTableArray: value [

	^ value isCollection and: [ value isString not and: [
		  value notEmpty and: [ value allSatisfy: #isDictionary ] ] ]
]

{ #category : 'tables' }
TOMLWriter >> writeTable: table [

	| children |
	children := OrderedCollection new.
	self visit: table do: [
		(self keysOf: table) do: [ :key |
			| value |
			value := table at: key.
			(value isDictionary or: [ self isTableArray: value ])
				ifTrue: [ children add: key ]
				ifFalse: [
					out nextPutAll: (self class keyString: key); nextPutAll: ' = '.
					self at: key do: [ self writeValue: value ].
					out lf ] ].
		children do: [ :key |
			self at: key do: [ self writeChild: (table at: key) ] ] ]
]

{ #category : 'tables' }
TOMLWriter >> writeChild: value [

	| name |
	name := '.' join: (path select: #isString thenCollect: [ :key | self class keyString: key ]).
	value isDictionary ifTrue: [
		self writeHeader: name.
		^ self writeTable: value ].
	self visit: value do: [
		value doWithIndex: [ :each :index |
			self writeHeader: '[', name, ']'.
			self at: index do: [ self writeTable: each ] ] ]
]

{ #category : 'tables' }
TOMLWriter >> writeHeader: name [

	out position > 0 ifTrue: [ out lf ].
	out nextPut: $[; nextPutAll: name; nextPut: $]; lf
]

{ #category : 'values' }
TOMLWriter >> writeValue: value [

	value isString ifTrue: [ ^ out nextPutAll: (STONJSON toString: value asString) ].
	value isDictionary ifTrue: [ ^ self writeInlineTable: value ].
	value isCollection ifTrue: [ ^ self writeArray: value ].
	(value isInteger or: [ value == true or: [ value == false ] ]) ifTrue: [
		^ out print: value ].
	value isFloat ifTrue: [ ^ self writeFloat: value ].
	(value isKindOf: DateAndTime) ifTrue: [
		(value year between: 0 and: 9999) ifFalse: [ self fail: 'Invalid year' ].
		(value offset asSeconds abs < 86400 and: [ (value offset asSeconds rem: 60) = 0 ])
			ifFalse: [ self fail: 'Invalid offset' ].
		^ out print: value ].
	(value isKindOf: TOMLLocalDateTime) ifTrue: [
		self writeValue: value date.
		out nextPut: $T.
		^ self writeTime: value time ].
	(value isKindOf: Date) ifTrue: [
		(value year between: 0 and: 9999) ifFalse: [ self fail: 'Invalid year' ].
		^ out nextPutAll: value yyyymmdd ].
	(value isKindOf: Time) ifTrue: [ ^ self writeTime: value ].
	self fail: 'Unsupported value of class ', value class name
]

{ #category : 'values' }
TOMLWriter >> writeArray: array [

	| index |
	index := 0.
	self visit: array do: [
		out nextPut: $[.
		array do: [ :each |
			index := index + 1.
			self at: index do: [ self writeValue: each ] ]
			separatedBy: [ out nextPutAll: ', ' ].
		out nextPut: $] ]
]

{ #category : 'values' }
TOMLWriter >> writeInlineTable: table [

	self visit: table do: [
		out nextPut: ${.
		(self keysOf: table) do: [ :key |
			out nextPutAll: (self class keyString: key); nextPutAll: ' = '.
			self at: key do: [ self writeValue: (table at: key) ] ]
			separatedBy: [ out nextPutAll: ', ' ].
		out nextPut: $} ]
]

{ #category : 'values' }
TOMLWriter >> writeFloat: value [

	value isNaN ifTrue: [ ^ out nextPutAll: 'nan' ].
	value isInfinite ifTrue: [
		^ out nextPutAll: (value negative ifTrue: [ '-inf' ] ifFalse: [ 'inf' ]) ].
	out print: value
]

{ #category : 'values' }
TOMLWriter >> writeTime: time [

	out nextPutAll: time print24.
	time nanoSecond = 0 ifFalse: [
		| digits |
		digits := time nanoSecond printStringBase: 10 length: 9 padded: true.
		out nextPut: $.; nextPutAll: (digits trimRight: [ :c | c = $0 ]) ]
]

{ #category : 'tables' }
TOMLWriter >> writeSection: table at: keys [

	path addAll: keys.
	self writeChild: table
]
