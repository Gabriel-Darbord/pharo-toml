"
I check the positions and the kinds of the tokens that TOMLSyntaxReader keeps.

TOMLSyntaxReaderTest suite run.
"
Class {
	#name : 'TOMLSyntaxReaderTest',
	#superclass : 'TestCase',
	#category : 'TOML-Tests',
	#package : 'TOML-Tests'
}

{ #category : 'private' }
TOMLSyntaxReaderTest >> describe: aRootNode [
	"Answer one line of text for each child."

	^ aRootNode children
		  collect: [ :each |
				  each isLineBreak
					  ifTrue: [ each count ]
					  ifFalse: [
							  each comment
								  ifNil: [ self textOf: each in: aRootNode ]
								  ifNotNil: [ :comment | (self textOf: each in: aRootNode) -> (self textOf: comment in: aRootNode) ] ] ]
		  as: Array
]

{ #category : 'private' }
TOMLSyntaxReaderTest >> does: aString match: anotherString [

	^ (TOMLSyntaxReader parse: aString) matches: (TOMLSyntaxReader parse: anotherString)
]

{ #category : 'private' }
TOMLSyntaxReaderTest >> lines: strings [

	^ String lf join: strings
]

{ #category : 'private' }
TOMLSyntaxReaderTest >> rootWith: nodes in: aRootNode [

	| root |
	root := TOMLRootNode new.
	root source: aRootNode source newline: nil.
	nodes do: [ :each | root children add: each ].
	^ root
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testByteOrderMarkAndLineEnding [

	| root |
	root := TOMLSyntaxReader parse: (Character value: 16rFEFF) asString , 'a=1' , String crlf , 'b=2' , String lf.
	self assert: root start equals: 2.
	self assert: root newline equals: String crlf
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testCommentsAroundCommas [
	"Every comment stays. One after a comma belongs to the item before the comma, unless this item has a comment."

	| root array |
	root := TOMLSyntaxReader parse: (self lines: #( 'a = [1 # one' ', # two' '2' ', # three' ']' )).
	array := root children first value.
	self assert: (self describe: (self rootWith: array children in: root)) equals: {
			('1' -> '# one').
			1.
			'# two'.
			1.
			('2' -> '# three').
			1 }
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testInlineTableOnSeveralLines [

	| root table |
	root := TOMLSyntaxReader parse: (self lines: #( 't = { # open' '  a = 1, # one' '' '  b = [2], # two' '}' )).
	table := root children first value.
	self assert: table holdsComment.
	self assert: table holdsLineBreak.
	self assert: (self describe: (self rootWith: table children in: root)) equals: {
			'# open'.
			1.
			('a = 1' -> '# one').
			2.
			('b = [2]' -> '# two').
			1 }
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testInvalidDocuments [
	"The syntax reader refuses what TOMLReader refuses, at the same place."

	#( 'a=1 b=2' 'a=1\na=2' '[t]\n[t]' 'a=[1 2]' 'a={b=1,,}' 'a="' '[[t]]\n[t]' 'a.b=1\n[a]' 'x=01' ) do: [ :each |
			| text expected actual |
			text := each copyReplaceAll: '\n' with: String lf.
			expected := [ TOMLReader parse: text ]
				            on: TOMLParseError
				            do: [ :error | error messageText ].
			actual := [ TOMLSyntaxReader parse: text ]
				          on: TOMLParseError
				          do: [ :error | error messageText ].
			self assert: actual equals: expected ]
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testKeysKeepTheirSpelling [

	| root header entry |
	root := TOMLSyntaxReader parse: (self lines: #( '[[ a."b" ]]' '''c'' . d = 1' )).
	header := root children first.
	self assert: header isRepeated.
	self assert: (header keys collect: [ :each | self textOf: each in: root ] as: Array) equals: #( 'a' '"b"' ).
	self assert: header path asArray equals: #( 'a' 'b' ).
	entry := root children last.
	self assert: (entry keys collect: [ :each | self textOf: each in: root ] as: Array) equals: #( '''c''' 'd' )
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testLinesOfDocument [

	| root |
	root := TOMLSyntaxReader parse: (self lines: #( '# top' '' '' 'a = 0x1F # hex' '	[ t . "u" ]# [x]' 'b.c=''#''' )).
	self assert: (self describe: root) equals: {
			'# top'.
			3.
			('a = 0x1F' -> '# hex').
			1.
			('[ t . "u" ]' -> '# [x]').
			1.
			'b.c=''#''' }
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testMatches [

	| original |
	original := self lines: #( 'a = [1, 2] # c' 'b = 1' ).
	self assert: (self does: original match: (self lines: #( 'a=[1,' '2,]# c' '' 'b=1' ))).
	#( #( 'a=[1, 2]#c' 'b=1' ) #( 'a = [2, 1] # c' 'b = 1' ) #( 'a = [1, 2]' 'b = 1 # c' ) #( 'a = [1, 2] # c' 'b = 0x1' )
	   #( 'a = [1, 2]' '# c' 'b = 1' ) #( 'b = 1' 'a = [1, 2] # c' ) #( 'a = [1, 2] # c' '"b" = 1' ) ) do: [ :each |
		self deny: (self does: original match: (self lines: each)) ]
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testRepeatedTables [

	| root |
	root := TOMLSyntaxReader parse: (self lines: #( '[[t]]' 'x=1' '[[t]]' 'x=1' '[t.u]' )).
	self assert: ((root children select: #isHeader thenCollect: #start) as: Array) equals: #( 1 11 21 )
]

{ #category : 'tests' }
TOMLSyntaxReaderTest >> testStringsAreOneToken [

	| root text |
	text := '"""' , String crlf , '# no comment ]' , String lf , '"""'.
	root := TOMLSyntaxReader parse: 's = ' , text , '# yes'.
	self assert: (self textOf: root children first value in: root) equals: text.
	self assert: root children size equals: 1.
	self assert: root newline isNil
]

{ #category : 'private' }
TOMLSyntaxReaderTest >> textOf: aNode in: aRootNode [

	^ aRootNode source copyFrom: aNode start to: aNode stop
]
