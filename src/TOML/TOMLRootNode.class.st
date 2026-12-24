"
A whole document. Its items are headers and entries in source order. A header does not contain its entries, because a table can continue after another one. I start after a byte-order mark and stop at the last character of the source.

I also translate a position or a header into the lines of a selection.

(TOMLSyntaxReader parse: 'a = 1', String lf, 'b = 2') linesFrom: 7 to: 7.
"
Class {
	#name : 'TOMLRootNode',
	#superclass : 'TOMLContainerNode',
	#instVars : [
		'source',
		'newline'
	],
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'selecting' }
TOMLRootNode >> contextAt: lines style: aStyle [
	"Answer the indexes of the first and last child that a layout of these lines must visit. Alignment stops at headers and blank lines."

	| first last ends |
	ends := [ :i | (children at: i) endsGroupIn: aStyle ].
	first := self indexOfLineAt: lines first.
	last := self indexOfLineAt: (lines last max: lines first).
	[ first = 1 or: [ (ends value: first) or: [ ends value: first - 1 ] ] ] whileFalse: [ first := first - 1 ].
	[ last = children size or: [ ends value: last ] ] whileFalse: [ last := last + 1 ].
	(last < children size and: [ (children at: last) isLineBreak not ]) ifTrue: [ last := last + 1 ].
	^ first -> last
]

{ #category : 'private' }
TOMLRootNode >> firstCommentAbove: header [

	| index |
	index := header.
	[ index > 2 and: [ (children at: index - 1) endsGroup not and: [ (children at: index - 2) isComment ] ] ] whileTrue: [
		index := index - 2 ].
	^ index
]

{ #category : 'selecting' }
TOMLRootNode >> indexOfLineAt: position [
	"Answer the index of the child on this line. Indentation belongs to the item after it."

	| index child |
	index := (children findBinaryIndex: [ :each | position - each start ] do: [ :found | found ] ifNone: [ :low :high | low ]) max: 1.
	child := children at: index.
	child isLineBreak ifFalse: [ ^ index ].
	position > child stop ifTrue: [ ^ index + 1 min: children size ].
	^ (index > 1 and: [ position <= child firstStop ])
		  ifTrue: [ index - 1 ]
		  ifFalse: [ index ]
]

{ #category : 'private' }
TOMLRootNode >> lastIndexInSectionFrom: first [

	| next last |
	next := first + 1.
	[ next <= children size and: [ (children at: next) isHeader not ] ] whileTrue: [ next := next + 1 ].
	last := (next > children size
		         ifTrue: [ next ]
		         ifFalse: [ self firstCommentAbove: next ]) - 1.
	^ (last > 0 and: [ (children at: last) isLineBreak ])
		  ifTrue: [ last - 1 ]
		  ifFalse: [ last ]
]

{ #category : 'selecting' }
TOMLRootNode >> lineStartOf: index [
	"Blank lines start after the line break that ends the line before them."

	| child |
	index = 1 ifTrue: [ ^ start ].
	child := children at: index.
	^ (child isLineBreak
		   ifTrue: [ child firstStop ]
		   ifFalse: [ (children at: index - 1) stop ]) + 1
]

{ #category : 'selecting' }
TOMLRootNode >> lineStopOf: index [

	index = children size ifTrue: [ ^ stop ].
	^ (children at: index) isLineBreak
		  ifTrue: [ (children at: index) stop ]
		  ifFalse: [ (children at: index + 1) firstStop ]
]

{ #category : 'selecting' }
TOMLRootNode >> linesFrom: first to: last [
	"Grow an interval of characters to whole lines, and to every line of an entry that has several. An empty interval selects the line at its start."

	(first between: 1 and: source size + 1) ifFalse: [ source errorSubscriptBounds: first ].
	(last between: first - 1 and: source size) ifFalse: [ source errorSubscriptBounds: last ].
	children ifEmpty: [ ^ start to: stop ].
	^ (self lineStartOf: (self indexOfLineAt: (first min: stop))) to:
	  (self lineStopOf: (self indexOfLineAt: ((last max: first) min: stop)))
]

{ #category : 'testing' }
TOMLRootNode >> matches: aRootNode [
	"Do both documents hold the same definitions, values and comments? Layout does not count."

	^ self matches: aRootNode in: source with: aRootNode source
]

{ #category : 'accessing' }
TOMLRootNode >> newline [
	"The first line ending outside a string, or nil in a document without one."

	^ newline
]

{ #category : 'selecting' }
TOMLRootNode >> rootSectionLines [
	"Select everything before the first header and its comments, or answer nil if there is nothing."

	| first last |
	first := children findFirst: [ :each | each isLineBreak not ].
	(first = 0 or: [ (children at: first) isHeader ]) ifTrue: [ ^ nil ].
	last := self lastIndexInSectionFrom: first.
	^ last < first ifFalse: [ (self lineStartOf: first) to: (self lineStopOf: last) ]
]

{ #category : 'selecting' }
TOMLRootNode >> sectionLinesAt: position [
	"Select a header, the comments attached above it and its own content. The comments above the next header belong to that header."

	| header |
	header := self indexOfLineAt: position.
	^ (self lineStartOf: (self firstCommentAbove: header)) to: (self lineStopOf: (self lastIndexInSectionFrom: header))
]

{ #category : 'accessing' }
TOMLRootNode >> source [

	^ source
]

{ #category : 'initialization' }
TOMLRootNode >> source: aString newline: aLineEnding [

	source := aString.
	newline := aLineEnding
]
