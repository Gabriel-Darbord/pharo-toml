"
Read a TOML document into syntax nodes that keep the comments, the line breaks and the place of each value. My superclass does the parsing, so I accept and refuse the same documents with the same error positions.

(TOMLSyntaxReader parse: 'port = 80 # local') children size.
"
Class {
	#name : 'TOMLSyntaxReader',
	#superclass : 'TOMLReader',
	#instVars : [
		'container',
		'keys',
		'path',
		'value',
		'lineItem',
		'newline'
	],
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'private' }
TOMLSyntaxReader >> addItem: aNode [

	container addItem: aNode.
	lineItem := aNode
]

{ #category : 'reading' }
TOMLSyntaxReader >> parse: aString [
	"Answer the document as a TOMLRootNode."

	| tree first |
	container := tree := TOMLRootNode new.
	super parse: aString.
	first := (aString beginsWith: (Character value: 16rFEFF) asString)
		         ifTrue: [ 2 ]
		         ifFalse: [ 1 ].
	^ tree
		  source: aString newline: newline;
		  from: first to: aString size;
		  yourself
]

{ #category : 'values' }
TOMLSyntaxReader >> readArray [

	^ self readInto: TOMLArrayNode new with: [ super readArray ]
]

{ #category : 'values' }
TOMLSyntaxReader >> readArrayItem [

	| item |
	item := super readArrayItem.
	self addItem: value.
	^ item
]

{ #category : 'tables' }
TOMLSyntaxReader >> readHeader [

	| first repeated |
	first := stream position.
	repeated := stream peek = $[.
	keys := OrderedCollection new.
	path := OrderedCollection new.
	super readHeader.
	self addItem: (TOMLHeaderNode new
			 keys: keys path: path repeated: repeated;
			 from: first to: stream position).
	path := nil
]

{ #category : 'values' }
TOMLSyntaxReader >> readInlineTable [

	^ self readInto: TOMLInlineTableNode new with: [ super readInlineTable ]
]

{ #category : 'private' }
TOMLSyntaxReader >> readInto: aContainer with: aBlock [
	"The opening delimiter was read just before."

	| outer first result |
	outer := container.
	first := stream position.
	container := aContainer.
	lineItem := nil.
	result := aBlock value.
	container := outer.
	value := aContainer
		         from: first to: stream position;
		         yourself.
	^ result
]

{ #category : 'keys' }
TOMLSyntaxReader >> readKey [

	| first key |
	first := stream position + 1.
	key := super readKey.
	keys add: (TOMLTokenNode from: first to: stream position).
	path ifNotNil: [ path add: key ].
	^ key
]

{ #category : 'tables' }
TOMLSyntaxReader >> readPairInto: table [
	"An entry inside an inline table must not change the keys of the entry around it."

	| first outerKeys names |
	first := stream position + 1.
	outerKeys := keys.
	keys := names := OrderedCollection new.
	super readPairInto: table.
	keys := outerKeys.
	self addItem: (TOMLEntryNode new
			 keys: names value: value;
			 from: first to: stream position)
]

{ #category : 'values' }
TOMLSyntaxReader >> readValue [

	| first result |
	first := stream position + 1.
	value := nil.
	result := super readValue.
	value ifNil: [ value := TOMLTokenNode from: first to: stream position ].
	^ result
]

{ #category : 'scanning' }
TOMLSyntaxReader >> skipComment [

	| first node |
	first := stream position + 1.
	super skipComment.
	stream position < first ifTrue: [ ^ self ].
	node := TOMLCommentNode from: first to: stream position.
	(lineItem isNotNil and: [ lineItem comment isNil ])
		ifTrue: [ container attach: node to: lineItem ]
		ifFalse: [ container addComment: node ]
]

{ #category : 'scanning' }
TOMLSyntaxReader >> skipLineEnd [

	| first |
	first := stream position + 1.
	super skipLineEnd ifFalse: [ ^ false ].
	newline ifNil: [ newline := source copyFrom: first to: stream position ].
	container addLineBreakFrom: first to: stream position.
	lineItem := nil.
	^ true
]

{ #category : 'scanning' }
TOMLSyntaxReader >> skipSeparator [

	super skipSeparator.
	lineItem := container itemAtSeparator
]
