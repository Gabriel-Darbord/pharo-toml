"
I hold what a format would change. I change nothing myself.

My range is the selected part of the source, grown to whole lines. My replacements are associations from a range of the source to its new text, in source order. They never overlap.

| preview |
preview := TOMLFormatter new preview: 'port=80'.
preview isClean. ""false""
preview replacements. ""{ (5 to: 5) -> ' = '. (8 to: 7) -> String lf }""
preview contents.
preview diffFor: 'settings.toml'

Send TOMLDocument>>#apply: to change an open document.
"
Class {
	#name : 'TOMLFormatPreview',
	#superclass : 'Object',
	#instVars : [
		'source',
		'range',
		'replacements'
	],
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}

{ #category : 'instance creation' }
TOMLFormatPreview class >> join: previews on: aString [
	"Join previews of the same text. Refuse one made from another text, and two that change the same place."

	| changes joined |
	(previews allSatisfy: [ :each | each isFor: aString ]) ifFalse: [
		TOMLFormatError signal: 'The document changed after this preview' ].
	changes := (previews flatCollect: [ :each | each replacements ] as: OrderedCollection) sort: [ :a :b |
		           a key first <= b key first ].
	changes overlappingPairsDo: [ :a :b |
			(b key first > a key last and: [ b key first > a key first ]) ifFalse: [
				TOMLFormatError signal: 'Two previews change the same place' ] ].
	joined := self source: aString range: (1 to: aString size) replacements: changes.
	joined checkAgainst: (TOMLSyntaxReader parse: aString).
	^ joined
]

{ #category : 'instance creation' }
TOMLFormatPreview class >> source: aString range: anInterval replacements: associations [

	^ self new
		  source: aString range: anInterval replacements: associations;
		  yourself
]

{ #category : 'private' }
TOMLFormatPreview >> checkAgainst: aRootNode [
	"Read the result and compare it with the source. This finds a defect of the formatter before anything is written."

	| result |
	self isClean ifTrue: [ ^ self ].
	result := [ TOMLSyntaxReader parse: self contents ]
		          on: TOMLParseError
		          do: [ :error | TOMLFormatError signal: 'The new layout is not valid TOML: ' , error messageText ].
	(aRootNode matches: result) ifFalse: [ TOMLFormatError signal: 'The new layout changes a key, a value or a comment' ]
]

{ #category : 'accessing' }
TOMLFormatPreview >> contents [
	"The whole text after the changes."

	| next |
	next := 1.
	^ String new: source size streamContents: [ :out |
			  replacements do: [ :each |
					  out next: each key first - next putAll: source startingAt: next.
					  out nextPutAll: each value.
					  next := each key last + 1 ].
			  out next: source size - next + 1 putAll: source startingAt: next ]
]

{ #category : 'accessing' }
TOMLFormatPreview >> diffFor: name [
	"Answer a unified diff, empty when I am clean."

	^ (TOMLDiff source: source replacements: replacements) textFor: name
]

{ #category : 'accessing' }
TOMLFormatPreview >> firstChange [
	"Answer the line and the column of the first change as a point, or nil. Like in a parse error, a byte order mark takes no column."

	| line start |
	replacements ifEmpty: [ ^ nil ].
	line := 1.
	start := (source beginsWith: (Character value: 16rFEFF) asString) asBit.
	1 to: replacements first key first - 1 do: [ :i |
			(source at: i) = Character lf ifTrue: [
					line := line + 1.
					start := i ] ].
	^ line @ (replacements first key first - start)
]

{ #category : 'testing' }
TOMLFormatPreview >> isClean [

	^ replacements isEmpty
]

{ #category : 'testing' }
TOMLFormatPreview >> isFor: aString [
	"Was I made from this text?"

	^ source = aString
]

{ #category : 'accessing' }
TOMLFormatPreview >> range [
	"The selected lines, in characters of the source."

	^ range
]

{ #category : 'accessing' }
TOMLFormatPreview >> replacements [
	"Associations from a range of the source to its new text, in source order. An empty range inserts before its first position."

	^ replacements copy
]

{ #category : 'accessing' }
TOMLFormatPreview >> resultRange [
	"The selected lines, in characters of the contents."

	^ range first to: (replacements inject: range last into: [ :last :each | last - each key size + each value size ])
]

{ #category : 'accessing' }
TOMLFormatPreview >> source [
	"The text I was made from."

	^ source copy
]

{ #category : 'initialization' }
TOMLFormatPreview >> source: aString range: anInterval replacements: associations [

	source := aString.
	range := anInterval.
	replacements := associations
]
