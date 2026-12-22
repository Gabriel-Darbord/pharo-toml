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

{ #category : 'private' }
TOMLWriter class >> isTableArray: value [

	^ value isCollection and: [
		  value isString not and: [ value isDictionary not and: [ value isNotEmpty and: [ value allSatisfy: #isDictionary ] ] ] ]
]

{ #category : 'writing' }
TOMLWriter class >> keyString: key [

	(key isNotEmpty and: [ key allSatisfy: [ :char | TOMLReader isBareKeyCharacter: char ] ]) ifTrue: [ ^ key ].
	^ STONJSON toString: key asString
]

{ #category : 'writing' }
TOMLWriter class >> valueString: value [

	^ self valueString: value at: #(  )
]

{ #category : 'writing' }
TOMLWriter class >> valueString: value at: keys [

	^ String streamContents: [ :stream |
			  self new
				  on: stream;
				  writeValue: value at: keys ]
]

{ #category : 'writing' }
TOMLWriter class >> write: table [

	^ String streamContents: [ :stream |
			  self new
				  on: stream;
				  writeTable: table ]
]

{ #category : 'private' }
TOMLWriter >> at: component do: block [

	path add: component.
	block value.
	path removeLast
]

{ #category : 'private' }
TOMLWriter >> checkYear: year [

	(year between: 0 and: 9999) ifFalse: [ self fail: 'Invalid year' ]
]

{ #category : 'private' }
TOMLWriter >> fail: reason [

	| location |
	location := String streamContents: [ :s |
			            s nextPut: $$.
			            path do: [ :part |
					            part isString
						            ifTrue: [
								            s
									            nextPut: $.;
									            nextPutAll: (self class keyString: part) ]
						            ifFalse: [
								            s
									            nextPut: $[;
									            print: part;
									            nextPut: $] ] ] ].
	TOMLWriteError signal: ('{1} at {2}' format: {
				 reason.
				 location })
]

{ #category : 'private' }
TOMLWriter >> failAt: keys reason: message [

	path := keys.
	self fail: message
]

{ #category : 'private' }
TOMLWriter >> keysOf: table [

	table isDictionary ifFalse: [ self fail: 'Expected a dictionary' ].
	table keysDo: [ :key | key isString ifFalse: [ self fail: 'Non-string key ' , key printString ] ].
	^ table keys sorted
]

{ #category : 'initialization' }
TOMLWriter >> on: stream [

	out := stream.
	active := IdentitySet new.
	path := OrderedCollection new
]

{ #category : 'private' }
TOMLWriter >> visit: container do: block [
	"Only ancestors are cycles. Siblings may share the same collection."

	(active includes: container) ifTrue: [ self fail: 'Cycle' ].
	active add: container.
	block value.
	active remove: container
]

{ #category : 'values' }
TOMLWriter >> writeArray: array [

	| index |
	index := 0.
	self visit: array do: [
			out nextPut: $[.
			array
				do: [ :each |
						index := index + 1.
						self at: index do: [ self writeValue: each ] ]
				separatedBy: [ out nextPutAll: ', ' ].
			out nextPut: $] ]
]

{ #category : 'tables' }
TOMLWriter >> writeChild: value [

	| name |
	name := '.' join: (path select: #isString thenCollect: [ :key | self class keyString: key ]).
	value isDictionary ifTrue: [
			self writeHeader: name array: path last isInteger.
			^ self writeTable: value ].
	self visit: value do: [
			value doWithIndex: [ :each :index |
					self writeHeader: name array: true.
					self at: index do: [ self writeTable: each ] ] ]
]

{ #category : 'values' }
TOMLWriter >> writeCollection: collection [

	collection isDictionary ifTrue: [ ^ self writeInlineTable: collection ].
	self writeArray: collection
]

{ #category : 'values' }
TOMLWriter >> writeDate: date [

	self checkYear: date year.
	out nextPutAll: date yyyymmdd
]

{ #category : 'values' }
TOMLWriter >> writeDateAndTime: value [

	self checkYear: value year.
	(value offset asSeconds abs < 86400 and: [ (value offset asSeconds rem: 60) = 0 ]) ifFalse: [ self fail: 'Invalid offset' ].
	out print: value
]

{ #category : 'values' }
TOMLWriter >> writeFloat: value [

	value isNaN ifTrue: [ ^ out nextPutAll: 'nan' ].
	value isInfinite ifTrue: [
			^ out nextPutAll: (value negative
					   ifTrue: [ '-inf' ]
					   ifFalse: [ 'inf' ]) ].
	out print: value
]

{ #category : 'tables' }
TOMLWriter >> writeHeader: name array: repeated [

	out position > 0 ifTrue: [ out lf ].
	out
		nextPutAll: (repeated
				 ifTrue: [ '[[' ]
				 ifFalse: [ '[' ]);
		nextPutAll: name;
		nextPutAll: (repeated
				 ifTrue: [ ']]' ]
				 ifFalse: [ ']' ]);
		lf
]

{ #category : 'values' }
TOMLWriter >> writeInlineTable: table [

	self visit: table do: [
			out nextPut: ${.
			(self keysOf: table)
				do: [ :key |
						out
							nextPutAll: (self class keyString: key);
							nextPutAll: ' = '.
						self at: key do: [ self writeValue: (table at: key) ] ]
				separatedBy: [ out nextPutAll: ', ' ].
			out nextPut: $} ]
]

{ #category : 'values' }
TOMLWriter >> writeLiteral: value [

	out print: value
]

{ #category : 'values' }
TOMLWriter >> writeLocalDateTime: value [

	self writeDate: value date.
	out nextPut: $T.
	self writeTime: value time
]

{ #category : 'tables' }
TOMLWriter >> writeSection: table at: keys [

	path addAll: keys.
	self writeChild: table
]

{ #category : 'values' }
TOMLWriter >> writeString: text [

	out nextPutAll: (STONJSON toString: text asString)
]

{ #category : 'tables' }
TOMLWriter >> writeTable: table [

	| children |
	children := OrderedCollection new.
	self visit: table do: [
			(self keysOf: table) do: [ :key |
					| value |
					value := table at: key.
					(value isDictionary or: [ self class isTableArray: value ])
						ifTrue: [ children add: key ]
						ifFalse: [
								out
									nextPutAll: (self class keyString: key);
									nextPutAll: ' = '.
								self at: key do: [ self writeValue: value ].
								out lf ] ].
			children do: [ :key | self at: key do: [ self writeChild: (table at: key) ] ] ]
]

{ #category : 'values' }
TOMLWriter >> writeTime: time [

	| digits |
	out nextPutAll: time print24.
	time nanoSecond = 0 ifTrue: [ ^ self ].
	digits := time nanoSecond printStringBase: 10 length: 9 padded: true.
	out
		nextPut: $.;
		nextPutAll: (digits trimRight: [ :c | c = $0 ])
]

{ #category : 'values' }
TOMLWriter >> writeValue: value [

	value tomlWriteOn: self
]

{ #category : 'values' }
TOMLWriter >> writeValue: value at: keys [

	path addAll: keys.
	self writeValue: value
]
