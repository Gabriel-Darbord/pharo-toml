"
Exercise the public value model and error positions independently of toml-test.

TOMLReaderTest suite run.
"
Class {
	#name : 'TOMLReaderTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'asserting' }
TOMLReaderTest >> assertInvalid: text line: line column: column [

	self should: [ TOMLReader parse: text ] raise: TOMLParseError withExceptionDo: [ :error |
			self assert: error line equals: line.
			self assert: error column equals: column ]
]

{ #category : 'tests' }
TOMLReaderTest >> testArrayOfTables [

	| results |
	results := (TOMLReader parse: (String lf join: #( '[[item]]' '[item.detail]' 'id=1' '[[item]]' '[item.detail]' 'id=2' ))) at:
		           'item'.
	self assert: (results collect: [ :item | (item at: 'detail') at: 'id' ] as: Array) equals: #( 1 2 ).
	self assertInvalid: (String lf join: #( 'item=[]' '[[item]]' )) line: 2 column: 3
]

{ #category : 'tests' }
TOMLReaderTest >> testByteOrderMarkDoesNotCountAsColumn [

	self assertInvalid: (Character value: 16rFEFF) asString , 'a={b=1,b=2}' line: 1 column: 8
]

{ #category : 'tests' }
TOMLReaderTest >> testClosedInlineTable [

	self assertInvalid: (String lf join: #( 'a = { b = {} }' 'a.c = 1' )) line: 2 column: 1.
	self assertInvalid: 'a = { b = {}, b.x = 2 }' line: 1 column: 15
]

{ #category : 'tests' }
TOMLReaderTest >> testDepth [

	| value text |
	text := String streamContents: [ :out |
			        out
				        nextPutAll: 'a=';
				        next: 2000 put: $[;
				        nextPut: $1;
				        next: 2000 put: $] ].
	value := TOMLReader parse: text.
	self assert: (TOMLWriter write: value) equals: ('a = {1}{2}' format: {
				 (text allButFirst: 2).
				 String lf }).
	value := value at: 'a'.
	2000 timesRepeat: [ value := value first ].
	self assert: value equals: 1
]

{ #category : 'tests' }
TOMLReaderTest >> testDuplicateInlineKey [

	self assertInvalid: 'a = {é = 1}' line: 1 column: 6.
	self assertInvalid: 'a = {"é"=1, "é"=2}' line: 1 column: 13
]

{ #category : 'tests' }
TOMLReaderTest >> testDuplicateQuotedKey [

	self assertInvalid: (String crlf join: #( 'a = 1' '  "a" = 2' )) line: 2 column: 3
]

{ #category : 'tests' }
TOMLReaderTest >> testDuplicateTable [

	self assertInvalid: (String lf join: #( '[a.b]' '[a."b"]' )) line: 2 column: 4
]

{ #category : 'tests' }
TOMLReaderTest >> testImplicitParentCanBeDefinedOnce [

	| result |
	result := TOMLReader parse: (String lf join: #( '[a.b]' '[a]' 'c = true' )).
	self assert: (result at: 'a') equals: (Dictionary new
			 at: 'b' put: Dictionary new;
			 at: 'c' put: true;
			 yourself).
	self assertInvalid: (String lf join: #( 'a.b=1' '[a]' )) line: 2 column: 2
]

{ #category : 'tests' }
TOMLReaderTest >> testInvalidUTF8HasPosition [

	{
		(#[ 255 ] -> (1 @ 1)).
		(#[ 239 187 191 255 ] -> (1 @ 1)).
		(#[ 97 61 49 10 35 195 169 195 ] -> (2 @ 3)).
		(#[ 35 192 128 ] -> (1 @ 2)).
		(#[ 35 224 128 128 ] -> (1 @ 2)).
		(#[ 35 237 160 128 ] -> (1 @ 2)).
		(#[ 35 240 159 152 128 244 144 128 128 ] -> (1 @ 3)).
		(#[ 35 226 130 40 ] -> (1 @ 2)).
		(#[ 35 128 ] -> (1 @ 2)) } do: [ :each |
			| error |
			error := [ TOMLReader parseUTF8: each key ]
				         on: TOMLParseError
				         do: [ :signalled | signalled ].
			self assert: error reason equals: 'Invalid UTF-8'.
			self assert: error line @ error column equals: each value ]
]

{ #category : 'tests' }
TOMLReaderTest >> testInvalidValues [

	#( '1900-02-29' '24:00' '01:02.03' '1__0' '01' '1e+' '0x_1' '"\uD800"' '"\U00110000"' '[1 2]' 'true false' ) do: [ :value |
		self should: [ TOMLReader parse: ('x={1}' format: { value }) ] raise: TOMLParseError ]
]

{ #category : 'tests' }
TOMLReaderTest >> testMultilineContinuation [

	| result |
	result := TOMLReader parse: (String crlf join: #( 'x = """' 'a\  ' '' '  b' 'c""""' )).
	self assert: (result at: 'x') equals: (String lf join: #( 'ab' 'c"' ))
]

{ #category : 'tests' }
TOMLReaderTest >> testMultilineInlineTable [

	| result |
	result := TOMLReader parse: (String lf join: #( 'a = { # comment' '  b.c = "\x41\e",' '  b.d = [1, "x",],' '}' )).
	self assert: (((result at: 'a') at: 'b') at: 'c') equals: (String with: $A with: (Character value: 27)).
	self assert: (((result at: 'a') at: 'b') at: 'd') equals: #( 1 'x' )
]

{ #category : 'tests' }
TOMLReaderTest >> testNanosecondTruncation [

	| time |
	time := (TOMLReader parse: 'v = 00:00:00.00123456789') at: 'v'.
	self assert: time nanoSecond equals: 1234567
]

{ #category : 'tests' }
TOMLReaderTest >> testNumbers [

	| numbers |
	numbers := (TOMLReader parse: 'v = [0xff, 0o10, 0b1_0, +1E+2, -0e0, inf, nan]') at: 'v'.
	self assert: (numbers first: 4) equals: #( 255 8 2 100.0 ).
	self assert: numbers fourth isFloat.
	self assert: numbers fifth isFloat.
	self assert: numbers fifth signBit equals: 1.
	self assert: numbers sixth equals: Float infinity.
	self assert: numbers seventh isNaN
]

{ #category : 'tests' }
TOMLReaderTest >> testTemporalValues [

	| values date time |
	values := (TOMLReader parse: 'v = [2000-02-29, 07:32, 2000-02-29 07:32, 2000-02-29T07:32-03:30]') at: 'v'.
	date := Date year: 2000 month: 2 day: 29.
	time := Time hour: 7 minute: 32 second: 0.
	self assert: values first equals: date.
	self assert: values second equals: time.
	self assert: values third equals: (TOMLLocalDateTime date: date time: time).
	self assert: values fourth class equals: DateAndTime.
	self assert: values fourth offset equals: (Duration minutes: -210).
	self assert: values fourth hour equals: 7
]

{ #category : 'tests' }
TOMLReaderTest >> testUTF8 [

	| bom text |
	bom := (Character value: 16rFEFF) asString.
	text := '{1}x="{1}é"' format: { bom }.
	self assert: ((TOMLReader parseUTF8: text utf8Encoded) at: 'x') equals: bom , 'é'.
	self should: [ TOMLReader parseUTF8: #[ 35 255 ] ] raise: TOMLParseError.
	self should: [ TOMLReader parseUTF8: ('x={1}1' format: { bom }) utf8Encoded ] raise: TOMLParseError
]
