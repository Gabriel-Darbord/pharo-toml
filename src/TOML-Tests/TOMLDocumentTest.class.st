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

{ #category : 'fixtures' }
TOMLDocumentTest >> servers [

	^ TOMLDocument fromString: (String lf join: #( '[[t]] # one' 'x=1 # c1' '' '[[t]] # two' 'x=2 # c2' ))
]

{ #category : 'fixtures' }
TOMLDocumentTest >> tableWithX: number [

	^ Dictionary new
		  at: 'x' put: number;
		  yourself
]

{ #category : 'tests' }
TOMLDocumentTest >> testAddTableArray [

	| doc |
	doc := TOMLDocument fromString: 'k=1'.
	doc at: #( 'servers' ) put: {
			(self tableWithX: 3).
			(self tableWithX: 4) }.
	self assert: doc contents equals: (String lf join: #( 'k=1' '[[servers]]' 'x = 3' '' '[[servers]]' 'x = 4' '' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testAppendAfterChangedFinalValue [

	| doc tables |
	doc := TOMLDocument fromString: (String lf join: #( '[[t]]' 'x=1' )).
	tables := (2 to: 4) collect: [ :n | self tableWithX: n ].
	doc at: #( t ) put: tables.
	self assert: doc contents equals: (String lf join: #( '[[t]]' 'x=2' '[[t]]' 'x = 3' '[[t]]' 'x = 4' '' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testAppendArrayTable [

	| doc |
	doc := self servers.
	doc at: #( 't' 3 ) put: (self tableWithX: 3).
	self assert: doc contents equals: (String lf join: {
				 self servers contents.
				 '[[t]]'.
				 'x = 3'.
				 '' })
]

{ #category : 'tests' }
TOMLDocumentTest >> testArrayTableErrors [

	| doc |
	doc := self servers.
	self should: [ doc at: #( 't' 4 ) put: Dictionary new ] raise: SubscriptOutOfBounds.
	self
		should: [ doc at: #( 't' 2 ) put: (self tableWithX: nil) ]
		raise: TOMLWriteError
		withExceptionDo: [ :e | self assert: e messageText equals: 'Unsupported value of class UndefinedObject at $.t[2].x' ].
	self assert: doc contents equals: self servers contents
]

{ #category : 'tests' }
TOMLDocumentTest >> testBatchChangesOnlyParseOnce [

	| doc tables |
	doc := TOMLCountingDocument fromString: self servers contents.
	tables := (3 to: 6) collect: [ :i | self tableWithX: i ].
	doc at: #( t ) put: tables.
	self assert: (doc at: #( t )) asArray equals: tables asArray.
	self assert: doc readCount equals: 2
]

{ #category : 'tests' }
TOMLDocumentTest >> testChangeNumberType [

	| doc table |
	doc := TOMLDocument fromString: (String lf join: #( '[s]' 'x=1' 'y=[1]' 'z=0.0' )).
	table := doc at: #( s ).
	table
		at: 'x' put: 1.0;
		at: 'y' put: #( 1.0 );
		at: 'z' put: -0.0.
	doc at: #( s ) put: table.
	self assert: doc contents equals: (String lf join: #( '[s]' 'x=1.0' 'y=[1.0]' 'z=-0.0' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testChangeOffsetAtSameInstant [

	| doc table |
	doc := TOMLDocument fromString: (String lf join: #( '[s]' 'when=1979-05-27 07:32:00Z' )).
	table := doc at: #( s ).
	table at: 'when' put: ((table at: 'when') offset: 1 hour).
	doc at: #( s ) put: table.
	self assert: doc contents equals: (String lf join: #( '[s]' 'when=1979-05-27T08:32:00+01:00' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testChangeTableCount [

	| doc |
	doc := self servers.
	doc at: #( 't' ) put: { (self tableWithX: 3) }.
	self assert: doc contents equals: (String lf join: #( '[[t]] # one' 'x=3 # c1' '' '' )).
	doc at: #( 't' ) put: {
			(self tableWithX: 4).
			(self tableWithX: 5) }.
	self assert: (doc at: #( 't' 2 'x' )) equals: 5
]

{ #category : 'tests' }
TOMLDocumentTest >> testCyclicTableEdit [

	| doc table |
	doc := TOMLDocument fromString: '[s]'.
	table := Dictionary new.
	table at: 'child' put: table.
	self should: [ doc at: #( s ) put: table ] raise: TOMLWriteError.
	self assert: doc contents equals: '[s]'
]

{ #category : 'tests' }
TOMLDocumentTest >> testDependentUpdate [

	| doc |
	doc := TOMLDocument fromString: 'v=1'.
	doc update: #changed.
	self assert: doc contents equals: 'v=1'
]

{ #category : 'tests' }
TOMLDocumentTest >> testDottedAndRepeated [

	| doc |
	doc := TOMLDocument fromString: (String lf join: #( 'a.b=1' '[[t]]' 'x=1' '[[t]]' 'x=2' )).
	doc
		at: #( 't' 2 'x' ) put: 9;
		at: #( 'a' 'c' ) put: 3.
	self assert: doc contents equals: (String lf join: #( 'a.c = 3' 'a.b=1' '[[t]]' 'x=1' '[[t]]' 'x=9' )).
	doc remove: #( 't' ).
	self assert: doc contents equals: (String lf join: #( 'a.c = 3' 'a.b=1' '' ))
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
	doc
		at: #( 'v' 'b' ) put: 3;
		remove: #( 'v' 'a' ).
	self assert: doc contents equals: 'v = { b=3} # note'.
	doc at: #( 'v' 'c' ) put: false.
	self deny: (doc at: #( 'v' 'c' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testInsertKeysAndSectionAtSamePosition [

	| doc table |
	doc := TOMLDocument fromString: '[s]'.
	table := OrderedDictionary new
		         at: 'child' put: (self tableWithX: 1);
		         at: 'port' put: 2;
		         yourself.
	doc at: #( s ) put: table.
	self assert: doc contents equals: (String lf join: #( '[s]' 'port = 2' '[s.child]' 'x = 1' '' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testInvalidArrayUpdateIsAtomic [

	| doc |
	doc := self servers.
	self
		should: [
				doc at: #( 't' ) put: {
						(self tableWithX: 3).
						(self tableWithX: nil) } ]
		raise: TOMLWriteError
		withExceptionDo: [ :e | self assert: e messageText equals: 'Unsupported value of class UndefinedObject at $.t[2].x' ].
	self assert: doc contents equals: self servers contents
]

{ #category : 'tests' }
TOMLDocumentTest >> testMultilineValue [

	| doc |
	doc := TOMLDocument fromString: (String lf join: #( '# keep' 'a.b = """old' 'text"""  # trailing' '' 'x = 1' )).
	doc at: #( 'a' 'b' ) put: 10.
	self assert: doc contents equals: (String lf join: #( '# keep' 'a.b = 10  # trailing' '' 'x = 1' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testNestedArrayTable [

	| doc |
	doc := TOMLDocument fromString: (String crlf join: #( '[[a]]' '[[a.b]]' 'x=1' '[a.b.child]' 'n=1' '[[a]] # second'
	           'y=1' )).
	doc at: #( 'a' 1 'b' 2 ) put: (self tableWithX: 2).
	self assert: (doc at: #( 'a' 1 'b' 2 'x' )) equals: 2.
	doc remove: #( 'a' 1 'b' 1 ).
	self assert: doc contents equals: (String crlf join: #( '[[a]]' '[[a.b]]' 'x = 2' '[[a]] # second' 'y=1' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testNestedCopy [

	| doc table |
	doc := TOMLDocument fromString: 'v = { items = ["abc"] }'.
	table := doc at: #( 'v' ).
	(table at: 'items') first at: 1 put: $z.
	self assert: (doc at: #( 'v' 'items' 1 )) equals: 'abc'
]

{ #category : 'tests' }
TOMLDocumentTest >> testPutBackDottedAndInlineTables [

	| doc table source |
	source := String lf join: #( '[s]' 'a.b = 0xff' 'v = {x=1, y=0xf} # keep' ).
	doc := TOMLDocument fromString: source.
	table := doc at: #( s ).
	(table at: 'v') at: 'x' put: 2.
	doc at: #( s ) put: table.
	self assert: doc contents equals: (source copyReplaceAll: 'x=1' with: 'x=2')
]

{ #category : 'tests' }
TOMLDocumentTest >> testPutBackRepeatedTables [

	| source doc tables |
	source := String lf join: #( '[[s]]' 'items = [' ' 1, # one' ']' '[[s]]' 'mask=0xff' ).
	doc := TOMLCountingDocument fromString: source.
	tables := doc at: #( s ).
	tables second at: 'port' put: 2.
	doc at: #( s ) put: tables.
	self assert: doc contents equals: (source copyReplaceAll: 'mask' with: (String lf join: #( 'port = 2' 'mask' ))).
	self assert: doc readCount equals: 2
]

{ #category : 'tests' }
TOMLDocumentTest >> testPutBackTable [

	| source doc table |
	source := String crlf join:
		          #( '[s]' 'port = 1' 'mask=0xFF' 'items = [' ' 1, # one' ']' 'when = 1979-05-27 07:32:00Z'
		             'path = ''C:\dir''' 'text = """one' 'two"""' 'big = 1_000_000' 'f = +nan' ).
	doc := TOMLCountingDocument fromString: source.
	table := doc at: #( s ).
	doc at: #( s ) put: table.
	self assert: doc utf8Contents equals: source utf8Encoded.
	self assert: doc readCount equals: 1.
	table at: 'port' put: 2.
	doc at: #( s ) put: table.
	self assert: doc contents equals: (source copyReplaceAll: 'port = 1' with: 'port = 2').
	self assert: doc readCount equals: 2
]

{ #category : 'tests' }
TOMLDocumentTest >> testRemoveArrayTable [

	| doc |
	doc := self servers.
	doc remove: #( 't' 2 ).
	self assert: doc contents equals: (String lf join: #( '[[t]] # one' 'x=1 # c1' '' '' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testRemoveTableAndDescendants [

	| doc |
	doc := TOMLDocument fromString: (String crlf join: #( '# keep' '[a]' 'k=1' '' '[x]' 'v=2' '[a.y]' 'k=3' '# keep too' )).
	doc remove: #( 'a' ).
	self assert: doc contents equals: (String crlf join: #( '# keep' '' '[x]' 'v=2' '# keep too' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testReplace [

	| doc source |
	source := String streamContents: [ :out |
			          out
				          nextPut: (Character value: 16rFEFF);
				          nextPutAll: '# start';
				          crlf;
				          nextPutAll: '  "a.b"  =  0xFF # keep';
				          lf;
				          nextPutAll: 'x=1' ].
	doc := TOMLDocument fromUTF8: source utf8Encoded.
	self assert: doc utf8Contents equals: source utf8Encoded.
	doc at: #( 'a.b' ) put: 'é'.
	self assert: doc contents equals: (source copyReplaceAll: '0xFF' with: '"é"')
]

{ #category : 'tests' }
TOMLDocumentTest >> testReplaceArrayTable [

	| doc |
	doc := self servers.
	doc at: #( 't' 2 ) put: (self tableWithX: 9).
	self assert: doc contents equals: (String lf join: #( '[[t]] # one' 'x=1 # c1' '' '[[t]] # two' 'x=9 # c2' ))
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
	doc := TOMLDocument fromString: (String crlf join: #( '[a] # section' 'old=1' '' '[b]' 'keep=2' '[a.child]' 'n=3' )).
	doc at: #( 'a' ) put: (Dictionary new
			 at: 'new' put: 4;
			 yourself).
	self assert: doc contents equals: (String crlf join: #( '[a] # section' 'new = 4' '' '[b]' 'keep=2' '' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testReplaceTableArray [

	| doc |
	doc := self servers.
	doc at: #( 't' ) put: {
			(self tableWithX: 3).
			(self tableWithX: 4) }.
	self assert: doc contents equals: (String lf join: #( '[[t]] # one' 'x=3 # c1' '' '[[t]] # two' 'x=4 # c2' ))
]

{ #category : 'tests' }
TOMLDocumentTest >> testSetAndAddTable [

	| doc |
	doc := TOMLDocument fromString: '[a.b]'.
	doc at: #( 'a' 'b' ) put: (Dictionary new
			 at: 'v' put: 1;
			 yourself).
	self assert: doc contents equals: (String lf join: #( '[a.b]' 'v = 1' '' )).
	doc
		at: #( 'extra' ) put: Dictionary new;
		at: #( 'extra' 'v' ) put: 2.
	self assert: (doc at: #( 'extra' 'v' )) equals: 2
]

{ #category : 'tests' }
TOMLDocumentTest >> testShorterFile [

	| file doc |
	file := FileSystem memory root / 'settings.toml'.
	(TOMLDocument fromString: 'x=123') writeTo: file.
	doc := TOMLDocument on: file.
	doc
		at: #( 'x' ) put: 2;
		writeTo: file.
	self assert: (TOMLDocument on: file) contents equals: 'x=2'
]
