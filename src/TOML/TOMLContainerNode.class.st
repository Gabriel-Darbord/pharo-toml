"
A node with children in source order: items, comments on their own line and line breaks. I also remember whether a comment or a line break occurs directly in me or at any depth, so that a layout does not search again at each level. Use one of my subclasses.

(TOMLSyntaxReader parse: 'a = [1, 2]') children first value children size.
"
Class {
	#name : 'TOMLContainerNode',
	#superclass : 'TOMLSyntaxNode',
	#instVars : [
		'children',
		'commented',
		'broken',
		'holdsComment',
		'holdsLineBreak'
	],
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}

{ #category : 'building' }
TOMLContainerNode >> addComment: aCommentNode [

	children add: aCommentNode.
	commented := holdsComment := true
]

{ #category : 'building' }
TOMLContainerNode >> addItem: aNode [

	children add: aNode.
	commented := commented or: [ aNode isCommented ].
	broken := broken or: [ aNode isBroken ]
]

{ #category : 'building' }
TOMLContainerNode >> addLineBreakFrom: first to: last [

	broken := holdsLineBreak := true.
	(children isNotEmpty and: [ children last isLineBreak ])
		ifTrue: [ children last extendTo: last ]
		ifFalse: [ children add: (TOMLLineBreakNode from: first to: last) ]
]

{ #category : 'building' }
TOMLContainerNode >> attach: aCommentNode to: anItem [
	"The comment can follow a comma on the next line. It then goes before the line break."

	children last isLineBreak ifTrue: [ children removeLast ].
	anItem comment: aCommentNode.
	commented := holdsComment := true
]

{ #category : 'accessing' }
TOMLContainerNode >> children [

	^ children
]

{ #category : 'private' }
TOMLContainerNode >> contentMatches: aNode in: source with: otherSource [

	^ self
		  matchAll: (children reject: #isLineBreak)
		  with: (aNode children reject: #isLineBreak)
		  in: source
		  with: otherSource
]

{ #category : 'testing' }
TOMLContainerNode >> holdsComment [
	"Is one of my own children a comment, or followed by one?"

	^ holdsComment
]

{ #category : 'testing' }
TOMLContainerNode >> holdsLineBreak [
	"Is there a line break between my own children?"

	^ holdsLineBreak
]

{ #category : 'initialization' }
TOMLContainerNode >> initialize [

	super initialize.
	children := OrderedCollection new.
	commented := broken := holdsComment := holdsLineBreak := false
]

{ #category : 'testing' }
TOMLContainerNode >> isBroken [

	^ broken
]

{ #category : 'testing' }
TOMLContainerNode >> isCommented [

	^ commented
]

{ #category : 'testing' }
TOMLContainerNode >> isContainer [

	^ true
]

{ #category : 'testing' }
TOMLContainerNode >> isEmpty [

	^ children allSatisfy: #isLineBreak
]

{ #category : 'building' }
TOMLContainerNode >> itemAtSeparator [
	"A comma was read. Answer the item that owns a comment after it. A comment in between keeps its own line."

	| last |
	last := children last.
	last isLineBreak ifTrue: [
			last endRun.
			last := children at: children size - 1 ].
	^ last isItem ifTrue: [ last ]
]

{ #category : 'accessing' }
TOMLContainerNode >> items [

	^ children select: #isItem
]
