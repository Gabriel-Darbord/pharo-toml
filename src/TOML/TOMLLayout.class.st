"
Lay out the syntax nodes of a document in a style and answer the edits that produce the layout.

I write a sequence of tokens and, between them, pieces of layout: white space, line breaks and punctuation. The tokens are the keys, values and comments of the source, in source order. I only compare the pieces between two tokens with the text between them in the source, and answer an edit where they differ. An edit can therefore not change a key, a value or a comment.

An empty token marks the start and the end of each line. It keeps the edits of a line apart from those of the next line, so that a selection can take whole lines.

I write an entry on as few lines as the style allows. If a line is then too long, I go back and write the entry again with its arrays expanded.

(TOMLLayout new style: TOMLFormatStyle new root: (TOMLSyntaxReader parse: 'a=1')) edits.
"
Class {
	#name : 'TOMLLayout',
	#superclass : 'Object',
	#instVars : [
		'style',
		'root',
		'source',
		'newline',
		'index',
		'level',
		'tables',
		'commentLevel',
		'group',
		'forced',
		'column',
		'longest',
		'breaks',
		'pieces',
		'starts',
		'stops',
		'marks',
		'indents'
	],
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}

{ #category : 'edits' }
TOMLLayout >> collectEditsFrom: position [

	| edits next mark |
	edits := OrderedCollection new.
	next := position.
	mark := 0.
	1 to: starts size do: [ :i |
			| first last |
			first := starts at: i.
			last := marks at: i.
			(self
				 source: next
				 to: first - 1
				 matches: mark + 1
				 to: last) ifFalse: [ edits add: (self editFrom: next to: first - 1 with: (self textFrom: mark + 1 to: last)) ].
			next := (stops at: i) + 1.
			mark := last ].
	^ edits
]

{ #category : 'edits' }
TOMLLayout >> editFrom: first to: last with: text [
	"Leave out what both texts have in common at the start and at the end."

	| same start stop size |
	same := last - first + 1 min: text size.
	start := 0.
	[ start < same and: [ (source at: first + start) = (text at: start + 1) ] ] whileTrue: [ start := start + 1 ].
	size := text size.
	stop := 0.
	[ stop < (same - start) and: [ (source at: last - stop) = (text at: size - stop) ] ] whileTrue: [ stop := stop + 1 ].
	^ (first + start to: last - stop) -> (text copyFrom: start + 1 to: size - stop)
]

{ #category : 'layout' }
TOMLLayout >> edits [

	^ self editsFromChild: 1 to: root children size
]

{ #category : 'layout' }
TOMLLayout >> editsFor: lines [
	"Answer only the edits inside these lines. The lines around them take part in the alignment."

	| context |
	root children ifEmpty: [ ^ self edits ].
	context := root contextAt: lines style: style.
	^ (self editsFromChild: context key to: context value) select: [ :edit | self is: edit key in: lines ]
]

{ #category : 'layout' }
TOMLLayout >> editsFromChild: first to: last [
	"Answer associations from a range of the source to its new text, in source order."

	self enterHeadersBefore: first.
	first to: last do: [ :i |
			index := i.
			(root children at: i) layoutLineIn: self ].
	self endGroup.
	last = root children size ifTrue: [ self finishDocument ].
	^ self collectEditsFrom: (first <= 1
			   ifTrue: [ root start ]
			   ifFalse: [
					   (root children at: first) isLineBreak
						   ifTrue: [ (root children at: first) start ]
						   ifFalse: [ root lineStartOf: first ] ])
]

{ #category : 'lines' }
TOMLLayout >> endGroup [
	"Nothing after this point changes the layout before it."

	self endRows.
	commentLevel := nil
]

{ #category : 'private' }
TOMLLayout >> endRows [

	group ifNil: [ ^ self ].
	group alignIn: self.
	group := nil
]

{ #category : 'private' }
TOMLLayout >> enterHeadersBefore: first [

	1 to: first - 1 do: [ :i |
			| child |
			child := root children at: i.
			child isHeader ifTrue: [
					index := i.
					self enterTable: child ] ]
]

{ #category : 'private' }
TOMLLayout >> enterTable: header [

	level := self levelIn: header.
	style indentTables ifTrue: [ tables record: header path level: level order: index ]
]

{ #category : 'lines' }
TOMLLayout >> finishDocument [
	"Drop the blank lines at the end. A document without items stays empty. The empty tokens keep the last lines apart from the last entry, so that a selection without them can still format the entry."

	(root children isNotEmpty and: [ root children last isLineBreak ]) ifTrue: [ self markAt: root children last start ].
	(style trailingNewline and: [ root children anySatisfy: [ :each | each isLineBreak not ] ]) ifTrue: [
			self putLineBreaks: 1.
			root children last isLineBreak ifTrue: [ self markAt: root children last firstStop + 1 ] ].
	self markAt: root stop + 1
]

{ #category : 'private' }
TOMLLayout >> forgetPiecesAfter: pieceCount tokensAfter: tokenCount [

	pieces removeLast: pieces size - pieceCount.
	{
		starts.
		stops.
		marks } do: [ :each | each removeLast: each size - tokenCount ]
]

{ #category : 'writing' }
TOMLLayout >> indent: anInteger [

	[ indents size > anInteger ] whileFalse: [ indents add: indents last , style indentString ].
	self put: (indents at: anInteger + 1)
]

{ #category : 'private' }
TOMLLayout >> is: range in: lines [
	"An insertion after the last line belongs to the next one, except at the end of the document."

	^ range first >= lines first and: [ range last <= lines last and: [ range first <= lines last or: [ lines last = source size ] ] ]
]

{ #category : 'private' }
TOMLLayout >> isMultiline: node [

	| quote |
	node stop - node start < 6 ifTrue: [ ^ false ].
	quote := source at: node start.
	^ ('"''' includes: quote) and: [ (source at: node start + 1) = quote and: [ (source at: node start + 2) = quote ] ]
]

{ #category : 'private' }
TOMLLayout >> itemWithoutCommaIn: nodes [
	"Answer the last item when the style ends it without a comma, or nil."

	style arrayTrailingComma ifTrue: [ ^ nil ].
	^ nodes reverse detect: #isItem ifNone: [ nil ]
]

{ #category : 'private' }
TOMLLayout >> joinsLinesAt: i [
	"Is this child a line break between two lines of the same group?"

	^ i < root children size and: [ ((root children at: i) endsGroupIn: style) not ]
]

{ #category : 'values' }
TOMLLayout >> layoutArray: node [
	"Without compact arrays, Taplo writes both spaces in an empty array too."

	(forced or: [ node isCommented or: [ node isBroken and: [ style arrayAutoCollapse not ] ] ])
		ifTrue: [ self putLines: node open: '[' close: ']' ]
		ifFalse: [
				self
					putItems: node
					open: '['
					close: ']'
					spaced: style compactArrays not ]
]

{ #category : 'lines' }
TOMLLayout >> layoutCommentLine: node [
	"All the lines of a comment align with what follows it without a blank line."

	self endRows.
	commentLevel ifNil: [ commentLevel := self levelOfCommentsFrom: index ].
	self indent: commentLevel.
	self putToken: node
]

{ #category : 'values' }
TOMLLayout >> layoutEntry: node in: rows [
	"Only entries on their own lines are in a group of rows."

	self putKeys: node keys.
	rows ifNotNil: [
			style alignEntries ifTrue: [
					pieces add: ''.
					rows addKeyWidth: column pad: pieces size ] ].
	self put: (style compactEntries
			 ifTrue: [ '=' ]
			 ifFalse: [ ' = ' ]).
	node value layoutIn: self
]

{ #category : 'lines' }
TOMLLayout >> layoutHeader: node [

	self endGroup.
	self indent: (self levelOf: node).
	self put: (node isRepeated
			 ifTrue: [ '[[' ]
			 ifFalse: [ '[' ]).
	self putKeys: node keys.
	self put: (node isRepeated
			 ifTrue: [ ']]' ]
			 ifFalse: [ ']' ]).
	node comment ifNotNil: [ :comment |
			self put: ' '.
			self putToken: comment ].
	self enterTable: node
]

{ #category : 'values' }
TOMLLayout >> layoutInlineTable: node [
	"TOML 1.0 has no line breaks here. Never add the first one."

	| outer |
	outer := forced.
	forced := outer and: [ style inlineTableExpand ].
	(node holdsComment or: [ node holdsLineBreak and: [ outer or: [ style arrayAutoCollapse not ] ] ])
		ifTrue: [ self putLines: node open: '{' close: '}' ]
		ifFalse: [
				self
					putItems: node
					open: '{'
					close: '}'
					spaced: (style compactInlineTables or: [ node isEmpty ]) not ].
	forced := outer
]

{ #category : 'lines' }
TOMLLayout >> layoutLineBreaks: node [

	(node endsGroupIn: style) ifTrue: [ self endGroup ].
	index = root children size ifTrue: [ ^ self ].
	self putLineBreaks: (node count min: style allowedBlankLines + 1) at: node
]

{ #category : 'lines' }
TOMLLayout >> layoutLineEntry: node [
	"Go back and expand the arrays when a line is too long. A key, a string or a number cannot get shorter."

	| pieceCount tokenCount |
	commentLevel := nil.
	group ifNil: [ group := self newGroup ].
	pieceCount := pieces size.
	tokenCount := starts size.
	self writeLineEntry: node.
	(style arrayAutoExpand and: [ longest > style columnWidth and: [ node value isContainer ] ]) ifFalse: [ ^ self ].
	self forgetPiecesAfter: pieceCount tokensAfter: tokenCount.
	group removeLastRow.
	forced := true.
	self writeLineEntry: node.
	forced := false
]

{ #category : 'private' }
TOMLLayout >> levelIn: header [
	"Answer the level of the entries in this table."

	| default |
	default := style indentEntries
		           ifTrue: [ 1 ]
		           ifFalse: [ 0 ].
	^ style indentTables
		  ifTrue: [ tables levelOf: header path default: default ]
		  ifFalse: [ default ]
]

{ #category : 'private' }
TOMLLayout >> levelOf: header [
	"Answer the level of the header itself and of the comments above it."

	^ (self levelIn: header) - (style indentEntries
		   ifTrue: [ 1 ]
		   ifFalse: [ 0 ])
]

{ #category : 'private' }
TOMLLayout >> levelOfCommentsFrom: first [

	| next |
	next := first + 1.
	[ (self joinsLinesAt: next) and: [ (root children at: next + 1) isComment ] ] whileTrue: [ next := next + 2 ].
	^ ((self joinsLinesAt: next) and: [ (root children at: next + 1) isHeader ])
		  ifTrue: [ self levelOf: (root children at: next + 1) ]
		  ifFalse: [ level ]
]

{ #category : 'writing' }
TOMLLayout >> markAt: position [
	"Add an empty token, so that no edit crosses this position."

	starts add: position.
	stops add: position - 1.
	marks add: pieces size
]

{ #category : 'private' }
TOMLLayout >> newGroup [

	^ TOMLRowGroup new
		  style: style;
		  yourself
]

{ #category : 'aligning' }
TOMLLayout >> noteWidth: width [

	longest := longest max: width
]

{ #category : 'aligning' }
TOMLLayout >> pad: pieceIndex by: count [

	count > 0 ifTrue: [ pieces at: pieceIndex put: (String new: count withAll: Character space) ]
]

{ #category : 'writing' }
TOMLLayout >> put: aString [
	"Add layout without a line break."

	aString isEmpty ifTrue: [ ^ self ].
	pieces add: aString.
	column := column + aString size
]

{ #category : 'private' }
TOMLLayout >> putItems: node open: open close: close spaced: aBoolean [
	"Put all items on one line."

	self put: open.
	aBoolean ifTrue: [ self put: ' ' ].
	node items do: [ :each | each layoutIn: self ] separatedBy: [ self put: ', ' ].
	aBoolean ifTrue: [ self put: ' ' ].
	self put: close
]

{ #category : 'writing' }
TOMLLayout >> putKeys: tokens [

	tokens do: [ :token | self putToken: token ] separatedBy: [ self put: '.' ]
]

{ #category : 'private' }
TOMLLayout >> putLine: node after: separator in: rows [

	node isComment ifTrue: [ ^ self putToken: node ].
	self putRow: node after: separator in: rows
]

{ #category : 'writing' }
TOMLLayout >> putLineBreaks: count [

	count timesRepeat: [ pieces add: newline ].
	self noteWidth: column.
	column := 0.
	breaks := breaks + count
]

{ #category : 'writing' }
TOMLLayout >> putLineBreaks: count at: node [
	"Keep the end of a line, the blank lines after it and the start of the next line apart."

	self markAt: node start.
	self putLineBreaks: 1.
	node stop > node firstStop ifTrue: [
			self markAt: node firstStop + 1.
			self putLineBreaks: count - 1 ].
	self markAt: node stop + 1
]

{ #category : 'private' }
TOMLLayout >> putLines: node open: open close: close [
	"Put each item and each comment on its own line."

	self put: open.
	level := level + 1.
	self putLinesOf: node children.
	level := level - 1.
	(node children isNotEmpty and: [ node children last isLineBreak ]) ifFalse: [ self putLineBreaks: 1 ].
	self indent: level.
	self put: close
]

{ #category : 'private' }
TOMLLayout >> putLinesOf: nodes [

	| rows startsLine lastItem |
	rows := self newGroup.
	startsLine := false.
	lastItem := self itemWithoutCommaIn: nodes.
	nodes do: [ :each |
			(each isComment or: [ each endsGroupIn: style ]) ifTrue: [
					rows alignIn: self.
					rows := self newGroup ].
			each isLineBreak
				ifTrue: [ self putLineBreaks: (each count min: style allowedBlankLines + 1) ]
				ifFalse: [
						startsLine
							ifTrue: [ self indent: level ]
							ifFalse: [ self startLineFor: each ].
						self
							putLine: each
							after: (each == lastItem
									 ifTrue: [ '' ]
									 ifFalse: [ ',' ])
							in: rows ].
			startsLine := each isLineBreak ].
	rows alignIn: self
]

{ #category : 'private' }
TOMLLayout >> putRow: node after: separator in: rows [
	"Write an item, its separator and the comment after it."

	| before |
	before := breaks.
	node layoutIn: self row: rows.
	self put: separator.
	rows addWidth: column flat: breaks = before.
	node comment ifNotNil: [ :comment |
			pieces add: ''.
			rows addCommentPad: pieces size width: comment stop - comment start + 1.
			self put: ' '.
			self putToken: comment ]
]

{ #category : 'writing' }
TOMLLayout >> putToken: node [
	"Copy characters of the source."

	starts add: node start.
	stops add: node stop.
	marks add: pieces size.
	column := column + node stop - node start + 1
]

{ #category : 'writing' }
TOMLLayout >> putValue: node [
	"Copy a value that is not a collection. Only a multiline string can contain a line break."

	| lineStart |
	(self isMultiline: node) ifFalse: [ ^ self putToken: node ].
	lineStart := node start - column.
	self putToken: node.
	node start to: node stop do: [ :i |
			(source at: i) = Character lf ifTrue: [
					self noteWidth: i - lineStart - ((source at: i - 1) = Character cr
							 ifTrue: [ 1 ]
							 ifFalse: [ 0 ]).
					lineStart := i + 1.
					breaks := breaks + 1 ] ].
	column := node stop - lineStart + 1
]

{ #category : 'edits' }
TOMLLayout >> source: first to: last matches: firstPiece to: lastPiece [

	| position |
	position := first.
	firstPiece to: lastPiece do: [ :i |
			| piece |
			piece := pieces at: i.
			position + piece size - 1 > last ifTrue: [ ^ false ].
			1 to: piece size do: [ :j | (source at: position + j - 1) = (piece at: j) ifFalse: [ ^ false ] ].
			position := position + piece size ].
	^ position > last
]

{ #category : 'private' }
TOMLLayout >> startLineFor: node [
	"A comment right after the opening delimiter stays there."

	node isComment ifTrue: [ ^ self put: ' ' ].
	self putLineBreaks: 1.
	self indent: level
]

{ #category : 'initialization' }
TOMLLayout >> style: aStyle root: aRootNode [

	style := aStyle.
	root := aRootNode.
	source := root source.
	newline := style newlineFor: root.
	forced := false.
	level := column := longest := breaks := 0.
	tables := TOMLTableIndent new.
	indents := OrderedCollection with: ''.
	pieces := OrderedCollection new.
	starts := OrderedCollection new.
	stops := OrderedCollection new.
	marks := OrderedCollection new
]

{ #category : 'edits' }
TOMLLayout >> textFrom: firstPiece to: lastPiece [

	^ String streamContents: [ :out | firstPiece to: lastPiece do: [ :i | out nextPutAll: (pieces at: i) ] ]
]

{ #category : 'private' }
TOMLLayout >> writeLineEntry: node [

	column := longest := 0.
	self indent: level.
	self
		putRow: node
		after: ''
		in: group.
	self noteWidth: column
]
