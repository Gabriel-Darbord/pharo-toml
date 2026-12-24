"
Adjacent rows whose keys and trailing comments can align: entries of a table or items of a collection, without a blank line or a comment line between them. Rows that span several lines stop the alignment of their group.

I record the width of each row and the place of its padding. One pass over my rows then sets every padding.

TOMLRowGroup new style: TOMLFormatStyle new.
"
Class {
	#name : 'TOMLRowGroup',
	#superclass : 'Object',
	#instVars : [
		'style',
		'flat',
		'keyWidths',
		'keyPads',
		'widths',
		'commentPads',
		'commentCount',
		'widestComment'
	],
	#category : 'TOML-Formatting',
	#package : 'TOML',
	#tag : 'Formatting'
}

{ #category : 'recording' }
TOMLRowGroup >> addCommentPad: pieceIndex width: width [

	commentPads at: commentPads size put: pieceIndex.
	commentCount := commentCount + 1.
	widestComment := widestComment max: width
]

{ #category : 'recording' }
TOMLRowGroup >> addKeyWidth: width pad: pieceIndex [

	keyWidths add: width.
	keyPads add: pieceIndex
]

{ #category : 'recording' }
TOMLRowGroup >> addWidth: width flat: aBoolean [

	flat := flat and: aBoolean.
	widths add: width.
	commentPads add: nil
]

{ #category : 'private' }
TOMLRowGroup >> alignCommentsIn: aLayout [

	| widest |
	widest := widths max.
	commentPads withIndexDo: [ :pad :i | pad ifNotNil: [ aLayout pad: pad by: widest - (widths at: i) ] ].
	aLayout noteWidth: widest + 1 + widestComment
]

{ #category : 'aligning' }
TOMLRowGroup >> alignIn: aLayout [

	flat ifFalse: [ ^ self ].
	style alignEntries ifTrue: [ self alignKeysIn: aLayout ].
	(style aligns: commentCount) ifTrue: [ self alignCommentsIn: aLayout ]
]

{ #category : 'private' }
TOMLRowGroup >> alignKeysIn: aLayout [
	"Items of an array have no keys."

	| widest |
	keyWidths ifEmpty: [ ^ self ].
	widest := keyWidths max.
	keyWidths withIndexDo: [ :width :i |
			aLayout pad: (keyPads at: i) by: widest - width.
			widths at: i put: (widths at: i) + widest - width ]
]

{ #category : 'recording' }
TOMLRowGroup >> removeLastRow [
	"Its entry is written again with other line breaks."

	widths removeLast.
	commentPads removeLast ifNotNil: [ commentCount := commentCount - 1 ].
	keyWidths ifNotEmpty: [
			keyWidths removeLast.
			keyPads removeLast ]
]

{ #category : 'initialization' }
TOMLRowGroup >> style: aStyle [

	style := aStyle.
	flat := true.
	commentCount := widestComment := 0.
	widths := OrderedCollection new.
	commentPads := OrderedCollection new.
	keyWidths := OrderedCollection new.
	keyPads := OrderedCollection new
]
