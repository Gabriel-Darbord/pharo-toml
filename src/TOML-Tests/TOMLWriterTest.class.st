"
Check layout and error locations.

TOMLWriterTest suite run.
"
Class {
	#name : 'TOMLWriterTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'tests' }
TOMLWriterTest >> testBadValues [

	| table |
	table := Dictionary new.
	table at: 'x' put: { nil }.
	self
		should: [ TOMLWriter write: table ]
		raise: TOMLWriteError
		withExceptionDo: [ :error | self assert: error messageText equals: 'Unsupported value of class UndefinedObject at $.x[1]' ].
	table at: 'x' put: (Dictionary new
			 at: 12 put: 1;
			 yourself).
	self
		should: [ TOMLWriter write: table ]
		raise: TOMLWriteError
		withExceptionDo: [ :error | self assert: error messageText equals: 'Non-string key 12 at $.x' ]
]

{ #category : 'tests' }
TOMLWriterTest >> testCyclesAndSharing [

	| table array |
	table := Dictionary new.
	array := OrderedCollection with: 2.
	table
		at: 'x' put: array;
		at: 'y' put: array.
	self assert: (TOMLWriter write: table) equals: (String lf join: #( 'x = [2]' 'y = [2]' '' )).
	array add: table.
	self
		should: [ TOMLWriter write: table ]
		raise: TOMLWriteError
		withExceptionDo: [ :error | self assert: error messageText equals: 'Cycle at $.x[2]' ]
]

{ #category : 'tests' }
TOMLWriterTest >> testLayout [

	| input expected |
	input := TOMLReader parse: (String lf join: #( 'name="Ada"' 'items=[{id=1},{id=2}]' '"a.b" = { "two words" = 3 }' )).
	expected := String lf join: #( 'name = "Ada"' '' '["a.b"]' '"two words" = 3' '' '[[items]]' 'id = 1' '' '[[items]]' 'id = 2'
	               '' ).
	self assert: (TOMLWriter write: input) equals: expected
]

{ #category : 'tests' }
TOMLWriterTest >> testRoundTrip [

	| table |
	table := TOMLReader parse:
		         'x = [1, {nested = [false]}, "\x00\x7f", 07:31:00.001, 1999-02-01, 1999-02-01 11:22, 1999-02-01T11:22-03:30]'.
	self assert: (TOMLReader parse: (TOMLWriter write: table)) equals: table
]
