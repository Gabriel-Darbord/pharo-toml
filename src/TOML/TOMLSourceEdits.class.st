"
Collect replacements in the coordinates of the original text. At one position, assignments must come before any new section headers.

TOMLSourceEdits new
    on: 'x=1';
    replace: (3 to: 3) with: '2';
    contents.
"
Class {
	#name : 'TOMLSourceEdits',
	#superclass : 'Object',
	#instVars : [
		'source',
		'newline',
		'replacements',
		'insertions'
	],
	#category : 'TOML',
	#package : 'TOML'
}

{ #category : 'accessing' }
TOMLSourceEdits >> contents [

	| next |
	next := 1.
	^ String streamContents: [ :out |
			  self orderedChanges do: [ :change |
					  | range |
					  range := change key.
					  out nextPutAll: (source copyFrom: next to: range first - 1).
					  range first > source size ifTrue: [ self finishLineOn: out ].
					  out nextPutAll: change value.
					  next := range last + 1 ].
			  out nextPutAll: (source copyFrom: next to: source size) ]
]

{ #category : 'private' }
TOMLSourceEdits >> finishLineOn: out [
	"An edit may have replaced or removed the last line. Check what remains."

	out position = 0 ifTrue: [ ^ self ].
	(out position = 1 and: [ out peekLast asInteger = 16rFEFF ]) ifTrue: [ ^ self ].
	out peekLast = Character lf ifFalse: [ out nextPutAll: self newline ]
]

{ #category : 'editing' }
TOMLSourceEdits >> insertAssignment: text after: offset [

	(self insertionsAfter: offset) addFirst: text , self newline
]

{ #category : 'editing' }
TOMLSourceEdits >> insertInline: text after: offset in: table [

	| parts |
	parts := self insertionsAfter: offset.
	(table isNotEmpty or: [ parts isNotEmpty ]) ifTrue: [ parts addFirst: ', ' ].
	parts addFirst: text
]

{ #category : 'editing' }
TOMLSourceEdits >> insertSection: text after: offset [

	(self insertionsAfter: offset) addLast: (text copyReplaceAll: String lf with: self newline)
]

{ #category : 'private' }
TOMLSourceEdits >> insertionsAfter: offset [

	^ insertions at: offset ifAbsentPut: [ OrderedCollection new ]
]

{ #category : 'testing' }
TOMLSourceEdits >> isEmpty [

	^ replacements isEmpty and: [ insertions isEmpty ]
]

{ #category : 'accessing' }
TOMLSourceEdits >> newline [

	^ newline ifNil: [
			  newline := (source includes: Character cr)
				             ifTrue: [ String crlf ]
				             ifFalse: [ String lf ] ]
]

{ #category : 'initialization' }
TOMLSourceEdits >> on: text [

	source := text.
	replacements := OrderedCollection new.
	insertions := Dictionary new
]

{ #category : 'private' }
TOMLSourceEdits >> orderedChanges [
	"An empty range inserts before the character at its start, even if that character is being removed."

	| changes |
	changes := replacements copy.
	insertions keysAndValuesDo: [ :offset :parts | changes add: (offset + 1 to: offset) -> ('' join: parts) ].
	^ changes sort: [ :a :b |
			  a key first = b key first
				  ifTrue: [ a key last <= b key last ]
				  ifFalse: [ a key first < b key first ] ]
]

{ #category : 'editing' }
TOMLSourceEdits >> replace: range with: text [

	replacements add: range -> text
]
