"
A piece of a TOML document with its place in the source. Indexes include both ends. A comment on the same line belongs to the node before it.

My subclasses cover the parts that a layout moves or keeps. Read a document into nodes with TOMLSyntaxReader.

((TOMLSyntaxReader parse: 'port = 80 # local') children first) comment start.
"
Class {
	#name : 'TOMLSyntaxNode',
	#superclass : 'Object',
	#instVars : [
		'start',
		'stop',
		'comment'
	],
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'instance creation' }
TOMLSyntaxNode class >> from: first to: last [

	^ self new from: first to: last
]

{ #category : 'accessing' }
TOMLSyntaxNode >> comment [
	"The comment that follows me on my last line, or nil."

	^ comment
]

{ #category : 'accessing' }
TOMLSyntaxNode >> comment: aCommentNode [

	comment := aCommentNode
]

{ #category : 'private' }
TOMLSyntaxNode >> contentMatches: aNode in: source with: otherSource [
	"Compare the characters. Subclasses with structure compare their parts."

	| offset |
	stop - start = (aNode stop - aNode start) ifFalse: [ ^ false ].
	offset := aNode start - start.
	start to: stop do: [ :i | (source at: i) = (otherSource at: i + offset) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'testing' }
TOMLSyntaxNode >> endsGroup [
	"Does the layout before me not depend on the layout after me?"

	^ false
]

{ #category : 'testing' }
TOMLSyntaxNode >> endsGroupIn: aStyle [
	"Do I still separate the items around me after the layout?"

	^ self endsGroup
]

{ #category : 'initialization' }
TOMLSyntaxNode >> from: first to: last [

	start := first.
	stop := last
]

{ #category : 'testing' }
TOMLSyntaxNode >> isBroken [
	"Is there a line break inside me, outside strings?"

	^ false
]

{ #category : 'testing' }
TOMLSyntaxNode >> isComment [

	^ false
]

{ #category : 'testing' }
TOMLSyntaxNode >> isCommented [
	"Is there a comment inside me? The comment after me does not count."

	^ false
]

{ #category : 'testing' }
TOMLSyntaxNode >> isContainer [

	^ false
]

{ #category : 'testing' }
TOMLSyntaxNode >> isHeader [

	^ false
]

{ #category : 'testing' }
TOMLSyntaxNode >> isItem [

	^ true
]

{ #category : 'testing' }
TOMLSyntaxNode >> isLineBreak [

	^ false
]

{ #category : 'formatting' }
TOMLSyntaxNode >> layoutIn: aLayout [

	aLayout putValue: self
]

{ #category : 'formatting' }
TOMLSyntaxNode >> layoutIn: aLayout row: rows [
	"Write me on my own line in a container."

	self layoutIn: aLayout
]

{ #category : 'private' }
TOMLSyntaxNode >> matchAll: nodes with: otherNodes in: source with: otherSource [

	nodes size = otherNodes size ifFalse: [ ^ false ].
	nodes with: otherNodes do: [ :a :b | (a matches: b in: source with: otherSource) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'comparing' }
TOMLSyntaxNode >> matches: aNode in: source with: otherSource [
	"Do both nodes hold the same tokens and comments, in the same order and structure? Layout does not count."

	self class = aNode class ifFalse: [ ^ false ].
	comment
		ifNil: [ aNode comment ifNotNil: [ ^ false ] ]
		ifNotNil: [ (aNode comment isNotNil and: [ comment matches: aNode comment in: source with: otherSource ]) ifFalse: [ ^ false ] ].
	^ self contentMatches: aNode in: source with: otherSource
]

{ #category : 'accessing' }
TOMLSyntaxNode >> start [

	^ start
]

{ #category : 'accessing' }
TOMLSyntaxNode >> stop [

	^ stop
]
