"
Check source edits against exact strings.

TOMLDocumentTest suite run.
"
Class {
	#name : 'TOMLDocumentTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'tests' }
TOMLDocumentTest >> testDottedAndRepeated [

	| doc |
	doc := TOMLDocument fromString: (String lf join: #('a.b=1' '[[t]]' 'x=1' '[[t]]' 'x=2')).
	doc at: #('t' 2 'x') put: 9; at: #('a' 'c') put: 3.
	self assert: doc contents equals: (String lf join: #('a.c = 3' 'a.b=1' '[[t]]' 'x=1' '[[t]]' 'x=9')).
	doc remove: #('t').
	self assert: doc contents equals: 'a.c = 3', String lf, 'a.b=1', String lf
]

{ #category : 'tests' }
TOMLDocumentTest >> testEditErrorPaths [

	| doc |
	doc := TOMLDocument fromString: (String lf join: #( '[server]' 'port=1' )).
	#( 'new' 'port' ) do: [ :key |
			self
				should: [
						doc
							at: {
									'server'.
									key }
							put: nil ]
				raise: TOMLWriteError
				withExceptionDo: [ :e |
				self assert: e messageText equals: ('Unsupported value of class UndefinedObject at $.server.{1}' format: { key }) ] ].
	self assert: (doc at: #( 'server' 'port' )) equals: 1
]

{ #category : 'tests' }
TOMLDocumentTest >> testInline [

	| doc |
	doc := TOMLDocument fromString: 'v = {a=1, b=2} # note'.
	doc at: #('v' 'b') put: 3; remove: #('v' 'a').
	self assert: doc contents equals: 'v = { b=3} # note'.
	doc at: #('v' 'c') put: false.
	self deny: (doc at: #('v' 'c'))
]

{ #category : 'tests' }
TOMLDocumentTest >> testMultilineValue [

	| doc |
	doc := TOMLDocument fromString: (String lf join: #(
		'# keep' 'a.b = """old' 'text"""  # trailing' '' 'x = 1' )).
	doc at: #('a' 'b') put: 10.
	self assert: doc contents equals: (String lf join: #(
		'# keep' 'a.b = 10  # trailing' '' 'x = 1' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testRemoveTableAndDescendants [

	| doc |
	doc := TOMLDocument fromString: (String crlf join: #(
		'# keep' '[a]' 'k=1' '' '[x]' 'v=2' '[a.y]' 'k=3' '# keep too' )).
	doc remove: #('a').
	self assert: doc contents equals: (String crlf join: #('# keep' '' '[x]' 'v=2' '# keep too'))
]

{ #category : 'tests' }
TOMLDocumentTest >> testReplace [

	| doc source |
	source := (Character value: 16rFEFF) asString, '# start', String crlf,
	          '  "a.b"  =  0xFF # keep', String lf, 'x=1'.
	doc := TOMLDocument fromUTF8: source utf8Encoded.
	self assert: doc utf8Contents equals: source utf8Encoded.
	doc at: #('a.b') put: 'é'.
	self assert: doc contents equals: (source copyReplaceAll: '0xFF' with: '"é"')
]

{ #category : 'tests' }
TOMLDocumentTest >> testReplaceLocalDate [

	| doc |
	doc := TOMLDocument fromString: 'a = 2000-01-01 # c'.
	doc at: #( 'a' ) put: 5.
	self assert: doc contents equals: 'a = 5 # c'
]

{ #category : 'tests' }
TOMLDocumentTest >> testReplaceSectionInPlace [

	| doc |
	doc := TOMLDocument fromString: (String crlf join: #(
		'[a] # section' 'old=1' '' '[b]' 'keep=2' '[a.child]' 'n=3' )).
	doc at: #('a') put: (Dictionary new at: 'new' put: 4; yourself).
	self assert: doc contents equals: (String crlf join: #(
		'[a] # section' 'new = 4' '' '[b]' 'keep=2' '' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testSetAndAddTable [

	| doc |
	doc := TOMLDocument fromString: '[a.b]'.
	doc at: #('a' 'b') put: (Dictionary new at: 'v' put: 1; yourself).
	self assert: doc contents equals: '[a.b]', String lf, 'v = 1', String lf.
	doc at: #('extra') put: Dictionary new; at: #('extra' 'v') put: 2.
	self assert: (doc at: #('extra' 'v')) equals: 2
]

{ #category : 'tests' }
TOMLDocumentTest >> testShorterFile [

	| file doc |
	file := FileSystem memory root / 'settings.toml'.
	(TOMLDocument fromString: 'x=123') writeTo: file.
	doc := TOMLDocument on: file.
	doc at: #('x') put: 2; writeTo: file.
	self assert: (TOMLDocument on: file) contents equals: 'x=2'
]
